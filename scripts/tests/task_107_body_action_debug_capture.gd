extends SceneTree

const BODY_PATH := "res://Assets_Game\character\art.validation.chapter01.human_body_base/human_body_base_source/human_body_base_source_game.glb"
const MODEL_SCALE := Vector3(0.667849, 1.480772, 1.657873)
const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_107/body_action_debug"
const OUTPUT_SIZE := Vector2i(960, 540)

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	viewport = SubViewport.new()
	viewport.size = OUTPUT_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_3d = World3D.new()
	root.add_child(viewport)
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
	camera.fov = 35.0
	camera.near = 0.1
	camera.far = 100.0
	stage.add_child(camera)
	camera.global_position = Vector3(2.2, 2.95, 2.2)
	camera.look_at(Vector3(0.0, 0.85, 0.0), Vector3.UP)
	camera.current = true
	var packed := load(BODY_PATH) as PackedScene
	var model := packed.instantiate() as Node3D
	model.scale = MODEL_SCALE
	stage.add_child(model)
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var output_dir := ProjectSettings.globalize_path(OUTPUT_ROOT)
	DirAccess.make_dir_recursive_absolute(output_dir)
	for requested in ["idle_Slot", "walk_Slot", "attack_Slot", "cast_Slot", "death_Slot"]:
		if not _has_animation(player, requested):
			continue
		player.play(requested)
		player.seek(0.35, true)
		for _index in range(8):
			await process_frame
		var image := viewport.get_texture().get_image()
		image.save_png(OUTPUT_ROOT.path_join("body_%s.png" % requested.trim_suffix("_Slot")))
	print("TASK107_BODY_ACTION_DEBUG_READY output=%s" % OUTPUT_ROOT)
	quit(0)

func _has_animation(player: AnimationPlayer, name: String) -> bool:
	for library_name in player.get_animation_library_list():
		var library := player.get_animation_library(library_name)
		if library != null and library.has_animation(name):
			return true
	return false
