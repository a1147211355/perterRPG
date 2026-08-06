extends SceneTree

const PREFAB_REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/prefab/prefab_registry.gd")
const GAMEPLAY_LAYER_SCRIPT := preload("res://addons/mmorpg_world_editor/gameplay/gameplay_layer.gd")

func _init() -> void:
	var prefab_registry = PREFAB_REGISTRY_SCRIPT.new()
	var prefab_result: Dictionary = prefab_registry.build_registry([{
		"prefab_id": "village.house.small",
		"name": "小型民居",
		"kind": "building",
		"scene_path": "res://Assets/Buildings/VillageHouseSmall.tscn",
		"bounds_m": [8.0, 5.0, 7.0],
		"components": {
			"model": {"asset_id": "building.village_house_small", "path": "res://Assets/Buildings/VillageHouseSmall.glb"},
			"collision": [{"id": "body", "shape": "box", "size": [8.0, 5.0, 7.0]}],
			"navigation": {"enabled": true, "region_id": "village_house_nav"},
			"npc_spawn_points": [{"id": "shopkeeper", "position": [0.0, 0.0, 1.5]}],
			"interaction_points": [{"id": "door", "position": [0.0, 0.0, 3.5], "interaction_type": "enter"}],
			"decoration_slots": [{"id": "front_lantern", "socket": "front_lantern"}],
			"logic_templates": [{"id": "house_enter", "template_id": "enter_building"}]
		},
		"connectors": [{"id": "road.front", "type": "road", "tags": ["village"]}]
	}])
	_assert_true(bool(prefab_result.get("ok", false)), "prefab registry should accept a complete building")
	_assert_true(prefab_result["records"].size() == 1, "prefab registry should normalize one blueprint")
	var blueprint: Dictionary = prefab_result["records"][0]
	_assert_true(blueprint["components"]["collision"].size() == 1, "collision component should be retained")
	var instance_result: Dictionary = prefab_registry.create_instance(
		"village.house.small",
		"prefab.house.001",
		{"position": [12.0, 0.0, 8.0], "rotation": [0.0, 1.57, 0.0], "scale": [1.0, 1.0, 1.0]},
		"Chunk_0_0",
		{"door_state": "open"}
	)
	_assert_true(bool(instance_result.get("ok", false)), "prefab instance should be serializable")
	var instance: Dictionary = instance_result["instance"]
	var instance_validation: Dictionary = prefab_registry.validate_instance(instance, prefab_result)
	_assert_true(bool(instance_validation.get("ok", false)), "prefab instance should reference registry")
	var expanded: Dictionary = prefab_registry.expand_blueprint(blueprint, instance["overrides"])
	_assert_true(int(expanded.get("mesh_copy_count", -1)) == 0, "prefab expansion must not copy meshes")
	var invalid_prefab: Dictionary = prefab_registry.build_registry([{
		"prefab_id": "invalid.house",
		"kind": "building",
		"scene_path": "res://invalid.tscn",
		"components": {"model": "res://invalid.glb"}
	}])
	_assert_true(not bool(invalid_prefab.get("ok", true)), "building without collision should fail")
	_assert_true(_has_code(invalid_prefab.get("errors", []), "PREFAB_COLLISION_MISSING"), "missing collision should have stable code")

	var gameplay = GAMEPLAY_LAYER_SCRIPT.new()
	var gameplay_result: Dictionary = gameplay.build_layer([
		{"gameplay_id": "npc.shopkeeper", "kind": "npc_spawn", "chunk_key": "Chunk_0_0", "position": [12.0, 0.0, 10.0], "prefab_id": "village.house.small", "properties": {"npc_id": "npc.shopkeeper"}},
		{"gameplay_id": "interaction.house_door", "kind": "interaction_point", "chunk_key": "Chunk_0_0", "position": [12.0, 0.0, 11.0], "object_id": "prefab.house.001", "properties": {"interaction_type": "enter"}},
		{"gameplay_id": "teleport.sanhe_market", "kind": "teleport_point", "chunk_key": "Chunk_0_0", "position": [0.0, 0.0, 0.0], "properties": {"target_map_id": "map.chapter01.sanhe_market"}},
		{"gameplay_id": "spawn.forest", "kind": "monster_spawn_area", "chunk_key": "Chunk_0_0", "shape": "circle", "position": [40.0, 0.0, 40.0], "radius": 18.0, "properties": {"spawn_table_id": "forest_beast"}},
		{"gameplay_id": "trigger.bridge", "kind": "trigger_area", "chunk_key": "Chunk_0_0", "shape": "box", "position": [20.0, 0.0, 20.0], "size": [6.0, 3.0, 4.0]},
		{"gameplay_id": "nav.village", "kind": "navigation_area", "chunk_key": "Chunk_0_0", "shape": "polygon", "points": [[-4.0, 0.0, -4.0], [4.0, 0.0, -4.0], [4.0, 0.0, 4.0], [-4.0, 0.0, 4.0]]},
		{"gameplay_id": "water.river", "kind": "water_area", "chunk_key": "Chunk_0_0", "shape": "box", "position": [60.0, 0.0, 60.0], "size": [10.0, 2.0, 60.0]}
	], ["village.house.small"], ["prefab.house.001"])
	_assert_true(bool(gameplay_result.get("ok", false)), "gameplay layer should accept valid point and region records")
	_assert_true(gameplay_result["by_kind"].size() == 7, "gameplay layer should index all seven kinds")
	_assert_true(gameplay_result["by_chunk"]["Chunk_0_0"].size() == 7, "gameplay layer should index by chunk")
	var invalid_gameplay: Dictionary = gameplay.build_layer([{
		"gameplay_id": "teleport.invalid",
		"kind": "teleport_point",
		"chunk_key": "Chunk_0_0",
		"position": [0.0, 0.0, 0.0],
		"properties": {"target_gameplay_id": "teleport.missing"}
	}])
	_assert_true(not bool(invalid_gameplay.get("ok", true)), "missing teleport target should fail")
	_assert_true(_has_code(invalid_gameplay.get("errors", []), "GAMEPLAY_TELEPORT_TARGET_MISSING"), "missing teleport target should have stable code")
	print("MMORPG_WORLD_EDITOR_PREFAB_GAMEPLAY_TEST_PASS prefabs=%d gameplay=%d" % [prefab_result["records"].size(), gameplay_result["records"].size()])
	quit()

func _assert_true(value: bool, message: String) -> void:
	if not value:
		push_error("ASSERT FAILED: " + message)
		quit(1)

func _has_code(issues: Array, code: String) -> bool:
	for issue in issues:
		if issue is Dictionary and str(issue.get("code", "")) == code:
			return true
	return false
