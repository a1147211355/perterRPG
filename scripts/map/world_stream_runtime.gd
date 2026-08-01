extends Node3D

## Minimal runtime adapter for WorldStreamManager. It owns scene nodes while
## the manager owns data/state. It is intentionally synchronous for the first
## slice; an async loader can replace _load_chunk without changing the state
## contract.

const STREAM_MANAGER_SCRIPT := preload("res://scripts/map/world_stream_manager.gd")

var _stream_manager
var _world_data: Dictionary = {}
var _chunk_nodes: Dictionary = {}
var _prefab_by_id: Dictionary = {}
var _focus_position := Vector3.ZERO

func configure(world_data: Dictionary, prefab_blueprints: Array = []) -> Dictionary:
	_world_data = world_data.duplicate(true)
	_stream_manager = STREAM_MANAGER_SCRIPT.new()
	var snapshot: Dictionary = _stream_manager.configure(_world_data)
	_prefab_by_id.clear()
	for blueprint in prefab_blueprints:
		if blueprint is Dictionary:
			var prefab_id := str(blueprint.get("prefab_id", "")).strip_edges()
			if prefab_id != "":
				_prefab_by_id[prefab_id] = blueprint.duplicate(true)
	return {"ok": true, "snapshot": snapshot}

func set_focus_position(position: Vector3) -> Dictionary:
	_focus_position = position
	if _stream_manager == null:
		return {"ok": false, "errors": [_issue("STREAM_RUNTIME_NOT_CONFIGURED", "world_data", "运行时流式适配器尚未配置。")]} 
	var plan: Dictionary = _stream_manager.update_focus(position)
	_apply_transitions(plan.get("transitions", []))
	return {"ok": true, "plan": plan, "snapshot": _stream_manager.snapshot()}

func process_streaming() -> Dictionary:
	return set_focus_position(_focus_position)

func get_chunk_node(key: String) -> Node3D:
	var node = _chunk_nodes.get(key, null)
	return node as Node3D if is_instance_valid(node) else null

func get_stream_manager():
	return _stream_manager

func get_loaded_chunk_keys() -> Array:
	return _stream_manager.get_loaded_chunk_keys() if _stream_manager != null else []

func _apply_transitions(transitions: Array) -> void:
	for transition in transitions:
		if not transition is Dictionary:
			continue
		var key := str(transition.get("chunk_key", ""))
		match str(transition.get("request", "none")):
			"load":
				_load_chunk(key)
			"unload":
				_unload_chunk(key)

func _load_chunk(key: String) -> void:
	if _chunk_nodes.has(key) and is_instance_valid(_chunk_nodes[key]):
		_stream_manager.mark_chunk_loaded(key)
		return
	var chunk: Dictionary = _stream_manager.get_chunk(key)
	if chunk.is_empty():
		return
	var chunk_root := Node3D.new()
	chunk_root.name = key
	chunk_root.set_meta("chunk_key", key)
	var objects = chunk.get("objects", [])
	if objects is Array:
		for index in objects.size():
			var object = objects[index]
			if not object is Dictionary:
				continue
			var node := _instantiate_object(object, index)
			if node == null:
				chunk_root.free()
				_stream_manager.mark_chunk_failed(key, "STREAM_OBJECT_LOAD_FAILED", "Chunk 对象加载失败：%s。" % str(object.get("object_id", index)))
				return
			chunk_root.add_child(node)
			_apply_object_transform(node, object)
	add_child(chunk_root)
	_chunk_nodes[key] = chunk_root
	_stream_manager.mark_chunk_loaded(key)
	_update_chunk_lod(key)

func _unload_chunk(key: String) -> void:
	var node = _chunk_nodes.get(key, null)
	if is_instance_valid(node):
		node.queue_free()
	_chunk_nodes.erase(key)
	_stream_manager.mark_chunk_unloaded(key)

func _instantiate_object(object: Dictionary, ordinal: int) -> Node3D:
	var kind := str(object.get("kind", "asset"))
	if kind == "primitive":
		return _build_primitive(object, ordinal)
	var asset_path := str(object.get("asset_path", "")).strip_edges()
	if kind == "prefab":
		var prefab: Dictionary = _prefab_by_id.get(str(object.get("prefab_id", "")), {})
		asset_path = str(prefab.get("scene_path", "")).strip_edges()
	if asset_path == "":
		return null
	var packed := ResourceLoader.load(asset_path, "PackedScene") as PackedScene
	if packed == null:
		return null
	var instance := packed.instantiate()
	if instance == null:
		return null
	var wrapper := Node3D.new()
	wrapper.name = _safe_node_name(str(object.get("object_id", "Object_%02d" % ordinal)))
	wrapper.set_meta("object_id", str(object.get("object_id", "")))
	wrapper.set_meta("asset_path", asset_path)
	wrapper.set_meta("prefab_id", str(object.get("prefab_id", "")))
	wrapper.add_child(instance)
	return wrapper

func _build_primitive(object: Dictionary, ordinal: int) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.name = _safe_node_name(str(object.get("object_id", "Primitive_%02d" % ordinal)))
	wrapper.set_meta("object_id", str(object.get("object_id", "")))
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var dimensions := _vector3(object.get("dimensions", [1.0, 0.1, 1.0]), Vector3(1.0, 0.1, 1.0))
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	wrapper.add_child(mesh_instance)
	return wrapper

func _apply_object_transform(node: Node3D, object: Dictionary) -> void:
	var transform_value = object.get("transform", {})
	var transform: Dictionary = transform_value if transform_value is Dictionary else object
	node.position = _vector3(transform.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	node.rotation_degrees = _vector3(transform.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)
	node.scale = _vector3(transform.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)

func _update_chunk_lod(key: String) -> void:
	var root := get_chunk_node(key)
	if root == null or _stream_manager == null:
		return
	var lod: int = _stream_manager.get_chunk_lod(key, _focus_position)
	root.set_meta("selected_lod", lod)
	for child in root.get_children():
		if child is Node3D:
			child.set_meta("selected_lod", lod)

func _vector3(value, fallback: Vector3) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _safe_node_name(value: String) -> String:
	var output := value.strip_edges().replace("/", "_").replace("\\", "_")
	return output if output != "" else "WorldObject"

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
