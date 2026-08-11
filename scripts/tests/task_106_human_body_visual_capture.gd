extends SceneTree

## TASK_106 fixed-oblique evidence capture.
## This is a validation/evidence script only: it does not register a runtime
## character, edit the source GLB, or start any later task.

const LOD0_PATH := "res://Assets_Game\character\art.validation.chapter01.human_body_base/human_body_base_source/human_body_base_source_game.glb"
const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_106"
const OUTPUT_SIZE := Vector2i(1280, 720)
const CAMERA_FOV_DEG := 35.0
const CAMERA_PITCH_DEG := 35.0
const CAMERA_AZIMUTH_DEG := 45.0
const MODEL_SCALE := Vector3(0.667849, 1.480772, 1.657873)
const TARGET := Vector3(0.0, 0.85, 0.0)

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var model: Node3D
var overlay: Label
var screenshots: Array[String] = []
var animation_names: Array[String] = []
var failed := false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load(LOD0_PATH) as PackedScene
	if packed == null:
		_fail("Unable to load imported TASK_106 LOD0 scene: %s" % LOD0_PATH)
		return
	_create_viewport()
	_create_stage()
	model = packed.instantiate() as Node3D
	if model == null:
		_fail("TASK_106 LOD0 did not instantiate as Node3D")
		return
	model.name = "TASK106HumanBodyLOD0"
	model.scale = MODEL_SCALE
	stage.add_child(model)
	animation_names = _collect_animation_names(model)
	_add_reference_proxy()
	overlay.text = "TASK_106 human body master | LOD0 | fixed 45-degree oblique | yellow proxy=1.55m"
	await _wait_for_render()
	_capture("lod0_exploration_45deg.png")
	if failed:
		return
	# Battle evidence keeps the same fixed pitch/FOV while viewing the opposite
	# diagonal, so front/back readability is visible without free camera input.
	camera.global_position = Vector3(-2.2, 2.95, 2.2)
	camera.look_at(TARGET, Vector3.UP)
	overlay.text = "TASK_106 human body master | Battle diagonal | fixed 35-degree pitch | yellow proxy=1.55m"
	await _wait_for_render()
	_capture("lod0_battle_45deg.png")
	if failed:
		return
	var report := {
		"task_id": "TASK_106",
		"status": "waiting_user_acceptance",
		"asset_id": "art.validation.chapter01.human_body_base",
		"lod0_path": LOD0_PATH,
		"camera_profile": {
			"projection": "perspective",
			"horizontal_heading_degrees": CAMERA_AZIMUTH_DEG,
			"downward_pitch_degrees": CAMERA_PITCH_DEG,
			"fov_degrees": CAMERA_FOV_DEG,
			"resolution": [OUTPUT_SIZE.x, OUTPUT_SIZE.y],
			"camera_positions": [[2.2, 2.95, 2.2], [-2.2, 2.95, 2.2]]
		},
		"runtime_scale_xyz": [MODEL_SCALE.x, MODEL_SCALE.y, MODEL_SCALE.z],
		"reference_proxy_height_m": 1.55,
		"animation_names_imported": animation_names,
		"action_resolution": _resolve_actions(animation_names),
		"screenshots": screenshots,
		"mount_points_status": "cancelled_for_task_106",
		"lod_topology_status": "review_required_preserved_skinned_source_geometry",
		"manual_visual_acceptance_required": true,
		"notes": [
			"The source GLB remains read-only.",
			"The fixed camera is used for evidence only; no runtime camera or character registration was changed.",
			"LOD topology reduction is not claimed complete because all outputs preserve the skinned source geometry."
		]
	}
	_write_json(OUTPUT_ROOT.path_join("visual_acceptance_report.json"), report)
	print("TASK106_VISUAL_CAPTURE_READY output=%s animations=%d" % [OUTPUT_ROOT, animation_names.size()])
	viewport.queue_free()
	quit(0)

func _create_viewport() -> void:
	viewport = SubViewport.new()
	viewport.name = "TASK106VisualViewport"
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
	environment.ambient_light_energy = 0.8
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
	camera.near = 0.1
	camera.far = 100.0
	stage.add_child(camera)
	camera.global_position = Vector3(2.2, 2.95, 2.2)
	camera.look_at(TARGET, Vector3.UP)
	camera.current = true

func _add_reference_proxy() -> void:
	var reference := MeshInstance3D.new()
	reference.name = "ReferenceHeight_1_55m"
	var mesh := CapsuleMesh.new()
	mesh.height = 1.55
	mesh.radius = 0.22
	reference.mesh = mesh
	reference.position = Vector3(0.85, 0.775, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.78, 0.26, 0.45)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	reference.material_override = material
	stage.add_child(reference)

func _collect_animation_names(root_node: Node) -> Array[String]:
	var names: Array[String] = []
	for value in root_node.find_children("*", "AnimationPlayer", true, false):
		var player := value as AnimationPlayer
		if player == null:
			continue
		for library_name in player.get_animation_library_list():
			var library := player.get_animation_library(library_name)
			if library == null:
				continue
			for animation_name in library.get_animation_list():
				var text := str(animation_name)
				if not names.has(text):
					names.append(text)
	return names

func _resolve_actions(names: Array[String]) -> Dictionary:
	var aliases := {
		"idle": ["idle", "idle_Slot", "idle_remap_Slot 1"],
		"walk": ["walk", "walk_Slot", "walk_remap_Slot 1"],
		"run": ["run", "run_Slot", "run_remap_Slot 1"],
		"attack": ["attack", "attack_Slot", "attack_remap_Slot 1"],
		"skill": ["skill", "cast", "cast_Slot", "cast_remap_Slot 1"],
		"hit": ["hit", "hit_Slot", "hit_remap_Slot 1"],
		"down": ["down", "die", "death", "death_Slot", "death_remap_Slot 1"]
	}
	var resolved := {}
	for action in aliases:
		for alias in aliases[action]:
			if names.has(alias):
				resolved[action] = alias
				break
	return resolved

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
	var file := FileAccess.open(path, FileAccess.WRITE)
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
	push_error("TASK106_VISUAL_CAPTURE_FAIL: " + message)
	quit(1)
