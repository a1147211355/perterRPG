extends SceneTree

## TASK_081 regression test for external GameReady instances and layered map data.

const SCENE_PATH := "res://scenes/generated/validation/maps/map.chapter01.sanhe_market.tscn"
const LAYOUT_PATH := "res://data/world_editor/maps/map.chapter01.sanhe_market.validation.generated.json"
const REPORT_PATH := "res://assets/source/environment/validation/task_076/reports/godot_import/TASK_081_scene_runtime_test.txt"

func _init() -> void:
	_write_report("START")
	call_deferred("_run_test")

func _run_test() -> void:
	var scene_file := FileAccess.open(SCENE_PATH, FileAccess.READ)
	if scene_file == null:
		_fail("validation scene file could not be opened")
		return
	var scene_text := scene_file.get_as_text()
	scene_file.close()
	var external_instance_count := scene_text.count("instance=ExtResource")
	if external_instance_count != 30:
		_fail("structured GameReady instance references are incomplete: %d, expected 30" % external_instance_count)
		return
	if not scene_text.contains("game_ready_glb"):
		_fail("scene does not reference the GameReady GLB directory")
		return
	if scene_text.contains("validation_placeholder_external_glb"):
		_fail("tree/water placeholder nodes remain after structured GLB integration")
		return
	if scene_text.count("validation_structure = \"structured_tree_lod0\"") != 16:
		_fail("structured tree instance count is incomplete")
		return
	if scene_text.count("validation_structure = \"structured_water_lod0\"") != 1:
		_fail("structured water instance count is incomplete")
		return
	if scene_text.contains("ArrayMesh"):
		_fail("generated scene embedded ArrayMesh data")
		return

	var layout_file := FileAccess.open(LAYOUT_PATH, FileAccess.READ)
	if layout_file == null:
		_fail("generated layout JSON could not be opened")
		return
	var parsed = JSON.parse_string(layout_file.get_as_text())
	layout_file.close()
	if not parsed is Dictionary or parsed.get("objects", []).size() != 33:
		_fail("generated layout object count is not 33")
		return
	for value in parsed.get("objects", []):
		if not value is Dictionary:
			continue
		var object_data: Dictionary = value
		if str(object_data.get("generator_role", "")) == "tree" and str(object_data.get("asset_path", "")).to_lower().contains("fence"):
			_fail("bamboo fence was misclassified as a tree")
			return

	var packed := ResourceLoader.load(SCENE_PATH, "PackedScene") as PackedScene
	if packed == null:
		_fail("generated validation scene could not be loaded as PackedScene")
		return
	var root := packed.instantiate()
	if root == null:
		_fail("generated validation scene could not be instantiated")
		return
	var generated_root := root.get_node_or_null("GeneratedObjects")
	if generated_root == null:
		_fail("GeneratedObjects layer is missing")
		return
	var external_wrappers := 0
	var placeholder_nodes := 0
	var structured_tree_wrappers := 0
	var structured_water_wrappers := 0
	for child in generated_root.get_children():
		if child.has_meta("representation"):
			if str(child.get_meta("representation")) == "validation_external_glb_instance":
				external_wrappers += 1
				if str(child.get_meta("validation_structure", "")) == "structured_tree_lod0":
					structured_tree_wrappers += 1
				elif str(child.get_meta("validation_structure", "")) == "structured_water_lod0":
					structured_water_wrappers += 1
			elif str(child.get_meta("representation")) == "validation_placeholder_external_glb":
				placeholder_nodes += 1
	if external_wrappers != 30:
		_fail("external GameReady wrapper count is %d, expected 30" % external_wrappers)
		return
	if placeholder_nodes != 0:
		_fail("tree/water placeholder count is %d, expected 0" % placeholder_nodes)
		return
	if structured_tree_wrappers != 16 or structured_water_wrappers != 1:
		_fail("structured wrapper counts are tree=%d water=%d, expected 16/1" % [structured_tree_wrappers, structured_water_wrappers])
		return
	var static_bodies := generated_root.find_children("*", "StaticBody3D", true, false)
	if static_bodies.size() != 29:
		_fail("static validation collision count is %d, expected 29" % static_bodies.size())
		return
	var tree_collision_count := generated_root.find_children("TreeTrunkCollision", "StaticBody3D", true, false).size()
	if tree_collision_count != 16:
		_fail("tree trunk collision count is %d, expected 16" % tree_collision_count)
		return
	var water_area_count := generated_root.find_children("WaterNonWalkableArea", "Area3D", true, false).size()
	if water_area_count != 1:
		_fail("water non-walkable area count is %d, expected 1" % water_area_count)
		return

	var result := "PASS external_instances=%d placeholders=%d structured_trees=%d structured_water=%d static_bodies=%d tree_trunk_collisions=%d water_areas=%d" % [external_wrappers, placeholder_nodes, structured_tree_wrappers, structured_water_wrappers, static_bodies.size(), tree_collision_count, water_area_count]
	_write_report(result)
	print("SANHE_MARKET_VALIDATION_SCENE_TEST_" + result)
	root.free()
	quit(0)

func _fail(message: String) -> void:
	_write_report("FAIL " + message)
	push_error("SANHE_MARKET_VALIDATION_SCENE_TEST_FAIL: " + message)
	quit(1)

func _write_report(content: String) -> void:
	var report := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if report == null:
		return
	report.store_string(content + "\n")
	report.close()
