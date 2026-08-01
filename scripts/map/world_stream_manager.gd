extends RefCounted

## Runtime-independent WorldData v2 streaming planner.
## A scene/runtime adapter owns actual PackedScene loading and calls the
## mark_* methods when work completes.

const DEFAULT_CHUNK_SIZE_M: float = 256.0
const DEFAULT_LOD_DISTANCES := [128.0, 320.0, 640.0]

const STATE_UNLOADED := "UNLOADED"
const STATE_PRELOADING := "PRELOADING"
const STATE_LOADING := "LOADING"
const STATE_LOADED := "LOADED"
const STATE_UNLOADING := "UNLOADING"
const STATE_FAILED := "FAILED"

var _chunks: Dictionary = {}
var _chunk_size_m: float = DEFAULT_CHUNK_SIZE_M
var _load_radius_chunks: int = 2
var _preload_radius_chunks: int = 3
var _unload_radius_chunks: int = 4
var _lod_distances_m: Array = DEFAULT_LOD_DISTANCES.duplicate()
var _focus_position := Vector3.ZERO
var _focus_chunk := Vector2i.ZERO
var _last_error: Dictionary = {}

func reset() -> void:
	_chunks.clear()
	_chunk_size_m = DEFAULT_CHUNK_SIZE_M
	_load_radius_chunks = 2
	_preload_radius_chunks = 3
	_unload_radius_chunks = 4
	_lod_distances_m = DEFAULT_LOD_DISTANCES.duplicate()
	_focus_position = Vector3.ZERO
	_focus_chunk = Vector2i.ZERO
	_last_error = {}

func configure(world_data: Dictionary) -> Dictionary:
	reset()
	var world_value = world_data.get("world", {})
	var world: Dictionary = world_value if world_value is Dictionary else {}
	_chunk_size_m = maxf(float(world.get("chunk_size_m", world_data.get("chunk_size_m", DEFAULT_CHUNK_SIZE_M))), 1.0)
	var streaming_value = world.get("streaming", {})
	var streaming: Dictionary = streaming_value if streaming_value is Dictionary else {}
	_load_radius_chunks = maxi(int(streaming.get("load_radius_chunks", 2)), 0)
	_preload_radius_chunks = maxi(int(streaming.get("preload_radius_chunks", _load_radius_chunks)), _load_radius_chunks)
	_unload_radius_chunks = maxi(int(streaming.get("unload_radius_chunks", _preload_radius_chunks)), _preload_radius_chunks)
	var lod_value = streaming.get("lod_distances_m", DEFAULT_LOD_DISTANCES)
	if lod_value is Array and not lod_value.is_empty():
		_lod_distances_m.clear()
		for value in lod_value:
			if is_finite(float(value)) and float(value) >= 0.0:
				_lod_distances_m.append(float(value))
		_lod_distances_m.sort()
	if _lod_distances_m.is_empty():
		_lod_distances_m = DEFAULT_LOD_DISTANCES.duplicate()
	var chunk_value = world_data.get("chunks", [])
	if chunk_value is Array:
		for index in chunk_value.size():
			_register_chunk(chunk_value[index], index)
	var root_objects = world_data.get("objects", [])
	if _chunks.is_empty() and root_objects is Array:
		_partition_root_objects(root_objects)
	return snapshot()

func update_focus(position: Vector3) -> Dictionary:
	_focus_position = position
	_focus_chunk = world_to_chunk(position)
	var transitions: Array[Dictionary] = []
	for key_value in get_chunk_keys():
		var key := str(key_value)
		var chunk: Dictionary = _chunks[key]
		var coordinate := _coordinate_from_value(chunk.get("coordinate", [0, 0]))
		var distance_chunks := maxi(absi(coordinate.x - _focus_chunk.x), absi(coordinate.y - _focus_chunk.y))
		var current_state := str(chunk.get("state", STATE_UNLOADED))
		var target_state := _plan_state(current_state, distance_chunks)
		if target_state != current_state:
			chunk["state"] = target_state
			chunk["last_distance_chunks"] = distance_chunks
			chunk["request_count"] = int(chunk.get("request_count", 0)) + 1
			_chunks[key] = chunk
			transitions.append({
				"chunk_key": key,
				"from": current_state,
				"to": target_state,
				"distance_chunks": distance_chunks,
				"request": "load" if target_state == STATE_LOADING else ("preload" if target_state == STATE_PRELOADING else ("unload" if target_state == STATE_UNLOADING else "none"))
			})
	return {"ok": true, "focus_position": _array3(position), "focus_chunk": [ _focus_chunk.x, _focus_chunk.y ], "transitions": transitions, "snapshot": snapshot()}

func mark_chunk_loaded(key: String) -> Dictionary:
	return _mark_state(key, STATE_LOADED, "")

func mark_chunk_unloaded(key: String) -> Dictionary:
	return _mark_state(key, STATE_UNLOADED, "")

func mark_chunk_failed(key: String, error_code: String = "STREAM_CHUNK_LOAD_FAILED", message: String = "Chunk 加载失败。") -> Dictionary:
	var result := _mark_state(key, STATE_FAILED, error_code)
	if bool(result.get("ok", false)):
		var chunk: Dictionary = _chunks[key]
		chunk["last_error"] = {"code": error_code, "message": message, "chunk_key": key}
		_chunks[key] = chunk
		_last_error = chunk["last_error"]
		result["error"] = chunk["last_error"]
	return result

func retry_chunk(key: String) -> Dictionary:
	if not _chunks.has(key):
		return _failure("STREAM_CHUNK_MISSING", "chunk_key", "Chunk 不存在：%s。" % key)
	var chunk: Dictionary = _chunks[key]
	chunk["state"] = STATE_UNLOADED
	chunk["last_error"] = {}
	_chunks[key] = chunk
	return {"ok": true, "chunk": get_chunk(key)}

func get_chunk(key: String) -> Dictionary:
	if not _chunks.has(key):
		return {}
	return (_chunks[key] as Dictionary).duplicate(true)

func get_chunk_state(key: String) -> String:
	return str(_chunks[key].get("state", STATE_UNLOADED)) if _chunks.has(key) else ""

func get_chunk_keys() -> Array:
	var keys: Array = _chunks.keys()
	keys.sort()
	return keys

func get_loaded_chunk_keys() -> Array:
	return _keys_for_states([STATE_LOADED])

func get_preloaded_chunk_keys() -> Array:
	return _keys_for_states([STATE_PRELOADING, STATE_LOADING, STATE_LOADED])

func select_lod(distance_m: float, lod_distances_m: Array = []) -> int:
	var distances: Array = lod_distances_m if lod_distances_m is Array and not lod_distances_m.is_empty() else _lod_distances_m
	var selected := 0
	for index in distances.size():
		if distance_m >= float(distances[index]):
			selected = index
	return clampi(selected, 0, maxi(distances.size() - 1, 0))

func get_chunk_lod(key: String, camera_position: Vector3) -> int:
	var chunk := get_chunk(key)
	if chunk.is_empty():
		return 0
	var center := _vector3_from_value(chunk.get("center", [0.0, 0.0, 0.0]))
	var override_value = chunk.get("lod_distances_m", [])
	var override: Array = override_value if override_value is Array else []
	return select_lod(center.distance_to(camera_position), override)

func is_chunk_visible(key: String, camera_position: Vector3, max_distance_m: float = INF) -> bool:
	var chunk := get_chunk(key)
	if chunk.is_empty() or str(chunk.get("state", STATE_UNLOADED)) not in [STATE_LOADED, STATE_LOADING, STATE_PRELOADING]:
		return false
	var center := _vector3_from_value(chunk.get("center", [0.0, 0.0, 0.0]))
	var distance := center.distance_to(camera_position)
	return not is_finite(max_distance_m) or distance <= max_distance_m + _chunk_size_m * 0.75

func get_visible_objects(key: String, camera_position: Vector3, max_distance_m: float = INF) -> Array:
	var chunk := get_chunk(key)
	var output: Array = []
	if chunk.is_empty() or str(chunk.get("state", STATE_UNLOADED)) != STATE_LOADED:
		return output
	var values = chunk.get("objects", [])
	if not values is Array:
		return output
	for value in values:
		if not value is Dictionary:
			continue
		var object: Dictionary = value
		var visibility_value = object.get("visibility", {})
		var visibility: Dictionary = visibility_value if visibility_value is Dictionary else {}
		if bool(visibility.get("hidden", false)):
			continue
		var position := _vector3_from_value(object.get("position", _transform_position(object.get("transform", {}))), Vector3.ZERO)
		var object_max_distance := float(visibility.get("max_view_distance_m", max_distance_m))
		if is_finite(max_distance_m):
			object_max_distance = minf(object_max_distance, max_distance_m)
		if not is_finite(object_max_distance) or position.distance_to(camera_position) <= object_max_distance:
			output.append(object.duplicate(true))
	return output

func get_last_error() -> Dictionary:
	return _last_error.duplicate(true)

func snapshot() -> Dictionary:
	var counts: Dictionary = {}
	for key_value in get_chunk_keys():
		var state := str(_chunks[str(key_value)].get("state", STATE_UNLOADED))
		counts[state] = int(counts.get(state, 0)) + 1
	return {
		"ok": true,
		"focus_position": _array3(_focus_position),
		"focus_chunk": [_focus_chunk.x, _focus_chunk.y],
		"chunk_size_m": _chunk_size_m,
		"load_radius_chunks": _load_radius_chunks,
		"preload_radius_chunks": _preload_radius_chunks,
		"unload_radius_chunks": _unload_radius_chunks,
		"lod_distances_m": _lod_distances_m.duplicate(),
		"states": counts,
		"chunks": get_chunk_keys()
	}

func world_to_chunk(position: Vector3) -> Vector2i:
	var half_size := _chunk_size_m * 0.5
	return Vector2i(floori((position.x + half_size) / _chunk_size_m), floori((position.z + half_size) / _chunk_size_m))

func chunk_key(coordinate: Vector2i) -> String:
	return "Chunk_%d_%d" % [coordinate.x, coordinate.y]

func _plan_state(current_state: String, distance_chunks: int) -> String:
	if distance_chunks <= _load_radius_chunks:
		return STATE_LOADED if current_state == STATE_LOADED else STATE_LOADING
	if distance_chunks <= _preload_radius_chunks:
		if current_state in [STATE_LOADED, STATE_LOADING, STATE_PRELOADING]:
			return current_state
		return STATE_PRELOADING
	if distance_chunks <= _unload_radius_chunks:
		return current_state if current_state in [STATE_LOADED, STATE_LOADING, STATE_PRELOADING, STATE_FAILED] else STATE_UNLOADED
	if current_state in [STATE_LOADED, STATE_LOADING, STATE_PRELOADING, STATE_FAILED]:
		return STATE_UNLOADING
	return STATE_UNLOADED

func _register_chunk(value, index: int) -> void:
	if not value is Dictionary:
		return
	var source: Dictionary = value
	var coordinate := _coordinate_from_value(source.get("coordinate", [0, 0]))
	var key := str(source.get("key", chunk_key(coordinate))).strip_edges()
	if key == "":
		key = chunk_key(coordinate)
	var record := source.duplicate(true)
	record["key"] = key
	record["coordinate"] = [coordinate.x, coordinate.y]
	record["center"] = source.get("center", [coordinate.x * _chunk_size_m, 0.0, coordinate.y * _chunk_size_m])
	record["state"] = STATE_UNLOADED
	record["last_error"] = {}
	record["request_count"] = 0
	_chunks[key] = record

func _partition_root_objects(values: Array) -> void:
	for index in values.size():
		var value = values[index]
		if not value is Dictionary:
			continue
		var object: Dictionary = value
		var position := _vector3_from_value(object.get("position", _transform_position(object.get("transform", {}))), Vector3.ZERO)
		var coordinate := world_to_chunk(position)
		var key := chunk_key(coordinate)
		if not _chunks.has(key):
			_chunks[key] = {"key": key, "coordinate": [coordinate.x, coordinate.y], "center": [coordinate.x * _chunk_size_m, 0.0, coordinate.y * _chunk_size_m], "objects": [], "state": STATE_UNLOADED, "last_error": {}, "request_count": 0}
		var chunk: Dictionary = _chunks[key]
		var objects: Array = chunk.get("objects", [])
		objects.append(object.duplicate(true))
		chunk["objects"] = objects
		_chunks[key] = chunk

func _mark_state(key: String, state: String, error_code: String) -> Dictionary:
	if not _chunks.has(key):
		return _failure("STREAM_CHUNK_MISSING", "chunk_key", "Chunk 不存在：%s。" % key)
	var chunk: Dictionary = _chunks[key]
	chunk["state"] = state
	if error_code != "":
		chunk["last_error_code"] = error_code
	_chunks[key] = chunk
	return {"ok": true, "chunk": get_chunk(key)}

func _keys_for_states(states: Array) -> Array:
	var output: Array = []
	for key_value in get_chunk_keys():
		var key := str(key_value)
		if states.has(str(_chunks[key].get("state", STATE_UNLOADED))):
			output.append(key)
	return output

func _coordinate_from_value(value) -> Vector2i:
	if value is Vector2i:
		return value
	if value is Array and value.size() >= 2:
		return Vector2i(int(value[0]), int(value[1]))
	return Vector2i.ZERO

func _vector3_from_value(value, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _transform_position(value) -> Array:
	if value is Dictionary:
		return value.get("position", [0.0, 0.0, 0.0])
	return [0.0, 0.0, 0.0]

func _array3(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

func _failure(code: String, path: String, message: String) -> Dictionary:
	return {"ok": false, "errors": [{"code": code, "path": path, "message": message, "severity": "error"}]}
