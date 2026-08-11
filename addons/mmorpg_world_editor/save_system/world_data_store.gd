@tool
extends RefCounted

## Persistence boundary for the MMORPG World Editor.
##
## The JSON file is the portable source of truth. The Godot scene is a
## preview/runtime-friendly snapshot rebuilt from the same object records.

const FORMAT_VERSION := 1
const ASSET_ROOTS := ["res://Assets_Game", "res://Assets", "res://Assets_RAW/Source_GLB"]
const SUPPORTED_ASSET_EXTENSIONS := ["glb", "gltf", "tscn"]
const WORLD_DATA_COMPATIBILITY_SCRIPT := preload("res://addons/mmorpg_world_editor/data/world_data_compatibility.gd")
const WORLD_DATA_SCHEMA_SCRIPT := preload("res://addons/mmorpg_world_editor/data/world_data_schema.gd")

func save_world(map_name: String, objects: Array, scene_path: String, json_path: String) -> Dictionary:
	var normalized_map_name := _sanitize_map_name(map_name)
	if normalized_map_name == "":
		return _failure("地图名称不能为空。")
	var normalized_scene_path := _normalize_output_path(scene_path, "res://scenes/generated/validation/%s.tscn" % normalized_map_name)
	var normalized_json_path := _normalize_output_path(json_path, "res://WorldData/%s.json" % normalized_map_name)
	var world_data := build_world_data(normalized_map_name, objects)

	var scene_root := _build_scene_root(world_data)
	if scene_root == null:
		return _failure("无法从地图对象建立 Godot 场景。")
	if not _ensure_parent_directory(normalized_scene_path):
		scene_root.free()
		return _failure("无法创建场景目录：%s" % normalized_scene_path.get_base_dir())
	var packed_scene := PackedScene.new()
	var pack_error := packed_scene.pack(scene_root)
	if pack_error != OK:
		scene_root.free()
		return _failure("Godot 场景打包失败，错误码：%d" % pack_error)
	var scene_error := ResourceSaver.save(packed_scene, normalized_scene_path)
	scene_root.free()
	if scene_error != OK:
		return _failure("Godot 场景保存失败，错误码：%d" % scene_error)

	if not _ensure_parent_directory(normalized_json_path):
		return _failure("场景已保存，但无法创建 JSON 目录：%s" % normalized_json_path.get_base_dir())
	var json_file := FileAccess.open(normalized_json_path, FileAccess.WRITE)
	if json_file == null:
		return _failure("场景已保存，但无法写入 JSON：%s" % normalized_json_path)
	json_file.store_string(JSON.stringify(world_data, "\t"))
	json_file.close()
	return {
		"ok": true,
		"map_name": normalized_map_name,
		"scene_path": normalized_scene_path,
		"json_path": normalized_json_path,
		"object_count": world_data["objects"].size()
	}

## Explicit v2 JSON writer for the new world-production pipeline. The legacy
## save_world() API intentionally remains v1 so existing editor workflows do
## not silently change format.
func save_world_v2_json(world_data: Dictionary, json_path: String) -> Dictionary:
	var validation: Dictionary = WORLD_DATA_SCHEMA_SCRIPT.new().validate_world_data(world_data)
	if not bool(validation.get("ok", false)):
		return {"ok": false, "errors": validation.get("errors", []), "warnings": validation.get("warnings", [])}
	var normalized_path := json_path.strip_edges()
	if normalized_path == "":
		return {"ok": false, "errors": [_issue("WORLD_V2_JSON_PATH_MISSING", "json_path", "WorldData v2 JSON 路径不能为空。")]}
	if not _ensure_parent_directory(normalized_path):
		return {"ok": false, "errors": [_issue("WORLD_V2_JSON_DIRECTORY_FAILED", "json_path", "无法创建 WorldData v2 JSON 目录：%s。" % normalized_path.get_base_dir())]}
	var atomic_result := _write_json_atomic(normalized_path, world_data)
	if not bool(atomic_result.get("ok", false)):
		return atomic_result
	return {
		"ok": true,
		"json_path": normalized_path,
		"format_version": int(world_data.get("format_version", 2)),
		"chunk_count": world_data.get("chunks", []).size() if world_data.get("chunks", []) is Array else 0,
		"object_count": _world_object_count(world_data)
	}

## Replaces only generated objects in one Chunk. Authored or locked objects
## remain untouched so a later AI/local regeneration cannot overwrite edits.
func regenerate_chunk_locally(world_data: Dictionary, chunk_key: String, generated_objects: Array, generation_batch_id: String = "") -> Dictionary:
	var validation: Dictionary = WORLD_DATA_SCHEMA_SCRIPT.new().validate_world_data(world_data)
	if not bool(validation.get("ok", false)):
		return {"ok": false, "errors": validation.get("errors", []), "warnings": validation.get("warnings", [])}
	var key := chunk_key.strip_edges()
	if key == "":
		return {"ok": false, "errors": [_issue("WORLD_REGENERATE_CHUNK_MISSING", "chunk_key", "Chunk key cannot be empty.")]}
	var updated: Dictionary = world_data.duplicate(true)
	var chunks_value = updated.get("chunks", [])
	var chunks: Array = chunks_value if chunks_value is Array else []
	var found := false
	var errors: Array[Dictionary] = []
	for index in chunks.size():
		if not chunks[index] is Dictionary:
			continue
		var chunk: Dictionary = chunks[index]
		if str(chunk.get("key", "")) != key:
			continue
		found = true
		var retained: Array = []
		var retained_ids: Dictionary = {}
		var existing_objects: Array = chunk.get("objects", []) if chunk.get("objects", []) is Array else []
		for value in existing_objects:
			if not value is Dictionary:
				continue
			var object: Dictionary = value
			var object_id := str(object.get("object_id", ""))
			if str(object.get("source", "generated")) == "authored" or bool(object.get("locked", false)):
				if object_id != "":
					retained_ids[object_id] = true
				retained.append(object.duplicate(true))
		for value in generated_objects:
			if not value is Dictionary:
				continue
			var generated: Dictionary = value.duplicate(true)
			var generated_id := str(generated.get("object_id", ""))
			if generated_id == "":
				errors.append(_issue("WORLD_REGENERATE_OBJECT_ID_MISSING", key, "Generated replacement object is missing object_id."))
				continue
			if retained_ids.has(generated_id):
				errors.append(_issue("WORLD_REGENERATE_LOCKED_ID_COLLISION", key, "Generated object ID collides with an authored/locked object: %s." % generated_id))
				continue
			var generated_transform_value = generated.get("transform", {})
			var generated_transform: Dictionary = generated_transform_value if generated_transform_value is Dictionary else {}
			generated["transform"] = {
				"position": _vector_to_array(_vector3_from_value(generated_transform.get("position", generated.get("position", [0.0, 0.0, 0.0])), Vector3.ZERO)),
				"rotation": _vector_to_array(_vector3_from_value(generated_transform.get("rotation", generated.get("rotation", [0.0, 0.0, 0.0])), Vector3.ZERO)),
				"scale": _vector_to_array(_vector3_from_value(generated_transform.get("scale", generated.get("scale", [1.0, 1.0, 1.0])), Vector3.ONE))
			}
			generated["source"] = "generated"
			generated["locked"] = false
			generated["chunk_key"] = key
			retained.append(generated)
		chunk["objects"] = retained
		chunk["object_count"] = retained.size()
		chunks[index] = chunk
	updated["chunks"] = chunks
	if not found:
		return {"ok": false, "errors": [_issue("WORLD_REGENERATE_CHUNK_NOT_FOUND", "chunk_key", "Chunk does not exist: %s." % key)]}
	var generation_value = updated.get("generation", {})
	var generation: Dictionary = generation_value if generation_value is Dictionary else {}
	generation["last_local_regeneration"] = {"chunk_key": key, "generation_batch_id": generation_batch_id, "preserved_locked": true}
	updated["generation"] = generation
	var updated_validation: Dictionary = WORLD_DATA_SCHEMA_SCRIPT.new().validate_world_data(updated)
	errors.append_array(updated_validation.get("errors", []))
	var warnings: Array = updated_validation.get("warnings", [])
	return {"ok": errors.is_empty(), "data": updated, "errors": errors, "warnings": warnings}

func load_world_json(json_path: String) -> Dictionary:
	var normalized_path := json_path.strip_edges()
	if normalized_path == "":
		return _failure("JSON 路径不能为空。")
	var json_file := FileAccess.open(normalized_path, FileAccess.READ)
	if json_file == null:
		return _failure("无法读取 JSON：%s" % normalized_path)
	var parsed = JSON.parse_string(json_file.get_as_text())
	json_file.close()
	if not parsed is Dictionary:
		return _failure("JSON 根节点必须是对象。")
	var compatibility_result: Dictionary = WORLD_DATA_COMPATIBILITY_SCRIPT.new().read_data(parsed)
	if not bool(compatibility_result.get("ok", false)):
		return {
			"ok": false,
			"message": str(compatibility_result.get("message", "WorldData 校验失败。")),
			"errors": compatibility_result.get("errors", []),
			"warnings": compatibility_result.get("warnings", [])
		}
	var objects = compatibility_result.get("objects", [])
	return {
		"ok": true,
		"map_name": str(compatibility_result.get("map_id", parsed.get("map_name", normalized_path.get_file().get_basename()))),
		"objects": objects,
		"data": compatibility_result.get("data", parsed),
		"format_version": int(compatibility_result.get("format_version", FORMAT_VERSION)),
		"source_format_version": int(compatibility_result.get("source_format_version", FORMAT_VERSION)),
		"warnings": compatibility_result.get("warnings", [])
	}

## WorldData v2 bundle persistence. The bundle is composed into the existing
## in-memory v2 structure so the editor, validator and stream manager keep one
## runtime contract while files remain Chunk-addressable.
func save_world_v2_bundle(world_data: Dictionary, bundle_root: String) -> Dictionary:
	var validation: Dictionary = WORLD_DATA_SCHEMA_SCRIPT.new().validate_world_data(world_data)
	if not bool(validation.get("ok", false)):
		return {"ok": false, "errors": validation.get("errors", []), "warnings": validation.get("warnings", [])}
	var root := bundle_root.strip_edges().trim_suffix("/").trim_suffix("\\")
	if root == "":
		return {"ok": false, "errors": [_issue("WORLD_BUNDLE_ROOT_MISSING", "bundle_root", "WorldData bundle root cannot be empty.")]}
	var chunk_descriptors: Array[Dictionary] = []
	var chunks_value = world_data.get("chunks", [])
	var chunks: Array = chunks_value if chunks_value is Array else []
	for chunk_value in chunks:
		if not chunk_value is Dictionary:
			continue
		var chunk: Dictionary = chunk_value
		var key := str(chunk.get("key", "Chunk_0_0"))
		var coordinate := _chunk_coordinate(chunk.get("coordinate", [0, 0]), key)
		var relative_path := "chunks/%d_%d.json" % [coordinate[0], coordinate[1]]
		var sidecar := _build_chunk_sidecar(chunk, key, coordinate)
		var chunk_write := _write_json_atomic(root.path_join(relative_path), sidecar)
		if not bool(chunk_write.get("ok", false)):
			return {"ok": false, "errors": chunk_write.get("errors", []), "warnings": []}
		var terrain_path := "terrain/%d_%d.json" % [coordinate[0], coordinate[1]]
		var terrain_value = chunk.get("terrain", world_data.get("terrain", {}))
		var terrain: Dictionary = terrain_value if terrain_value is Dictionary else {}
		var terrain_write := _write_json_atomic(root.path_join(terrain_path), {"schema_version": 2, "chunk_key": key, "terrain": terrain})
		if not bool(terrain_write.get("ok", false)):
			return {"ok": false, "errors": terrain_write.get("errors", []), "warnings": []}
		chunk_descriptors.append({"key": key, "coordinate": coordinate, "path": relative_path, "terrain_path": terrain_path})
	var zones_value = world_data.get("zones", [])
	var zones: Array = zones_value if zones_value is Array else []
	var zones_write := _write_json_atomic(root.path_join("zones.json"), {"schema_version": 2, "zones": zones})
	if not bool(zones_write.get("ok", false)):
		return {"ok": false, "errors": zones_write.get("errors", []), "warnings": []}
	var gameplay_value = world_data.get("gameplay", {})
	var gameplay: Dictionary = gameplay_value if gameplay_value is Dictionary else {}
	var gameplay_write := _write_json_atomic(root.path_join("gameplay.json"), {"schema_version": 2, "gameplay": gameplay})
	if not bool(gameplay_write.get("ok", false)):
		return {"ok": false, "errors": gameplay_write.get("errors", []), "warnings": []}
	var manifest := {
		"schema": "mmorpg_world_bundle",
		"schema_version": 2,
		"format_version": 2,
		"map_id": str(world_data.get("map_id", "")),
		"environment": world_data.get("environment", "spring"),
		"asset_catalog_path": str(world_data.get("asset_catalog_path", "res://data/world_editor/asset_database.json")),
		"world": world_data.get("world", {}),
		"generation": world_data.get("generation", {}),
		"files": {"zones": "zones.json", "gameplay": "gameplay.json", "chunks": chunk_descriptors},
		"edit_policy": {"generated_authored_separated": true, "locked_objects_protected": true, "local_regeneration": true},
		"migration": {"source_format_version": int(world_data.get("format_version", 2)), "compatibility": "world_data_compatibility.gd"}
	}
	var manifest_write := _write_json_atomic(root.path_join("world.json"), manifest)
	if not bool(manifest_write.get("ok", false)):
		return {"ok": false, "errors": manifest_write.get("errors", []), "warnings": []}
	return {"ok": true, "bundle_root": root, "manifest_path": root.path_join("world.json"), "chunk_count": chunk_descriptors.size(), "object_count": _world_object_count(world_data)}

func load_world_v2_bundle(bundle_root: String) -> Dictionary:
	var root := bundle_root.strip_edges().trim_suffix("/").trim_suffix("\\")
	var manifest_result := _read_json_file(root.path_join("world.json"))
	if not bool(manifest_result.get("ok", false)):
		return manifest_result
	var manifest: Dictionary = manifest_result.get("data", {})
	if int(manifest.get("format_version", 2)) != 2 or int(manifest.get("schema_version", 2)) != 2:
		return _failure("WorldData bundle version is not v2.")
	var schema = WORLD_DATA_SCHEMA_SCRIPT.new()
	var data: Dictionary = schema.create_empty_world(str(manifest.get("map_id", "bundle_map")))
	data["schema_version"] = 2
	data["format_version"] = 2
	data["environment"] = manifest.get("environment", "spring")
	data["asset_catalog_path"] = str(manifest.get("asset_catalog_path", "res://data/world_editor/asset_database.json"))
	data["world"] = manifest.get("world", data["world"])
	data["generation"] = manifest.get("generation", data["generation"])
	var files_value = manifest.get("files", {})
	var files: Dictionary = files_value if files_value is Dictionary else {}
	var zones_result := _read_json_file(root.path_join(str(files.get("zones", "zones.json"))))
	if not bool(zones_result.get("ok", false)):
		return zones_result
	var zones_data_value = zones_result.get("data", {})
	var zones_data: Dictionary = zones_data_value if zones_data_value is Dictionary else {}
	data["zones"] = zones_data.get("zones", [])
	var gameplay_result := _read_json_file(root.path_join(str(files.get("gameplay", "gameplay.json"))))
	if not bool(gameplay_result.get("ok", false)):
		return gameplay_result
	var gameplay_data_value = gameplay_result.get("data", {})
	var gameplay_data: Dictionary = gameplay_data_value if gameplay_data_value is Dictionary else {}
	data["gameplay"] = gameplay_data.get("gameplay", data["gameplay"])
	var chunk_descriptors = files.get("chunks", [])
	if not chunk_descriptors is Array:
		return _failure("WorldData bundle chunks manifest is invalid.")
	data["chunks"] = []
	for descriptor in chunk_descriptors:
		if not descriptor is Dictionary:
			continue
		var chunk_result := _read_json_file(root.path_join(str(descriptor.get("path", ""))))
		if not bool(chunk_result.get("ok", false)):
			return chunk_result
		var sidecar: Dictionary = chunk_result.get("data", {})
		var key := str(sidecar.get("chunk_key", descriptor.get("key", "Chunk_0_0")))
		var coordinate: Array = sidecar.get("coordinate", descriptor.get("coordinate", [0, 0])) if sidecar.get("coordinate", descriptor.get("coordinate", [0, 0])) is Array else [0, 0]
		var objects: Array = sidecar.get("objects", []) if sidecar.get("objects", []) is Array else []
		var terrain_result := _read_json_file(root.path_join(str(descriptor.get("terrain_path", ""))))
		if not bool(terrain_result.get("ok", false)):
			return terrain_result
		var terrain_file_value = terrain_result.get("data", {})
		var terrain_file: Dictionary = terrain_file_value if terrain_file_value is Dictionary else {}
		var terrain_value = terrain_file.get("terrain", {})
		var terrain_data: Dictionary = terrain_value if terrain_value is Dictionary else {}
		data["chunks"].append({"key": key, "coordinate": coordinate, "file": str(descriptor.get("path", "")), "terrain_file": str(descriptor.get("terrain_path", "")), "objects": objects, "object_count": objects.size(), "gameplay_ids": [], "gameplay_count": 0, "terrain": terrain_data})
	var validation: Dictionary = schema.validate_world_data(data)
	if not bool(validation.get("ok", false)):
		return {"ok": false, "errors": validation.get("errors", []), "warnings": validation.get("warnings", [])}
	var compatibility := WORLD_DATA_COMPATIBILITY_SCRIPT.new().read_data(data)
	return {"ok": true, "data": data, "objects": compatibility.get("objects", []) if bool(compatibility.get("ok", false)) else [], "format_version": 2, "source_format_version": 2, "manifest": manifest, "warnings": validation.get("warnings", [])}

func _build_chunk_sidecar(chunk: Dictionary, key: String, coordinate: Array) -> Dictionary:
	var source_objects: Array = chunk.get("objects", []) if chunk.get("objects", []) is Array else []
	var objects: Array = []
	var generated_ids: Array = []
	var authored_ids: Array = []
	var locks: Array = []
	for value in source_objects:
		if not value is Dictionary:
			continue
		var object: Dictionary = value.duplicate(true)
		object["source"] = str(object.get("source", "generated"))
		object["locked"] = bool(object.get("locked", object["source"] == "authored"))
		objects.append(object)
		var object_id := str(object.get("object_id", ""))
		if object["source"] == "authored":
			authored_ids.append(object_id)
		else:
			generated_ids.append(object_id)
		if bool(object["locked"]):
			locks.append(object_id)
	return {"schema_version": 2, "format_version": 2, "chunk_key": key, "coordinate": coordinate, "objects": objects, "generated_object_ids": generated_ids, "authored_object_ids": authored_ids, "locks": locks}

func _chunk_coordinate(value, key: String) -> Array:
	if value is Array and value.size() >= 2:
		return [int(value[0]), int(value[1])]
	var parts := key.trim_prefix("Chunk_").split("_")
	return [int(parts[0]), int(parts[1])] if parts.size() == 2 else [0, 0]

func build_world_data(map_name: String, objects: Array) -> Dictionary:
	var normalized_objects: Array[Dictionary] = []
	for object_data in objects:
		if object_data is Dictionary:
			normalized_objects.append(_normalize_object_record(object_data))
	return {
		"format_version": FORMAT_VERSION,
		"map_name": _sanitize_map_name(map_name),
		"objects": normalized_objects
	}

func resolve_asset_path(asset_path: String, asset_key: String) -> String:
	var explicit_path := asset_path.strip_edges()
	if explicit_path.begins_with("res://") and ResourceLoader.exists(explicit_path, "PackedScene"):
		return explicit_path
	var normalized_key := asset_key.strip_edges().trim_suffix(".glb").trim_suffix(".gltf").trim_suffix(".tscn")
	var candidates: Array[String] = []
	for root_path in ASSET_ROOTS:
		for extension in SUPPORTED_ASSET_EXTENSIONS:
			candidates.append(root_path.path_join(normalized_key + "." + extension))
	for candidate in candidates:
		if ResourceLoader.exists(candidate, "PackedScene"):
			return candidate
	return ""

func _build_scene_root(world_data: Dictionary) -> Node3D:
	var map_name := str(world_data.get("map_name", "GeneratedMap"))
	var root := Node3D.new()
	root.name = _scene_node_name(map_name)
	root.set_meta("mmorpg_world_editor_format_version", FORMAT_VERSION)
	root.set_meta("map_name", map_name)
	root.set_meta("source", "MMORPG World Editor")
	var object_index := 0
	for object_data in world_data.get("objects", []):
		if not object_data is Dictionary:
			continue
		object_index += 1
		var wrapper := _build_scene_object(object_data, root, object_index)
		if wrapper != null:
			root.add_child(wrapper)
			wrapper.owner = root
			_assign_owner(wrapper, root)
	return root

func _build_scene_object(object_data: Dictionary, scene_root: Node3D, ordinal: int) -> Node3D:
	var object_kind: String = str(object_data.get("kind", "asset"))
	if object_kind == "primitive":
		return _build_primitive_scene_object(object_data, ordinal)
	if object_kind == "vegetation_multimesh":
		return _build_vegetation_scene_object(object_data, ordinal)
	var asset_path := resolve_asset_path(str(object_data.get("asset_path", "")), str(object_data.get("asset", "")))
	if asset_path == "":
		push_warning("MMORPG World Editor: 跳过无法解析的资产：%s" % str(object_data.get("asset", "")))
		return null
	var packed := ResourceLoader.load(asset_path, "PackedScene") as PackedScene
	if packed == null:
		push_warning("MMORPG World Editor: 无法加载资产：%s" % asset_path)
		return null
	var instance := packed.instantiate()
	if instance == null:
		push_warning("MMORPG World Editor: 无法实例化资产：%s" % asset_path)
		return null
	var wrapper := Node3D.new()
	var asset_name := str(object_data.get("asset_name", object_data.get("asset", "Asset")))
	wrapper.name = _scene_node_name("%s_%02d" % [asset_name, ordinal])
	wrapper.set_meta("asset_id", str(object_data.get("asset_id", "")))
	wrapper.set_meta("asset_path", asset_path)
	wrapper.set_meta("asset_name", asset_name)
	wrapper.set_meta("category", str(object_data.get("category", "Props")))
	wrapper.set_meta("chunk_key", str(object_data.get("chunk_key", "")))
	wrapper.set_meta("chunk_coordinate", object_data.get("chunk_coordinate", [0, 0]))
	wrapper.set_meta("chunk_size_m", float(object_data.get("chunk_size_m", 256.0)))
	wrapper.position = _vector3_from_value(object_data.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	wrapper.rotation_degrees = _vector3_from_value(object_data.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)
	wrapper.scale = _vector3_from_value(object_data.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
	wrapper.add_child(instance)
	return wrapper

func _build_primitive_scene_object(object_data: Dictionary, ordinal: int) -> Node3D:
	var primitive_type: String = str(object_data.get("primitive_type", ""))
	if primitive_type != "road":
		push_warning("MMORPG World Editor: 跳过未知程序化对象：%s" % primitive_type)
		return null
	var wrapper := Node3D.new()
	var object_name: String = str(object_data.get("asset_name", "Road"))
	wrapper.name = _scene_node_name("%s_%02d" % [object_name, ordinal])
	wrapper.set_meta("object_kind", "primitive")
	wrapper.set_meta("primitive_type", primitive_type)
	wrapper.set_meta("asset_id", str(object_data.get("asset_id", "generator.road")))
	wrapper.set_meta("asset_path", "")
	wrapper.set_meta("asset_name", object_name)
	wrapper.set_meta("category", str(object_data.get("category", "Props")))
	wrapper.set_meta("chunk_key", str(object_data.get("chunk_key", "")))
	wrapper.set_meta("chunk_coordinate", object_data.get("chunk_coordinate", [0, 0]))
	wrapper.set_meta("chunk_size_m", float(object_data.get("chunk_size_m", 256.0)))
	wrapper.set_meta("dimensions", _vector_to_array(_vector3_from_value(object_data.get("dimensions", [1.0, 0.08, 1.0]), Vector3(1.0, 0.08, 1.0))))
	wrapper.set_meta("color", _color_to_array(_color_from_value(object_data.get("color", [0.25, 0.19, 0.13, 1.0]), Color(0.25, 0.19, 0.13, 1.0))))
	wrapper.position = _vector3_from_value(object_data.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	wrapper.rotation_degrees = _vector3_from_value(object_data.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)
	wrapper.scale = _vector3_from_value(object_data.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "GeneratedRoadMesh"
	var road_mesh := BoxMesh.new()
	road_mesh.size = _vector3_from_value(object_data.get("dimensions", [1.0, 0.08, 1.0]), Vector3(1.0, 0.08, 1.0))
	mesh_instance.mesh = road_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = _color_from_value(object_data.get("color", [0.25, 0.19, 0.13, 1.0]), Color(0.25, 0.19, 0.13, 1.0))
	material.roughness = 0.95
	mesh_instance.material_override = material
	wrapper.add_child(mesh_instance)
	return wrapper

func _build_vegetation_scene_object(object_data: Dictionary, ordinal: int) -> Node3D:
	var asset_path := resolve_asset_path(str(object_data.get("asset_path", "")), str(object_data.get("asset", "")))
	if asset_path == "":
		push_warning("MMORPG World Editor: 跳过无法解析的植被资产：%s" % str(object_data.get("asset", "")))
		return null
	var packed := ResourceLoader.load(asset_path, "PackedScene") as PackedScene
	if packed == null:
		push_warning("MMORPG World Editor: 无法加载植被资产：%s" % asset_path)
		return null
	var source_instance := packed.instantiate()
	if source_instance == null:
		push_warning("MMORPG World Editor: 无法实例化植被资产：%s" % asset_path)
		return null
	var source_mesh_instance: MeshInstance3D
	if source_instance is MeshInstance3D:
		source_mesh_instance = source_instance as MeshInstance3D
	else:
		var mesh_nodes: Array[Node] = source_instance.find_children("*", "MeshInstance3D", true, false)
		for node in mesh_nodes:
			var candidate := node as MeshInstance3D
			if candidate != null and candidate.mesh != null:
				source_mesh_instance = candidate
				break
	if source_mesh_instance == null or source_mesh_instance.mesh == null:
		source_instance.free()
		push_warning("MMORPG World Editor: 植被资产没有可用 Mesh：%s" % asset_path)
		return null
	var source_mesh: Mesh = source_mesh_instance.mesh
	var source_material: Material = source_mesh_instance.material_override
	var wrapper := Node3D.new()
	var asset_name := str(object_data.get("asset_name", object_data.get("asset", "Vegetation")))
	wrapper.name = _scene_node_name("%s_%02d" % [asset_name, ordinal])
	wrapper.set_meta("object_kind", "vegetation_multimesh")
	wrapper.set_meta("primitive_type", "vegetation")
	wrapper.set_meta("asset_id", str(object_data.get("asset_id", "")))
	wrapper.set_meta("asset_path", asset_path)
	wrapper.set_meta("asset_name", asset_name)
	wrapper.set_meta("category", str(object_data.get("category", "Trees")))
	wrapper.set_meta("instance_count", int(object_data.get("instance_count", 0)))
	wrapper.set_meta("instance_transforms", object_data.get("instance_transforms", []))
	wrapper.set_meta("chunk_key", str(object_data.get("chunk_key", "")))
	wrapper.set_meta("chunk_coordinate", object_data.get("chunk_coordinate", [0, 0]))
	wrapper.set_meta("chunk_size_m", float(object_data.get("chunk_size_m", 256.0)))
	wrapper.set_meta("density", float(object_data.get("density", 0.0)))
	wrapper.set_meta("seed", int(object_data.get("seed", 0)))
	wrapper.set_meta("vegetation_version", str(object_data.get("vegetation_version", "")))
	wrapper.position = _vector3_from_value(object_data.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	wrapper.rotation_degrees = _vector3_from_value(object_data.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)
	wrapper.scale = _vector3_from_value(object_data.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
	var multimesh_instance := MultiMeshInstance3D.new()
	multimesh_instance.name = "VegetationMultiMesh"
	multimesh_instance.multimesh = _build_multimesh(source_mesh, object_data.get("instance_transforms", []))
	if source_material != null:
		multimesh_instance.material_override = source_material
	wrapper.add_child(multimesh_instance)
	source_instance.free()
	return wrapper

func _build_multimesh(source_mesh: Mesh, instance_values) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = false
	var values: Array = instance_values if instance_values is Array else []
	multimesh.instance_count = values.size()
	multimesh.mesh = source_mesh
	for index in values.size():
		multimesh.set_instance_transform(index, _transform_from_instance_value(values[index]))
	return multimesh

func _transform_from_instance_value(value) -> Transform3D:
	if not value is Array or value.size() < 9:
		return Transform3D.IDENTITY
	var position := Vector3(float(value[0]), float(value[1]), float(value[2]))
	var rotation := Vector3(deg_to_rad(float(value[3])), deg_to_rad(float(value[4])), deg_to_rad(float(value[5])))
	var scale := Vector3(float(value[6]), float(value[7]), float(value[8]))
	var basis := Basis.from_euler(rotation).scaled(scale)
	return Transform3D(basis, position)

func _assign_owner(node: Node, scene_root: Node) -> void:
	for child in node.get_children():
		child.owner = scene_root

func _normalize_object_record(object_data: Dictionary) -> Dictionary:
	var object_kind: String = str(object_data.get("kind", "asset"))
	var asset_path := str(object_data.get("asset_path", "")).strip_edges()
	var asset_key := str(object_data.get("asset", "")).strip_edges()
	if asset_key == "" and asset_path != "":
		asset_key = _asset_key_from_path(asset_path)
	return {
		"kind": object_kind,
		"asset": asset_key,
		"asset_path": asset_path,
		"asset_id": str(object_data.get("asset_id", "")),
		"asset_name": str(object_data.get("asset_name", asset_key.get_file().get_basename())),
		"category": str(object_data.get("category", "Props")),
		"position": _vector_to_array(_vector3_from_value(object_data.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)),
		"rotation": _vector_to_array(_vector3_from_value(object_data.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)),
		"scale": _vector_to_array(_vector3_from_value(object_data.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)),
		"primitive_type": str(object_data.get("primitive_type", "")),
		"dimensions": _vector_to_array(_vector3_from_value(object_data.get("dimensions", [1.0, 0.08, 1.0]), Vector3(1.0, 0.08, 1.0))),
		"color": _color_to_array(_color_from_value(object_data.get("color", [0.25, 0.19, 0.13, 1.0]), Color(0.25, 0.19, 0.13, 1.0))),
		"generator_role": str(object_data.get("generator_role", "")),
		"generator_index": int(object_data.get("generator_index", -1)),
		"generator_version": str(object_data.get("generator_version", "")),
		"chunk_key": str(object_data.get("chunk_key", "")),
		"chunk_coordinate": _int_pair_from_value(object_data.get("chunk_coordinate", [0, 0])),
		"chunk_size_m": float(object_data.get("chunk_size_m", 256.0)),
		"instance_count": int(object_data.get("instance_count", 0)),
		"instance_transforms": object_data.get("instance_transforms", []),
		"density": float(object_data.get("density", 0.0)),
		"max_instances": int(object_data.get("max_instances", 0)),
		"random_rotation": bool(object_data.get("random_rotation", false)),
		"random_scale": bool(object_data.get("random_scale", false)),
		"scale_variation": float(object_data.get("scale_variation", 0.0)),
		"road_clearance_m": float(object_data.get("road_clearance_m", 0.0)),
		"road_reduction_factor": float(object_data.get("road_reduction_factor", 1.0)),
		"river_influence_m": float(object_data.get("river_influence_m", 0.0)),
		"river_multiplier": float(object_data.get("river_multiplier", 1.0)),
		"seed": int(object_data.get("seed", 0)),
		"vegetation_version": str(object_data.get("vegetation_version", ""))
	}

func _read_json_file(path: String) -> Dictionary:
	var normalized_path := path.strip_edges()
	if normalized_path == "":
		return {"ok": false, "errors": [_issue("JSON_PATH_MISSING", "path", "JSON path cannot be empty.")]}
	var file := FileAccess.open(normalized_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "errors": [_issue("JSON_READ_FAILED", normalized_path, "Unable to read JSON file.")]}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return {"ok": false, "errors": [_issue("JSON_ROOT_INVALID", normalized_path, "JSON root must be an object.")]}
	return {"ok": true, "data": parsed}

func _write_json_atomic(path: String, data: Dictionary) -> Dictionary:
	var normalized_path := path.strip_edges()
	if normalized_path == "":
		return {"ok": false, "errors": [_issue("JSON_PATH_MISSING", "path", "JSON path cannot be empty.")]}
	var absolute_path := ProjectSettings.globalize_path(normalized_path)
	var parent := absolute_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(parent) != OK and not DirAccess.dir_exists_absolute(parent):
		return {"ok": false, "errors": [_issue("JSON_DIRECTORY_FAILED", normalized_path, "Unable to create JSON directory.")]}
	var temp_path := absolute_path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "errors": [_issue("JSON_WRITE_FAILED", normalized_path, "Unable to write temporary JSON file.")]}
	file.store_string(JSON.stringify(data, "\t") + "\n")
	file.close()
	if FileAccess.file_exists(absolute_path) and DirAccess.remove_absolute(absolute_path) != OK:
		DirAccess.remove_absolute(temp_path)
		return {"ok": false, "errors": [_issue("JSON_REPLACE_FAILED", normalized_path, "Unable to replace existing JSON file.")]}
	if DirAccess.rename_absolute(temp_path, absolute_path) != OK:
		return {"ok": false, "errors": [_issue("JSON_RENAME_FAILED", normalized_path, "Unable to publish JSON file atomically.")]}
	return {"ok": true, "path": normalized_path}

func _asset_key_from_path(asset_path: String) -> String:
	for root_path in ASSET_ROOTS:
		var prefix: String = str(root_path) + "/"
		if asset_path.begins_with(prefix):
			return asset_path.trim_prefix(prefix).get_basename()
	return asset_path.trim_prefix("res://").get_basename()

func _vector3_from_value(value, fallback: Vector3) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _vector_to_array(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

func _int_pair_from_value(value) -> Array:
	if value is Vector2i:
		return [value.x, value.y]
	if value is Array and value.size() >= 2:
		return [int(value[0]), int(value[1])]
	return [0, 0]

func _color_from_value(value, fallback: Color) -> Color:
	if value is Color:
		return value
	if value is Array and value.size() >= 3:
		var alpha: float = float(value[3]) if value.size() >= 4 else 1.0
		return Color(float(value[0]), float(value[1]), float(value[2]), alpha)
	return fallback

func _color_to_array(value: Color) -> Array:
	return [value.r, value.g, value.b, value.a]

func _sanitize_map_name(value: String) -> String:
	var output := value.strip_edges()
	for invalid_character in ["/", "\\", ":", "*", "?", '"', "<", ">", "|"]:
		output = output.replace(invalid_character, "_")
	return output

func _scene_node_name(value: String) -> String:
	var output := value.strip_edges()
	if output == "":
		output = "GeneratedMap"
	output = output.replace(" ", "_")
	return output

func _normalize_output_path(value: String, fallback: String) -> String:
	var output := value.strip_edges()
	return fallback if output == "" else output

func _ensure_parent_directory(path: String) -> bool:
	var parent_path := path.get_base_dir()
	if parent_path == "" or parent_path == ".":
		return true
	return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(parent_path)) == OK

func _failure(message: String) -> Dictionary:
	return {"ok": false, "message": message}

func _world_object_count(world_data: Dictionary) -> int:
	var count := 0
	var chunks = world_data.get("chunks", [])
	if chunks is Array:
		for chunk in chunks:
			if chunk is Dictionary and chunk.get("objects", []) is Array:
				count += chunk.get("objects", []).size()
	return count

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
