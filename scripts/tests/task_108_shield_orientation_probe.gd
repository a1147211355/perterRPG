extends SceneTree
## TASK_108 orientation probe: renders the shield front (+Z toward camera)
## and back (-Z toward camera) for a deterministic face-direction check.

const SHIELD_LOD0_PATH := "res://Assets_Game/TASK_108/art.validation.chapter01.xuange.equipment.shield_a/TASK_108_xuange_shield_a_game.glb"
const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_108/xuange_shield_a/orientation_probe"
const OUTPUT_SIZE := Vector2i(640, 640)
const SHIELD_SCALE := Vector3(0.5872, 0.6044, 0.5986)

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var overlay: Label
var failed := false

func _init() -> void:
	print("T108_PROBE_INIT")
	call_deferred("_run")

func _run() -> void:
	var shield_scene := await _load_packed_scene_when_ready(SHIELD_LOD0_PATH)
	if shield_scene == null:
		_fail("cannot load shield")
		return
	_create_viewport()
	var shield := shield_scene.instantiate() as Node3D
	shield.name = "ProbeShield"
	shield.scale = SHIELD_SCALE
	shield.position = Vector3(0.0, 0.315, 0.0)
	stage.add_child(shield)
	# Front probe: camera on +Z side.
	overlay.text = "FRONT_VIEW camera at +Z"
	camera.global_position = Vector3(0.0, 0.315, 3.0)
	camera.look_at(Vector3(0.0, 0.315, 0.0), Vector3.UP)
	await _wait_for_render()
	_capture("probe_front_plusZ.png")
	# Back probe: camera on -Z side.
	overlay.text = "BACK_VIEW camera at -Z"
	camera.global_position = Vector3(0.0, 0.315, -3.0)
	camera.look_at(Vector3(0.0, 0.315, 0.0), Vector3.UP)
	await _wait_for_render()
	_capture("probe_back_minusZ.png")
	print("T108_PROBE_DONE failed=%s" % str(failed))
	viewport.queue_free()
	quit(0 if not failed else 1)

func _create_viewport() -> void:
	viewport = SubViewport.new()
	viewport.size = OUTPUT_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_3d = World3D.new()
	root.add_child(viewport)
	var canvas := CanvasLayer.new()
	overlay = Label.new()
	overlay.position = Vector2(20.0, 16.0)
	overlay.add_theme_font_size_override("font_size", 26)
	overlay.modulate = Color("#fff0c2")
	canvas.add_child(overlay)
	viewport.add_child(canvas)
	stage = Node3D.new()
	viewport.add_child(stage)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#182330")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d9e3ef")
	environment.ambient_light_energy = 0.9
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	stage.add_child(world_environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40.0, -30.0, 0.0)
	light.light_energy = 1.3
	light.shadow_enabled = true
	stage.add_child(light)
	camera = Camera3D.new()
	camera.fov = 35.0
	camera.near = 0.1
	camera.far = 100.0
	stage.add_child(camera)
	camera.current = true

func _load_packed_scene_when_ready(path: String) -> PackedScene:
	for _index in range(300):
		if ResourceLoader.exists(path):
			var packed := load(path) as PackedScene
			if packed != null:
				return packed
		await process_frame
	return null

func _capture(file_name: String) -> void:
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("empty image")
		return
	var output_dir := ProjectSettings.globalize_path(OUTPUT_ROOT)
	DirAccess.make_dir_recursive_absolute(output_dir)
	if image.save_png(OUTPUT_ROOT.path_join(file_name)) != OK:
		_fail("save failed")

func _wait_for_render() -> void:
	for _index in range(8):
		await process_frame

func _fail(message: String) -> void:
	failed = true
	push_error("T108_PROBE_FAIL: " + message)
	quit(1)
