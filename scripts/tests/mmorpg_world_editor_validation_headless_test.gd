extends SceneTree

const ASSET_REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd")
const PREFAB_REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/prefab/prefab_registry.gd")
const VALIDATOR_SCRIPT := preload("res://addons/mmorpg_world_editor/validation/world_validator.gd")

func _init() -> void:
	var asset_registry = ASSET_REGISTRY_SCRIPT.new()
	var assets: Dictionary = asset_registry.build_registry([
		{"asset_id": "tree.bamboo", "path": "res://Assets/Trees/Bamboo.glb", "category": "Trees", "dimensions_m": [2.0, 5.0, 2.0], "world_editor": {"kind": "vegetation", "placement": {"clearance_m": 0.5}, "cost": {"triangle_estimate": 1200, "draw_call_estimate": 2}}},
		{"asset_id": "rock.stone", "path": "res://Assets/Rocks/Stone.glb", "category": "Rocks", "dimensions_m": [3.0, 2.0, 3.0], "world_editor": {"kind": "prop", "cost": {"triangle_estimate": 800, "draw_call_estimate": 1}}}
	])
	var prefab_registry = PREFAB_REGISTRY_SCRIPT.new()
	var prefabs: Dictionary = prefab_registry.build_registry([{
		"prefab_id": "village.house.small",
		"kind": "building",
		"scene_path": "res://Assets/Buildings/VillageHouseSmall.tscn",
		"bounds_m": [8.0, 5.0, 7.0],
		"components": {"model": "res://Assets/Buildings/VillageHouseSmall.glb", "collision": [{"id": "body", "shape": "box"}]},
		"connectors": [{"id": "road.front", "type": "road", "required": true}]
	}])
	var world := {
		"map_id": "validation_fixture",
		"world": {"chunk_size_m": 256.0},
		"chunks": [{
			"key": "Chunk_0_0",
			"coordinate": [0, 0],
			"objects": [
				{"object_id": "house.001", "kind": "prefab", "prefab_id": "village.house.small", "chunk_key": "Chunk_0_0", "transform": {"position": [0.0, 0.0, 0.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}},
				{"object_id": "tree.floating", "kind": "asset", "asset_id": "tree.bamboo", "chunk_key": "Chunk_0_0", "transform": {"position": [20.0, 4.0, 20.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}},
				{"object_id": "rock.overlap", "kind": "asset", "asset_id": "rock.stone", "chunk_key": "Chunk_0_0", "transform": {"position": [20.0, 0.0, 20.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}},
				{"object_id": "rock.overlap.2", "kind": "asset", "asset_id": "rock.stone", "chunk_key": "Chunk_0_0", "transform": {"position": [20.0, 0.0, 20.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}},
				{"object_id": "missing.asset", "kind": "asset", "asset_id": "asset.missing", "chunk_key": "Chunk_0_0", "transform": {"position": [30.0, 0.0, 30.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}},
				{"object_id": "wrong.chunk", "kind": "asset", "asset_id": "tree.bamboo", "chunk_key": "Chunk_0_0", "transform": {"position": [300.0, 0.0, 0.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}}
			]
		}],
		"gameplay": {
			"points": [{"gameplay_id": "teleport.bad", "kind": "teleport_point", "chunk_key": "Chunk_0_0", "position": [0.0, 0.0, 0.0], "properties": {"target_gameplay_id": "teleport.missing"}}],
			"regions": [
				{"gameplay_id": "nav.a", "kind": "navigation_area", "chunk_key": "Chunk_0_0", "shape": "box", "position": [0.0, 0.0, 0.0], "size": [10.0, 2.0, 10.0]},
				{"gameplay_id": "nav.b", "kind": "navigation_area", "chunk_key": "Chunk_0_0", "shape": "box", "position": [40.0, 0.0, 40.0], "size": [10.0, 2.0, 10.0]}
			],
			"links": []
		}
	}
	var validator = VALIDATOR_SCRIPT.new()
	var report: Dictionary = validator.validate_world(world, {
		"asset_registry": assets,
		"prefab_registry": prefabs,
		"surface_heights": {"house.001": 0.0, "tree.floating": 0.0, "rock.overlap": 0.0, "rock.overlap.2": 0.0, "missing.asset": 0.0, "wrong.chunk": 0.0},
		"budgets": {"max_objects": 4}
	})
	_assert_true(not bool(report.get("ok", true)), "invalid fixture should fail validation")
	for code in ["ASSET_MISSING", "OBJECT_FLOATING", "PLACEMENT_OVERLAP", "CHUNK_BOUNDARY", "GAMEPLAY_TELEPORT_TARGET_MISSING", "PATH_DISCONNECTED", "PERFORMANCE_BUDGET"]:
		_assert_true(_has_code(report.get("errors", []), code), "report should contain " + code)
	for issue in report.get("errors", []):
		_assert_true(issue is Dictionary and issue.has("code") and issue.has("severity") and issue.has("object_id") and issue.has("chunk_key") and issue.has("fix_hint"), "every issue should have standard fields")
	var valid_world := {"map_id": "valid", "world": {"chunk_size_m": 256.0}, "chunks": [{"key": "Chunk_0_0", "coordinate": [0, 0], "objects": []}], "gameplay": {"points": [], "regions": []}}
	var valid_report: Dictionary = validator.validate_world(valid_world, {})
	_assert_true(bool(valid_report.get("ok", false)), "empty valid world should pass")
	print("MMORPG_WORLD_EDITOR_VALIDATION_TEST_PASS errors=%d warnings=%d" % [report["counts"]["errors"], report["counts"]["warnings"]])
	quit()

func _has_code(issues: Array, code: String) -> bool:
	for issue in issues:
		if issue is Dictionary and str(issue.get("code", "")) == code:
			return true
	return false

func _assert_true(value: bool, message: String) -> void:
	if not value:
		push_error("ASSERT FAILED: " + message)
		quit(1)
