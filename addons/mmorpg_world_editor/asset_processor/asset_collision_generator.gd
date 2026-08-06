@tool
extends RefCounted

const CONFIG_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd")
const LOD_SWITCHER_PATH := "res://addons/mmorpg_world_editor/asset_processor/asset_lod_switcher.gd"

func generate(record: Dictionary, lod_paths: Dictionary, output_directory: String, collision_mode: String = "") -> Dictionary:
	var result := {
		"ok": false,
		"status": "blocked",
		"collision": {},
		"errors": [],
		"warnings": [],
	}
	var lod0_path := str(lod_paths.get("lod0", ""))
	if lod0_path == "":
		result["errors"].append(_issue("COLLISION_LOD0_MISSING", output_directory, "生成碰撞前必须有 LOD0/Game GLB。"))
		return result
	var category := CONFIG_SCRIPT.normalize_category(str(record.get("category", "prop")))
	# Animated characters use one controller-owned capsule. Do not synchronously
	# load the freshly written GLB as a PackedScene during the same headless
	# processor run; Godot may still be importing it and the load can stall.
	if category in ["character_humanoid", "character", "npc"] or collision_mode == "character_capsule_single_runtime_collision":
		return _generate_bounds_fallback(record, lod_paths, output_directory, collision_mode, lod0_path)
	var packed := ResourceLoader.load(lod0_path, "PackedScene") as PackedScene
	if packed == null:
		return _generate_bounds_fallback(record, lod_paths, output_directory, collision_mode, lod0_path)
	if packed == null:
		result["errors"].append(_issue("COLLISION_MODEL_LOAD_FAILED", lod0_path, "Godot 尚未能加载 LOD0；请等待导入完成后重试。"))
		return result
	var instance := packed.instantiate()
	if instance == null:
		result["errors"].append(_issue("COLLISION_MODEL_INSTANTIATE_FAILED", lod0_path, "LOD0 无法实例化。"))
		return result
	var faces := _collect_faces(instance, _bounds_from_record(record).center)
	var bounds := _bounds_from_record(record)
	if faces.size() / 3 > 5000:
		faces = _bounds_faces(bounds)
		result["warnings"].append(_issue("COLLISION_MESH_SIMPLIFIED", lod0_path, "原始网格碰撞面数超过 5000，已改用尺寸包围盒降低碰撞开销。", "warning"))
	var profile := CONFIG_SCRIPT.profile_for(category)
	var mode := collision_mode if collision_mode != "" else str(profile.get("collision", "box"))
	var shape: Shape3D
	var shape_type := ""
	if mode == "mesh" and not faces.is_empty():
		var concave := ConcavePolygonShape3D.new()
		concave.set_faces(faces)
		shape = concave
		shape_type = "ConcavePolygonShape3D"
	else:
		if mode == "capsule":
			var capsule := CapsuleShape3D.new()
			var radius := maxf(minf(bounds.size.x, bounds.size.z) * 0.35, 0.05)
			capsule.radius = radius
			capsule.height = maxf(bounds.size.y, radius * 2.0)
			shape = capsule
			shape_type = "CapsuleShape3D"
		else:
			var box := BoxShape3D.new()
			box.size = Vector3(maxf(bounds.size.x, 0.1), maxf(bounds.size.y, 0.1), maxf(bounds.size.z, 0.1))
			shape = box
			shape_type = "BoxShape3D"
	if shape == null:
		instance.free()
		result["errors"].append(_issue("COLLISION_SHAPE_FAILED", lod0_path, "无法构造碰撞 Shape3D。"))
		return result
	if not _ensure_directory(output_directory):
		instance.free()
		result["errors"].append(_issue("COLLISION_OUTPUT_DIRECTORY_FAILED", output_directory, "无法创建碰撞输出目录。"))
		return result
	var stem := CONFIG_SCRIPT.safe_component(str(record.get("name", "asset")))
	var shape_path := output_directory.path_join(stem + "_collision.tres")
	var save_error := ResourceSaver.save(shape, shape_path)
	instance.free()
	if save_error != OK:
		result["errors"].append(_issue("COLLISION_SHAPE_SAVE_FAILED", shape_path, "碰撞资源保存失败：%s。" % error_string(save_error)))
		return result
	var wrapper_path := output_directory.path_join(stem + "_game.tscn")
	var wrapper := _build_wrapper_scene(record, lod_paths, shape_path, bounds.center, wrapper_path, _contract_scale(record))
	var file := FileAccess.open(ProjectSettings.globalize_path(wrapper_path), FileAccess.WRITE)
	if file == null:
		result["errors"].append(_issue("COLLISION_WRAPPER_SAVE_FAILED", wrapper_path, "无法保存 GameReady 包装场景。"))
		return result
	file.store_string(wrapper)
	file.close()
	result["ok"] = true
	result["status"] = "completed"
	result["collision"] = {
		"mode": mode,
		"shape_type": shape_type,
		"shape_path": shape_path,
		"wrapper_scene": wrapper_path,
		"body_type": "StaticBody3D" if category not in ["character_humanoid", "character", "npc"] else "CharacterBody3D_ready",
		"faces_used": int(faces.size() / 3),
	}
	return result

func _collect_faces(root: Node, offset: Vector3 = Vector3.ZERO) -> PackedVector3Array:
	var faces := PackedVector3Array()
	var mesh_nodes: Array[Node] = []
	if root is MeshInstance3D:
		mesh_nodes.append(root)
	mesh_nodes.append_array(root.find_children("*", "MeshInstance3D", true, false))
	for value in mesh_nodes:
		var mesh_instance := value as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var transform := _local_transform_from_root(root as Node3D, mesh_instance)
		for surface_index in mesh_instance.mesh.get_surface_count():
			var arrays := mesh_instance.mesh.surface_get_arrays(surface_index)
			if arrays.is_empty() or arrays.size() <= Mesh.ARRAY_VERTEX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				continue
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
			if indices.is_empty():
				indices = PackedInt32Array()
				for vertex_index in vertices.size():
					indices.append(vertex_index)
			for index in range(0, indices.size() - 2, 3):
				var a := int(indices[index])
				var b := int(indices[index + 1])
				var c := int(indices[index + 2])
				if a < vertices.size() and b < vertices.size() and c < vertices.size():
					faces.append(transform * vertices[a] - offset)
					faces.append(transform * vertices[b] - offset)
					faces.append(transform * vertices[c] - offset)
	return faces

func _bounds_faces(bounds: Dictionary) -> PackedVector3Array:
	var center: Vector3 = bounds.get("center", Vector3.ZERO)
	var minimum: Vector3 = bounds.get("min", Vector3.ZERO) - center
	var maximum: Vector3 = minimum + bounds.get("size", Vector3.ONE)
	var corners := [
		Vector3(minimum.x, minimum.y, minimum.z), Vector3(maximum.x, minimum.y, minimum.z),
		Vector3(maximum.x, maximum.y, minimum.z), Vector3(minimum.x, maximum.y, minimum.z),
		Vector3(minimum.x, minimum.y, maximum.z), Vector3(maximum.x, minimum.y, maximum.z),
		Vector3(maximum.x, maximum.y, maximum.z), Vector3(minimum.x, maximum.y, maximum.z),
	]
	var triangle_indices := [
		0, 1, 2, 0, 2, 3,
		4, 6, 5, 4, 7, 6,
		0, 4, 5, 0, 5, 1,
		1, 5, 6, 1, 6, 2,
		2, 6, 7, 2, 7, 3,
		4, 0, 3, 4, 3, 7,
	]
	var faces := PackedVector3Array()
	for index in triangle_indices:
		faces.append(corners[index])
	return faces

func _generate_bounds_fallback(record: Dictionary, lod_paths: Dictionary, output_directory: String, collision_mode: String, lod0_path: String) -> Dictionary:
	var category := CONFIG_SCRIPT.normalize_category(str(record.get("category", "prop")))
	var profile := CONFIG_SCRIPT.profile_for(category)
	var mode := collision_mode if collision_mode != "" else str(profile.get("collision", "box"))
	var bounds := _bounds_from_record(record)
	var shape: Shape3D
	var shape_type := ""
	var faces := PackedVector3Array()
	if mode == "mesh":
		faces = _bounds_faces(bounds)
		var concave := ConcavePolygonShape3D.new()
		concave.set_faces(faces)
		shape = concave
		shape_type = "ConcavePolygonShape3D"
	elif mode == "capsule" or mode == "character_capsule_single_runtime_collision":
		var capsule := CapsuleShape3D.new()
		var radius := maxf(minf(bounds.size.x, bounds.size.z) * 0.35, 0.05)
		capsule.radius = radius
		capsule.height = maxf(bounds.size.y, radius * 2.0)
		shape = capsule
		shape_type = "CapsuleShape3D"
	else:
		var box := BoxShape3D.new()
		box.size = Vector3(maxf(bounds.size.x, 0.1), maxf(bounds.size.y, 0.1), maxf(bounds.size.z, 0.1))
		shape = box
		shape_type = "BoxShape3D"
	if not _ensure_directory(output_directory):
		return {"ok": false, "status": "blocked", "collision": {}, "errors": [_issue("COLLISION_OUTPUT_DIRECTORY_FAILED", output_directory, "无法创建碰撞输出目录。")], "warnings": []}
	var stem := CONFIG_SCRIPT.safe_component(str(record.get("name", "asset")))
	var shape_path := output_directory.path_join(stem + "_collision.tres")
	var save_error := ResourceSaver.save(shape, shape_path)
	if save_error != OK:
		return {"ok": false, "status": "blocked", "collision": {}, "errors": [_issue("COLLISION_SHAPE_SAVE_FAILED", shape_path, "碰撞资源保存失败：%s" % error_string(save_error))], "warnings": []}
	var wrapper_path := output_directory.path_join(stem + "_game.tscn")
	var wrapper := _build_wrapper_scene(record, lod_paths, shape_path, bounds.center, wrapper_path, _contract_scale(record))
	var file := FileAccess.open(ProjectSettings.globalize_path(wrapper_path), FileAccess.WRITE)
	if file == null:
		return {"ok": false, "status": "blocked", "collision": {}, "errors": [_issue("COLLISION_WRAPPER_SAVE_FAILED", wrapper_path, "无法保存 Game Asset 包装场景。")], "warnings": []}
	file.store_string(wrapper)
	file.close()
	return {
		"ok": true,
		"status": "completed_with_fallback",
		"collision": {
			"mode": mode,
			"shape_type": shape_type,
			"shape_path": shape_path,
			"wrapper_scene": wrapper_path,
		"body_type": "StaticBody3D" if category not in ["character_humanoid", "character", "npc"] else "CharacterBody3D_ready",
			"faces_used": int(faces.size() / 3),
			"fallback": "bounds",
		},
		"errors": [],
		"warnings": [_issue("COLLISION_BOUNDS_FALLBACK", lod0_path, "LOD0 尚未完成 Godot 导入，已使用资产尺寸生成碰撞兜底；可在导入完成后重新生成精确碰撞。", "warning")],
	}

func _build_wrapper_scene(record: Dictionary, lod_paths: Dictionary, shape_path: String, shape_position: Vector3, wrapper_path: String, contract_scale: Vector3 = Vector3.ONE) -> String:
	var paths: Array[String] = []
	for level in ["lod0", "lod1", "lod2"]:
		var path := str(lod_paths.get(level, ""))
		if path != "":
			paths.append(path)
	var load_steps := paths.size() + 3
	var output := "[gd_scene load_steps=%d format=3]\n\n" % load_steps
	for index in paths.size():
		output += "[ext_resource type=\"PackedScene\" path=\"%s\" id=\"lod_%d\"]\n" % [_scene_path(paths[index]), index]
	output += "[ext_resource type=\"Shape3D\" path=\"%s\" id=\"collision_shape\"]\n" % _scene_path(shape_path)
	output += "[ext_resource type=\"Script\" path=\"%s\" id=\"lod_script\"]\n\n" % LOD_SWITCHER_PATH
	output += "[node name=\"%s_GameAsset\" type=\"Node3D\"]\n" % CONFIG_SCRIPT.safe_component(str(record.get("name", "Asset")))
	output += "script = ExtResource(\"lod_script\")\n\n"
	if not _is_identity_scale(contract_scale):
		output = output.replace("script = ExtResource(\"lod_script\")\n\n", "script = ExtResource(\"lod_script\")\nscale = Vector3(%.6f, %.6f, %.6f)\n\n" % [contract_scale.x, contract_scale.y, contract_scale.z])
	for index in paths.size():
		output += "[node name=\"LOD%d\" parent=\".\" instance=ExtResource(\"lod_%d\")]\n\n" % [index, index]
	var category := CONFIG_SCRIPT.normalize_category(str(record.get("category", "prop")))
	var body_type := "CharacterBody3D" if category in ["character_humanoid", "character", "npc"] else "StaticBody3D"
	output += "[node name=\"%s\" type=\"%s\" parent=\".\"]\n\n" % [body_type, body_type]
	output += "[node name=\"CollisionShape3D\" type=\"CollisionShape3D\" parent=\"%s\"]\n" % body_type
	output += "position = Vector3(%.6f, %.6f, %.6f)\n" % [shape_position.x, shape_position.y, shape_position.z]
	output += "shape = ExtResource(\"collision_shape\")\n"
	return output

func _contract_scale(record: Dictionary) -> Vector3:
	var contract_value = record.get("contract", {})
	if not contract_value is Dictionary:
		return Vector3.ONE
	var contract: Dictionary = contract_value
	var target_value = contract.get("target_dimensions_m", [])
	var source_value = record.get("dimensions_m", [])
	if not target_value is Array or not source_value is Array:
		return Vector3.ONE
	var target: Array = target_value
	var source: Array = source_value
	if target.size() < 3 or source.size() < 3:
		return Vector3.ONE
	var source_dimensions := Vector3(float(source[0]), float(source[1]), float(source[2]))
	var target_dimensions := Vector3(float(target[0]), float(target[1]), float(target[2]))
	if source_dimensions.x <= 0.000001 or source_dimensions.y <= 0.000001 or source_dimensions.z <= 0.000001:
		return Vector3.ONE
	return Vector3(
		target_dimensions.x / source_dimensions.x,
		target_dimensions.y / source_dimensions.y,
		target_dimensions.z / source_dimensions.z
	)

func _is_identity_scale(value: Vector3) -> bool:
	return is_equal_approx(value.x, 1.0) and is_equal_approx(value.y, 1.0) and is_equal_approx(value.z, 1.0)

func _bounds_from_record(record: Dictionary) -> Dictionary:
	var analysis: Dictionary = record.get("analysis", {}) if record.get("analysis", {}) is Dictionary else {}
	var bounds: Dictionary = analysis.get("bounds", {}) if analysis.get("bounds", {}) is Dictionary else {}
	var min_value := _vector3(bounds.get("min", [0.0, 0.0, 0.0]))
	var size_value := _vector3(bounds.get("size", record.get("dimensions_m", [1.0, 1.0, 1.0])))
	return {"min": min_value, "size": size_value, "center": min_value + size_value * 0.5}

func _local_transform_from_root(root: Node3D, node: Node3D) -> Transform3D:
	var chain: Array[Node3D] = []
	var current: Node = node
	while current != null and current != root:
		if current is Node3D:
			chain.push_front(current as Node3D)
		current = current.get_parent()
	var output := Transform3D.IDENTITY
	for chain_node in chain:
		output *= chain_node.transform
	return output

func _vector3(value, fallback := Vector3.ONE) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _scene_path(path: String) -> String:
	return path.replace("\\", "/").replace("\"", "")

func _ensure_directory(path: String) -> bool:
	return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path)) == OK or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
