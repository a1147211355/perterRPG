extends SceneTree

## Design-JSON-driven generator (TASK_135+) + Rocks/Effects regression test.
## Scenarios:
##   A: real design JSON + synthetic assets (hints match 2 landmarks)
##   B: real design JSON + zero assets (structure still generated, placeholders)
##   C: in-memory design variants (grid fallback / short golden / bad references)
##   D: generic mode rocks/effects placement

const DESIGN_PATH := "res://data/world_editor/maps/map.chapter01.sanhe_market.design.json"
const GENERATOR_SCRIPT := preload("res://addons/mmorpg_world_editor/generator/world_generator.gd")

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var design: Dictionary = _read_design(DESIGN_PATH)
	if design.is_empty():
		_fail("design JSON could not be read")
		return
	_scenario_a(design)
	_scenario_b(design)
	_scenario_c(design)
	_scenario_d()
	_scenario_e()
	_scenario_f(design)
	print("MMORPG_WORLD_EDITOR_DESIGN_MODE_TEST_PASS")
	quit(0)

func _synthetic_assets() -> Array:
	return [
		{"path": "res://tmp/test_assets/3d/village/houses/TASK_ENV_medical_tent_a.glb", "name": "MedicalTent", "asset_id": "env.medical_tent", "category": "Buildings", "status": "confirmed", "ground_offset_m": 0.35},
		{"path": "res://tmp/test_assets/3d/village/houses/TASK_ENV_market_stall_a.glb", "name": "MarketStall", "asset_id": "env.market_stall", "category": "Buildings", "status": "confirmed", "ground_offset_m": 0.4},
		{"path": "res://tmp/test_assets/3d/village/nature/TASK_ENV_broadleaf_tree_a.glb", "name": "BroadleafTree", "asset_id": "env.tree", "category": "Trees", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/village/props/TASK_ENV_bench_a.glb", "name": "Bench", "asset_id": "env.bench", "category": "Props", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/characters/npc/npc.villager_a.glb", "name": "Villager", "asset_id": "npc.villager", "category": "NPC", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/village/rocks/TASK_ENV_waste_rock_a.glb", "name": "WasteRock", "asset_id": "env.rock", "category": "Rocks", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/village/vfx/TASK_ENV_brazier_fire_a.glb", "name": "BrazierFire", "asset_id": "env.fire", "category": "Effects", "status": "confirmed"}
	]

func _scenario_a(design: Dictionary) -> void:
	var generator = GENERATOR_SCRIPT.new()
	var parameters := {"design_path": DESIGN_PATH, "building_count": 30, "tree_density": 1.0, "rock_density": 1.0, "effect_density": 1.0, "seed": 20260730}
	var result: Dictionary = generator.generate(parameters, _synthetic_assets())
	if not bool(result.get("ok", false)):
		_fail("A: generation failed: " + str(result.get("errors", [])))
		return
	var counts: Dictionary = result.get("counts", {})
	if int(counts.get("roads", 0)) != 5:
		_fail("A: expected 5 golden-path roads, got %d" % int(counts.get("roads", 0)))
		return
	if int(counts.get("zones", 0)) != 6:
		_fail("A: expected 6 zones, got %d" % int(counts.get("zones", 0)))
		return
	if int(counts.get("landmarks", 0)) != 8:
		_fail("A: expected 8 landmark placements, got %d" % int(counts.get("landmarks", 0)))
		return
	if int(counts.get("placeholders", 0)) != 6:
		_fail("A: expected 6 landmark placeholders, got %d" % int(counts.get("placeholders", 0)))
		return
	if int(counts.get("spawns", 0)) != 1 or int(counts.get("exits", 0)) != 3:
		_fail("A: expected 1 spawn and 3 exits, got %d/%d" % [int(counts.get("spawns", 0)), int(counts.get("exits", 0))])
		return
	if int(counts.get("buildings", 0)) < 25:
		_fail("A: expected >=25 buildings, got %d" % int(counts.get("buildings", 0)))
		return
	if int(counts.get("trees", 0)) <= 0 or int(counts.get("rocks", 0)) <= 0 or int(counts.get("effects", 0)) <= 0 or int(counts.get("npcs", 0)) <= 0:
		_fail("A: trees/rocks/effects/npcs must all be > 0, got %s" % str(counts))
		return
	var spawn: Dictionary = _find_primitive(result.get("objects", []), "spawn")
	if spawn.is_empty():
		_fail("A: spawn primitive missing")
		return
	var spawn_pos := _position3(spawn)
	if not _approx(spawn_pos.x, -60.0, 0.5) or not _approx(spawn_pos.z, -60.0, 0.5):
		_fail("A: spawn position expected ~[-60,0,-60], got %s" % str(spawn_pos))
		return
	var first_road: Dictionary = _find_primitive(result.get("objects", []), "road")
	var graph = first_road.get("road_graph", {})
	if int(graph.get("nodes", []).size()) != 7 or int(graph.get("edges", []).size()) != 6:
		_fail("A: road graph expected 7 nodes/6 edges, got %d/%d" % [int(graph.get("nodes", []).size()), int(graph.get("edges", []).size())])
		return
	var roads := _find_all_primitive(result.get("objects", []), "road")
	for road in roads:
		if str(road.get("object_id", "")) == "":
			_fail("A: road object missing object_id")
			return
	if not _buildings_inside_zones(result.get("objects", []), design):
		_fail("A: some building is outside every zone rect")
		return
	# ground snap：建筑与真实地标对象的 y 必须等于各自资产的 ground_offset_m
	for value in result.get("objects", []):
		if not value is Dictionary:
			continue
		var object: Dictionary = value
		var role: String = str(object.get("generator_role", ""))
		var pos := _position3(object)
		if role == "building":
			var expected_building_y: float = 0.35 if str(object.get("asset_id", "")) == "env.medical_tent" else 0.4
			if not _approx(pos.y, expected_building_y, 0.01):
				_fail("A: building y expected ~%.2f (ground_offset_m), got %.3f" % [expected_building_y, pos.y])
				return
		elif role == "landmark":
			var expected_landmark_y: float = 0.35 if str(object.get("asset_id", "")) == "env.medical_tent" else 0.4
			if not _approx(pos.y, expected_landmark_y, 0.01):
				_fail("A: landmark y expected ~%.2f (ground_offset_m), got %.3f" % [expected_landmark_y, pos.y])
				return
	var validation: Dictionary = result.get("validation", {})
	if not bool(validation.get("ok", false)):
		_fail("A: world validation failed: " + str(validation.get("errors", [])))
		return
	if int(validation.get("counts", {}).get("errors", -1)) != 0:
		_fail("A: world validation reported errors: " + str(validation.get("errors", [])))
		return
	var world: Dictionary = result.get("world", {})
	if not world.has("environment") or not world.has("asset_catalog_path"):
		_fail("A: world missing environment/asset_catalog_path")
		return
	if world.get("zones", []).size() != 6:
		_fail("A: world.zones size expected 6")
		return
	var second: Dictionary = generator.generate(parameters, _synthetic_assets())
	if JSON.stringify(second.get("objects", [])) != JSON.stringify(result.get("objects", [])):
		_fail("A: same seed produced different output")
		return

func _scenario_b(design: Dictionary) -> void:
	var generator = GENERATOR_SCRIPT.new()
	var parameters := {"design_path": DESIGN_PATH, "building_count": 30, "seed": 20260730}
	var result: Dictionary = generator.generate(parameters, [])
	if not bool(result.get("ok", false)):
		_fail("B: zero-asset generation must still succeed: " + str(result.get("errors", [])))
		return
	var counts: Dictionary = result.get("counts", {})
	if int(counts.get("buildings", 0)) != 0 or int(counts.get("placeholders", 0)) != 8:
		_fail("B: expected 0 buildings and 8 placeholders, got %s" % str(counts))
		return
	if int(counts.get("roads", 0)) != 5 or int(counts.get("spawns", 0)) != 1 or int(counts.get("exits", 0)) != 3:
		_fail("B: structure (roads/spawn/exits) must exist without assets: %s" % str(counts))
		return
	var found_missing := false
	for warning in result.get("warnings", []):
		if str(warning).contains("LANDMARK_ASSET_MISSING"):
			found_missing = true
			break
	if not found_missing:
		_fail("B: expected LANDMARK_ASSET_MISSING warning")
		return
	var validation: Dictionary = result.get("validation", {})
	if not bool(validation.get("ok", false)):
		_fail("B: world validation failed: " + str(validation.get("errors", [])))
		return

func _scenario_c(design: Dictionary) -> void:
	var generator = GENERATOR_SCRIPT.new()
	# C1: 无 position_m → 3x2 网格回退
	var variant1: Dictionary = design.duplicate(true)
	for zone in variant1.get("zones", []):
		if zone is Dictionary:
			zone.erase("position_m")
	var result1: Dictionary = generator.generate({"design": variant1, "building_count": 10, "seed": 123}, _synthetic_assets())
	if not bool(result1.get("ok", false)):
		_fail("C1: generation failed: " + str(result1.get("errors", [])))
		return
	var zones1: Array = result1.get("zones", [])
	if zones1.is_empty():
		_fail("C1: zones missing")
		return
	var spawn_zone_center: Array = zones1[0].get("center", [])
	if not _approx(float(spawn_zone_center[0]), -53.33, 0.5) or not _approx(float(spawn_zone_center[2]), -53.33, 0.5):
		_fail("C1: grid fallback spawn_safe center expected ~[-53.33,0,-53.33], got %s" % str(spawn_zone_center))
		return
	# C2: golden 短于 2 → 无道路 + warning
	var variant2: Dictionary = design.duplicate(true)
	variant2["critical_path"] = {"golden": ["spawn_safe"]}
	var result2: Dictionary = generator.generate({"design": variant2, "building_count": 10, "seed": 123}, _synthetic_assets())
	if not bool(result2.get("ok", false)):
		_fail("C2: short golden path must not fail generation")
		return
	if int(result2.get("counts", {}).get("roads", -1)) != 0:
		_fail("C2: expected 0 roads for short golden path")
		return
	if not _warnings_contain(result2.get("warnings", []), "DESIGN_GOLDEN_PATH_SHORT"):
		_fail("C2: expected DESIGN_GOLDEN_PATH_SHORT warning")
		return
	# C3: golden 引用未知 zone → 失败
	var variant3: Dictionary = design.duplicate(true)
	variant3["critical_path"] = {"golden": ["spawn_safe", "unknown_zone"]}
	var result3: Dictionary = generator.generate({"design": variant3, "building_count": 10, "seed": 123}, _synthetic_assets())
	if bool(result3.get("ok", false)) or not _errors_contain(result3.get("errors", []), "DESIGN_REFERENCE_UNKNOWN"):
		_fail("C3: unknown golden zone must fail with DESIGN_REFERENCE_UNKNOWN")
		return
	# C4: 地标引用未知 zone → 失败
	var variant4: Dictionary = design.duplicate(true)
	var landmarks4: Array = variant4.get("landmarks", [])
	landmarks4[0]["location_zone"] = "ghost_zone"
	var result4: Dictionary = generator.generate({"design": variant4, "building_count": 10, "seed": 123}, _synthetic_assets())
	if bool(result4.get("ok", false)) or not _errors_contain(result4.get("errors", []), "DESIGN_REFERENCE_UNKNOWN"):
		_fail("C4: landmark referencing unknown zone must fail")
		return

func _scenario_d() -> void:
	var generator = GENERATOR_SCRIPT.new()
	var assets: Array = [
		{"path": "res://tmp/test_assets/3d/village/houses/CN_Village_Building_Residence_A.glb", "name": "Residence_A", "asset_id": "test.building", "category": "Buildings", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/village/nature/CN_Village_Nature_Tree_A.glb", "name": "Tree_A", "asset_id": "test.tree", "category": "Trees", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/village/rocks/CN_Village_Rock_A.glb", "name": "Rock_A", "asset_id": "test.rock", "category": "Rocks", "status": "confirmed"},
		{"path": "res://tmp/test_assets/3d/village/vfx/CN_Village_FX_Lantern_Glow_A.glb", "name": "FX_A", "asset_id": "test.effect", "category": "Effects", "status": "confirmed"}
	]
	var parameters := {"map_type": "Chinese Village", "map_size_m": 256.0, "building_count": 20, "tree_density": 0.5, "rock_density": 1.0, "effect_density": 1.0, "seed": 12345}
	var result: Dictionary = generator.generate(parameters, assets)
	if not bool(result.get("ok", false)):
		_fail("D: generation failed: " + str(result.get("errors", [])))
		return
	var counts: Dictionary = result.get("counts", {})
	if int(counts.get("rocks", 0)) <= 0 or int(counts.get("effects", 0)) <= 0:
		_fail("D: rocks/effects must be > 0 with density 1.0: %s" % str(counts))
		return
	var roles: Dictionary = {}
	for value in result.get("objects", []):
		if not value is Dictionary:
			continue
		roles[str(value.get("generator_role", ""))] = true
	if not roles.has("rock") or not roles.has("effect"):
		_fail("D: object roles must include rock and effect: %s" % str(roles.keys()))
		return
	var default_params := {"map_type": "Chinese Village", "map_size_m": 256.0, "building_count": 20, "tree_density": 0.5, "seed": 12345}
	var default_result: Dictionary = generator.generate(default_params, assets)
	if int(default_result.get("counts", {}).get("rocks", 0)) <= 0:
		_fail("D: default rock_density must produce some rocks when assets exist")
		return
	var rerun: Dictionary = generator.generate(parameters, assets)
	if JSON.stringify(rerun.get("objects", [])) != JSON.stringify(result.get("objects", [])):
		_fail("D: same seed produced different output")
		return

func _scenario_f(design: Dictionary) -> void:
	# 验收门禁：未验收（status != confirmed）资产被过滤；allow_validation_preview 放行
	var generator = GENERATOR_SCRIPT.new()
	var unconfirmed_assets: Array = _synthetic_assets()
	for value in unconfirmed_assets:
		if value is Dictionary:
			value.erase("status")
	var gated: Dictionary = generator.generate({"design_path": DESIGN_PATH, "building_count": 10, "seed": 777}, unconfirmed_assets)
	if not bool(gated.get("ok", false)):
		_fail("F: gated generation must succeed with structure-only output: " + str(gated.get("errors", [])))
		return
	var counts: Dictionary = gated.get("counts", {})
	if int(counts.get("buildings", 0)) != 0 or int(counts.get("placeholders", 0)) != 8:
		_fail("F: unconfirmed assets must be excluded (buildings=0, placeholders=8), got %s" % str(counts))
		return
	if not _warnings_contain(gated.get("warnings", []), "未验收"):
		_fail("F: expected unconfirmed-asset warning")
		return
	var preview: Dictionary = generator.generate({"design_path": DESIGN_PATH, "building_count": 10, "seed": 777, "allow_validation_preview": true}, unconfirmed_assets)
	if not bool(preview.get("ok", false)):
		_fail("F: allow_validation_preview must permit unconfirmed assets")
		return
	var preview_counts: Dictionary = preview.get("counts", {})
	if int(preview_counts.get("buildings", 0)) <= 0 or int(preview_counts.get("landmarks", 0)) < 2:
		_fail("F: preview should place buildings and matched landmarks, got %s" % str(preview_counts))
		return

func _scenario_e() -> void:
	# 通用模式 ground snap：对象 y 必须等于各自资产的 ground_offset_m（默认 0 时贴地）
	var generator = GENERATOR_SCRIPT.new()
	var assets: Array = [
		{"path": "res://tmp/test_assets/3d/village/houses/CN_Village_Building_Residence_A.glb", "name": "Residence_A", "asset_id": "test.building", "category": "Buildings", "status": "confirmed", "ground_offset_m": 0.5},
		{"path": "res://tmp/test_assets/3d/village/nature/CN_Village_Nature_Tree_A.glb", "name": "Tree_A", "asset_id": "test.tree", "category": "Trees", "status": "confirmed", "ground_offset_m": 0.25},
		{"path": "res://tmp/test_assets/3d/village/rocks/CN_Village_Rock_A.glb", "name": "Rock_A", "asset_id": "test.rock", "category": "Rocks", "status": "confirmed", "ground_offset_m": 0.4},
		{"path": "res://tmp/test_assets/3d/village/props/CN_Village_Prop_Lantern_A.glb", "name": "Lantern_A", "asset_id": "test.prop", "category": "Props", "status": "confirmed", "ground_offset_m": 0.15},
		{"path": "res://tmp/test_assets/3d/characters/player/CN_Player_Warrior_Brute_A.glb", "name": "NPC_A", "asset_id": "test.npc", "category": "NPC", "status": "confirmed", "ground_offset_m": 0.0}
	]
	var parameters := {"map_type": "Chinese Village", "map_size_m": 128.0, "building_count": 8, "tree_density": 0.5, "rock_density": 1.0, "effect_density": 1.0, "seed": 999}
	var result: Dictionary = generator.generate(parameters, assets)
	if not bool(result.get("ok", false)):
		_fail("E: generation failed: " + str(result.get("errors", [])))
		return
	var expected_y := {
		"building": 0.5,
		"tree": 0.25,
		"rock": 0.4,
		"prop": 0.15,
		"npc_spawn": 0.0
	}
	var role_counts: Dictionary = {}
	for value in result.get("objects", []):
		if not value is Dictionary:
			continue
		var object: Dictionary = value
		var role: String = str(object.get("generator_role", ""))
		if not expected_y.has(role):
			continue
		role_counts[role] = int(role_counts.get(role, 0)) + 1
		var pos := _position3(object)
		if not _approx(pos.y, float(expected_y[role]), 0.01):
			_fail("E: %s y expected %.2f (ground_offset_m), got %.3f" % [role, float(expected_y[role]), pos.y])
			return
	for role in ["building", "tree", "rock", "prop"]:
		if int(role_counts.get(role, 0)) <= 0:
			_fail("E: role %s produced no objects" % role)
			return
	# 默认 ground_offset 0 的 NPC 贴地
	if int(role_counts.get("npc_spawn", 0)) <= 0:
		_fail("E: no npc_spawn objects produced")
		return

# ==== helpers ====

func _read_design(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}

func _find_primitive(objects: Array, primitive_type: String) -> Dictionary:
	for value in objects:
		if value is Dictionary and str(value.get("kind", "")) == "primitive" and str(value.get("primitive_type", "")) == primitive_type:
			return value
	return {}

func _find_all_primitive(objects: Array, primitive_type: String) -> Array:
	var output: Array = []
	for value in objects:
		if value is Dictionary and str(value.get("kind", "")) == "primitive" and str(value.get("primitive_type", "")) == primitive_type:
			output.append(value)
	return output

func _position3(record: Dictionary) -> Vector3:
	var values = record.get("position", [0.0, 0.0, 0.0])
	return Vector3(float(values[0]), float(values[1]), float(values[2]))

func _approx(a: float, b: float, tolerance: float) -> bool:
	return absf(a - b) <= tolerance

func _warnings_contain(warnings: Array, needle: String) -> bool:
	for warning in warnings:
		if str(warning).contains(needle):
			return true
	return false

func _errors_contain(errors: Array, needle: String) -> bool:
	for error in errors:
		if error is Dictionary and str(error.get("code", "")).contains(needle):
			return true
		if str(error).contains(needle):
			return true
	return false

func _buildings_inside_zones(objects: Array, design: Dictionary) -> bool:
	var map_size_m: float = float(design.get("map_size_m", 160.0))
	var half := map_size_m * 0.5
	var rects: Array = []
	for value in design.get("zones", []):
		if not value is Dictionary:
			continue
		var zone: Dictionary = value
		var pos_value = zone.get("position_m", [])
		if not pos_value is Array or pos_value.size() < 3:
			continue
		var spacing := map_size_m / 3.0
		rects.append(Rect2(Vector2(float(pos_value[0]) - half - spacing * 0.5, float(pos_value[2]) - half - spacing * 0.5), Vector2(spacing, spacing)))
	for value in objects:
		if not value is Dictionary:
			continue
		var object: Dictionary = value
		if str(object.get("generator_role", "")) != "building":
			continue
		var pos := _position3(object)
		var inside := false
		for rect in rects:
			if rect.has_point(Vector2(pos.x, pos.z)):
				inside = true
				break
		if not inside:
			return false
	return true

func _fail(message: String) -> void:
	push_error("MMORPG_WORLD_EDITOR_DESIGN_MODE_TEST_FAIL: " + message)
	quit(1)
