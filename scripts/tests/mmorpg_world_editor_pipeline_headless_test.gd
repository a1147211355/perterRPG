extends SceneTree

const TERRAIN_DATA_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_data.gd")
const TERRAIN_BRUSH_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_brush_engine.gd")
const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/pipeline/world_editor_pipeline.gd")

func _init() -> void:
	var pipeline = PIPELINE_SCRIPT.new()
	var assets: Dictionary = pipeline.register_assets([{"asset_id": "tree.bamboo", "path": "res://Assets/Trees/Bamboo.glb", "category": "Trees", "dimensions_m": [2.0, 5.0, 2.0]}])
	_assert_true(bool(assets.get("ok", false)), "pipeline should register assets")
	var prefabs: Dictionary = pipeline.register_prefabs([{
		"prefab_id": "village.house.small",
		"kind": "building",
		"scene_path": "res://Assets/Buildings/VillageHouseSmall.tscn",
		"bounds_m": [8.0, 5.0, 7.0],
		"components": {"model": "res://Assets/Buildings/VillageHouseSmall.glb", "collision": [{"id": "body", "shape": "box"}]}
	}])
	_assert_true(bool(prefabs.get("ok", false)), "pipeline should register prefabs")
	var terrain := TERRAIN_DATA_SCRIPT.new().create_chunk("Chunk_0_0", 9, 2.0)
	var brush_result: Dictionary = TERRAIN_BRUSH_SCRIPT.new().apply_height_brush(terrain, {"center": [8.0, 8.0], "radius_m": 6.0, "strength_m": 2.0, "operation": "raise"})
	_assert_true(bool(brush_result.get("ok", false)), "terrain should be editable before pipeline assembly")
	terrain = brush_result["terrain"]
	var rule_set := {
		"rule_set_id": "pipeline.village",
		"seed": 777,
		"terrain": {"generator": "rolling_village"},
		"operations": [
			{"op": "emit_prefab", "id_prefix": "house", "count": 1, "position": [0.0, 0.0, 0.0], "template": {"kind": "prefab", "prefab_id": "village.house.small"}},
			{"op": "emit_gameplay", "id_prefix": "npc", "count": 1, "position": [0.0, 0.0, 2.0], "template": {"kind": "npc_spawn", "chunk_key": "Chunk_0_0", "properties": {"npc_id": "npc.villager"}}}
		]
	}
	var build: Dictionary = pipeline.build_world_data("pipeline_fixture", terrain, [], [], rule_set)
	_assert_true(bool(build.get("ok", false)), "pipeline should assemble v2 world data")
	var world: Dictionary = build["data"]
	_assert_true(int(world.get("format_version", 0)) == 2, "pipeline output should be WorldData v2")
	_assert_true(world["chunks"].size() == 1 and world["chunks"][0]["objects"].size() == 1, "pipeline should partition generated object into chunk")
	_assert_true(world["gameplay"]["points"].size() == 1, "pipeline should place generated gameplay point")
	var report: Dictionary = pipeline.validate_world_data(world, {"budgets": {"max_objects": 10}})
	_assert_true(bool(report.get("ok", false)), "assembled pipeline world should pass validation")
	var json_result: Dictionary = pipeline.to_json_string(world)
	_assert_true(bool(json_result.get("ok", false)), "assembled world should serialize to JSON")
	var parsed = JSON.parse_string(str(json_result["json"]))
	_assert_true(parsed is Dictionary, "serialized world should parse as object")
	var roundtrip_report: Dictionary = pipeline.validate_world_data(parsed, {"budgets": {"max_objects": 10}})
	_assert_true(bool(roundtrip_report.get("ok", false)), "JSON roundtrip should remain valid")
	var stream_result: Dictionary = pipeline.create_stream_manager(world)
	_assert_true(bool(stream_result.get("ok", false)), "pipeline should expose runtime stream manager")
	var stream = stream_result["manager"]
	stream.update_focus(Vector3.ZERO)
	_assert_true(stream.get_chunk_state("Chunk_0_0") == "LOADING", "stream manager should request generated chunk")
	print("MMORPG_WORLD_EDITOR_PIPELINE_TEST_PASS chunks=%d objects=%d gameplay=%d" % [world["chunks"].size(), world["chunks"][0]["objects"].size(), world["gameplay"]["points"].size()])
	quit()

func _assert_true(value: bool, message: String) -> void:
	if not value:
		push_error("ASSERT FAILED: " + message)
		quit(1)
