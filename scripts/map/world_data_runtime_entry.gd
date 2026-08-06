extends Node3D

## TASK_090 visual-rework single-Chunk validation entry.
##
## This scene-level composition script is intentionally not a loader. It only
## wires the existing WorldDataStore, Asset Catalog and WorldStreamRuntime to
## a minimal validation player and fixed Exploration Camera Profile.

const STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/save_system/world_data_store.gd")
const BUILDER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_catalog_builder.gd")
const RUNTIME_SCRIPT := preload("res://scripts/map/world_stream_runtime.gd")
const PLAYER_SCRIPT := preload("res://scripts/3d/player_controller.gd")

const BUNDLE_ROOT := "res://WorldData/chapter01/sanhe_market"
const CATALOG_PATH := "res://data/world_editor/asset_database.json"
const EXPECTED_CHUNK_KEY := "Chunk_0_0"
const EXPECTED_ASSET_ID := "art.validation.environment.building.tea_house_a"
const CAMERA_FOV_DEG := 35.0
const CAMERA_AZIMUTH_DEG := 45.0
const CAMERA_PITCH_DEG := 35.0
const CAMERA_OFFSET := Vector3(14.0, 15.0, 14.0)
const CAMERA_TARGET_OFFSET := Vector3(0.0, 1.2, 0.0)
const PLAYER_START_POSITION := Vector3(-8.0, 0.0, 6.0)
const PLAYER_REFERENCE_HEIGHT_M := 1.55
const PLAYER_COLLISION_RADIUS_M := 0.28
const WORLD_SIZE_M := Vector2(64.0, 64.0)

var _state := "INITIALIZING"
var _last_error: Dictionary = {}
var _bundle_result: Dictionary = {}
var _catalog_result: Dictionary = {}
var _catalog: Dictionary = {}
var _asset_id := ""
var _asset_record: Dictionary = {}
var _runtime: Node3D
var _player: CharacterBody3D
var _camera: Camera3D
var _status_label: Label

func _ready() -> void:
	set_meta("task_id", "TASK_090")
	set_meta("world_data_bundle", BUNDLE_ROOT)
	set_meta("camera_profile", {
		"projection": "perspective",
		"horizontal_azimuth_deg": CAMERA_AZIMUTH_DEG,
		"downward_pitch_deg": CAMERA_PITCH_DEG,
		"fov_deg": CAMERA_FOV_DEG
	})
	_create_environment()
	_create_ground()
	_create_camera()
	_create_validation_player()
	_create_status_hud()
	_initialize_world()

func _process(_delta: float) -> void:
	_update_camera()

func get_state() -> String:
	return _state

func get_last_error() -> Dictionary:
	return _last_error.duplicate(true)

func get_runtime() -> Node3D:
	return _runtime

func get_player() -> CharacterBody3D:
	return _player

func get_camera() -> Camera3D:
	return _camera

func get_asset_id() -> String:
	return _asset_id

func get_asset_record() -> Dictionary:
	return _asset_record.duplicate(true)

func get_bundle_result() -> Dictionary:
	return _bundle_result.duplicate(true)

func get_catalog_result() -> Dictionary:
	return _catalog_result.duplicate(true)

func set_player_position(position: Vector3) -> void:
	if _player == null:
		return
	_player.global_position = position
	_player.velocity = Vector3.ZERO
	_update_camera()

func find_asset_node(asset_id: String = "") -> Node3D:
	var requested_id := asset_id.strip_edges() if asset_id.strip_edges() != "" else _asset_id
	return _find_asset_node_recursive(_runtime, requested_id)

func _initialize_world() -> void:
	var store = STORE_SCRIPT.new()
	_bundle_result = store.load_world_v2_bundle(BUNDLE_ROOT)
	if not bool(_bundle_result.get("ok", false)):
		_fail("TASK089_BUNDLE_LOAD_FAILED", "无法读取 WorldData v2 bundle：%s" % str(_bundle_result.get("errors", [])))
		return

	_catalog_result = BUILDER_SCRIPT.new().load_catalog(CATALOG_PATH)
	if not bool(_catalog_result.get("ok", false)):
		_fail("TASK089_CATALOG_LOAD_FAILED", "无法读取 Asset Catalog：%s" % str(_catalog_result.get("errors", [])))
		return
	var catalog_value = _catalog_result.get("data", {})
	_catalog = catalog_value if catalog_value is Dictionary else {}
	var records_value = _catalog_result.get("records", [])
	var records: Array = records_value if records_value is Array else []
	if records.is_empty():
		_fail("TASK090_CATALOG_EMPTY", "Asset Catalog 没有可用于验证的资产记录。")
		return
	for value in records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		var candidate_id := str(record.get("asset_id", "")).strip_edges()
		if candidate_id == EXPECTED_ASSET_ID:
			_asset_id = candidate_id
			_asset_record = record.duplicate(true)
			break
	if _asset_id == "":
		_fail("TASK090_CATALOG_ASSET_ID_MISSING", "Asset Catalog 缺少 TASK_090 预期的稳定 asset_id：%s。" % EXPECTED_ASSET_ID)
		return

	_runtime = RUNTIME_SCRIPT.new()
	_runtime.name = "WorldStreamRuntime"
	add_child(_runtime)
	var world_data_value = _bundle_result.get("data", {})
	var world_data: Dictionary = world_data_value if world_data_value is Dictionary else {}
	var runtime_config: Dictionary = _runtime.configure(world_data, [], _catalog, {"allow_validation_preview": true, "task_id": "TASK_090"})
	if not bool(runtime_config.get("ok", false)):
		_fail("TASK089_RUNTIME_CONFIGURE_FAILED", "Runtime Adapter 配置失败：%s" % str(runtime_config.get("errors", [])))
		return
	var stream_result: Dictionary = _runtime.set_focus_position(Vector3.ZERO)
	if not bool(stream_result.get("ok", false)):
		_fail("TASK089_RUNTIME_STREAM_FAILED", "单 Chunk 同步加载失败：%s" % str(stream_result.get("errors", [])))
		return
	if _runtime.get_chunk_node(EXPECTED_CHUNK_KEY) == null:
		_fail("TASK089_CHUNK_NODE_MISSING", "Runtime Adapter 未创建 %s。" % EXPECTED_CHUNK_KEY)
		return
	if _runtime.get_stream_manager().get_chunk_state(EXPECTED_CHUNK_KEY) != "LOADED":
		_fail("TASK089_CHUNK_NOT_LOADED", "%s 没有进入 LOADED 状态。" % EXPECTED_CHUNK_KEY)
		return
	if find_asset_node(_asset_id) == null:
		_fail("TASK089_ASSET_NODE_MISSING", "Runtime Adapter 未实例化 asset_id：%s" % _asset_id)
		return

	_state = "READY"
	_update_status("TASK_090 单 Chunk 已加载 · %s · W/A/S/D 移动" % _asset_id, Color("#d9f4d2"))

func _create_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#182330")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d9e3ef")
	environment.ambient_light_energy = 0.75
	var world_environment := WorldEnvironment.new()
	world_environment.name = "ValidationWorldEnvironment"
	world_environment.environment = environment
	add_child(world_environment)

	var light := DirectionalLight3D.new()
	light.name = "ValidationKeyLight"
	light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	light.light_energy = 1.35
	light.shadow_enabled = true
	add_child(light)

func _create_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "ValidationTerrainSurface"
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(WORLD_SIZE_M.x, 0.1, WORLD_SIZE_M.y)
	ground.mesh = ground_mesh
	ground.position = Vector3(0.0, -0.05, 0.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#557447")
	ground_material.roughness = 0.9
	ground.material_override = ground_material
	add_child(ground)

	var ground_body := StaticBody3D.new()
	ground_body.name = "ValidationTerrainCollision"
	ground_body.collision_layer = 1
	ground_body.collision_mask = 1
	var ground_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(WORLD_SIZE_M.x, 0.1, WORLD_SIZE_M.y)
	ground_shape.shape = box_shape
	ground_shape.position = Vector3(0.0, -0.05, 0.0)
	ground_body.add_child(ground_shape)
	add_child(ground_body)

func _create_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = CAMERA_FOV_DEG
	_camera.near = 0.1
	_camera.far = 200.0
	_camera.current = true
	_camera.set_meta("projection", "perspective")
	_camera.set_meta("horizontal_azimuth_deg", CAMERA_AZIMUTH_DEG)
	_camera.set_meta("downward_pitch_deg", CAMERA_PITCH_DEG)
	add_child(_camera)

func _create_validation_player() -> void:
	_player = CharacterBody3D.new()
	_player.name = "Player"
	_player.set_script(PLAYER_SCRIPT)
	_player.collision_layer = 1
	_player.collision_mask = 1
	_player.position = PLAYER_START_POSITION

	var collision := CollisionShape3D.new()
	collision.name = "PlayerCollision"
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = PLAYER_COLLISION_RADIUS_M
	capsule_shape.height = PLAYER_REFERENCE_HEIGHT_M
	collision.shape = capsule_shape
	collision.position = Vector3(0.0, PLAYER_REFERENCE_HEIGHT_M * 0.5, 0.0)
	_player.add_child(collision)

	var visual := _create_validation_player_proxy()
	_player.add_child(visual)

	var animation_player := AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	animation_player.add_animation_library("", AnimationLibrary.new())
	_player.add_child(animation_player)
	add_child(_player)

func _create_status_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "ValidationHud"
	_status_label = Label.new()
	_status_label.name = "Status"
	_status_label.position = Vector2(20.0, 18.0)
	_status_label.add_theme_font_size_override("font_size", 18)
	_status_label.text = "TASK_090 正在加载 WorldData v2…"
	_status_label.modulate = Color("#fff0c2")
	canvas.add_child(_status_label)
	add_child(canvas)

func _update_camera() -> void:
	if _camera == null or _player == null:
		return
	_camera.global_position = _player.global_position + CAMERA_OFFSET
	_camera.look_at(_player.global_position + CAMERA_TARGET_OFFSET, Vector3.UP)
	_camera.current = true

func _find_asset_node_recursive(parent: Node, requested_id: String) -> Node3D:
	if parent == null or requested_id == "":
		return null
	for child in parent.get_children():
		if child is Node3D and str(child.get_meta("asset_id", "")) == requested_id:
			return child as Node3D
		var nested := _find_asset_node_recursive(child, requested_id)
		if nested != null:
			return nested
	return null

func _update_status(message: String, color: Color) -> void:
	if _status_label == null:
		return
	_status_label.text = message
	_status_label.modulate = color

func _fail(code: String, message: String) -> void:
	_state = "FAILED"
	_last_error = {"code": code, "message": message, "task_id": "TASK_090"}
	_update_status("TASK_090 加载失败：%s" % message, Color("#ff8f8f"))
	push_error("TASK_090_RUNTIME_ENTRY_FAIL [%s] %s" % [code, message])

func _create_validation_player_proxy() -> Node3D:
	var proxy := Node3D.new()
	proxy.name = "ValidationPlayerProxy"
	proxy.set_meta("validation_proxy", true)
	proxy.set_meta("not_final_character", true)
	proxy.set_meta("reference_height_m", PLAYER_REFERENCE_HEIGHT_M)
	proxy.set_meta("collision_radius_m", PLAYER_COLLISION_RADIUS_M)
	proxy.set_meta("feet_y_m", 0.0)

	var robe := _proxy_mesh("Robe", _cylinder_mesh(0.25, 0.31, 0.78), Color("#263a59"), Vector3(0.0, 0.86, 0.0))
	proxy.add_child(robe)
	var inner := _proxy_mesh("InnerCloth", _cylinder_mesh(0.14, 0.18, 0.56), Color("#bca27e"), Vector3(0.0, 0.97, 0.0))
	proxy.add_child(inner)

	for side in [-1.0, 1.0]:
		var side_name := "L" if side < 0.0 else "R"
		var arm := _proxy_mesh("Arm%s" % side_name, _capsule_mesh(0.075, 0.62), Color("#bca27e"), Vector3(side * 0.29, 0.98, 0.0))
		arm.rotation.z = side * deg_to_rad(-8.0)
		proxy.add_child(arm)
		var leg := _proxy_mesh("Leg%s" % side_name, _capsule_mesh(0.095, 0.53), Color("#1e2635"), Vector3(side * 0.12, 0.36, 0.0))
		proxy.add_child(leg)
		var shoe := _proxy_mesh("Shoe%s" % side_name, _box_mesh(Vector3(0.23, 0.14, 0.36)), Color("#34251d"), Vector3(side * 0.12, 0.10, 0.06))
		proxy.add_child(shoe)

	var neck := _proxy_mesh("Neck", _cylinder_mesh(0.09, 0.09, 0.12), Color("#c98e6b"), Vector3(0.0, 1.22, 0.0))
	proxy.add_child(neck)
	var head := _proxy_mesh("Head", _sphere_mesh(0.15, 0.30), Color("#c98e6b"), Vector3(0.0, 1.36, 0.0))
	proxy.add_child(head)
	var hair := _proxy_mesh("Hair", _sphere_mesh(0.17, 0.28), Color("#1b1820"), Vector3(0.0, 1.48, -0.015))
	hair.scale = Vector3(1.0, 0.52, 1.0)
	proxy.add_child(hair)
	var sash := _proxy_mesh("Sash", _box_mesh(Vector3(0.53, 0.10, 0.46)), Color("#8e4b38"), Vector3(0.0, 0.86, 0.0))
	proxy.add_child(sash)
	return proxy

func _proxy_mesh(node_name: String, mesh: Mesh, color: Color, position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	material.metallic = 0.0
	instance.material_override = material
	return instance

func _capsule_mesh(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 4
	return mesh

func _cylinder_mesh(top_radius: float, bottom_radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 12
	return mesh

func _sphere_mesh(radius: float, height: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 8
	return mesh

func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh
