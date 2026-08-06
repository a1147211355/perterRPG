@tool
extends RefCounted

## Reads an imported PackedScene and extracts stable, data-only asset facts.
## The analyzer intentionally reports estimates for render cost and LOD; it is
## not a replacement for a runtime profiler.

const SUPPORTED_EXTENSIONS := ["glb", "gltf", "fbx", "tscn"]

func analyze(path: String, manifest: Dictionary = {}) -> Dictionary:
	var normalized_path := path.strip_edges()
	var result := {
		"ok": false,
		"path": normalized_path,
		"source_type": normalized_path.get_extension().to_lower(),
		"source_signature": _source_signature(normalized_path),
		"analysis": _empty_analysis(),
		"errors": [],
		"warnings": []
	}
	if normalized_path == "":
		result["errors"].append(_issue("ASSET_PATH_MISSING", "path", "资产路径不能为空。"))
		return result
	if not SUPPORTED_EXTENSIONS.has(normalized_path.get_extension().to_lower()):
		result["errors"].append(_issue("ASSET_EXTENSION_UNSUPPORTED", "path", "不支持的资产类型：%s。" % normalized_path.get_extension()))
		return result
	if not ResourceLoader.exists(normalized_path):
		result["errors"].append(_issue("ASSET_FILE_MISSING", "path", "资源文件不存在：%s。" % normalized_path))
		return result
	var packed := ResourceLoader.load(normalized_path, "PackedScene") as PackedScene
	if packed == null:
		result["errors"].append(_issue("ASSET_SCENE_LOAD_FAILED", "path", "Godot 无法加载 PackedScene：%s。" % normalized_path))
		return result
	var instance := packed.instantiate()
	if instance == null:
		result["errors"].append(_issue("ASSET_SCENE_INSTANTIATE_FAILED", "path", "资源无法实例化：%s。" % normalized_path))
		return result
	var analysis: Dictionary = _analyze_instance(instance)
	result["analysis"] = analysis
	if not manifest.is_empty():
		result["manifest_dimensions_m"] = _array3(manifest.get("dimensions_m", manifest.get("approximate_dimensions_m", [])), [])
		result["manifest_materials"] = _string_array(manifest.get("materials", []))
		result["manifest_status"] = str(manifest.get("status", ""))
	instance.free()
	result["ok"] = true
	return result

func _empty_analysis() -> Dictionary:
	return {
		"node_count": 0,
		"mesh_count": 0,
		"surface_count": 0,
		"vertex_count": 0,
		"triangle_count": 0,
		"face_count": 0,
		"bounds": {
			"min": [0.0, 0.0, 0.0],
			"max": [0.0, 0.0, 0.0],
			"size": [0.0, 0.0, 0.0]
		},
		"pivot": [0.0, 0.0, 0.0],
		"pivot_offset_m": [0.0, 0.0, 0.0],
		"materials": [],
		"material_count": 0,
		"textures": [],
		"texture_details": [],
		"texture_count": 0,
		"largest_texture": {"path": "", "width": 0, "height": 0},
		"has_uv": false,
		"has_normals": false,
		"skeletons": [],
		"bone_count": 0,
		"animations": [],
		"animation_count": 0,
		"lod": {
			"detected": false,
			"levels": [],
			"visibility_ranges_m": []
		},
		"collision_shape_count": 0
	}

func _analyze_instance(instance: Node) -> Dictionary:
	var analysis := _empty_analysis()
	analysis["node_count"] = 1 + instance.find_children("*", "Node", true, false).size()
	var bounds_min := Vector3(INF, INF, INF)
	var bounds_max := Vector3(-INF, -INF, -INF)
	var has_bounds := false
	var material_keys: Dictionary = {}
	var materials: Array[String] = []
	var texture_keys: Dictionary = {}
	var textures: Array[String] = []
	var texture_details: Array[Dictionary] = []
	var skeletons: Array[Dictionary] = []
	var animations: Array[String] = []
	var lod_levels: Array[Dictionary] = []
	var visibility_ranges: Array[Dictionary] = []
	var mesh_count := 0
	var surface_count := 0
	var vertex_count := 0
	var triangle_count := 0
	var has_uv := false
	var has_normals := false
	var bone_count := 0
	var collision_count := 0
	var mesh_nodes: Array[Node] = []
	if instance is MeshInstance3D:
		mesh_nodes.append(instance)
	mesh_nodes.append_array(instance.find_children("*", "MeshInstance3D", true, false))
	for value in mesh_nodes:
		var mesh_instance := value as MeshInstance3D
		if mesh_instance == null:
			continue
		var mesh := mesh_instance.mesh
		if mesh == null:
			continue
		mesh_count += 1
		triangle_count += _triangle_count(mesh)
		for surface_index in mesh.get_surface_count():
			surface_count += 1
			var surface_arrays := mesh.surface_get_arrays(surface_index)
			if surface_arrays.size() > Mesh.ARRAY_VERTEX and surface_arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				vertex_count += (surface_arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if surface_arrays.size() > Mesh.ARRAY_NORMAL and surface_arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
				has_normals = true
			if surface_arrays.size() > Mesh.ARRAY_TEX_UV and surface_arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
				has_uv = true
		var mesh_bounds := mesh_instance.get_aabb()
		var corners := _aabb_corners(mesh_bounds)
		var root_transform := Transform3D.IDENTITY
		if instance is Node3D:
			root_transform = _local_transform_from_root(instance as Node3D, mesh_instance)
		for corner in corners:
			var world_corner: Vector3 = root_transform * corner
			if not has_bounds:
				bounds_min = world_corner
				bounds_max = world_corner
				has_bounds = true
			else:
				bounds_min = bounds_min.min(world_corner)
				bounds_max = bounds_max.max(world_corner)
		var mesh_materials := _mesh_materials(mesh_instance, mesh)
		for material in mesh_materials:
			_collect_material(material, material_keys, materials, texture_keys, textures, texture_details)
		if mesh_instance is GeometryInstance3D:
			var geometry := mesh_instance as GeometryInstance3D
			if geometry.visibility_range_end > 0.0 or geometry.visibility_range_begin > 0.0:
				visibility_ranges.append({
					"node": mesh_instance.name,
					"begin_m": float(geometry.visibility_range_begin),
					"end_m": float(geometry.visibility_range_end),
					"fade_mode": int(geometry.visibility_range_fade_mode)
				})
		var lod_index := _lod_index(mesh_instance.name)
		if lod_index >= 0:
			lod_levels.append({"level": lod_index, "node": mesh_instance.name})
	var skeleton_nodes: Array[Node] = []
	if instance is Skeleton3D:
		skeleton_nodes.append(instance)
	skeleton_nodes.append_array(instance.find_children("*", "Skeleton3D", true, false))
	for value in skeleton_nodes:
		var skeleton := value as Skeleton3D
		if skeleton == null:
			continue
		var names: Array[String] = []
		for bone_index in skeleton.get_bone_count():
			names.append(skeleton.get_bone_name(bone_index))
		bone_count += names.size()
		skeletons.append({"node": skeleton.name, "bone_count": names.size(), "bones": names})
	var animation_players: Array[Node] = []
	if instance is AnimationPlayer:
		animation_players.append(instance)
	animation_players.append_array(instance.find_children("*", "AnimationPlayer", true, false))
	for value in animation_players:
		var player := value as AnimationPlayer
		if player == null:
			continue
		for library_name in player.get_animation_library_list():
			var library := player.get_animation_library(library_name)
			if library == null:
				continue
			for animation_name in library.get_animation_list():
				var name := str(animation_name)
				if not animations.has(name):
					animations.append(name)
	var collision_nodes: Array[Node] = []
	if instance is CollisionShape3D:
		collision_nodes.append(instance)
	collision_nodes.append_array(instance.find_children("*", "CollisionShape3D", true, false))
	for value in collision_nodes:
		if value is CollisionShape3D:
			collision_count += 1
	var root_pivot := Vector3.ZERO
	if instance is Node3D:
		root_pivot = (instance as Node3D).transform.origin
	var bounds := analysis["bounds"] as Dictionary
	if has_bounds:
		var bounds_size := bounds_max - bounds_min
		bounds["min"] = _vector3_array(bounds_min)
		bounds["max"] = _vector3_array(bounds_max)
		bounds["size"] = _vector3_array(bounds_size)
		analysis["pivot_offset_m"] = _vector3_array(root_pivot - bounds_min)
	analysis["pivot"] = _vector3_array(root_pivot)
	analysis["mesh_count"] = mesh_count
	analysis["surface_count"] = surface_count
	analysis["vertex_count"] = vertex_count
	analysis["triangle_count"] = triangle_count
	analysis["face_count"] = triangle_count
	analysis["materials"] = materials
	analysis["material_count"] = materials.size()
	analysis["textures"] = textures
	analysis["texture_details"] = texture_details
	analysis["texture_count"] = textures.size()
	analysis["has_uv"] = has_uv
	analysis["has_normals"] = has_normals
	var largest_texture := {"path": "", "width": 0, "height": 0}
	for texture_detail in texture_details:
		var area := int(texture_detail.get("width", 0)) * int(texture_detail.get("height", 0))
		var largest_area := int(largest_texture.get("width", 0)) * int(largest_texture.get("height", 0))
		if area > largest_area:
			largest_texture = texture_detail.duplicate(true)
	analysis["largest_texture"] = largest_texture
	analysis["skeletons"] = skeletons
	analysis["bone_count"] = bone_count
	analysis["animations"] = animations
	analysis["animation_count"] = animations.size()
	analysis["collision_shape_count"] = collision_count
	var lod_detected := not lod_levels.is_empty() or not visibility_ranges.is_empty()
	var lod: Dictionary = analysis["lod"]
	lod["detected"] = lod_detected
	lod["levels"] = lod_levels
	lod["visibility_ranges_m"] = visibility_ranges
	return analysis

func _mesh_materials(mesh_instance: MeshInstance3D, mesh: Mesh) -> Array[Material]:
	var output: Array[Material] = []
	if mesh_instance.material_override != null:
		output.append(mesh_instance.material_override)
	for surface_index in mesh.get_surface_count():
		var material: Material = mesh_instance.get_surface_override_material(surface_index)
		if material == null:
			material = mesh.surface_get_material(surface_index)
		if material != null:
			output.append(material)
	return output

func _triangle_count(mesh: Mesh) -> int:
	var total := 0
	for surface_index in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface_index)
		if arrays.is_empty():
			continue
		var vertex_count := 0
		var index_count := 0
		if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			vertex_count = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
			index_count = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		var count := index_count if index_count > 0 else vertex_count
		match mesh.surface_get_primitive_type(surface_index):
			Mesh.PRIMITIVE_TRIANGLES:
				total += count / 3
			Mesh.PRIMITIVE_TRIANGLE_STRIP, 5: # Triangle-fan is not exposed in all Godot 4.x builds.
				total += maxi(count - 2, 0)
	return total

func _collect_material(material: Material, material_keys: Dictionary, materials: Array[String], texture_keys: Dictionary, textures: Array[String], texture_details: Array[Dictionary]) -> void:
	if material == null:
		return
	var key := _resource_key(material)
	if not material_keys.has(key):
		material_keys[key] = true
		materials.append(_resource_label(material))
	for property in material.get_property_list():
		if not property is Dictionary:
			continue
		var property_name := str(property.get("name", ""))
		if property_name == "":
			continue
		var value = material.get(property_name)
		if value is Texture2D:
			var texture_key := _resource_key(value)
			if not texture_keys.has(texture_key):
				texture_keys[texture_key] = true
				var texture_path := _resource_label(value)
				textures.append(texture_path)
				texture_details.append({
					"path": texture_path,
					"width": value.get_width(),
					"height": value.get_height(),
					"format": value.get_class(),
				})

func _resource_key(resource: Resource) -> String:
	if resource == null:
		return ""
	var resource_path := resource.resource_path
	return resource_path if resource_path != "" else "instance:%d" % resource.get_instance_id()

func _resource_label(resource: Resource) -> String:
	if resource == null:
		return ""
	if resource.resource_path != "":
		return resource.resource_path
	if resource.resource_name != "":
		return resource.resource_name
	return resource.get_class()

func _lod_index(node_name: String) -> int:
	var lower := node_name.to_lower()
	for index in range(0, 8):
		if lower.contains("lod%d" % index) or lower.contains("lod_%d" % index) or lower.contains("lod-%d" % index):
			return index
	return -1

func _aabb_corners(bounds: AABB) -> Array[Vector3]:
	var output: Array[Vector3] = []
	for x in [0.0, 1.0]:
		for y in [0.0, 1.0]:
			for z in [0.0, 1.0]:
				output.append(bounds.position + Vector3(bounds.size.x * x, bounds.size.y * y, bounds.size.z * z))
	return output

func _local_transform_from_root(root: Node3D, node: Node3D) -> Transform3D:
	var chain: Array[Node3D] = []
	var current: Node = node
	while current != null and current != root:
		if current is Node3D:
			chain.push_front(current as Node3D)
		current = current.get_parent()
	var result := Transform3D.IDENTITY
	for chain_node in chain:
		result = result * chain_node.transform
	return result

func _source_signature(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {"size": 0, "modified_time": 0}
	var file := FileAccess.open(path, FileAccess.READ)
	var size := file.get_length() if file != null else 0
	if file != null:
		file.close()
	return {"size": size, "modified_time": FileAccess.get_modified_time(path)}

func _array3(value, fallback: Array) -> Array:
	if value is Vector3:
		return [float(value.x), float(value.y), float(value.z)]
	if value is Array and value.size() >= 3:
		return [float(value[0]), float(value[1]), float(value[2])]
	return fallback.duplicate()

func _vector3_array(value: Vector3) -> Array:
	return [float(value.x), float(value.y), float(value.z)]

func _string_array(value) -> Array[String]:
	var output: Array[String] = []
	if not value is Array:
		return output
	for child in value:
		var text := str(child).strip_edges()
		if text != "" and not output.has(text):
			output.append(text)
	return output

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
