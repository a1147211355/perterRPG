extends SceneTree

## TASK_089 visual evidence capture.
##
## Captures the actual single-Chunk validation scene rather than rebuilding a
## parallel preview. The asset remains validation/review_required.

const ENTRY_SCENE_PATH := "res://scenes/generated/validation/runtime/task_089_single_chunk_runtime.tscn"
const OUTPUT_ROOT := "res://data/world_editor/asset_processor/visual/TASK_089"
const OUTPUT_SIZE := Vector2i(1280, 720)
const CAMERA_FOV_DEG := 35.0
const CAMERA_AZIMUTH_DEG := 45.0
const CAMERA_PITCH_DEG := 35.0

var _viewport: SubViewport
var _entry: Node
var _failed := false

func _init() -> void:
	call_deferred("_run_capture")

func _run_capture() -> void:
	var packed := load(ENTRY_SCENE_PATH) as PackedScene
	if packed == null:
		_fail("无法加载 TASK_089 validation scene。")
		return

	_viewport = SubViewport.new()
	_viewport.name = "TASK089VisualViewport"
	_viewport.size = OUTPUT_SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.world_3d = World3D.new()
	root.add_child(_viewport)
	_entry = packed.instantiate()
	_viewport.add_child(_entry)
	await _wait_for_render()
	if str(_entry.get_state()) != "READY":
		_fail("TASK_089 runtime entry failed: %s" % str(_entry.get_last_error()))
		return

	var building: Node3D = _entry.find_asset_node()
	if building == null:
		_fail("TASK_089 runtime building was not found for visual capture.")
		return

	_entry.set_player_position(Vector3(0.0, 0.0, 5.0))
	await _wait_for_render()
	_capture_image("runtime_start_45deg.png")
	if _failed:
		return

	_entry.set_player_position(Vector3(6.8, 0.0, 0.2))
	await _wait_for_render()
	_capture_image("runtime_side_collision_45deg.png")
	if _failed:
		return

	_entry.set_player_position(Vector3(0.0, 0.0, 3.4))
	await _wait_for_render()
	_capture_image("runtime_entrance_45deg.png")
	if _failed:
		return

	_write_manifest(building)
	if _failed:
		return
	print("MMORPG_WORLD_EDITOR_TASK089_VISUAL_CAPTURE_PASS asset_id=", _entry.get_asset_id(), " output=", OUTPUT_ROOT)
	_cleanup()
	quit(0)

func _capture_image(file_name: String) -> void:
	var image := _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		_fail("Viewport returned an empty image for %s." % file_name)
		return
	var output_dir := ProjectSettings.globalize_path(OUTPUT_ROOT)
	DirAccess.make_dir_recursive_absolute(output_dir)
	var output_path := OUTPUT_ROOT.path_join(file_name)
	var save_error := image.save_png(output_path)
	if save_error != OK:
		_fail("Unable to save screenshot %s: %s" % [output_path, save_error])

func _write_manifest(building: Node3D) -> void:
	var asset_record: Dictionary = _entry.get_asset_record()
	var lod_value = asset_record.get("lod", {})
	var lod: Dictionary = lod_value if lod_value is Dictionary else {}
	var manifest := {
		"task_id": "TASK_089",
		"asset_id": str(_entry.get_asset_id()),
		"world_data": "res://WorldData/chapter01/sanhe_market",
		"catalog": "res://data/world_editor/asset_database.json",
		"entry_scene": ENTRY_SCENE_PATH,
		"chunk_key": "Chunk_0_0",
		"schema_version": 2,
		"seed": 20260802,
		"resolution": [OUTPUT_SIZE.x, OUTPUT_SIZE.y],
		"camera_profile": {
			"projection": "perspective",
			"horizontal_azimuth_deg": CAMERA_AZIMUTH_DEG,
			"downward_pitch_deg": CAMERA_PITCH_DEG,
			"fov_deg": CAMERA_FOV_DEG,
			"follow": true,
			"free_rotation": false
		},
		"runtime": {
			"state": str(_entry.get_state()),
			"asset_status": str(asset_record.get("status", "")),
			"review_required": bool(asset_record.get("review_required", true)),
			"material_status": asset_record.get("material_status", {}),
			"import_status": asset_record.get("import_status", {}),
			"standard_scale": float(asset_record.get("standard_scale", 1.0)),
			"runtime_scene_path": str(asset_record.get("runtime_scene_path", "")),
			"lod_paths": lod.get("paths", {}),
			"collision_node_count": building.find_children("*", "CollisionShape3D", true, false).size()
		},
		"screenshots": [
			OUTPUT_ROOT.path_join("runtime_start_45deg.png"),
			OUTPUT_ROOT.path_join("runtime_side_collision_45deg.png"),
			OUTPUT_ROOT.path_join("runtime_entrance_45deg.png")
		],
		"manual_review_required": true,
		"promotion": "not_performed"
	}
	var path := OUTPUT_ROOT.path_join("capture_manifest.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("Unable to write capture manifest %s." % path)
		return
	file.store_string(JSON.stringify(manifest, "\t") + "\n")
	file.close()

func _wait_for_render() -> void:
	for _index in range(6):
		await process_frame

func _cleanup() -> void:
	if is_instance_valid(_viewport):
		_viewport.queue_free()

func _fail(message: String) -> void:
	if _failed:
		return
	_failed = true
	push_error("TASK089_VISUAL_CAPTURE_FAIL: " + message)
	_cleanup()
	quit(1)
