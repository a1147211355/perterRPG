extends SceneTree

## TASK_108 shield evidence capture only. It does not register a runtime
## weapon, modify either source GLB, or start another task.

const SHIELD_LOD0_PATH := "res://Assets_Game/TASK_108/art.validation.chapter01.xuange.equipment.shield_a/TASK_108_xuange_shield_a_game.glb"
const PLAYER_WRAPPER_PATH := "res://Assets_Game/TASK_107/art.validation.chapter01.fixed_outfit_player_a/fixed_outfit_player_a_source/fixed_outfit_player_a_source_game.tscn"
const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_108/xuange_shield_a"
const OUTPUT_SIZE := Vector2i(1280, 720)
const CAMERA_FOV_DEG := 35.0
# TASK_108 remediation 2026-08-05 (rev 3): contract target reduced to
# 0.48 x 0.118 x 0.63 m (user: still too large at 42%; now ≈37% of character
# height). contract_scale_xyz (source axes x_width/y_depth/z_height) =
# 0.587/0.599/0.604; Godot node scale swaps y<->z (source z=height -> Godot y).
# Rendered W/H/D = 0.480/0.630/0.118 m.
const SHIELD_SCALE := Vector3(0.5872, 0.6044, 0.5986)
const SHIELD_SEMANTIC_DIMENSIONS := Vector3(0.48, 0.63, 0.118)
# Mount-preview grip correction (user-approved trial): the shield hangs
# inverted on the default identity BoneAttachment (handle ends up below the
# hand). We align the shield's world orientation programmatically from the
# hand.l bone frame: shield local +Y (bottom -> top-notch handle) maps to
# world UP and the node origin is lowered one shield height so the top-notch
# handle sits at the palm. FACE_OUTWARD_FLIP flips the face side if the
# outward direction needs the opposite sign. Final mount offset remains
# TASK_112 retarget scope.
const FACE_OUTWARD_FLIP := -1.0

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var overlay: Label
var screenshots: Array[String] = []
var failed := false

func _init() -> void:
	print("TASK108_SHIELD_VISUAL_CAPTURE_INIT")
	call_deferred("_run")

func _run() -> void:
	print("TASK108_SHIELD_VISUAL_CAPTURE_RUN")
	var shield_scene := await _load_packed_scene_when_ready(SHIELD_LOD0_PATH)
	print("TASK108_SHIELD_VISUAL_CAPTURE_SHIELD_LOADED valid=%s" % str(shield_scene != null))
	if shield_scene == null:
		_fail("Unable to load imported shield LOD0: %s" % SHIELD_LOD0_PATH)
		return
	_create_viewport()
	print("TASK108_SHIELD_VISUAL_CAPTURE_VIEWPORT_CREATED")
	_create_stage()
	print("TASK108_SHIELD_VISUAL_CAPTURE_STAGE_CREATED")

	var isolated := shield_scene.instantiate() as Node3D
	if isolated == null:
		_fail("Shield LOD0 did not instantiate as Node3D")
		return
	isolated.name = "TASK108ShieldIsolatedLOD0"
	isolated.scale = SHIELD_SCALE
	# The regenerated source pivot is at the bottom-center (mesh min_y == 0 in
	# the game GLB); placing at y=0 grounds the shield with 0.000 m clearance.
	isolated.position = Vector3(0.0, 0.0, 0.0)
	stage.add_child(isolated)
	overlay.text = "TASK_108 shield_a | isolated object | LOD0 | fixed 45-degree oblique"
	# Close isolated-object framing while preserving a 45-degree heading and
	# approximately 35-degree downward pitch toward the shield center.
	camera.global_position = Vector3(1.5, 2.3, 1.5)
	camera.look_at(Vector3(0.0, 0.315, 0.0), Vector3.UP)
	await _wait_for_render()
	print("TASK108_SHIELD_VISUAL_CAPTURE_RENDER_WAIT_ISOLATED")
	_capture("shield_isolated_45deg.png")
	print("TASK108_SHIELD_VISUAL_CAPTURE_ISOLATED_CAPTURED failed=%s" % str(failed))
	if failed:
		return
	isolated.queue_free()
	await process_frame

	var player_scene := await _load_packed_scene_when_ready(PLAYER_WRAPPER_PATH)
	if player_scene == null:
		_fail("Unable to load TASK_107 player wrapper for mount preview: %s" % PLAYER_WRAPPER_PATH)
		return
	var player := player_scene.instantiate() as Node3D
	if player == null:
		_fail("TASK_107 player wrapper did not instantiate as Node3D")
		return
	player.name = "TASK108ShieldMountPreviewPlayer"
	stage.add_child(player)
	var skeleton := _find_skeleton(player)
	if skeleton == null:
		_fail("TASK_107 wrapper has no Skeleton3D for LeftHand mount preview")
		return
	var hand_bone := skeleton.find_bone("hand.l")
	if hand_bone < 0:
		_fail("TASK_107 skeleton has no hand.l bone")
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "TASK108ShieldLeftHandMountPreview"
	attachment.bone_name = "hand.l"
	skeleton.add_child(attachment)
	var mounted := shield_scene.instantiate() as Node3D
	if mounted == null:
		_fail("Shield LOD0 did not instantiate for mount preview")
		return
	mounted.name = "TASK108ShieldMountedPreview"
	mounted.scale = SHIELD_SCALE
	attachment.add_child(mounted)
	# Align the shield so it hangs from the handle at the palm, face outward.
	var bone_pose: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(hand_bone)
	var outward: Vector3 = bone_pose.basis.z * FACE_OUTWARD_FLIP
	outward.y = 0.0
	outward = outward.normalized()
	var up := Vector3.UP
	var lateral := up.cross(outward).normalized()
	var desired_basis := Basis(lateral, up, outward)
	# Small outward clearance so the wrist does not clip the shield face.
	var desired_global := Transform3D(desired_basis, bone_pose.origin - Vector3(0.0, SHIELD_SEMANTIC_DIMENSIONS.y, 0.0) + outward * 0.05)
	var local_transform: Transform3D = attachment.global_transform.affine_inverse() * desired_global
	mounted.quaternion = local_transform.basis.get_rotation_quaternion()
	mounted.position = local_transform.origin
	overlay.text = "TASK_108 shield_a | LeftHand preview (hand.l) | Exploration diagonal"
	camera.global_position = Vector3(2.8, 3.5, 2.8)
	camera.look_at(Vector3(0.0, 0.85, 0.0), Vector3.UP)
	await _wait_for_render()
	_capture("shield_mounted_exploration_45deg.png")
	if failed:
		return
	camera.global_position = Vector3(-2.8, 3.5, 2.8)
	camera.look_at(Vector3(0.0, 0.85, 0.0), Vector3.UP)
	overlay.text = "TASK_108 shield_a | LeftHand preview (hand.l) | Battle diagonal"
	await _wait_for_render()
	_capture("shield_mounted_battle_45deg.png")
	if failed:
		return

	var report := {
		"task_id": "TASK_108",
		"asset_id": "art.validation.chapter01.xuange.equipment.shield_a",
		"status": "waiting_user_acceptance",
		"shield_lod0_path": SHIELD_LOD0_PATH,
		"player_mount_preview_path": PLAYER_WRAPPER_PATH,
		"camera_profile": {
			"projection": "perspective",
			"horizontal_heading_degrees": 45.0,
			"downward_pitch_degrees": 35.0,
			"fov_degrees": CAMERA_FOV_DEG,
			"resolution": [OUTPUT_SIZE.x, OUTPUT_SIZE.y]
		},
		"semantic_dimensions_m": [SHIELD_SEMANTIC_DIMENSIONS.x, SHIELD_SEMANTIC_DIMENSIONS.y, SHIELD_SEMANTIC_DIMENSIONS.z],
		"axis_conversion": "source_z_up_to_godot_y_up_node_rotation",
		"action_model": false,
		"skinning_required": false,
		"mount_preview": {
			"candidate": "LeftHand",
			"resolved_bone": "hand.l",
			"fallback_candidates": ["Back", "Waist"],
			"final_retarget_gate": "TASK_112"
		},
		"independent_game_collision": false,
		"screenshots": screenshots,
		"manual_visual_acceptance_required": true,
		"notes": [
			"The source GLB remains read-only.",
			"The player/shield mount is an evidence-only BoneAttachment3D preview; no runtime registration was changed.",
			"Final weapon retargeting and action follow remain TASK_112 scope.",
			"TASK_108 remediation 2026-08-05: backend QEM alias fix landed; LOD0/1/2 = 20000/10000/4000 (contract targets met, gate passed)."
		]
	}
	_write_json(OUTPUT_ROOT.path_join("visual_acceptance_report.json"), report)
	print("TASK108_SHIELD_VISUAL_CAPTURE_READY output=%s screenshots=%d" % [OUTPUT_ROOT, screenshots.size()])
	viewport.queue_free()
	quit(0)

func _create_viewport() -> void:
	viewport = SubViewport.new()
	viewport.name = "TASK108ShieldVisualViewport"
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
	camera.global_position = Vector3(2.8, 2.5, 2.8)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.current = true

func _find_skeleton(root_node: Node) -> Skeleton3D:
	for value in root_node.find_children("*", "Skeleton3D", true, false):
		var skeleton := value as Skeleton3D
		if skeleton != null:
			return skeleton
	return null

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
	push_error("TASK108_SHIELD_VISUAL_CAPTURE_FAIL: " + message)
	quit(1)
