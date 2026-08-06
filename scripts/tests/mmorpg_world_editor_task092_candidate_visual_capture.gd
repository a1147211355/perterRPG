extends SceneTree

## TASK_092 candidate-only visual capture. It does not touch active Catalog or WorldData.

const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_092/candidates"
const OUTPUT_SIZE := Vector2i(1280, 720)
const SEMANTIC_SCALE := 10.5
const BUILDING_POSITION := Vector3(0.0, 0.0, -2.58051154017449)
const PLAYER_REFERENCE_POSITION := Vector3(0.0, 0.0, 5.0)
const CAMERA_OFFSET := Vector3(14.0, 15.0, 14.0)
const CAMERA_TARGET_OFFSET := Vector3(0.0, 1.2, 0.0)
const CAMERA_FOV_DEG := 35.0

const MODELS := [
	{"id": "source", "path": "res://assets/source/environment/validation/task_076/source_glb/building_tea_house_a_validation_01.glb"},
	{"id": "task090", "path": "res://Assets_Game/_task090_task089_tea_house_a/building_tea_house_a_validation_01/building_tea_house_a_validation_01_game.glb"},
	{"id": "lod0_60000", "path": "res://data/world_editor/asset_processor/TASK_092_candidates/tea_house_lod0_60000.glb"},
	{"id": "lod0_80000", "path": "res://data/world_editor/asset_processor/TASK_092_candidates/tea_house_lod0_80000.glb"},
	{"id": "lod0_100000", "path": "res://data/world_editor/asset_processor/TASK_092_candidates/tea_house_lod0_100000.glb"},
	{"id": "lod0_120000", "path": "res://data/world_editor/asset_processor/TASK_092_candidates/tea_house_lod0_120000.glb"},
	{"id": "lod0_60000_normals", "path": "res://data/world_editor/asset_processor/TASK_092_candidates/tea_house_lod0_60000_normals.glb"},
]

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var overlay: Label
var records: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_create_stage()
	var selector := OS.get_environment("TASK092_CANDIDATE_ID")
	for model in MODELS:
		if not selector.is_empty() and str(model.id) != selector:
			continue
		var packed := load(str(model.path)) as PackedScene
		if packed == null:
			_fail("unable to load candidate: %s" % str(model.path))
			return
		var instance := packed.instantiate() as Node3D
		if instance == null:
			_fail("unable to instantiate candidate: %s" % str(model.path))
			return
		_strip_cameras_and_lights(instance)
		instance.position = BUILDING_POSITION
		instance.scale = Vector3.ONE * SEMANTIC_SCALE
		stage.add_child(instance)
		overlay.text = "TASK_092 | same TASK_090 camera | %s" % str(model.id)
		for _frame in range(10):
			await process_frame
		var file_name := "%s_45deg.png" % str(model.id)
		var image := viewport.get_texture().get_image()
		var output_path := OUTPUT_ROOT.path_join(file_name)
		var project_dir := DirAccess.open("res://")
		if project_dir == null or project_dir.make_dir_recursive("data/world_editor/asset_processor/visual/TASK_092/candidates") != OK:
			_fail("unable to create candidate screenshot directory")
			return
		if image == null or image.is_empty() or image.save_png(output_path) != OK:
			_fail("unable to save screenshot: %s" % output_path)
			return
		records.append({"id": model.id, "path": model.path, "screenshot": output_path, "materials": _inspect_materials(instance)})
		instance.queue_free()
		await process_frame
	_write_report()
	print("MMORPG_WORLD_EDITOR_TASK092_CANDIDATE_VISUAL_READY output=", OUTPUT_ROOT)
	quit(0)

func _create_stage() -> void:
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
	environment.ambient_light_energy = 0.75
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
	ground_mesh.size = Vector3(64.0, 0.1, 64.0)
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
	camera.far = 200.0
	stage.add_child(camera)
	camera.global_position = PLAYER_REFERENCE_POSITION + CAMERA_OFFSET
	camera.look_at(PLAYER_REFERENCE_POSITION + CAMERA_TARGET_OFFSET, Vector3.UP)
	camera.current = true
	var canvas := CanvasLayer.new()
	overlay = Label.new()
	overlay.position = Vector2(22.0, 18.0)
	overlay.add_theme_font_size_override("font_size", 18)
	overlay.modulate = Color("#fff0c2")
	canvas.add_child(overlay)
	viewport.add_child(canvas)

func _inspect_materials(node: Node) -> Dictionary:
	var mesh_nodes := node.find_children("*", "MeshInstance3D", true, false)
	var material_count := 0
	var bindings: Array[Dictionary] = []
	for value in mesh_nodes:
		var mesh_node := value as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		for surface in mesh_node.mesh.get_surface_count():
			var material := mesh_node.mesh.surface_get_material(surface) as StandardMaterial3D
			if material == null:
				continue
			material_count += 1
			bindings.append({
				"base_color": material.albedo_texture != null,
				"normal": material.normal_texture != null,
				"roughness": material.roughness_texture != null,
			})
	return {"mesh_count": mesh_nodes.size(), "material_count": material_count, "bindings": bindings}

func _strip_cameras_and_lights(node: Node) -> void:
	for child in node.get_children().duplicate():
		if child is Camera3D or child is Light3D:
			child.free()
		else:
			_strip_cameras_and_lights(child)

func _write_report() -> void:
	var path := OUTPUT_ROOT.path_join("candidate_visual_report.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("unable to write report: %s" % path)
		return
	file.store_string(JSON.stringify({
		"task_id": "TASK_092",
		"stage": "candidate_selection",
		"camera": {"resolution": [1280, 720], "fov_deg": 35.0, "offset": [14.0, 15.0, 14.0], "semantic_scale": 10.5},
		"records": records,
		"manual_review_required": true,
	}, "\t") + "\n")
	file.close()

func _fail(message: String) -> void:
	push_error("TASK092_CANDIDATE_VISUAL_FAIL: " + message)
	quit(1)
