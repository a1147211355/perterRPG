extends SceneTree

## Phase 4 persistence regression test.

const STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/save_system/world_data_store.gd")
const TEST_ASSET := "res://addons/mmorpg_world_editor/save_system/test_asset.tscn"
const TEST_SCENE_PATH := "user://mmorpg_world_editor_phase4_test.tscn"
const TEST_JSON_PATH := "user://mmorpg_world_editor_phase4_test.json"
const TEST_LOG_PATH := "user://mmorpg_world_editor_phase4_test.log"

func _init() -> void:
	_checkpoint("init")
	call_deferred("_run_test")

func _run_test() -> void:
	_checkpoint("run")
	var store = STORE_SCRIPT.new()
	_checkpoint("store_created")
	var save_result: Dictionary = store.save_world(
		"phase4_headless_test",
		[{
			"asset": "save_system/test_asset",
			"asset_path": TEST_ASSET,
			"asset_id": "test.asset.node3d",
			"asset_name": "MMORPGWorldEditorTestAsset",
			"category": "Trees",
			"position": [5.0, 0.0, -2.0],
			"rotation": [0.0, 35.0, 0.0],
			"scale": [1.25, 1.25, 1.25]
		}],
		TEST_SCENE_PATH,
		TEST_JSON_PATH
	)
	_checkpoint("save_returned")
	if not bool(save_result.get("ok", false)):
		_fail("save failed: %s" % str(save_result.get("message", "unknown")))
		return

	var load_result: Dictionary = store.load_world_json(TEST_JSON_PATH)
	_checkpoint("json_loaded")
	if not bool(load_result.get("ok", false)) or load_result.get("objects", []).size() != 1:
		_fail("JSON reload failed")
		return
	var object_data: Dictionary = load_result["objects"][0]
	if str(object_data.get("asset_path", "")) != TEST_ASSET:
		_fail("JSON did not preserve asset_path")
		return
	if object_data.get("position", []).size() != 3 or absf(float(object_data["position"][0]) - 5.0) > 0.001:
		_fail("JSON did not preserve transform")
		return

	var packed_scene := ResourceLoader.load(TEST_SCENE_PATH, "PackedScene") as PackedScene
	_checkpoint("scene_loaded")
	if packed_scene == null:
		_fail("saved Godot scene could not be loaded")
		return
	packed_scene = null
	var scene_file := FileAccess.open(TEST_SCENE_PATH, FileAccess.READ)
	if scene_file == null:
		_fail("saved Godot scene file could not be read")
		return
	var scene_text := scene_file.get_as_text()
	scene_file.close()
	if not scene_text.contains("instance=ExtResource") or not scene_text.contains(TEST_ASSET):
		_fail("saved scene did not preserve PackedScene instance reference")
		return

	print("MMORPG_WORLD_EDITOR_SAVE_TEST_PASS objects=1")
	_checkpoint("pass")
	store = null
	_cleanup()
	quit(0)

func _fail(message: String) -> void:
	push_error("MMORPG_WORLD_EDITOR_SAVE_TEST_FAIL: " + message)
	_cleanup()
	quit(1)

func _cleanup() -> void:
	for path in [TEST_SCENE_PATH, TEST_JSON_PATH]:
		var absolute_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute_path)

func _checkpoint(label: String) -> void:
	var log_file := FileAccess.open(TEST_LOG_PATH, FileAccess.WRITE if label == "init" else FileAccess.READ_WRITE)
	if log_file == null:
		return
	if label != "init":
		log_file.seek_end()
		log_file.store_line(label)
	log_file.close()
