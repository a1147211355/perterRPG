extends SceneTree

## TASK_107 cloth_top body-fit/action evidence.
## The TASK_106 body appears only as a non-exported fitting reference in this
## scene.  No runtime registration or source GLB mutation happens here.

const BODY_PATH := "res://Assets_Game\character\art.validation.chapter01.human_body_base/human_body_base_source/human_body_base_source_game.glb"
const CLOTH_PATH := "res://Assets_Game\character\art.validation.chapter01.shared_armor_set_a/cloth_top/binding_validation/cloth_top_bound_source_game.glb"
const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_107/cloth_top_binding"
const OUTPUT_SIZE := Vector2i(1280, 720)
const CAMERA_FOV_DEG := 35.0
const MODEL_SCALE := Vector3(0.667849, 1.480772, 1.657873)
const TARGET := Vector3(0.0, 0.86, 0.0)
const WEARABLE_BOUNDS := Vector3(0.68, 0.78, 0.42)

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var body: Node3D
var cloth: Node3D
var overlay: Label
var screenshots: Array[String] = []
var action_records: Array[Dictionary] = []
var failed := false
var cloth_path := CLOTH_PATH
var output_root := OUTPUT_ROOT

func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--cloth-path="):
			cloth_path = argument.trim_prefix("--cloth-path=")
		elif argument.begins_with("--output-root="):
			output_root = argument.trim_prefix("--output-root=")
	call_deferred("_run")

func _run() -> void:
	var body_scene := load(BODY_PATH) as PackedScene
	var cloth_scene := load(cloth_path) as PackedScene
	if body_scene == null or cloth_scene == null:
		_fail("Unable to load body or cloth binding-validation scene")
		return
	_create_viewport()
	_create_stage()
	body = body_scene.instantiate() as Node3D
	cloth = cloth_scene.instantiate() as Node3D
	if body == null or cloth == null:
		_fail("Body or cloth scene did not instantiate as Node3D")
		return
	body.name = "TASK106BodyFittingReferenceOnly"
	cloth.name = "TASK107ClothTopBindingValidation"
	body.scale = MODEL_SCALE
	cloth.scale = MODEL_SCALE
	stage.add_child(body)
	stage.add_child(cloth)
	_ground_body()
	_make_body_reference_translucent()
	_add_wearable_bounds()
	_set_camera(Vector3(1.0, 1.15, 1.0))
	overlay.text = "TASK_107 cloth_top binding | rest pose | fixed 45-degree oblique | body-fit validation only"
	await _wait_for_render()
	_capture("cloth_top_binding_rest_45deg.png")
	if failed:
		return
	await _capture_action("idle", 0.15, "cloth_top_binding_idle_45deg.png", "TASK_107 cloth_top binding | idle | fixed 45-degree oblique")
	if failed:
		return
	await _capture_action("walk", 0.35, "cloth_top_binding_walk_45deg.png", "TASK_107 cloth_top binding | walk | fixed 45-degree oblique")
	if failed:
		return
	await _capture_action("attack", 0.35, "cloth_top_binding_attack_45deg.png", "TASK_107 cloth_top binding | attack | fixed 45-degree oblique")
	if failed:
		return
	await _capture_action("skill", 0.35, "cloth_top_binding_cast_45deg.png", "TASK_107 cloth_top binding | cast(skill) | fixed 45-degree oblique")
	if failed:
		return
	await _capture_action("down", 0.35, "cloth_top_binding_death_45deg.png", "TASK_107 cloth_top binding | death(down) | fixed 45-degree oblique")
	if failed:
		return
	_set_camera(Vector3(-1.0, 1.15, 1.0))
	await _capture_action("attack", 0.50, "cloth_top_binding_attack_opposite_45deg.png", "TASK_107 cloth_top binding | opposite diagonal attack | fixed 45-degree oblique")
	if failed:
		return
	var report := {
		"schema": "task_107_component_binding_fixed_oblique_evidence_v1",
		"task_id": "TASK_107",
		"component_id": "cloth_top",
		"asset_id": "art.validation.chapter01.shared_armor_set_a.cloth_top",
		"status": "waiting_user_acceptance",
		"body_path": BODY_PATH,
		"cloth_binding_validation_path": cloth_path,
		"body_mesh_exported": false,
		"body_fit_status": "pending_user_visual_acceptance",
		"skinning_status": "present",
		"target_skeleton_id": "rig.humanoid.chapter01.v1",
		"target_body_id": "art.validation.chapter01.human_body_base",
		"runtime_scale_xyz": [MODEL_SCALE.x, MODEL_SCALE.y, MODEL_SCALE.z],
		"wearable_bounds_m": [WEARABLE_BOUNDS.x, WEARABLE_BOUNDS.y, WEARABLE_BOUNDS.z],
		"physics_collision_generated": false,
		"camera_profile": {
			"projection": "perspective",
			"horizontal_diagonal_degrees": 45.0,
			"downward_pitch_degrees": 35.0,
			"fov_degrees": CAMERA_FOV_DEG,
			"resolution": [OUTPUT_SIZE.x, OUTPUT_SIZE.y],
			"camera_positions": [[2.2, 2.95, 2.2], [-2.2, 2.95, 2.2]],
		},
		"actions_checked": action_records,
		"screenshots": screenshots,
		"manual_visual_acceptance_required": true,
		"notes": [
			"The TASK_106 body is shown only as a non-exported clothing-fitting reference.",
			"The derived cloth GLB contains one wearable mesh and the shared 68-bone skeleton; the original Raw GLB remains unchanged.",
			"This evidence is not a final runtime registration and does not approve topology reduction or a retopology/bake plan.",
		]
	}
	_write_json(output_root.path_join("visual_acceptance_report.json"), report)
	print("TASK107_CLOTH_TOP_BINDING_VISUAL_CAPTURE_READY output=%s" % output_root)
	viewport.queue_free()
	quit(0)

func _create_viewport() -> void:
	viewport = SubViewport.new()
	viewport.name = "TASK107ClothTopBindingVisualViewport"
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

func _ground_body() -> void:
	var bounds := _combined_aabb(body)
	if bounds.size.length() > 0.001:
		body.position.y -= bounds.position.y

func _make_body_reference_translucent() -> void:
	for value in body.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := value as MeshInstance3D
		if mesh_instance != null:
			mesh_instance.transparency = 0.45

func _add_wearable_bounds() -> void:
	var bounds_mesh := MeshInstance3D.new()
	bounds_mesh.name = "WearableBoundsInspectionOnly"
	var box := BoxMesh.new()
	box.size = WEARABLE_BOUNDS
	bounds_mesh.mesh = box
	bounds_mesh.position = Vector3(0.0, 0.40 * MODEL_SCALE.y + WEARABLE_BOUNDS.y * 0.5, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.78, 0.26, 0.12)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bounds_mesh.material_override = material
	stage.add_child(bounds_mesh)

func _set_camera(diagonal: Vector3) -> void:
	var direction := Vector3(diagonal.x, 1.15, diagonal.z).normalized()
	camera.global_position = TARGET + direction * 3.0
	camera.look_at(TARGET, Vector3.UP)
	camera.current = true

func _capture_action(action: String, time: float, file_name: String, title: String) -> void:
	var body_resolution := _play_action(body, action, time)
	var cloth_resolution := _play_action(cloth, action, time)
	if body_resolution.is_empty() or cloth_resolution.is_empty():
		action_records.append({"action": action, "status": "failed", "body": body_resolution, "cloth": cloth_resolution})
		_fail("Unable to resolve action %s on both body and cloth" % action)
		return
	action_records.append({"action": action, "status": "resolved", "body": body_resolution, "cloth": cloth_resolution})
	overlay.text = title + " | body-fit validation only"
	await _wait_for_render()
	_capture(file_name)

func _play_action(root_node: Node3D, action: String, time: float) -> String:
	var aliases := {
		"idle": ["idle", "idle_Slot", "idle_remap_Slot 1"],
		"walk": ["walk", "walk_Slot", "walk_remap_Slot 1"],
		"run": ["run", "run_Slot", "run_remap_Slot 1"],
		"attack": ["attack", "attack_Slot", "attack_remap_Slot 1"],
		"skill": ["skill", "cast", "cast_Slot", "cast_remap_Slot 1"],
		"hit": ["hit", "hit_Slot", "hit_remap_Slot 1"],
		"down": ["down", "die", "death", "death_Slot", "death_remap_Slot 1"],
	}
	for value in root_node.find_children("*", "AnimationPlayer", true, false):
		var player := value as AnimationPlayer
		if player == null:
			continue
		for alias in aliases.get(action, []):
			for library_name in player.get_animation_library_list():
				var library := player.get_animation_library(library_name)
				if library == null or not library.has_animation(alias):
					continue
				player.play(alias)
				player.seek(time, true)
				var skeleton := root_node.find_child("Skeleton3D", true, false) as Skeleton3D
				if skeleton != null:
					skeleton.force_update_all_bone_transforms()
				return alias
	return ""

func _capture(file_name: String) -> void:
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("Viewport returned an empty image for %s" % file_name)
		return
	var output_dir := ProjectSettings.globalize_path(output_root)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var output_path := output_root.path_join(file_name)
	if image.save_png(output_path) != OK:
		_fail("Unable to save screenshot: %s" % output_path)
	else:
		screenshots.append(output_path)

func _combined_aabb(root_node: Node3D) -> AABB:
	var result := AABB()
	var initialized := false
	for value in root_node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := value as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var local_box := mesh_instance.get_aabb()
		var transform := mesh_instance.global_transform
		for corner_value in _corners(local_box):
			var corner: Vector3 = corner_value
			var point := transform * corner
			if not initialized:
				result = AABB(point, Vector3.ZERO)
				initialized = true
			else:
				result = result.expand(point)
	return result

func _corners(box: AABB) -> Array[Vector3]:
	return [
		box.position,
		Vector3(box.end.x, box.position.y, box.position.z),
		Vector3(box.position.x, box.end.y, box.position.z),
		Vector3(box.position.x, box.position.y, box.end.z),
		Vector3(box.end.x, box.end.y, box.position.z),
		Vector3(box.end.x, box.position.y, box.end.z),
		Vector3(box.position.x, box.end.y, box.end.z),
		box.end,
	]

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
	for _index in range(9):
		await process_frame

func _fail(message: String) -> void:
	if failed:
		return
	failed = true
	push_error("TASK107_CLOTH_TOP_BINDING_VISUAL_CAPTURE_FAIL: " + message)
	quit(1)
