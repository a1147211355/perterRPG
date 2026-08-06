extends SceneTree

## TASK_092 fixed-device performance evidence. The 120k model is explicitly a
## rejected visual candidate and is never promoted to Catalog or WorldData.

const OUTPUT_PATH := "res://data/world_editor/asset_processor/TASK_092_performance_report.json"
const OUTPUT_SIZE := Vector2i(1280, 720)
const ASSETS := [
	{"id": "task090_preserved", "path": "res://Assets_Game/_task090_task089_tea_house_a/building_tea_house_a_validation_01/building_tea_house_a_validation_01_game.glb", "triangles": 999522, "accepted": true},
	{"id": "task092_rejected_120k", "path": "res://data/world_editor/asset_processor/TASK_092_candidates/tea_house_lod0_120000.glb", "triangles": 120000, "accepted": false},
]
const INSTANCE_COUNTS := [1, 10, 50]

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var results: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_create_stage()
	for asset in ASSETS:
		var load_start := Time.get_ticks_usec()
		var packed := load(str(asset.path)) as PackedScene
		var load_ms := (Time.get_ticks_usec() - load_start) / 1000.0
		if packed == null:
			_fail("unable to load benchmark asset: %s" % str(asset.path))
			return
		for count_value in INSTANCE_COUNTS:
			var count := int(count_value)
			var holder := Node3D.new()
			stage.add_child(holder)
			var instantiate_start := Time.get_ticks_usec()
			for index in range(count):
				var instance := packed.instantiate() as Node3D
				if instance == null:
					_fail("unable to instantiate %s" % str(asset.id))
					return
				var column: int = index % 10
				var row: int = index / 10
				instance.position = Vector3((column - 4.5) * 12.0, 0.0, (row - 2.0) * 9.0)
				instance.scale = Vector3.ONE * 10.5
				holder.add_child(instance)
			var instantiate_ms := (Time.get_ticks_usec() - instantiate_start) / 1000.0
			var frame_start := Time.get_ticks_usec()
			for _frame in range(12):
				await process_frame
			var measured_frame_ms := (Time.get_ticks_usec() - frame_start) / 12000.0
			results.append({
				"asset_id": asset.id,
				"path": asset.path,
				"visual_candidate_accepted": asset.accepted,
				"instances": count,
				"load_ms_first_observed": load_ms,
				"instantiate_ms": instantiate_ms,
				"measured_average_frame_ms_12_frames": measured_frame_ms,
				"declared_triangles_per_instance": asset.triangles,
				"declared_triangles_total": int(asset.triangles) * count,
				"fps_monitor": Performance.get_monitor(Performance.TIME_FPS),
				"process_seconds_monitor": Performance.get_monitor(Performance.TIME_PROCESS),
				"draw_calls_monitor": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				"primitives_monitor": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				"render_video_memory_bytes": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
				"render_texture_memory_bytes": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
				"render_buffer_memory_bytes": Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED),
			})
			holder.queue_free()
			for _frame in range(4):
				await process_frame
	_write_report()
	print("MMORPG_WORLD_EDITOR_TASK092_PERFORMANCE_READY output=", OUTPUT_PATH)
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
	environment.ambient_light_energy = 0.6
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	stage.add_child(world_environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	light.shadow_enabled = true
	stage.add_child(light)
	camera = Camera3D.new()
	camera.fov = 35.0
	camera.far = 400.0
	stage.add_child(camera)
	camera.global_position = Vector3(70.0, 85.0, 90.0)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.current = true

func _write_report() -> void:
	var file := FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if file == null:
		_fail("unable to write performance report")
		return
	file.store_string(JSON.stringify({
		"task_id": "TASK_092",
		"device": {"renderer": RenderingServer.get_video_adapter_name(), "api": RenderingServer.get_video_adapter_api_version(), "resolution": [1280, 720]},
		"results": results,
		"notes": [
			"TASK_092 120k numbers are diagnostic only because the candidate failed the visual gate.",
			"GPU/VRAM values are reported from Godot Performance monitors when available; zero means not_available on this renderer.",
			"Declared triangles are deterministic mesh evidence; runtime monitor primitives are renderer-observed values.",
		],
	}, "\t") + "\n")
	file.close()

func _fail(message: String) -> void:
	push_error("TASK092_PERFORMANCE_FAIL: " + message)
	quit(1)
