extends SceneTree

## TASK_086 fixed Exploration Camera Profile evidence capture.
##
## This is an evidence fixture, not a promotion gate. It reuses the existing
## WorldData v2 bundle, Asset Catalog and WorldStreamRuntime, then saves three
## 1280x720 views for manual review. It never changes the asset status.

const STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/save_system/world_data_store.gd")
const BUILDER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_catalog_builder.gd")
const RUNTIME_SCRIPT := preload("res://scripts/map/world_stream_runtime.gd")

const BUNDLE_ROOT := "res://WorldData/chapter01/sanhe_market"
const CATALOG_PATH := "res://data/world_editor/asset_database.json"
const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_086"
const OUTPUT_SIZE := Vector2i(1280, 720)
const CAMERA_FOV_DEG := 35.0
const CAMERA_AZIMUTH_DEG := 45.0
const CAMERA_PITCH_DEG := 35.0

var _viewport: SubViewport
var _scene_root: Node3D
var _runtime: Node3D
var _road_node: Node3D
var _building_node: Node3D
var _camera: Camera3D
var _asset: Dictionary
var _failed := false
var _material_inspection: Array = []

func _init() -> void:
	call_deferred("_run_capture")

func _run_capture() -> void:
	var store = STORE_SCRIPT.new()
	var bundle_result: Dictionary = store.load_world_v2_bundle(BUNDLE_ROOT)
	if not bool(bundle_result.get("ok", false)):
		_fail("WorldData bundle load failed: %s" % str(bundle_result.get("errors", [])))
		return
	var catalog_result: Dictionary = BUILDER_SCRIPT.new().load_catalog(CATALOG_PATH)
	if not bool(catalog_result.get("ok", false)):
		_fail("Asset Catalog load failed: %s" % str(catalog_result.get("errors", [])))
		return
	var records: Array = catalog_result.get("records", []) if catalog_result.get("records", []) is Array else []
	if records.is_empty():
		_fail("Asset Catalog has no selected asset record.")
		return
	_asset = records[0]
	var asset_id := str(_asset.get("asset_id", ""))
	if asset_id == "":
		_fail("Selected asset has no asset_id.")
		return

	_viewport = SubViewport.new()
	_viewport.name = "TASK086VisualViewport"
	_viewport.size = OUTPUT_SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.world_3d = World3D.new()
	root.add_child(_viewport)
	_scene_root = Node3D.new()
	_scene_root.name = "TASK086VisualScene"
	_viewport.add_child(_scene_root)
	_add_environment()
	_add_ground()
	_add_light()

	_runtime = RUNTIME_SCRIPT.new()
	_scene_root.add_child(_runtime)
	var runtime_config: Dictionary = _runtime.configure(bundle_result.get("data", {}), [], catalog_result.get("data", {}), {"allow_validation_preview": true})
	if not bool(runtime_config.get("ok", false)):
		_fail("Runtime configure failed: %s" % str(runtime_config.get("errors", [])))
		return
	var stream_result: Dictionary = _runtime.set_focus_position(Vector3.ZERO)
	if not bool(stream_result.get("ok", false)):
		_fail("Runtime stream focus failed: %s" % str(stream_result.get("errors", [])))
		return
	await _wait_for_render()
	_road_node = _find_node_by_primitive(_runtime, "road")
	_building_node = _find_node_by_asset_id(_runtime, asset_id)
	if _building_node == null:
		_fail("Runtime building node was not instantiated.")
		return
	_material_inspection = _inspect_materials(_building_node)

	_camera = Camera3D.new()
	_camera.name = "TASK086Fixed45Camera"
	_camera.fov = CAMERA_FOV_DEG
	_camera.current = true
	_scene_root.add_child(_camera)
	await _capture_asset_thumbnail()
	if _failed:
		return
	await _capture_chunk_overview()
	if _failed:
		return
	await _capture_runtime_view()
	if _failed:
		return
	_write_capture_manifest()
	if _failed:
		return
	print("MMORPG_WORLD_EDITOR_TASK086_VISUAL_CAPTURE_PASS asset_id=", asset_id, " output=", OUTPUT_ROOT)
	_cleanup_scene()
	quit(0)

func _capture_asset_thumbnail() -> void:
	if _road_node != null:
		_road_node.visible = false
	await _set_camera(Vector3(9.0, 7.4, 9.0), _building_target(), "asset_thumbnail_45deg.png")
	_capture_image(OUTPUT_ROOT.path_join("asset_thumbnail_45deg.png"))
	if _road_node != null:
		_road_node.visible = true

func _capture_chunk_overview() -> void:
	await _set_camera(Vector3(21.0, 17.4, 21.0), Vector3(0.0, 1.4, 0.0), "chunk_0_0_overview_45deg.png")
	_capture_image(OUTPUT_ROOT.path_join("chunk_0_0_overview_45deg.png"))

func _capture_runtime_view() -> void:
	await _set_camera(Vector3(14.0, 11.5, 14.0), _building_target(), "runtime_building_45deg.png")
	_capture_image(OUTPUT_ROOT.path_join("runtime_building_45deg.png"))

func _set_camera(position: Vector3, target: Vector3, _label: String) -> void:
	_camera.position = position
	_camera.look_at(target, Vector3.UP)
	await _wait_for_render()

func _capture_image(path: String) -> void:
	var image := _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("Viewport returned an empty image for %s." % path)
		return
	var output_dir := ProjectSettings.globalize_path(OUTPUT_ROOT)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var save_error := image.save_png(path)
	if save_error != OK:
		_fail("Unable to save screenshot %s: %s" % [path, save_error])

func _write_capture_manifest() -> void:
	var manifest := {
		"task_id": "TASK_086",
		"asset_id": str(_asset.get("asset_id", "")),
		"world_data": BUNDLE_ROOT,
		"catalog": CATALOG_PATH,
		"resolution": [OUTPUT_SIZE.x, OUTPUT_SIZE.y],
		"camera_profile": {
			"projection": "perspective",
			"horizontal_azimuth_deg": CAMERA_AZIMUTH_DEG,
			"downward_pitch_deg": CAMERA_PITCH_DEG,
			"fov_deg": CAMERA_FOV_DEG,
			"note": "Camera positions are symmetric around the target to preserve the fixed diagonal profile; manual review remains required."
		},
		"screenshots": [
			OUTPUT_ROOT.path_join("asset_thumbnail_45deg.png"),
			OUTPUT_ROOT.path_join("chunk_0_0_overview_45deg.png"),
			OUTPUT_ROOT.path_join("runtime_building_45deg.png")
		],
		"material_inspection": _material_inspection,
		"source_glb_material_inspection": _inspect_packed_scene(str(_asset.get("source_path", ""))),
		"lod0_glb_material_inspection": _inspect_packed_scene(_asset_lod0_path()),
		"manual_review_required": true,
		"promotion": "not_performed"
	}
	var path := OUTPUT_ROOT.path_join("capture_manifest.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("Unable to write capture manifest: %s" % path)
		return
	file.store_string(JSON.stringify(manifest, "\t") + "\n")
	file.close()

func _add_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#182330")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d9e3ef")
	environment.ambient_light_energy = 0.75
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_scene_root.add_child(world_environment)

func _add_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "TASK086Ground"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(64.0, 0.1, 64.0)
	ground.mesh = mesh
	ground.position = Vector3(0.0, -0.05, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#557447")
	material.roughness = 0.9
	ground.material_override = material
	_scene_root.add_child(ground)

func _add_light() -> void:
	var light := DirectionalLight3D.new()
	light.name = "TASK086KeyLight"
	light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	light.light_energy = 1.35
	light.shadow_enabled = true
	_scene_root.add_child(light)

func _building_target() -> Vector3:
	return Vector3(_building_node.position.x, float(_asset.get("runtime_bounds_m", [1.0, 1.0, 1.0])[1]) * 0.45, _building_node.position.z)

func _asset_lod0_path() -> String:
	var lod_value = _asset.get("lod", {})
	var lod: Dictionary = lod_value if lod_value is Dictionary else {}
	var paths_value = lod.get("paths", {})
	var paths: Dictionary = paths_value if paths_value is Dictionary else {}
	return str(paths.get("lod0", ""))

func _inspect_materials(parent: Node) -> Array:
	var output: Array = []
	var mesh_nodes: Array[Node] = parent.find_children("*", "MeshInstance3D", true, false)
	for node in mesh_nodes:
		var mesh_node := node as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		for surface_index in mesh_node.mesh.get_surface_count():
			var material: Material = mesh_node.material_override
			if material == null:
				material = mesh_node.mesh.surface_get_material(surface_index)
			var material_record := {
				"node": mesh_node.get_path(),
				"surface": surface_index,
				"material_class": material.get_class() if material != null else "none"
			}
			if material is StandardMaterial3D:
				var standard_material := material as StandardMaterial3D
				material_record["albedo_color"] = str(standard_material.albedo_color)
				material_record["albedo_texture_present"] = standard_material.albedo_texture != null
				material_record["normal_texture_present"] = standard_material.normal_texture != null
				material_record["roughness_texture_present"] = standard_material.roughness_texture != null
				material_record["albedo_texture"] = _resource_path(standard_material.albedo_texture)
				material_record["normal_texture"] = _resource_path(standard_material.normal_texture)
				material_record["roughness_texture"] = _resource_path(standard_material.roughness_texture)
			output.append(material_record)
	return output

func _inspect_packed_scene(path: String) -> Array:
	if path == "":
		return [{"load_error": "path_missing"}]
	var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
	if packed == null:
		return [{"load_error": "packed_scene_load_failed", "path": path}]
	var instance := packed.instantiate()
	if instance == null:
		return [{"load_error": "packed_scene_instantiate_failed", "path": path}]
	var output := _inspect_materials(instance)
	instance.free()
	return output

func _resource_path(resource: Resource) -> String:
	return resource.resource_path if resource != null else ""

func _wait_for_render() -> void:
	for _index in 4:
		await process_frame

func _find_node_by_asset_id(parent: Node, asset_id: String) -> Node3D:
	if parent == null:
		return null
	for child in parent.get_children():
		if child is Node3D and str(child.get_meta("asset_id", "")) == asset_id:
			return child
		var nested := _find_node_by_asset_id(child, asset_id)
		if nested != null:
			return nested
	return null

func _find_node_by_primitive(parent: Node, primitive_type: String) -> Node3D:
	if parent == null:
		return null
	for child in parent.get_children():
		if child is Node3D and str(child.get_meta("primitive_type", "")) == primitive_type:
			return child
		var nested := _find_node_by_primitive(child, primitive_type)
		if nested != null:
			return nested
	return null

func _cleanup_scene() -> void:
	if is_instance_valid(_viewport):
		_viewport.queue_free()

func _fail(message: String) -> void:
	if _failed:
		return
	_failed = true
	push_error("MMORPG_WORLD_EDITOR_TASK086_VISUAL_CAPTURE_FAIL: " + message)
	_cleanup_scene()
	quit(1)
