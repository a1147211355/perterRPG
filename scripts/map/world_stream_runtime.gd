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
var _asset_by_id: Dictionary = {}
var _catalog_loaded := false
var _allow_validation_assets := false
var _last_load_error: Dictionary = {}
var _focus_position := Vector3.ZERO

func configure(world_data: Dictionary, prefab_blueprints: Array = [], asset_catalog = {}, options: Dictionary = {}) -> Dictionary:
	_world_data = world_data.duplicate(true)
	_stream_manager = STREAM_MANAGER_SCRIPT.new()
	var snapshot: Dictionary = _stream_manager.configure(_world_data)
	_prefab_by_id.clear()
	_asset_by_id.clear()
	_catalog_loaded = false
	_allow_validation_assets = bool(options.get("allow_validation_preview", false))
	_last_load_error = {}
	for blueprint in prefab_blueprints:
		if blueprint is Dictionary:
			var prefab_id := str(blueprint.get("prefab_id", "")).strip_edges()
			if prefab_id != "":
				_prefab_by_id[prefab_id] = blueprint.duplicate(true)
	var catalog_value = asset_catalog
	if catalog_value is Dictionary and (catalog_value as Dictionary).is_empty():
		catalog_value = _world_data.get("asset_catalog", {})
	if catalog_value is Dictionary:
		var catalog: Dictionary = catalog_value
		var values = catalog.get("assets", catalog.get("records", []))
		if values is Array:
			for value in values:
				if value is Dictionary:
					var asset_id := str(value.get("asset_id", "")).strip_edges()
					if asset_id != "":
						_asset_by_id[asset_id] = value.duplicate(true)
			_catalog_loaded = not _asset_by_id.is_empty()
	elif catalog_value is Array:
		for value in catalog_value:
			if value is Dictionary:
				var asset_id := str(value.get("asset_id", "")).strip_edges()
				if asset_id != "":
					_asset_by_id[asset_id] = value.duplicate(true)
		_catalog_loaded = not _asset_by_id.is_empty()
	return {"ok": true, "snapshot": snapshot, "catalog_loaded": _catalog_loaded, "asset_count": _asset_by_id.size()}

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

func get_asset_record(asset_id: String) -> Dictionary:
	var value = _asset_by_id.get(asset_id, {})
	return value.duplicate(true) if value is Dictionary else {}

func get_last_load_error() -> Dictionary:
	return _last_load_error.duplicate(true)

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
				var error_code := str(_last_load_error.get("code", "STREAM_OBJECT_LOAD_FAILED"))
				var error_message := str(_last_load_error.get("message", "Chunk object load failed: %s" % str(object.get("object_id", index))))
				_stream_manager.mark_chunk_failed(key, error_code, error_message)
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
	_last_load_error = {}
	var asset_id := str(object.get("asset_id", "")).strip_edges()
	var asset_record: Dictionary = {}
	var asset_path := ""
	if asset_id != "":
		if _catalog_loaded and not _asset_by_id.has(asset_id):
			_last_load_error = {"code": "STREAM_ASSET_NOT_REGISTERED", "message": "Asset ID is not present in the loaded catalog: %s" % asset_id}
			return null
		if _asset_by_id.has(asset_id):
			asset_record = _asset_by_id[asset_id]
			var status := str(asset_record.get("status", "unregistered"))
			if status in ["blocked", "unregistered", "deprecated"]:
				_last_load_error = {"code": "STREAM_ASSET_STATUS_BLOCKED", "message": "Asset status blocks runtime loading: %s" % status}
				return null
			if status == "validation" and not _allow_validation_assets:
				_last_load_error = {"code": "STREAM_ASSET_REVIEW_REQUIRED", "message": "Validation asset requires explicit preview mode: %s" % asset_id}
				return null
			if status == "confirmed":
				var material_value = asset_record.get("material_status", {})
				var import_value = asset_record.get("import_status", {})
				var material_status: Dictionary = material_value if material_value is Dictionary else {}
				var import_status: Dictionary = import_value if import_value is Dictionary else {}
				if not bool(material_status.get("ok", false)) or not bool(import_status.get("ok", false)):
					_last_load_error = {"code": "STREAM_ASSET_GATE_INCOMPLETE", "message": "Confirmed asset has incomplete material/import gate: %s" % asset_id}
					return null
			asset_path = str(asset_record.get("runtime_scene_path", asset_record.get("path", ""))).strip_edges()
	else:
		asset_path = str(object.get("asset_path", "")).strip_edges()
	if kind == "prefab":
		var prefab: Dictionary = _prefab_by_id.get(str(object.get("prefab_id", "")), {})
		asset_path = str(prefab.get("scene_path", "")).strip_edges()
	if asset_path == "":
		_last_load_error = {"code": "STREAM_RUNTIME_SCENE_MISSING", "message": "No runtime scene path for object %s" % str(object.get("object_id", ordinal))}
		return null
	var packed := ResourceLoader.load(asset_path, "PackedScene") as PackedScene
	if packed == null:
		_last_load_error = {"code": "STREAM_RUNTIME_SCENE_LOAD_FAILED", "message": "Unable to load PackedScene: %s" % asset_path}
		return null
	var instance := packed.instantiate()
	if instance == null:
		_last_load_error = {"code": "STREAM_RUNTIME_SCENE_INSTANTIATE_FAILED", "message": "Unable to instantiate PackedScene: %s" % asset_path}
		return null
	var wrapper := Node3D.new()
	wrapper.name = _safe_node_name(str(object.get("object_id", "Object_%02d" % ordinal)))
	wrapper.set_meta("object_id", str(object.get("object_id", "")))
	wrapper.set_meta("asset_id", asset_id)
	wrapper.set_meta("asset_path", asset_path)
	wrapper.set_meta("runtime_scene_path", asset_path)
	wrapper.set_meta("prefab_id", str(object.get("prefab_id", "")))
	if not asset_record.is_empty():
		var standard_scale := maxf(float(asset_record.get("standard_scale", 1.0)), 0.0001)
		wrapper.set_meta("asset_standard_scale", standard_scale)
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
	var material := StandardMaterial3D.new()
	material.albedo_color = _color(object.get("color", [0.25, 0.19, 0.13, 1.0]), Color(0.25, 0.19, 0.13, 1.0))
	material.roughness = 0.95
	mesh_instance.material_override = material
	wrapper.add_child(mesh_instance)
	return wrapper

func _apply_object_transform(node: Node3D, object: Dictionary) -> void:
	var transform_value = object.get("transform", {})
	var transform: Dictionary = transform_value if transform_value is Dictionary else object
	node.position = _vector3(transform.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	node.rotation_degrees = _vector3(transform.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)
	var authored_scale := _vector3(transform.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
	var asset_standard_scale := float(node.get_meta("asset_standard_scale", 1.0))
	node.scale = authored_scale * maxf(asset_standard_scale, 0.0001)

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

func _color(value, fallback: Color) -> Color:
	if value is Color:
		return value
	if value is Array and value.size() >= 3:
		return Color(float(value[0]), float(value[1]), float(value[2]), float(value[3]) if value.size() >= 4 else 1.0)
	return fallback

func _safe_node_name(value: String) -> String:
	var output := value.strip_edges().replace("/", "_").replace("\\", "_")
	return output if output != "" else "WorldObject"

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
