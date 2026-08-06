extends SceneTree

## Phase 7 vegetation painter and MultiMesh data regression test.

const PAINTER_SCRIPT := preload("res://addons/mmorpg_world_editor/vegetation/vegetation_painter.gd")
const STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/save_system/world_data_store.gd")
const TEST_SCENE_PATH := "user://mmorpg_world_editor_vegetation_test.tscn"
const TEST_JSON_PATH := "user://mmorpg_world_editor_vegetation_test.json"

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var painter = PAINTER_SCRIPT.new()
	var tree_asset := {
		"path": "res://Assets_Game/_task084_task076/vegetation_bamboo_cluster_a_validation_01/vegetation_bamboo_cluster_a_validation_01_game.tscn",
		"name": "Tree_A",
		"asset_id": "test.tree",
		"category": "Trees"
	}
	var base_parameters := {
		"chunk_coordinate": [0, 0],
		"chunk_size_m": 256.0,
		"density": 0.02,
		"max_instances": 10000,
		"seed": 12345,
		"random_rotation": true,
		"random_scale": true,
		"scale_variation": 0.2
	}
	var first: Dictionary = painter.paint(base_parameters, tree_asset, [])
	if not bool(first.get("ok", false)) or int(first.get("instance_count", 0)) != 200:
		_fail("base vegetation count is incorrect")
		return
	var second: Dictionary = painter.paint(base_parameters, tree_asset, [])
	var first_object: Dictionary = first.get("object", {})
	var second_object: Dictionary = second.get("object", {})
	if JSON.stringify(first_object.get("instance_transforms", [])) != JSON.stringify(second_object.get("instance_transforms", [])):
		_fail("same seed did not produce deterministic vegetation")
		return
	if str(first_object.get("kind", "")) != "vegetation_multimesh" or int(first_object.get("instance_count", 0)) != 200:
		_fail("vegetation object record is incomplete")
		return

	var blocked_parameters: Dictionary = base_parameters.duplicate(true)
	blocked_parameters["density"] = 0.01
	blocked_parameters["road_reduction_factor"] = 0.0
	var full_chunk_road := {
		"kind": "primitive",
		"primitive_type": "road",
		"position": [0.0, 0.0, 0.0],
		"rotation": [0.0, 0.0, 0.0],
		"dimensions": [256.0, 0.08, 256.0]
	}
	var blocked: Dictionary = painter.paint(blocked_parameters, tree_asset, [full_chunk_road])
	if not bool(blocked.get("ok", false)) or int(blocked.get("instance_count", -1)) != 0:
		_fail("road exclusion rule did not block vegetation")
		return

	var maximum_parameters: Dictionary = base_parameters.duplicate(true)
	maximum_parameters["density"] = 1.0
	var maximum: Dictionary = painter.paint(maximum_parameters, tree_asset, [])
	if not bool(maximum.get("ok", false)) or int(maximum.get("instance_count", 0)) != 10000:
		_fail("vegetation painter did not support 10000 instances")
		return

	var store = STORE_SCRIPT.new()
	var save_result: Dictionary = store.save_world("vegetation_test", [first_object], TEST_SCENE_PATH, TEST_JSON_PATH)
	if not bool(save_result.get("ok", false)):
		_fail("vegetation MultiMesh scene save failed: " + str(save_result.get("message", "unknown")))
		return
	var packed_scene := ResourceLoader.load(TEST_SCENE_PATH, "PackedScene") as PackedScene
	if packed_scene == null:
		_fail("saved vegetation scene could not be loaded")
		return
	var scene_root := packed_scene.instantiate()
	var multimesh_nodes: Array[Node] = scene_root.find_children("*", "MultiMeshInstance3D", true, false)
	if multimesh_nodes.is_empty() or (multimesh_nodes[0] as MultiMeshInstance3D).multimesh.instance_count != 200:
		_fail("saved vegetation scene did not restore MultiMesh instances")
		return
	scene_root.free()
	_cleanup()

	print("MMORPG_WORLD_EDITOR_VEGETATION_TEST_PASS instances=", int(maximum.get("instance_count", 0)))
	quit(0)

func _fail(message: String) -> void:
	push_error("MMORPG_WORLD_EDITOR_VEGETATION_TEST_FAIL: " + message)
	_cleanup()
	quit(1)

func _cleanup() -> void:
	for path in [TEST_SCENE_PATH, TEST_JSON_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
