extends SceneTree

## TASK_107 cloth_top evidence capture.
## This is an isolated validation view only. It does not register equipment,
## edit the source GLB, bind a skeleton, or start another component/task.

const LOD0_PATH := "res://Assets_Game\character\art.validation.chapter01.shared_armor_set_a/cloth_top/cloth_top_source_game.glb"
const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_107/cloth_top"
const OUTPUT_SIZE := Vector2i(1280, 720)
const CAMERA_FOV_DEG := 35.0
const CLEARANCE_BOUNDS := Vector3(0.68, 0.78, 0.42)

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var model: Node3D
var overlay: Label
var target := Vector3.ZERO
var camera_distance := 2.4
var screenshots: Array[String] = []
var failed := false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load(LOD0_PATH) as PackedScene
	if packed == null:
		_fail("Unable to load imported cloth_top LOD0 scene: %s" % LOD0_PATH)
		return
	_create_viewport()
	_create_stage()
	model = packed.instantiate() as Node3D
	if model == null:
		_fail("cloth_top LOD0 did not instantiate as Node3D")
		return
	model.name = "TASK107ClothTopLOD0"
	stage.add_child(model)
	var bounds := _combined_aabb(model)
	if bounds.size.length() <= 0.001:
		_fail("cloth_top imported scene has no visible mesh bounds")
		return
	model.position.y -= bounds.position.y
	target = Vector3(0.0, maxf(bounds.size.y * 0.45, 0.05), 0.0)
	camera_distance = maxf(bounds.size.length() * 2.25, 1.8)
	_add_wearable_bounds()
	_set_camera(Vector3(1.0, 1.0, 1.0))
	overlay.text = "TASK_107 cloth_top | isolated LOD0 | fixed 45-degree oblique | wearable bounds only"
	await _wait_for_render()
	_capture("cloth_top_lod0_exploration_45deg.png")
	if failed:
		return
	_set_camera(Vector3(-1.0, 1.0, 1.0))
	overlay.text = "TASK_107 cloth_top | opposite fixed 45-degree oblique | binding pending"
	await _wait_for_render()
	_capture("cloth_top_lod0_battle_45deg.png")
	if failed:
		return
	var report := {
		"schema": "task_107_component_fixed_oblique_evidence_v1",
		"task_id": "TASK_107",
		"component_id": "cloth_top",
		"asset_id": "art.validation.chapter01.shared_armor_set_a.cloth_top",
		"status": "waiting_user_acceptance",
		"lod0_path": LOD0_PATH,
		"camera_profile": {
			"projection": "perspective",
			"horizontal_diagonal_degrees": 45.0,
			"downward_pitch_degrees": 35.0,
			"fov_degrees": CAMERA_FOV_DEG,
			"resolution": [OUTPUT_SIZE.x, OUTPUT_SIZE.y]
		},
		"wearable_bounds_m": [CLEARANCE_BOUNDS.x, CLEARANCE_BOUNDS.y, CLEARANCE_BOUNDS.z],
		"physics_collision_generated": false,
		"skinning_required": true,
		"skinning_status": "pending_binding",
		"body_fit_status": "not_run_isolated_component_view_only",
		"screenshots": screenshots,
		"manual_visual_acceptance_required": true,
		"notes": [
			"The source GLB remains read-only.",
			"This standalone view proves Godot import and fixed-oblique readability only; TASK_106 body fitting and action playback remain pending until skin binding is available.",
			"The generated Game Asset is validation/review_required and is not registered as a final runtime equipment asset."
		]
	}
	_write_json(OUTPUT_ROOT.path_join("visual_acceptance_report.json"), report)
	print("TASK107_CLOTH_TOP_VISUAL_CAPTURE_READY output=%s" % OUTPUT_ROOT)
	viewport.queue_free()
	quit(0)

func _create_viewport() -> void:
	viewport = SubViewport.new()
	viewport.name = "TASK107ClothTopVisualViewport"
	viewport.size = OUTPUT_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_3d = World3D.new()
	root.add_child(viewport)
	var canvas := CanvasLayer.new()
	overlay = Label.new()
	overlay.position = Vector2(24.0, 20.0)
	overlay.add_theme_font_size_override("font_size", 20)
	overlay.modulate = Color("#fff0c2")
	canvas.add_child(overlay)
	viewport.add_child(canvas)

func _create_stage() -> void:
	stage = Node3D.new()
	viewport.add_child(stage)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#182330")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d9e3ef")
	environment.ambient_light_energy = 0.85
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	stage.add_child(world_environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	light.light_energy = 1.35
	light.shadow_enabled = true
	stage.add_child(light)
	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(6.0, 0.1, 6.0)
	ground.mesh = ground_mesh
	ground.position = Vector3(0.0, -0.05, 0.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#557447")
	ground_material.roughness = 0.9
	ground.material_override = ground_material
	stage.add_child(ground)
	camera = Camera3D.new()
	camera.fov = CAMERA_FOV_DEG
	camera.near = 0.05
	camera.far = 100.0
	stage.add_child(camera)

func _set_camera(diagonal: Vector3) -> void:
	var direction := Vector3(diagonal.x, 1.15, diagonal.z).normalized()
	camera.global_position = target + direction * camera_distance
	camera.look_at(target, Vector3.UP)
	camera.current = true

func _add_wearable_bounds() -> void:
	var bounds_mesh := MeshInstance3D.new()
	bounds_mesh.name = "WearableBoundsInspectionOnly"
	var box := BoxMesh.new()
	box.size = CLEARANCE_BOUNDS
	bounds_mesh.mesh = box
	bounds_mesh.position = Vector3(0.0, CLEARANCE_BOUNDS.y * 0.5, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.78, 0.26, 0.16)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bounds_mesh.material_override = material
	stage.add_child(bounds_mesh)

func _combined_aabb(root_node: Node3D) -> AABB:
	var result := AABB()
	var initialized := false
	for value in root_node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := value as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var local_box := mesh_instance.get_aabb()
		var transform := mesh_instance.global_transform
		var corners := [
			Vector3(local_box.position.x, local_box.position.y, local_box.position.z),
			Vector3(local_box.end.x, local_box.position.y, local_box.position.z),
			Vector3(local_box.position.x, local_box.end.y, local_box.position.z),
			Vector3(local_box.position.x, local_box.position.y, local_box.end.z),
			Vector3(local_box.end.x, local_box.end.y, local_box.position.z),
			Vector3(local_box.end.x, local_box.position.y, local_box.end.z),
			Vector3(local_box.position.x, local_box.end.y, local_box.end.z),
			Vector3(local_box.end.x, local_box.end.y, local_box.end.z),
		]
		for corner_value in corners:
			var corner: Vector3 = corner_value
			var point: Vector3 = transform * corner
			if not initialized:
				result = AABB(point, Vector3.ZERO)
				initialized = true
			else:
				result = result.expand(point)
	return result

func _capture(file_name: String) -> void:
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("Viewport returned an empty image for %s" % file_name)
		return
	var output_dir := ProjectSettings.globalize_path(OUTPUT_ROOT)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var output_path := OUTPUT_ROOT.path_join(file_name)
	if image.save_png(output_path) != OK:
		_fail("Unable to save screenshot: %s" % output_path)
	else:
		screenshots.append(output_path)

func _write_json(path: String, value: Dictionary) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		_fail("Unable to write evidence report: %s" % path)
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()

func _wait_for_render() -> void:
	for _index in range(8):
		await process_frame

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("TASK107_CLOTH_TOP_VISUAL_CAPTURE_FAIL: " + message)
	quit(1)
