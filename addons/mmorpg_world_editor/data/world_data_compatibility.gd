@tool
extends RefCounted

## Compatibility adapter between the existing flat WorldData v1 records and
## the versioned WorldData v2 contract. The editor can continue consuming
## flat records while later systems use the normalized v2 dictionary.

const SCHEMA_SCRIPT := preload("res://addons/mmorpg_world_editor/data/world_data_schema.gd")
const DEFAULT_CHUNK_SIZE_M: float = 256.0

func read_data(raw_data: Dictionary) -> Dictionary:
	var source_format_version := int(raw_data.get("format_version", 1))
	if source_format_version == 2:
		return _read_v2(raw_data)
	return _read_v1(raw_data, source_format_version)

func normalize_v1_data(raw_data: Dictionary) -> Dictionary:
	var map_id := _normalize_map_id(str(raw_data.get("map_name", "migrated_map")))
	var normalized: Dictionary = SCHEMA_SCRIPT.new().create_empty_world(map_id)
	var warnings: Array[Dictionary] = []
	var buckets: Dictionary = {}
	var source_objects = raw_data.get("objects", [])
	if not source_objects is Array:
		return {"ok": false, "errors": [_issue("V1_OBJECTS_INVALID", "objects", "v1 objects 必须是数组。")], "warnings": warnings}
	for index in source_objects.size():
		var value = source_objects[index]
		if not value is Dictionary:
			warnings.append(_issue("V1_OBJECT_SKIPPED", "objects[%d]" % index, "v1 非字典对象已跳过。", "warning"))
			continue
		var source: Dictionary = value
		var position := _vector_from_value(source.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
		var chunk_key := str(source.get("chunk_key", "")).strip_edges()
		if chunk_key == "":
			chunk_key = world_to_chunk_key(position, DEFAULT_CHUNK_SIZE_M)
		var object_id := str(source.get("object_id", "")).strip_edges()
		if object_id == "":
			object_id = "migrated.%s.%04d" % [map_id, index]
			warnings.append(_issue("V1_OBJECT_ID_GENERATED", "objects[%d]" % index, "v1 对象缺少 object_id，已生成迁移 ID。", "warning"))
		var object_data: Dictionary = {
			"object_id": object_id,
			"kind": str(source.get("kind", "asset")),
			"asset_id": str(source.get("asset_id", "")),
			"asset_path": str(source.get("asset_path", "")),
			"asset_name": str(source.get("asset_name", source.get("asset", "Asset"))),
			"asset": str(source.get("asset", "")),
			"category": str(source.get("category", "Props")),
			"transform": {
				"position": _vector_to_array(position),
				"rotation": _vector_to_array(_vector_from_value(source.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)),
				"scale": _vector_to_array(_vector_from_value(source.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE))
			},
			"placement": {"surface": "terrain", "snap": "ground"},
			"chunk_key": chunk_key,
			"gameplay_ids": source.get("gameplay_ids", []),
			"legacy": source.duplicate(true)
		}
		for field_name in [
			"primitive_type", "dimensions", "color", "generator_role", "generator_index",
			"generator_version", "chunk_coordinate", "chunk_size_m", "instance_count",
			"instance_transforms", "density", "max_instances", "random_rotation",
			"random_scale", "scale_variation", "road_clearance_m", "road_reduction_factor",
			"river_influence_m", "river_multiplier", "seed", "vegetation_version"
		]:
			if source.has(field_name):
				object_data[field_name] = source[field_name]
		if not buckets.has(chunk_key):
			buckets[chunk_key] = []
		var bucket: Array = buckets[chunk_key]
		bucket.append(object_data)
		buckets[chunk_key] = bucket

	var sorted_keys: Array = buckets.keys()
	sorted_keys.sort()
	for key_value in sorted_keys:
		var key := str(key_value)
		var chunk_coordinate := chunk_coordinate_from_key(key)
		var objects: Array = buckets[key]
		normalized["chunks"].append({
			"key": key,
			"coordinate": [chunk_coordinate.x, chunk_coordinate.y],
			"file": "",
			"terrain_file": "",
			"lod_files": ["", "", ""],
			"objects": objects,
			"gameplay_ids": [],
			"object_count": objects.size(),
			"gameplay_count": 0
		})
	normalized["generation"]["migration_source_format"] = 1
	normalized["generation"]["migration_warnings"] = warnings
	return {"ok": true, "data": normalized, "warnings": warnings}

func flatten_editor_objects(normalized_data: Dictionary) -> Array:
	var output: Array = []
	var seen_ids: Dictionary = {}
	var root_objects = normalized_data.get("objects", [])
	if root_objects is Array:
		for value in root_objects:
			_append_flat_object(value, output, seen_ids)
	var chunks = normalized_data.get("chunks", [])
	if chunks is Array:
		for chunk_value in chunks:
			if not chunk_value is Dictionary:
				continue
			var chunk: Dictionary = chunk_value
			var chunk_objects = chunk.get("objects", [])
			if not chunk_objects is Array:
				continue
			for value in chunk_objects:
				_append_flat_object(value, output, seen_ids)
	return output

func world_to_chunk_key(position: Vector3, chunk_size_m: float = DEFAULT_CHUNK_SIZE_M) -> String:
	var half_size := chunk_size_m * 0.5
	var x := floori((position.x + half_size) / chunk_size_m)
	var z := floori((position.z + half_size) / chunk_size_m)
	return "Chunk_%d_%d" % [x, z]

func chunk_coordinate_from_key(key: String) -> Vector2i:
	var value := key.trim_prefix("Chunk_")
	var parts := value.split("_")
	if parts.size() != 2:
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))

func _read_v1(raw_data: Dictionary, source_format_version: int) -> Dictionary:
	var migration := normalize_v1_data(raw_data)
	if not bool(migration.get("ok", false)):
		return _failure(migration, source_format_version)
	var normalized: Dictionary = migration["data"]
	var validation: Dictionary = SCHEMA_SCRIPT.new().validate_world_data(normalized)
	if not bool(validation.get("ok", false)):
		return _failure(validation, source_format_version)
	return {
		"ok": true,
		"data": normalized,
		"objects": flatten_editor_objects(normalized),
		"map_id": str(normalized.get("map_id", "migrated_map")),
		"format_version": 2,
		"source_format_version": source_format_version,
		"warnings": migration.get("warnings", [])
	}

func _read_v2(raw_data: Dictionary) -> Dictionary:
	var validation: Dictionary = SCHEMA_SCRIPT.new().validate_world_data(raw_data)
	if not bool(validation.get("ok", false)):
		return _failure(validation, 2)
	var normalized := raw_data.duplicate(true)
	normalized["schema_version"] = int(normalized.get("schema_version", 2))
	return {
		"ok": true,
		"data": normalized,
		"objects": flatten_editor_objects(normalized),
		"map_id": str(normalized.get("map_id", "")),
		"format_version": 2,
		"source_format_version": 2,
		"warnings": validation.get("warnings", [])
	}

func _append_flat_object(value, output: Array, seen_ids: Dictionary) -> void:
	if not value is Dictionary:
		return
	var source: Dictionary = value
	var object_id := str(source.get("object_id", "")).strip_edges()
	if object_id == "" or seen_ids.has(object_id):
		return
	seen_ids[object_id] = true
	var transform_value = source.get("transform", {})
	var transform: Dictionary = transform_value if transform_value is Dictionary else {}
	var flat: Dictionary = source.get("legacy", {}).duplicate(true) if source.get("legacy", {}) is Dictionary else {}
	flat["object_id"] = object_id
	flat["kind"] = str(source.get("kind", flat.get("kind", "asset")))
	flat["asset"] = str(source.get("asset", flat.get("asset", "")))
	flat["asset_path"] = str(source.get("asset_path", flat.get("asset_path", "")))
	flat["asset_id"] = str(source.get("asset_id", flat.get("asset_id", "")))
	flat["asset_name"] = str(source.get("asset_name", flat.get("asset_name", "Asset")))
	flat["category"] = str(source.get("category", flat.get("category", "Props")))
	flat["position"] = _vector_array_from_value(transform.get("position", flat.get("position", [0.0, 0.0, 0.0])))
	flat["rotation"] = _vector_array_from_value(transform.get("rotation", flat.get("rotation", [0.0, 0.0, 0.0])))
	flat["scale"] = _vector_array_from_value(transform.get("scale", flat.get("scale", [1.0, 1.0, 1.0])))
	flat["chunk_key"] = str(source.get("chunk_key", flat.get("chunk_key", "")))
	flat["gameplay_ids"] = source.get("gameplay_ids", flat.get("gameplay_ids", []))
	if source.has("prefab_id"):
		flat["prefab_id"] = str(source.get("prefab_id", ""))
	if source.has("placement"):
		flat["placement"] = source["placement"]
	for field_name in [
		"primitive_type", "dimensions", "color", "generator_role", "generator_index",
		"generator_version", "chunk_coordinate", "chunk_size_m", "instance_count",
		"instance_transforms", "density", "max_instances", "random_rotation",
		"random_scale", "scale_variation", "road_clearance_m", "road_reduction_factor",
		"river_influence_m", "river_multiplier", "seed", "vegetation_version"
	]:
		if source.has(field_name):
			flat[field_name] = source[field_name]
	output.append(flat)

func _vector_array_from_value(value) -> Array:
	if value is Vector3:
		return [value.x, value.y, value.z]
	if value is Array and value.size() >= 3:
		return [float(value[0]), float(value[1]), float(value[2])]
	return [0.0, 0.0, 0.0]

func _vector_from_value(value, fallback: Vector3) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _vector_to_array(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

func _normalize_map_id(value: String) -> String:
	var output := value.strip_edges()
	if output == "":
		return "migrated_map"
	for invalid_character in ["/", "\\", ":", "*", "?", '"', "<", ">", "|"]:
		output = output.replace(invalid_character, "_")
	return output

func _failure(source: Dictionary, source_format_version: int) -> Dictionary:
	var errors = source.get("errors", [])
	var message := "WorldData v%d 校验失败。" % source_format_version
	if errors is Array and not errors.is_empty() and errors[0] is Dictionary:
		message = "%s %s" % [message, str(errors[0].get("message", "未知错误"))]
	return {
		"ok": false,
		"message": message,
		"errors": errors,
		"warnings": source.get("warnings", []),
		"source_format_version": source_format_version
	}

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
