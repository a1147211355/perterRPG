extends SceneTree

## Phase 6 World Map / Chunk data-layer regression test.

const WORLD_MAP_SCRIPT := preload("res://addons/mmorpg_world_editor/world_map/world_map_manager.gd")

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var manager = WORLD_MAP_SCRIPT.new()
	var objects: Array = [
		{"asset": "Props/Center", "position": [0.0, 0.0, 0.0]},
		{"asset": "Props/East", "position": [140.0, 0.0, 0.0]},
		{"asset": "Props/West", "position": [-140.0, 0.0, 0.0]},
		{"asset": "Props/North", "position": [0.0, 0.0, 140.0]}
	]
	var partition: Dictionary = manager.partition_world(objects)
	if int(partition.get("chunk_count", 0)) != 4:
		_fail("expected four chunks after partition")
		return
	var center: Dictionary = manager.get_chunk("Chunk_0_0")
	if int(center.get("object_count", 0)) != 1:
		_fail("center chunk object count is incorrect")
		return
	var bounds: Array = center.get("bounds_min", [])
	if bounds.size() < 3 or not is_equal_approx(float(bounds[0]), -128.0) or not is_equal_approx(float(bounds[2]), -128.0):
		_fail("chunk bounds are not centered on world origin")
		return
	if str(manager.world_to_chunk_key(Vector3(140.0, 0.0, 0.0))) != "Chunk_1_0":
		_fail("world-to-chunk mapping is incorrect")
		return

	var unload_result: Dictionary = manager.unload_chunk("Chunk_1_0")
	if not bool(unload_result.get("ok", false)) or manager.is_chunk_loaded("Chunk_1_0"):
		_fail("chunk unload failed")
		return
	if manager.get_chunk_objects("Chunk_1_0").size() != 1:
		_fail("unloaded chunk lost its object records")
		return
	var load_result: Dictionary = manager.load_chunk("Chunk_1_0")
	if not bool(load_result.get("ok", false)) or not manager.is_chunk_loaded("Chunk_1_0"):
		_fail("chunk load failed")
		return

	var create_result: Dictionary = manager.create_chunk(Vector2i(2, 3), true)
	if not bool(create_result.get("ok", false)) or manager.get_chunk("Chunk_2_3").get("object_count", -1) != 0:
		_fail("empty chunk creation failed")
		return
	var duplicate_result: Dictionary = manager.create_chunk(Vector2i(2, 3), true)
	if bool(duplicate_result.get("ok", true)):
		_fail("duplicate chunk creation was not rejected")
		return
	if not manager.mark_chunk_edited("Chunk_0_0") or not bool(manager.get_chunk("Chunk_0_0").get("edited", false)):
		_fail("chunk edit state was not retained")
		return

	var map_data: Dictionary = manager.build_world_map_data("chunk_test")
	if map_data.get("chunks", []).size() != 5 or map_data.get("objects", []).size() != 4:
		_fail("world map serialization snapshot is incorrect")
		return
	var restored = WORLD_MAP_SCRIPT.new()
	var restore_result: Dictionary = restored.load_world_map_data(map_data)
	if int(restore_result.get("chunk_count", 0)) != 5 or restored.get_chunk_objects("Chunk_1_0").size() != 1:
		_fail("world map load snapshot did not restore chunks")
		return

	print("MMORPG_WORLD_EDITOR_CHUNK_TEST_PASS chunks=", int(map_data.get("chunks", []).size()), " objects=", int(map_data.get("objects", []).size()))
	quit(0)

func _fail(message: String) -> void:
	push_error("MMORPG_WORLD_EDITOR_CHUNK_TEST_FAIL: " + message)
	quit(1)
