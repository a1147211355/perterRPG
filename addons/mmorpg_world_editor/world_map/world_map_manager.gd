@tool
extends RefCounted

## Runtime/editor data boundary for the MMORPG World Editor World Map.
##
## Chunk_0_0 is centered on the world origin. Each chunk covers 256m x 256m
## on the X/Z plane; Y remains part of the object transform and is not used
## for partitioning. The manager keeps unloaded chunk data in memory so the
## editor can unload a chunk without losing unsaved edits.

const CHUNK_SIZE_M := 256.0
const WORLD_MAP_VERSION := "0.6.0"
const CHUNK_PREFIX := "Chunk_"

var _chunks: Dictionary = {}
var _active_chunk_key := ""

func reset() -> void:
	_chunks.clear()
	_active_chunk_key = ""

func partition_world(objects: Array) -> Dictionary:
	reset()
	var buckets: Dictionary = {}
	for value in objects:
		if not value is Dictionary:
			continue
		var record: Dictionary = value.duplicate(true)
		var coordinate := world_to_chunk(_vector3_from_value(record.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO))
		var key := chunk_key(coordinate)
		_apply_chunk_metadata(record, coordinate, key)
		if not buckets.has(key):
			buckets[key] = []
		var bucket: Array = buckets[key]
		bucket.append(record)
		buckets[key] = bucket

	var sorted_keys: Array = buckets.keys()
	sorted_keys.sort()
	for key_value in sorted_keys:
		var key := str(key_value)
		_chunks[key] = _make_chunk_record(_coordinate_from_key(key), buckets[key], true)
	return snapshot()

func sync_loaded_objects(objects: Array) -> Dictionary:
	if _chunks.is_empty():
		return partition_world(objects)
	var loaded_keys: Array = get_loaded_chunk_keys()
	for key_value in loaded_keys:
		var key := str(key_value)
		var chunk: Dictionary = _chunks[key]
		chunk["objects"] = []
		chunk["object_count"] = 0
		chunk["edited"] = true
		_chunks[key] = chunk

	for value in objects:
		if not value is Dictionary:
			continue
		var record: Dictionary = value.duplicate(true)
		var coordinate := world_to_chunk(_vector3_from_value(record.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO))
		var key := chunk_key(coordinate)
		_apply_chunk_metadata(record, coordinate, key)
		if not _chunks.has(key):
			_chunks[key] = _make_chunk_record(coordinate, [], true)
		var target: Dictionary = _chunks[key]
		target["loaded"] = true
		target["edited"] = true
		var target_objects: Array = target.get("objects", [])
		target_objects.append(record)
		target["objects"] = target_objects
		target["object_count"] = target_objects.size()
		_chunks[key] = target
	return snapshot()

func create_chunk(coordinate: Vector2i, loaded: bool = true) -> Dictionary:
	var key := chunk_key(coordinate)
	if _chunks.has(key):
		return {"ok": false, "message": "Chunk 已存在：%s" % key, "chunk": get_chunk(key)}
	_chunks[key] = _make_chunk_record(coordinate, [], loaded)
	if loaded:
		_active_chunk_key = key
	return {"ok": true, "chunk": get_chunk(key)}

func load_chunk(key: String) -> Dictionary:
	var normalized_key := key.strip_edges()
	if not _chunks.has(normalized_key):
		return {"ok": false, "message": "Chunk 不存在：%s" % normalized_key}
	var chunk: Dictionary = _chunks[normalized_key]
	chunk["loaded"] = true
	_chunks[normalized_key] = chunk
	_active_chunk_key = normalized_key
	return {"ok": true, "chunk": get_chunk(normalized_key)}

func unload_chunk(key: String) -> Dictionary:
	var normalized_key := key.strip_edges()
	if not _chunks.has(normalized_key):
		return {"ok": false, "message": "Chunk 不存在：%s" % normalized_key}
	var chunk: Dictionary = _chunks[normalized_key]
	chunk["loaded"] = false
	_chunks[normalized_key] = chunk
	if _active_chunk_key == normalized_key:
		_active_chunk_key = ""
	return {"ok": true, "chunk": get_chunk(normalized_key)}

func set_active_chunk(key: String) -> bool:
	var normalized_key := key.strip_edges()
	if not _chunks.has(normalized_key):
		return false
	_active_chunk_key = normalized_key
	return true

func get_active_chunk_key() -> String:
	return _active_chunk_key

func get_chunk(key: String) -> Dictionary:
	if not _chunks.has(key):
		return {}
	return (_chunks[key] as Dictionary).duplicate(true)

func get_chunk_objects(key: String) -> Array:
	var chunk := get_chunk(key)
	var objects = chunk.get("objects", [])
	return objects.duplicate(true) if objects is Array else []

func get_chunk_keys() -> Array:
	var keys: Array = _chunks.keys()
	keys.sort()
	return keys

func get_loaded_chunk_keys() -> Array:
	var keys: Array = []
	for key_value in get_chunk_keys():
		var key := str(key_value)
		if bool(_chunks[key].get("loaded", false)):
			keys.append(key)
	return keys

func is_chunk_loaded(key: String) -> bool:
	return _chunks.has(key) and bool(_chunks[key].get("loaded", false))

func world_to_chunk(position: Vector3) -> Vector2i:
	var half_size := CHUNK_SIZE_M * 0.5
	return Vector2i(
		floori((position.x + half_size) / CHUNK_SIZE_M),
		floori((position.z + half_size) / CHUNK_SIZE_M)
	)

func world_to_chunk_key(position: Vector3) -> String:
	return chunk_key(world_to_chunk(position))

func chunk_key(coordinate: Vector2i) -> String:
	return "%s%d_%d" % [CHUNK_PREFIX, coordinate.x, coordinate.y]

func chunk_bounds(coordinate: Vector2i) -> Dictionary:
	var half_size := CHUNK_SIZE_M * 0.5
	var minimum := Vector3(coordinate.x * CHUNK_SIZE_M - half_size, 0.0, coordinate.y * CHUNK_SIZE_M - half_size)
	var maximum := minimum + Vector3(CHUNK_SIZE_M, 0.0, CHUNK_SIZE_M)
	return {
		"min": _vector_to_array(minimum),
		"max": _vector_to_array(maximum),
		"center": _vector_to_array((minimum + maximum) * 0.5),
		"size_m": CHUNK_SIZE_M
	}

func build_world_map_data(map_name: String) -> Dictionary:
	var chunks: Array = []
	var objects: Array = []
	for key_value in get_chunk_keys():
		var key := str(key_value)
		var chunk: Dictionary = get_chunk(key)
		var chunk_copy := chunk.duplicate(true)
		chunks.append(chunk_copy)
		var chunk_objects = chunk_copy.get("objects", [])
		if chunk_objects is Array:
			objects.append_array(chunk_objects)
	return {
		"format_version": 1,
		"world_map_version": WORLD_MAP_VERSION,
		"map_name": map_name.strip_edges(),
		"chunk_size_m": CHUNK_SIZE_M,
		"chunks": chunks,
		"objects": objects
	}

func load_world_map_data(data: Dictionary) -> Dictionary:
	reset()
	var chunk_data = data.get("chunks", [])
	if chunk_data is Array and not chunk_data.is_empty():
		for value in chunk_data:
			if not value is Dictionary:
				continue
			var source: Dictionary = value
			var coordinate := _coordinate_from_value(source.get("coordinate", [0, 0]))
			var key := str(source.get("key", chunk_key(coordinate)))
			var objects = source.get("objects", [])
			var chunk := _make_chunk_record(coordinate, objects if objects is Array else [], bool(source.get("loaded", true)))
			chunk["edited"] = bool(source.get("edited", false))
			_chunks[key] = chunk
		if not _chunks.is_empty():
			_active_chunk_key = str(get_chunk_keys()[0])
		return snapshot()
	var object_data = data.get("objects", [])
	return partition_world(object_data if object_data is Array else [])

func mark_chunk_edited(key: String, edited: bool = true) -> bool:
	if not _chunks.has(key):
		return false
	var chunk: Dictionary = _chunks[key]
	chunk["edited"] = edited
	_chunks[key] = chunk
	return true

func snapshot() -> Dictionary:
	var chunks: Array = []
	var object_count := 0
	for key_value in get_chunk_keys():
		var chunk: Dictionary = get_chunk(str(key_value)).duplicate(true)
		chunks.append(chunk)
		object_count += int(chunk.get("object_count", 0))
	return {
		"ok": true,
		"world_map_version": WORLD_MAP_VERSION,
		"chunk_size_m": CHUNK_SIZE_M,
		"chunks": chunks,
		"chunk_count": chunks.size(),
		"object_count": object_count,
		"active_chunk_key": _active_chunk_key
	}

func _make_chunk_record(coordinate: Vector2i, objects: Array, loaded: bool) -> Dictionary:
	var bounds := chunk_bounds(coordinate)
	return {
		"key": chunk_key(coordinate),
		"coordinate": [coordinate.x, coordinate.y],
		"bounds_min": bounds["min"],
		"bounds_max": bounds["max"],
		"center": bounds["center"],
		"size_m": CHUNK_SIZE_M,
		"object_count": objects.size(),
		"objects": objects.duplicate(true),
		"loaded": loaded,
		"edited": false
	}

func _apply_chunk_metadata(record: Dictionary, coordinate: Vector2i, key: String) -> void:
	record["chunk_key"] = key
	record["chunk_coordinate"] = [coordinate.x, coordinate.y]
	record["chunk_size_m"] = CHUNK_SIZE_M

func _coordinate_from_key(key: String) -> Vector2i:
	var value := key.trim_prefix(CHUNK_PREFIX)
	var parts := value.split("_")
	if parts.size() != 2:
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))

func _coordinate_from_value(value) -> Vector2i:
	if value is Vector2i:
		return value
	if value is Array and value.size() >= 2:
		return Vector2i(int(value[0]), int(value[1]))
	return Vector2i.ZERO

func _vector3_from_value(value, fallback: Vector3) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _vector_to_array(value: Vector3) -> Array:
	return [value.x, value.y, value.z]
