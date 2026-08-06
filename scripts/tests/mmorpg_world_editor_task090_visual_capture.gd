extends SceneTree

## TASK_090 visual evidence capture.
##
## The source and all processed LODs use one camera, one light rig, one ground
## plane, one semantic scale and one image size. Runtime images reuse the
## existing TASK_089 entry scene and its actual LOD switcher.

const ENTRY_SCENE_PATH := "res://scenes/generated/validation/runtime/task_089_single_chunk_runtime.tscn"
const SOURCE_GLB_PATH := "res://assets/source/environment/validation/task_076/source_glb/building_tea_house_a_validation_01.glb"
const LOD0_GLB_PATH := "res://Assets_Game/_task090_task089_tea_house_a/building_tea_house_a_validation_01/building_tea_house_a_validation_01_game.glb"
const LOD1_GLB_PATH := "res://Assets_Game/_task090_task089_tea_house_a/building_tea_house_a_validation_01/building_tea_house_a_validation_01_lod1.glb"
const LOD2_GLB_PATH := "res://Assets_Game/_task090_task089_tea_house_a/building_tea_house_a_validation_01/building_tea_house_a_validation_01_lod2.glb"
const METADATA_PATH := "res://Assets_Game/_task090_task089_tea_house_a/building_tea_house_a_validation_01/asset_metadata.json"
const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_090"
const OUTPUT_SIZE := Vector2i(1280, 720)
const SEMANTIC_SCALE := 10.5
const BUILDING_POSITION := Vector3(0.0, 0.0, -2.58051154017449)
const PLAYER_REFERENCE_POSITION := Vector3(0.0, 0.0, 5.0)
const CAMERA_OFFSET := Vector3(14.0, 15.0, 14.0)
const CAMERA_TARGET_OFFSET := Vector3(0.0, 1.2, 0.0)
const CAMERA_FOV_DEG := 35.0
const CAMERA_AZIMUTH_DEG := 45.0
const CAMERA_PITCH_DEG := 35.0

var _viewport: SubViewport
var _direct_stage: Node3D
var _direct_camera: Camera3D
var _overlay: Label
var _entry: Node
var _failed := false
var _material_report: Dictionary = {}
var _screenshots: Array[String] = []
var _runtime_capture_records: Array[Dictionary] = []

func _init() -> void:
	call_deferred("_run_capture")

func _run_capture() -> void:
	var metadata := _read_json(METADATA_PATH)
	if metadata.is_empty():
		_fail("无法读取 TASK_090 active tea house asset_metadata.json。")
		return
	_create_viewport()
	_create_overlay()
	_create_direct_stage()
	for item in [
		{"label": "SOURCE GLB · original", "path": SOURCE_GLB_PATH, "file": "source_model_45deg.png", "lod": "source"},
		{"label": "PROCESSED · LOD0 · preserved source geometry", "path": LOD0_GLB_PATH, "file": "processed_lod0_45deg.png", "lod": "lod0"},
		{"label": "PROCESSED · LOD1", "path": LOD1_GLB_PATH, "file": "processed_lod1_45deg.png", "lod": "lod1"},
		{"label": "PROCESSED · LOD2", "path": LOD2_GLB_PATH, "file": "processed_lod2_45deg.png", "lod": "lod2"},
	]:
		if _failed:
			return
		_capture_direct_model(str(item["path"]), str(item["label"]), str(item["file"]), str(item["lod"]))
		await _wait_for_render()
		_capture_current(str(item["file"]))
		if _failed:
			return
		await _clear_direct_model()

	_direct_stage.queue_free()
	_direct_stage = null
	await process_frame
	var packed := load(ENTRY_SCENE_PATH) as PackedScene
	if packed == null:
		_fail("无法加载 TASK_089 runtime entry scene。")
		return
	_entry = packed.instantiate()
	if _entry == null:
		_fail("TASK_089 runtime entry scene 无法实例化。")
		return
	_viewport.add_child(_entry)
	await _wait_for_render()
	if str(_entry.get_state()) != "READY":
		_fail("Runtime entry 未进入 READY：%s" % str(_entry.get_last_error()))
		return
	for value in _entry.find_children("*", "Label", true, false):
		var runtime_label := value as Label
		if runtime_label != null:
			runtime_label.visible = false
	_overlay.position = Vector2(22.0, 18.0)
	var building: Node3D = _entry.find_asset_node()
	if building == null:
		_fail("Runtime 未找到 active tea house。")
		return

	_set_runtime_position(PLAYER_REFERENCE_POSITION)
	await _wait_for_render()
	_capture_current("runtime_single_chunk_overview_45deg.png")
	_screenshots.append(OUTPUT_ROOT.path_join("runtime_single_chunk_overview_45deg.png"))

	_set_runtime_position(Vector3(0.0, 0.0, 2.2))
	await _wait_for_render()
	_capture_current("runtime_proxy_front_door_45deg.png")
	_screenshots.append(OUTPUT_ROOT.path_join("runtime_proxy_front_door_45deg.png"))

	_set_runtime_position(Vector3(0.0, 0.0, 0.8))
	await _wait_for_render()
	_capture_current("runtime_proxy_steps_45deg.png")
	_screenshots.append(OUTPUT_ROOT.path_join("runtime_proxy_steps_45deg.png"))

	_set_runtime_position(Vector3(6.8, 0.0, 0.2))
	await _wait_for_render()
	_capture_current("runtime_proxy_side_45deg.png")
	_screenshots.append(OUTPUT_ROOT.path_join("runtime_proxy_side_45deg.png"))

	_add_collision_debug(building)
	_set_runtime_position(Vector3(0.0, 0.0, 0.8))
	await _wait_for_render()
	_capture_current("runtime_collision_ground_45deg.png")
	_screenshots.append(OUTPUT_ROOT.path_join("runtime_collision_ground_45deg.png"))

	var report := _build_report(metadata, building)
	_write_json(OUTPUT_ROOT.path_join("visual_acceptance_report.json"), report)
	if _failed:
		return
	print("MMORPG_WORLD_EDITOR_TASK090_VISUAL_CAPTURE_READY output=", OUTPUT_ROOT, " active_lod=", _active_lod_name(building))
	_cleanup()
	quit(0)

func _create_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "TASK090VisualViewport"
	_viewport.size = OUTPUT_SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.world_3d = World3D.new()
	root.add_child(_viewport)

func _create_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "TASK090EvidenceOverlay"
	_overlay = Label.new()
	_overlay.position = Vector2(22.0, 18.0)
	_overlay.add_theme_font_size_override("font_size", 18)
	_overlay.modulate = Color("#fff0c2")
	canvas.add_child(_overlay)
	_viewport.add_child(canvas)

func _create_direct_stage() -> void:
	_direct_stage = Node3D.new()
	_direct_stage.name = "TASK090DirectComparisonStage"
	_viewport.add_child(_direct_stage)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#182330")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d9e3ef")
	environment.ambient_light_energy = 0.75
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_direct_stage.add_child(world_environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	light.light_energy = 1.35
	light.shadow_enabled = true
	_direct_stage.add_child(light)
	var ground := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(64.0, 0.1, 64.0)
	ground.mesh = ground_mesh
	ground.position = Vector3(0.0, -0.05, 0.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#557447")
	ground_material.roughness = 0.9
	ground.material_override = ground_material
	_direct_stage.add_child(ground)
	_direct_camera = Camera3D.new()
	_direct_camera.fov = CAMERA_FOV_DEG
	_direct_camera.near = 0.1
	_direct_camera.far = 200.0
	_direct_stage.add_child(_direct_camera)
	_set_direct_camera()

func _set_direct_camera() -> void:
	_direct_camera.global_position = PLAYER_REFERENCE_POSITION + CAMERA_OFFSET
	_direct_camera.look_at(PLAYER_REFERENCE_POSITION + CAMERA_TARGET_OFFSET, Vector3.UP)
	_direct_camera.current = true

func _capture_direct_model(path: String, label: String, file_name: String, lod_name: String) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		_fail("无法加载 %s 的 PackedScene：%s" % [lod_name, path])
		return
	var instance := packed.instantiate()
	if instance == null:
		_fail("无法实例化 %s：%s" % [lod_name, path])
		return
	_strip_embedded_scene_nodes(instance)
	instance.position = BUILDING_POSITION
	instance.scale = Vector3.ONE * SEMANTIC_SCALE
	instance.set_meta("comparison_lod", lod_name)
	_direct_stage.add_child(instance)
	_overlay.text = label
	_material_report[lod_name] = _inspect_materials(instance)

func _clear_direct_model() -> void:
	for child in _direct_stage.get_children():
		if child is Node3D and child != _direct_camera and not child is WorldEnvironment and not child is DirectionalLight3D and not child is MeshInstance3D:
			child.queue_free()
	await process_frame

func _set_runtime_position(position: Vector3) -> void:
	if _entry == null:
		return
	_entry.set_player_position(position)
	var player := _entry.get_player() as CharacterBody3D
	if player != null:
		player.global_position = position
		player.velocity = Vector3.ZERO
	var actual_lod := _active_lod_name(_entry.find_asset_node())
	_overlay.position = Vector2(22.0, 18.0)
	_overlay.text = "RUNTIME · single Chunk · actual %s · validation proxy 1.55m" % _active_lod_name(_entry.find_asset_node())
	_runtime_capture_records.append({
		"requested_player_position": [position.x, position.y, position.z],
		"actual_player_position": [player.global_position.x, player.global_position.y, player.global_position.z] if player != null else [],
		"camera_position": [_entry.get_camera().global_position.x, _entry.get_camera().global_position.y, _entry.get_camera().global_position.z] if _entry.get_camera() != null else [],
		"actual_lod": actual_lod
	})

func _add_collision_debug(building: Node3D) -> void:
	var debug := MeshInstance3D.new()
	debug.name = "TASK090CollisionDebugBounds"
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.20, 1.0, 0.35, 0.85)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	var size := Vector3(9.26625023782253, 7.60728161036968, 5.16102308034897)
	var center := building.global_position + Vector3(0.0, size.y * 0.5, 0.0)
	var min_corner := center - size * 0.5
	var max_corner := center + size * 0.5
	var corners := [
		Vector3(min_corner.x, min_corner.y, min_corner.z), Vector3(max_corner.x, min_corner.y, min_corner.z),
		Vector3(max_corner.x, min_corner.y, max_corner.z), Vector3(min_corner.x, min_corner.y, max_corner.z),
		Vector3(min_corner.x, max_corner.y, min_corner.z), Vector3(max_corner.x, max_corner.y, min_corner.z),
		Vector3(max_corner.x, max_corner.y, max_corner.z), Vector3(min_corner.x, max_corner.y, max_corner.z)
	]
	for edge in [[0,1],[1,2],[2,3],[3,0],[4,5],[5,6],[6,7],[7,4],[0,4],[1,5],[2,6],[3,7]]:
		mesh.surface_add_vertex(corners[edge[0]])
		mesh.surface_add_vertex(corners[edge[1]])
	mesh.surface_end()
	debug.mesh = mesh
	_entry.add_child(debug)
	_overlay.text = "RUNTIME · collision/ground debug · bounds 9.27×7.61×5.16m · bottom y=0"

func _inspect_materials(root_node: Node) -> Dictionary:
	var materials: Array = []
	var unique: Dictionary = {}
	var mesh_nodes: Array[Node] = []
	if root_node is MeshInstance3D:
		mesh_nodes.append(root_node)
	mesh_nodes.append_array(root_node.find_children("*", "MeshInstance3D", true, false))
	for value in mesh_nodes:
		var mesh_node := value as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		for surface_index in mesh_node.mesh.get_surface_count():
			var material: Material = mesh_node.mesh.surface_get_material(surface_index)
			if material == null:
				material = mesh_node.material_override
			if material == null:
				continue
			var key := str(material.get_instance_id())
			if unique.has(key):
				continue
			unique[key] = true
			var record := {"type": material.get_class(), "material_override": mesh_node.material_override != null}
			if material is StandardMaterial3D:
				var standard := material as StandardMaterial3D
				record["base_color_texture"] = _texture_info(standard.albedo_texture)
				record["normal_texture"] = _texture_info(standard.normal_texture)
				record["roughness_texture"] = _texture_info(standard.roughness_texture)
				record["normal_scale"] = standard.normal_scale
				record["roughness"] = standard.roughness
			materials.append(record)
	return {"material_count": materials.size(), "materials": materials, "mesh_count": mesh_nodes.size()}

func _texture_info(texture: Texture2D) -> Dictionary:
	if texture == null:
		return {"bound": false}
	return {"bound": true, "path": texture.resource_path, "size": [texture.get_width(), texture.get_height()]}

func _active_lod_name(node: Node) -> String:
	var switcher := _find_lod_switcher(node)
	if switcher != null:
		return str(switcher.get_active_lod_name())
	return "unknown"

func _find_lod_switcher(node: Node) -> Node:
	if node == null:
		return null
	if node.has_method("get_active_lod_name"):
		return node
	for child in node.get_children():
		var found := _find_lod_switcher(child)
		if found != null:
			return found
	return null

func _strip_embedded_scene_nodes(node: Node) -> void:
	for child in node.get_children().duplicate():
		if child is Camera3D or child is Light3D:
			child.free()
		else:
			_strip_embedded_scene_nodes(child)

func _capture_current(file_name: String) -> void:
	if _viewport == null:
		return
	var image := _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("Viewport returned an empty image for %s。" % file_name)
		return
	var output_dir := ProjectSettings.globalize_path(OUTPUT_ROOT)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var output_path := OUTPUT_ROOT.path_join(file_name)
	if image.save_png(output_path) != OK:
		_fail("无法保存截图：%s" % output_path)
	if not _screenshots.has(output_path):
		_screenshots.append(output_path)

func _build_report(metadata: Dictionary, building: Node3D) -> Dictionary:
	var lod_value = metadata.get("lod", {})
	var lod: Dictionary = lod_value if lod_value is Dictionary else {}
	var collision_count := building.find_children("*", "CollisionShape3D", true, false).size()
	return {
		"task_id": "TASK_090",
		"status": "waiting_user_acceptance",
		"asset_status": "validation",
		"review_required": true,
		"promotion": "not_performed",
		"asset_id": str(metadata.get("asset_id", "")),
		"camera_profile": {"projection": "perspective", "azimuth_deg": CAMERA_AZIMUTH_DEG, "pitch_deg": CAMERA_PITCH_DEG, "fov_deg": CAMERA_FOV_DEG, "resolution": [OUTPUT_SIZE.x, OUTPUT_SIZE.y], "offset": [CAMERA_OFFSET.x, CAMERA_OFFSET.y, CAMERA_OFFSET.z]},
		"semantic_dimensions_m": {"width": 9.26625023782253, "height": 7.60728161036968, "depth": 5.16102308034897, "door_clear_height": 2.25, "scale": SEMANTIC_SCALE},
		"person_proxy": {"reference_height_m": 1.55, "collision_height_m": 1.55, "collision_radius_m": 0.28, "formal_character": false},
		"runtime": {"active_lod_at_report_time": _active_lod_name(building), "collision_shape_count": collision_count, "building_position": [building.global_position.x, building.global_position.y, building.global_position.z]},
		"runtime_capture_records": _runtime_capture_records,
		"lod": lod,
		"material_binding": _material_report,
		"screenshots": _screenshots,
		"manual_visual_acceptance_required": true,
		"notes": ["source and processed LOD comparison uses the same camera, distance, light, ground and semantic scale", "LOD0/LOD1/LOD2 currently preserve source geometry because the prior simplifier visibly damaged the model; a quality-validated LOD reduction is still pending", "runtime_capture_records.actual_lod records the LOD actually active for each runtime screenshot", "tea_house_b is rejected and is not in this catalog"]
	}

func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var value = JSON.parse_string(file.get_as_text())
	file.close()
	return value if value is Dictionary else {}

func _write_json(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("无法写入视觉报告：%s" % path)
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()

func _wait_for_render() -> void:
	for _index in range(8):
		await process_frame

func _cleanup() -> void:
	if is_instance_valid(_viewport):
		_viewport.queue_free()

func _fail(message: String) -> void:
	if _failed:
		return
	_failed = true
	push_error("TASK090_VISUAL_CAPTURE_FAIL: " + message)
	_cleanup()
	quit(1)
