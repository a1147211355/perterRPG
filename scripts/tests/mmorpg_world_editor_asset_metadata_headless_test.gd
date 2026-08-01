extends SceneTree

## Asset metadata registry and placement solver regression test.

const REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd")
const SOLVER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/placement_solver.gd")

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var registry = REGISTRY_SCRIPT.new()
	var records: Array = [
		{
			"asset_id": "asset.test.house",
			"name": "TestHouse",
			"category": "building",
			"path": "res://assets/test_house.tscn",
			"dimensions_m": [10.0, 6.0, 8.0],
			"world_editor": {
				"kind": "building",
				"suitable_zones": ["settlement"],
				"placement": {"max_slope_deg": 10.0, "clearance_m": 1.0},
				"connectors": [{"id": "door", "type": "door", "position": [0.0, 0.0, 4.0], "forward": [0.0, 0.0, 1.0], "tags": ["player_access"]}]
			}
		},
		{
			"asset_id": "asset.test.tree",
			"name": "TestTree",
			"category": "nature",
			"path": "res://assets/test_tree.tscn",
			"dimensions_m": [4.0, 8.0, 4.0]
		}
	]
	var build_result: Dictionary = registry.build_registry(records)
	if not bool(build_result.get("ok", false)) or build_result.get("records", []).size() != 2:
		_fail("asset registry could not normalize records")
		return
	var house: Dictionary = build_result["by_id"]["asset.test.house"]
	if str(house.get("kind", "")) != "building" or house.get("connectors", []).size() != 1:
		_fail("building metadata did not preserve kind/connectors")
		return
	if build_result.get("warnings", []).size() != 1:
		_fail("legacy tree metadata warning was not recorded")
		return

	var duplicate_result: Dictionary = registry.build_registry([records[0], records[0]])
	if bool(duplicate_result.get("ok", true)) or not _contains_error(duplicate_result.get("errors", []), "ASSET_ID_DUPLICATE"):
		_fail("duplicate asset ID was not rejected")
		return

	var solver = SOLVER_SCRIPT.new()
	var snapped: Dictionary = solver.snap_to_ground(house, {"position": [4.0, 2.0, 5.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}, 1.25)
	if not bool(snapped.get("ok", false)) or not is_equal_approx(float(snapped["transform"]["position"][1]), 1.25):
		_fail("ground snap did not set the expected surface height")
		return

	var valid_candidate: Dictionary = solver.validate_candidate(house, {"position": [4.0, 1.25, 5.0], "scale": [1.0, 1.0, 1.0]}, {
		"surface_height_m": 1.25,
		"slope_deg": 5.0,
		"zone_tags": ["settlement"],
		"occupied": []
	})
	if not bool(valid_candidate.get("ok", false)):
		_fail("valid placement was rejected: %s" % str(valid_candidate.get("errors", [])))
		return
	var invalid_slope: Dictionary = solver.validate_candidate(house, {"position": [4.0, 1.25, 5.0]}, {"surface_height_m": 1.25, "slope_deg": 25.0, "zone_tags": ["settlement"], "occupied": []})
	if bool(invalid_slope.get("ok", true)) or not _contains_error(invalid_slope.get("errors", []), "PLACEMENT_SLOPE_EXCEEDED"):
		_fail("slope rule did not reject invalid placement")
		return
	var invalid_overlap: Dictionary = solver.validate_candidate(house, {"position": [4.0, 1.25, 5.0]}, {"surface_height_m": 1.25, "slope_deg": 5.0, "zone_tags": ["settlement"], "occupied": [{"object_id": "existing.house", "position": [4.0, 0.0, 5.0], "dimensions_m": [10.0, 6.0, 8.0], "scale": [1.0, 1.0, 1.0]}]})
	if bool(invalid_overlap.get("ok", true)) or not _contains_error(invalid_overlap.get("errors", []), "PLACEMENT_OVERLAP"):
		_fail("overlap rule did not reject invalid placement")
		return

	var connector_match: Dictionary = solver.find_connector_match(house["connectors"][0], [{"id": "road.door", "type": "door", "position": [4.0, 0.0, 9.0], "tags": ["player_access"]}], [4.0, 0.0, 5.0], 0.1)
	if not bool(connector_match.get("ok", false)) or str(connector_match["match"].get("target_id", "")) != "road.door":
		_fail("connector matching failed")
		return

	print("MMORPG_WORLD_EDITOR_ASSET_METADATA_TEST_PASS records=", build_result["records"].size(), " warnings=", build_result["warnings"].size())
	quit(0)

func _contains_error(errors, code: String) -> bool:
	if not errors is Array:
		return false
	for value in errors:
		if value is Dictionary and str(value.get("code", "")) == code:
			return true
	return false

func _fail(message: String) -> void:
	push_error("MMORPG_WORLD_EDITOR_ASSET_METADATA_TEST_FAIL: " + message)
	quit(1)
