extends SceneTree
## TASK_111: fixed 45-degree oblique screenshot capture per asset.
## 8 shots/asset: Exploration idle/walk/run + Battle attack/skill/hit/down keyframes.
## Model scaled by the processor's runtime_scale_xyz (contract target height).
## Real renderer (SubViewport); visual qualification deferred to user / vision.

const ASSETS := [
	["zhenyue", "art.validation.chapter01.action.zhenyue_a"],
	["pojun", "art.validation.chapter01.action.pojun_a"],
	["wulei", "art.validation.chapter01.action.wulei_a"],
	["xuanzhao", "art.validation.chapter01.action.xuanzhao_a"],
	["ciyou", "art.validation.chapter01.action.ciyou_a"],
	["zhenjie", "art.validation.chapter01.action.zhenjie_a"],
]
const VISUAL_ROOT := "res://data/world_editor/asset_processor/visual/TASK_111"
const OUTPUT_SIZE := Vector2i(1280, 720)
const CAMERA_FOV_DEG := 35.0
const TARGET := Vector3(0.0, 0.85, 0.0)
const EXPLORATION_CAMERA := Vector3(2.2, 2.95, 2.2)
const BATTLE_CAMERA := Vector3(-1.8, 2.5, 1.8)
const EXPLORE_ACTIONS := ["idle", "walk", "run"]
const BATTLE_ACTIONS := ["attack", "skill", "hit", "down"]

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var model: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var overlay: Label
var screenshots: Array[String] = []
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	for entry in ASSETS:
		var slug: String = entry[0]
		var asset_id: String = entry[1]
		var glb := "res://Assets_Game/TASK_111/%s/TASK_111_%s_a_game.glb" % [asset_id, slug]
		var metadata_path := "res://Assets_Game/TASK_111/%s/asset_metadata.json" % asset_id
		var metadata: Dictionary = _read_json(metadata_path)
		var scale_arr: Array = metadata.get("runtime_scale_xyz", [1.0, 1.0, 1.0])
		var model_scale := Vector3(float(scale_arr[0]), float(scale_arr[1]), float(scale_arr[2]))
		var packed := load(glb) as PackedScene
		if packed == null:
			failures.append("%s: game GLB not loadable" % slug)
			continue
		_create_viewport()
		_create_stage()
		model = packed.instantiate() as Node3D
		model.name = "TASK111_%s" % slug
		model.scale = model_scale
		stage.add_child(model)
		skeleton = _find_skeleton(model)
		animation_player = _find_animation_player(model)
		if skeleton == null or animation_player == null:
			failures.append("%s: skeleton/player missing" % slug)
			_finish(false)
			return
		# exploration
		camera.global_position = EXPLORATION_CAMERA
		camera.look_at(TARGET, Vector3.UP)
		for action in EXPLORE_ACTIONS:
			var anim := _source_anim(asset_id, action)
			if anim.is_empty() or not animation_player.has_animation(anim):
				failures.append("%s: exploration %s missing (%s)" % [slug, action, anim])
				continue
			var duration := animation_player.get_animation(anim).length
			var fraction := 0.05 if action == "idle" else await _find_grounded_fraction(anim)
			_seek(anim, duration * fraction)
			await process_frame
			overlay.text = "TASK_111 %s | %s | Exploration fixed 45-degree oblique" % [slug, action]
			await _wait_for_render()
			_capture(slug, "exploration_%s_45deg.png" % action)
		# battle
		camera.global_position = BATTLE_CAMERA
		camera.look_at(TARGET, Vector3.UP)
		for action in BATTLE_ACTIONS:
			var anim := _source_anim(asset_id, action)
			if anim.is_empty() or not animation_player.has_animation(anim):
				failures.append("%s: battle %s missing (%s)" % [slug, action, anim])
				continue
			var duration := animation_player.get_animation(anim).length
			var fraction := 0.98 if action == "down" else 0.45
			_seek(anim, duration * fraction)
			await process_frame
			overlay.text = "TASK_111 %s | %s | Battle fixed 45-degree oblique" % [slug, action]
			await _wait_for_render()
			_capture(slug, "battle_%s_45deg.png" % action)
		# mount markers (8th shot): hand.l(red) hand.r(green) spine_02.x(blue)
		var attack_anim := _source_anim(asset_id, "attack")
		if attack_anim.is_empty() or not animation_player.has_animation(attack_anim):
			failures.append("%s: mount shot needs attack" % slug)
		else:
			var attack_duration := animation_player.get_animation(attack_anim).length
			_seek(attack_anim, attack_duration * 0.3)
			await process_frame
			_add_mount_markers()
			overlay.text = "TASK_111 %s | mount markers | hand.l(red) hand.r(green) spine_02.x(blue)" % slug
			await _wait_for_render()
			_capture(slug, "mount_points_45deg.png")
			_clear_mount_markers()
		viewport.queue_free()
		viewport = null
	print("TASK111_CAPTURE_DONE shots=%d failures=%d" % [screenshots.size(), failures.size()])
	for f in failures:
		push_error(f)
	quit(0 if failures.is_empty() else 1)

func _source_anim(asset_id: String, action: String) -> String:
	var index := _read_json("res://Assets_Game/TASK_111/%s/action_index.json" % asset_id)
	var canonical: Dictionary = index.get("canonical_actions", {}) if index.get("canonical_actions", {}) is Dictionary else {}
	var entry: Dictionary = canonical.get(action, {}) if canonical.get(action, {}) is Dictionary else {}
	if str(entry.get("status", "")) != "resolved":
		return ""
	return str(entry.get("source_animation", ""))

func _find_grounded_fraction(anim: String) -> float:
	var duration := animation_player.get_animation(anim).length
	var best_fraction := 0.0
	var best_clearance := INF
	for i in 21:
		var fraction := float(i) / 20.0
		_seek(anim, duration * fraction)
		await process_frame
		var clearance := INF
		for foot_name in ["foot.l", "foot.r"]:
			var foot_bone := skeleton.find_bone(foot_name)
			if foot_bone >= 0:
				var o := (skeleton.global_transform * skeleton.get_bone_global_pose(foot_bone)).origin
				clearance = minf(clearance, o.y)
		if clearance < best_clearance:
			best_clearance = clearance
			best_fraction = fraction
	return best_fraction

func _seek(anim: String, t: float) -> void:
	animation_player.play(anim)
	animation_player.seek(t, true)

func _add_mount_markers() -> void:
	var colors := {"hand.l": Color(0.95, 0.35, 0.35), "hand.r": Color(0.35, 0.95, 0.55), "spine_02.x": Color(0.35, 0.6, 0.95)}
	for bone_name in colors:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = bone_name
		skeleton.add_child(attachment)
		var sphere := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.075
		mesh.height = 0.15
		sphere.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = colors[bone_name]
		material.emission_enabled = true
		material.emission = colors[bone_name]
		sphere.material_override = material
		attachment.add_child(sphere)
		_mount_marker_nodes.append(attachment)

func _clear_mount_markers() -> void:
	for marker in _mount_marker_nodes:
		if is_instance_valid(marker):
			marker.queue_free()
	_mount_marker_nodes.clear()

var _mount_marker_nodes: Array[Node] = []

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _create_viewport() -> void:
	viewport = SubViewport.new()
	viewport.name = "TASK111CaptureViewport"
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
	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(8.0, 0.04, 8.0)
	ground.mesh = ground_mesh
	ground.position = Vector3(0.0, -0.02, 0.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#465c61")
	ground_material.roughness = 0.92
	ground.material_override = ground_material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(ground)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	light.light_energy = 1.35
	light.shadow_enabled = true
	stage.add_child(light)
	camera = Camera3D.new()
	camera.fov = CAMERA_FOV_DEG
	camera.near = 0.1
	camera.far = 100.0
	stage.add_child(camera)
	camera.global_position = EXPLORATION_CAMERA
	camera.look_at(TARGET, Vector3.UP)
	camera.current = true

func _wait_for_render() -> void:
	await process_frame
	await process_frame

func _capture(slug: String, name: String) -> void:
	var image := viewport.get_texture().get_image()
	var path := VISUAL_ROOT.path_join(slug).path_join(name)
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	image.save_png(global_path)
	screenshots.append(path)
	print("TASK111_CAPTURED %s" % path)

func _read_json(path: String) -> Dictionary:
	var global_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(global_path):
		return {}
	var value = JSON.parse_string(FileAccess.get_file_as_string(global_path))
	return value if value is Dictionary else {}

func _finish(success: bool) -> void:
	quit(0 if success else 1)
