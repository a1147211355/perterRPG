@tool
extends RefCounted

## Versioned data contract for the MMORPG World Editor.
##
## This module is intentionally independent from EditorPlugin and runtime
## scene nodes. It validates the small v2 boundary used by later terrain,
## prefab, gameplay, streaming and AI design tasks.

const FORMAT_VERSION: int = 2
const SCHEMA_ID: String = "mmorpg_world"
const DEFAULT_CHUNK_SIZE_M: float = 256.0
const DEFAULT_WORLD_SIZE_M := Vector2(2048.0, 2048.0)
const DEFAULT_TERRAIN_RESOLUTION: int = 257
const MAX_TERRAIN_MATERIAL_LAYERS: int = 4

func create_empty_world(map_id: String, world_size_m: Vector2 = DEFAULT_WORLD_SIZE_M, chunk_size_m: float = DEFAULT_CHUNK_SIZE_M) -> Dictionary:
	return {
		"format_version": FORMAT_VERSION,
		"schema_version": FORMAT_VERSION,
		"schema": SCHEMA_ID,
		"map_id": map_id.strip_edges(),
		"world": {
			"size_m": [world_size_m.x, world_size_m.y],
			"origin": [0.0, 0.0, 0.0],
			"chunk_size_m": chunk_size_m,
			"streaming": {
				"load_radius_chunks": 2,
				"preload_radius_chunks": 3,
				"unload_radius_chunks": 4,
				"lod_distances_m": [128.0, 320.0, 640.0]
			}
		},
		"terrain": {
			"chunk_resolution": DEFAULT_TERRAIN_RESOLUTION,
			"sample_spacing_m": 1.0,
			"material_layer_limit": MAX_TERRAIN_MATERIAL_LAYERS,
			"material_layers": []
		},
		"chunks": [],
		"objects": [],
		"gameplay": {
			"points": [],
			"regions": [],
			"navigation": [],
			"links": []
		},
		"generation": {
			"rule_set_id": "",
			"seed": 0,
			"source_design_id": "",
			"generator_version": ""
		}
	}

func validate_world_data(data: Dictionary) -> Dictionary:
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	if int(data.get("format_version", -1)) != FORMAT_VERSION:
		errors.append(_issue("WORLD_FORMAT_INVALID", "format_version", "必须是 WorldData v2。"))
	if str(data.get("schema", "")).strip_edges() != SCHEMA_ID:
		errors.append(_issue("WORLD_SCHEMA_INVALID", "schema", "schema 必须为 %s。" % SCHEMA_ID))
	if data.has("schema_version") and int(data.get("schema_version", -1)) != FORMAT_VERSION:
		errors.append(_issue("WORLD_SCHEMA_VERSION_INVALID", "schema_version", "schema_version 必须为 %d。" % FORMAT_VERSION))
	var map_id := str(data.get("map_id", "")).strip_edges()
	if map_id == "":
		errors.append(_issue("WORLD_MAP_ID_MISSING", "map_id", "map_id 不能为空。"))

	var world_value = data.get("world", null)
	if not world_value is Dictionary:
		errors.append(_issue("WORLD_SECTION_INVALID", "world", "world 必须是对象。"))
	else:
		var world: Dictionary = world_value
		var size_value = world.get("size_m", null)
		if not _is_positive_pair(size_value):
			errors.append(_issue("WORLD_SIZE_INVALID", "world.size_m", "世界尺寸必须是两个正数。"))
		var chunk_size := float(world.get("chunk_size_m", 0.0))
		if not is_finite(chunk_size) or chunk_size <= 0.0:
			errors.append(_issue("CHUNK_SIZE_INVALID", "world.chunk_size_m", "Chunk 尺寸必须是正数。"))
		var streaming_value = world.get("streaming", {})
		if not streaming_value is Dictionary:
			errors.append(_issue("STREAMING_SECTION_INVALID", "world.streaming", "streaming 必须是对象。"))
		else:
			var streaming: Dictionary = streaming_value
			var load_radius := int(streaming.get("load_radius_chunks", 0))
			var preload_radius := int(streaming.get("preload_radius_chunks", 0))
			var unload_radius := int(streaming.get("unload_radius_chunks", 0))
			if load_radius < 0 or preload_radius < load_radius or unload_radius < preload_radius:
				errors.append(_issue("STREAMING_RADIUS_INVALID", "world.streaming", "加载、预加载和卸载半径必须按非递减顺序。"))

	var terrain_value = data.get("terrain", {})
	if not terrain_value is Dictionary:
		errors.append(_issue("TERRAIN_SECTION_INVALID", "terrain", "terrain 必须是对象。"))
	else:
		var terrain: Dictionary = terrain_value
		var resolution := int(terrain.get("chunk_resolution", 0))
		if resolution < 2:
			errors.append(_issue("TERRAIN_RESOLUTION_INVALID", "terrain.chunk_resolution", "地形分辨率至少为 2。"))
		var spacing := float(terrain.get("sample_spacing_m", 0.0))
		if not is_finite(spacing) or spacing <= 0.0:
			errors.append(_issue("TERRAIN_SPACING_INVALID", "terrain.sample_spacing_m", "地形采样间距必须是正数。"))
		var layer_limit := int(terrain.get("material_layer_limit", 0))
		if layer_limit < 1 or layer_limit > MAX_TERRAIN_MATERIAL_LAYERS:
			errors.append(_issue("TERRAIN_LAYER_LIMIT_INVALID", "terrain.material_layer_limit", "首轮材质层数必须在 1 到 %d 之间。" % MAX_TERRAIN_MATERIAL_LAYERS))

	var chunks_value = data.get("chunks", null)
	if not chunks_value is Array:
		errors.append(_issue("CHUNKS_INVALID", "chunks", "chunks 必须是数组。"))
	else:
		var seen_chunk_keys: Dictionary = {}
		var seen_object_ids: Dictionary = {}
		for index in chunks_value.size():
			var chunk_value = chunks_value[index]
			if not chunk_value is Dictionary:
				errors.append(_issue("CHUNK_INVALID", "chunks[%d]" % index, "Chunk 必须是对象。"))
				continue
			var chunk: Dictionary = chunk_value
			var key := str(chunk.get("key", "")).strip_edges()
			if key == "":
				errors.append(_issue("CHUNK_KEY_MISSING", "chunks[%d].key" % index, "Chunk key 不能为空。"))
			elif seen_chunk_keys.has(key):
				errors.append(_issue("CHUNK_KEY_DUPLICATE", "chunks[%d].key" % index, "Chunk key 重复：%s。" % key))
			else:
				seen_chunk_keys[key] = true
			var objects_value = chunk.get("objects", [])
			if not objects_value is Array:
				errors.append(_issue("CHUNK_OBJECTS_INVALID", "chunks[%d].objects" % index, "Chunk objects 必须是数组。"))
				continue
			_validate_objects(objects_value, "chunks[%d].objects" % index, key, seen_object_ids, errors)

	var root_objects_value = data.get("objects", [])
	if not root_objects_value is Array:
		errors.append(_issue("WORLD_OBJECTS_INVALID", "objects", "根 objects 必须是数组。"))
	else:
		var root_seen: Dictionary = {}
		_validate_objects(root_objects_value, "objects", "", root_seen, errors)
		if not root_objects_value.is_empty():
			warnings.append(_issue("ROOT_OBJECTS_LEGACY_LAYOUT", "objects", "建议将对象放入对应 Chunk 的 objects 数组。", "warning"))

	return _result(errors, warnings)

func _validate_objects(objects: Array, path: String, expected_chunk_key: String, seen_ids: Dictionary, errors: Array[Dictionary]) -> void:
	for index in objects.size():
		var value = objects[index]
		var object_path := "%s[%d]" % [path, index]
		if not value is Dictionary:
			errors.append(_issue("WORLD_OBJECT_INVALID", object_path, "对象必须是字典。"))
			continue
		var object_data: Dictionary = value
		var object_id := str(object_data.get("object_id", "")).strip_edges()
		if object_id == "":
			errors.append(_issue("WORLD_OBJECT_ID_MISSING", object_path + ".object_id", "object_id 不能为空。"))
		elif seen_ids.has(object_id):
			errors.append(_issue("WORLD_OBJECT_ID_DUPLICATE", object_path + ".object_id", "object_id 重复：%s。" % object_id))
		else:
			seen_ids[object_id] = true
		var kind := str(object_data.get("kind", "")).strip_edges()
		if kind == "":
			errors.append(_issue("WORLD_OBJECT_KIND_MISSING", object_path + ".kind", "对象 kind 不能为空。"))
		var transform_value = object_data.get("transform", null)
		if not transform_value is Dictionary:
			errors.append(_issue("WORLD_OBJECT_TRANSFORM_INVALID", object_path + ".transform", "v2 对象必须包含 transform 对象。"))
		else:
			var transform: Dictionary = transform_value
			for axis_name in ["position", "rotation", "scale"]:
				if not _is_vector_array(transform.get(axis_name, null)):
					errors.append(_issue("WORLD_OBJECT_VECTOR_INVALID", "%s.transform.%s" % [object_path, axis_name], "变换字段必须是三个有限数。"))
		var object_chunk := str(object_data.get("chunk_key", "")).strip_edges()
		if object_chunk == "":
			errors.append(_issue("WORLD_OBJECT_CHUNK_MISSING", object_path + ".chunk_key", "对象必须记录 chunk_key。"))
		elif expected_chunk_key != "" and object_chunk != expected_chunk_key:
			errors.append(_issue("WORLD_OBJECT_CHUNK_MISMATCH", object_path + ".chunk_key", "对象 Chunk 与父 Chunk 不一致。"))
		if kind == "prefab" and str(object_data.get("prefab_id", "")).strip_edges() == "":
			errors.append(_issue("PREFAB_ID_MISSING", object_path + ".prefab_id", "prefab 对象必须包含 prefab_id。"))
		if kind in ["asset", "vegetation_multimesh"]:
			if str(object_data.get("asset_id", "")).strip_edges() == "" and str(object_data.get("asset_path", "")).strip_edges() == "":
				errors.append(_issue("WORLD_ASSET_REFERENCE_MISSING", object_path, "资产对象必须包含 asset_id 或 asset_path。"))

func _is_positive_pair(value) -> bool:
	return value is Array and value.size() >= 2 and is_finite(float(value[0])) and is_finite(float(value[1])) and float(value[0]) > 0.0 and float(value[1]) > 0.0

func _is_vector_array(value) -> bool:
	if value is Vector3:
		return is_finite(value.x) and is_finite(value.y) and is_finite(value.z)
	if not value is Array or value.size() < 3:
		return false
	return is_finite(float(value[0])) and is_finite(float(value[1])) and is_finite(float(value[2]))

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}

func _result(errors: Array[Dictionary], warnings: Array[Dictionary]) -> Dictionary:
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"warnings": warnings,
		"error_count": errors.size(),
		"warning_count": warnings.size()
	}
