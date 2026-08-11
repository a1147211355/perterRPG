extends SceneTree

## Phase 5 rule-generation and primitive-road persistence regression test.

const GENERATOR_SCRIPT := preload("res://addons/mmorpg_world_editor/generator/world_generator.gd")
const STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/save_system/world_data_store.gd")
const TEST_SCENE_PATH := "user://mmorpg_world_editor_generator_test.tscn"
const TEST_JSON_PATH := "user://mmorpg_world_editor_generator_test.json"

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var generator = GENERATOR_SCRIPT.new()
	var assets: Array = [
		{"path": "res://tmp/test_assets/3d/village/houses/CN_Village_Building_Residence_A.glb", "name": "Residence_A", "asset_id": "test.building", "category": "Buildings", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/village/nature/CN_Village_Nature_Tree_A.glb", "name": "Tree_A", "asset_id": "test.tree", "category": "Trees", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/village/props/CN_Village_Prop_Lantern_A.glb", "name": "Lantern_A", "asset_id": "test.prop", "category": "Props", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/characters/player/CN_Player_Warrior_Brute_A.glb", "name": "NPC_A", "asset_id": "test.npc", "category": "NPC", "status": "confirmed"}
	]
	var parameters := {
		"map_type": "Chinese Village",
		"map_size_m": 256.0,
		"building_count": 20,
		"tree_density": 0.5,
		"seed": 12345
	}
	var result: Dictionary = generator.generate(parameters, assets)
	if not bool(result.get("ok", false)):
		_fail("generator returned failure")
		return
	var counts: Dictionary = result.get("counts", {})
	if int(counts.get("roads", 0)) < 1 or int(counts.get("buildings", 0)) != 20:
		_fail("road/building counts are incorrect")
		return
	if int(counts.get("trees", 0)) <= 0 or int(counts.get("npcs", 0)) <= 0:
		_fail("tree/NPC generation did not produce objects")
		return
	var objects: Array = result.get("objects", [])
	var roads: Array = []
	var buildings: Array = []
	for value in objects:
		if not value is Dictionary:
			continue
		var object_data: Dictionary = value
		if str(object_data.get("kind", "asset")) == "primitive":
			roads.append(object_data)
		elif str(object_data.get("generator_role", "")) == "building":
			buildings.append(object_data)
	for building in buildings:
		if _distance_to_roads(_position_from_record(building), roads) > 8.5:
			_fail("building is too far from a road")
			return
	var first_run := JSON.stringify(objects)
	var second_result: Dictionary = generator.generate(parameters, assets)
	if first_run != JSON.stringify(second_result.get("objects", [])):
		_fail("same seed did not produce deterministic output")
		return

	var store = STORE_SCRIPT.new()
	var road_records: Array = []
	for road in roads:
		road_records.append(road)
	var save_result: Dictionary = store.save_world("generator_test", road_records, TEST_SCENE_PATH, TEST_JSON_PATH)
	if not bool(save_result.get("ok", false)):
		_fail("generated primitive roads could not be saved")
		return
	var load_result: Dictionary = store.load_world_json(TEST_JSON_PATH)
	if not bool(load_result.get("ok", false)) or load_result.get("objects", []).size() != roads.size():
		_fail("generated primitive roads could not be reloaded")
		return
	print("MMORPG_WORLD_EDITOR_GENERATOR_TEST_PASS counts=", counts)
	_cleanup()
	quit(0)

func _position_from_record(record: Dictionary) -> Vector2:
	var values = record.get("position", [0.0, 0.0, 0.0])
	return Vector2(float(values[0]), float(values[2]))

func _distance_to_roads(point: Vector2, roads: Array) -> float:
	var closest := INF
	for value in roads:
		var road: Dictionary = value
		var road_position := _position_from_record(road)
		var dimensions = road.get("dimensions", [1.0, 0.08, 1.0])
		var rotation_degrees: float = float(road.get("rotation", [0.0, 0.0, 0.0])[1])
		var local_point := (point - road_position).rotated(-deg_to_rad(rotation_degrees))
		var half_length: float = float(dimensions[0]) * 0.5
		var half_width: float = float(dimensions[2]) * 0.5
		var outside_x: float = maxf(absf(local_point.x) - half_length, 0.0)
		var outside_y: float = maxf(absf(local_point.y) - half_width, 0.0)
		closest = minf(closest, Vector2(outside_x, outside_y).length())
	return closest

func _cleanup() -> void:
	for path in [TEST_SCENE_PATH, TEST_JSON_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _fail(message: String) -> void:
	push_error("MMORPG_WORLD_EDITOR_GENERATOR_TEST_FAIL: " + message)
	_cleanup()
	quit(1)
