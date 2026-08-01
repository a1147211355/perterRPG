extends SceneTree

const RUNTIME_SCRIPT := preload("res://scripts/map/world_stream_runtime.gd")

func _init() -> void:
	var runtime = RUNTIME_SCRIPT.new()
	root.add_child(runtime)
	var world := {
		"format_version": 2,
		"world": {"chunk_size_m": 256.0, "streaming": {"load_radius_chunks": 0, "preload_radius_chunks": 1, "unload_radius_chunks": 1, "lod_distances_m": [100.0, 300.0, 600.0]}},
		"chunks": [
			{"key": "Chunk_0_0", "coordinate": [0, 0], "center": [0.0, 0.0, 0.0], "objects": [{"object_id": "road.001", "kind": "primitive", "chunk_key": "Chunk_0_0", "dimensions": [8.0, 0.1, 3.0], "transform": {"position": [0.0, 0.0, 0.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}}]},
			{"key": "Chunk_2_0", "coordinate": [2, 0], "center": [512.0, 0.0, 0.0], "objects": []}
		]
	}
	var configured: Dictionary = runtime.configure(world)
	_assert_true(bool(configured.get("ok", false)), "runtime stream adapter should configure")
	var first: Dictionary = runtime.set_focus_position(Vector3.ZERO)
	_assert_true(bool(first.get("ok", false)), "runtime focus should produce a stream plan")
	_assert_true(runtime.get_chunk_node("Chunk_0_0") != null, "load transition should instantiate a chunk node")
	_assert_true(runtime.get_chunk_node("Chunk_0_0").get_child_count() == 1, "primitive object should be instantiated in chunk node")
	_assert_true(runtime.get_stream_manager().get_chunk_state("Chunk_0_0") == "LOADED", "loaded node should update manager state")
	var far: Dictionary = runtime.set_focus_position(Vector3(1024.0, 0.0, 0.0))
	_assert_true(runtime.get_chunk_node("Chunk_0_0") == null, "unload transition should remove chunk node")
	_assert_true(runtime.get_stream_manager().get_chunk_state("Chunk_0_0") == "UNLOADED", "unloaded node should update manager state")
	print("MMORPG_WORLD_EDITOR_STREAM_RUNTIME_TEST_PASS loaded=%d" % runtime.get_loaded_chunk_keys().size())
	runtime.queue_free()
	quit()

func _assert_true(value: bool, message: String) -> void:
	if not value:
		push_error("ASSERT FAILED: " + message)
		quit(1)
