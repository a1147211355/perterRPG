extends SceneTree

const STREAM_MANAGER_SCRIPT := preload("res://scripts/map/world_stream_manager.gd")

func _init() -> void:
	var stream = STREAM_MANAGER_SCRIPT.new()
	var world := {
		"format_version": 2,
		"world": {
			"chunk_size_m": 256.0,
			"streaming": {"load_radius_chunks": 1, "preload_radius_chunks": 2, "unload_radius_chunks": 3, "lod_distances_m": [100.0, 300.0, 600.0]}
		},
		"chunks": [
			_make_chunk("Chunk_0_0", [0, 0], [0.0, 0.0, 0.0]),
			_make_chunk("Chunk_1_0", [1, 0], [256.0, 0.0, 0.0]),
			_make_chunk("Chunk_2_0", [2, 0], [512.0, 0.0, 0.0]),
			_make_chunk("Chunk_4_0", [4, 0], [1024.0, 0.0, 0.0])
		]
	}
	world["chunks"][0]["objects"] = [{"object_id": "near", "position": [4.0, 0.0, 4.0]}, {"object_id": "hidden", "position": [4.0, 0.0, 4.0], "visibility": {"hidden": true}}, {"object_id": "far", "position": [200.0, 0.0, 200.0], "visibility": {"max_view_distance_m": 10.0}}]
	var configured: Dictionary = stream.configure(world)
	_assert_true(bool(configured.get("ok", false)), "stream manager should configure from v2 world")
	var initial: Dictionary = stream.update_focus(Vector3.ZERO)
	_assert_true(stream.get_chunk_state("Chunk_0_0") == "LOADING", "focus chunk should request loading")
	_assert_true(stream.get_chunk_state("Chunk_1_0") == "LOADING", "load radius neighbor should request loading")
	_assert_true(stream.get_chunk_state("Chunk_2_0") == "PRELOADING", "preload radius neighbor should preload")
	_assert_true(stream.get_chunk_state("Chunk_4_0") == "UNLOADED", "far chunk should remain unloaded until it enters the active set")
	stream.mark_chunk_loaded("Chunk_0_0")
	stream.mark_chunk_loaded("Chunk_1_0")
	_assert_true(stream.get_loaded_chunk_keys().size() == 2, "loaded state should be observable")
	var moved: Dictionary = stream.update_focus(Vector3(256.0, 0.0, 0.0))
	_assert_true(stream.get_chunk_state("Chunk_0_0") == "LOADED", "old chunk within unload hysteresis should remain loaded")
	_assert_true(stream.get_chunk_state("Chunk_2_0") == "LOADING", "new focus neighborhood should request load")
	stream.mark_chunk_failed("Chunk_2_0", "STREAM_ASSET_MISSING", "test failure")
	_assert_true(stream.get_chunk_state("Chunk_2_0") == "FAILED", "load failure should be observable")
	_assert_true(stream.get_last_error().get("code", "") == "STREAM_ASSET_MISSING", "failure should preserve stable error code")
	stream.retry_chunk("Chunk_2_0")
	_assert_true(stream.get_chunk_state("Chunk_2_0") == "UNLOADED", "failed chunk should support retry")
	stream.mark_chunk_loaded("Chunk_2_0")
	var visible: Array = stream.get_visible_objects("Chunk_0_0", Vector3.ZERO, 20.0)
	_assert_true(visible.size() == 1 and str(visible[0].get("object_id", "")) == "near", "visibility should filter hidden and distant objects")
	_assert_true(stream.is_chunk_visible("Chunk_0_0", Vector3.ZERO, 20.0), "loaded chunk should be visible near camera")
	var far_move: Dictionary = stream.update_focus(Vector3(1024.0, 0.0, 0.0))
	_assert_true(stream.get_chunk_state("Chunk_0_0") == "UNLOADING", "chunk outside unload radius should request unload")
	_assert_true(stream.select_lod(50.0) == 0 and stream.select_lod(350.0) == 1 and stream.select_lod(900.0) == 2, "LOD distance selection should be stable")
	print("MMORPG_WORLD_EDITOR_STREAMING_TEST_PASS transitions=%d loaded=%d" % [initial["transitions"].size() + moved["transitions"].size() + far_move["transitions"].size(), stream.get_loaded_chunk_keys().size()])
	quit()

func _make_chunk(key: String, coordinate: Array, center: Array) -> Dictionary:
	return {"key": key, "coordinate": coordinate, "center": center, "objects": []}

func _assert_true(value: bool, message: String) -> void:
	if not value:
		push_error("ASSERT FAILED: " + message)
		quit(1)
