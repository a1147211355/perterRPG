extends SceneTree

## Terrain data, brush, water, deterministic generation and mesh regression test.

const TERRAIN_DATA_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_data.gd")
const BRUSH_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_brush_engine.gd")
const LANDFORM_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_landform_generator.gd")
const WATER_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_water_tools.gd")
const STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_data_store.gd")
const MESH_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_mesh_builder.gd")
const TEST_PATH := "user://mmorpg_world_editor_terrain_test.json"

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var data = TERRAIN_DATA_SCRIPT.new()
	var terrain: Dictionary = data.create_chunk("Chunk_0_0", 17, 1.0, 0.0, ["grass", "soil", "stone", "mud"])
	var validation: Dictionary = data.normalize_chunk(terrain)
	if not bool(validation.get("ok", false)):
		_fail("terrain chunk did not validate")
		return

	var brush = BRUSH_SCRIPT.new()
	var raised: Dictionary = brush.apply_height_brush(terrain, {
		"center": [8.0, 8.0],
		"radius_m": 4.0,
		"strength_m": 3.0,
		"operation": "raise"
	})
	if not bool(raised.get("ok", false)) or float(raised["terrain"]["height_samples"][8 * 17 + 8]) <= 0.0:
		_fail("raise brush did not change the center sample")
		return
	if not is_zero_approx(float(raised["terrain"]["height_samples"][0])):
		_fail("raise brush changed a sample outside its radius")
		return

	var flattened: Dictionary = brush.apply_height_brush(raised["terrain"], {
		"center": [8.0, 8.0],
		"radius_m": 3.0,
		"strength_m": 1.0,
		"target_height_m": 1.5,
		"operation": "flatten"
	})
	if not bool(flattened.get("ok", false)):
		_fail("flatten brush failed")
		return
	var painted: Dictionary = brush.apply_material_brush(flattened["terrain"], {
		"center": [8.0, 8.0],
		"radius_m": 4.0,
		"layer_index": 1,
		"amount": 1.0,
		"mode": "paint"
	})
	if not bool(painted.get("ok", false)):
		_fail("material brush failed")
		return
	var painted_terrain: Dictionary = painted["terrain"]
	var center_sample := 8 * 17 + 8
	if float(painted_terrain["material_weights"][1][center_sample]) <= 0.0:
		_fail("material brush did not paint target layer")
		return
	var weight_total := 0.0
	for layer_values in painted_terrain["material_weights"]:
		weight_total += float(layer_values[center_sample])
	if not is_equal_approx(weight_total, 1.0):
		_fail("material weights were not normalized")
		return

	var generator = LANDFORM_SCRIPT.new()
	var generated_a: Dictionary = generator.generate(terrain, {"seed": 12345, "amplitude_m": 5.0, "frequency": 0.04, "octaves": 3, "landform_type": "rolling"})
	var generated_b: Dictionary = generator.generate(terrain, {"seed": 12345, "amplitude_m": 5.0, "frequency": 0.04, "octaves": 3, "landform_type": "rolling"})
	if not bool(generated_a.get("ok", false)) or JSON.stringify(generated_a["terrain"]["height_samples"]) != JSON.stringify(generated_b["terrain"]["height_samples"]):
		_fail("same seed did not produce deterministic landform")
		return

	var river_result: Dictionary = WATER_SCRIPT.new().add_river(generated_a["terrain"], "water.test.river", [[0.0, 2.0], [8.0, 8.0], [16.0, 12.0]], 3.0, 0.5)
	if not bool(river_result.get("ok", false)):
		_fail("river feature creation failed")
		return
	var body_result: Dictionary = WATER_SCRIPT.new().add_water_body(river_result["terrain"], "water.test.pond", [[2.0, 2.0], [6.0, 2.0], [6.0, 6.0], [2.0, 6.0]], 0.4)
	if not bool(body_result.get("ok", false)) or body_result["terrain"]["water_features"].size() != 2:
		_fail("water body feature creation failed")
		return
	var duplicate_result: Dictionary = WATER_SCRIPT.new().add_river(body_result["terrain"], "water.test.river", [[0.0, 0.0], [1.0, 1.0]], 1.0, 0.0)
	if bool(duplicate_result.get("ok", true)) or str(duplicate_result.get("error_code", "")) != "WATER_FEATURE_DUPLICATE":
		_fail("duplicate water feature was not rejected")
		return

	var store = STORE_SCRIPT.new()
	var save_result: Dictionary = store.save_chunk(TEST_PATH, body_result["terrain"])
	if not bool(save_result.get("ok", false)):
		_fail("terrain sidecar save failed: %s" % str(save_result.get("errors", [])))
		return
	var load_result: Dictionary = store.load_chunk(TEST_PATH)
	if not bool(load_result.get("ok", false)) or load_result["terrain"]["water_features"].size() != 2:
		_fail("terrain sidecar reload failed")
		return

	var mesh = MESH_SCRIPT.new().build_heightfield_mesh(generated_a["terrain"])
	if mesh == null or mesh.get_surface_count() != 1 or mesh.get_aabb().size.y <= 0.0:
		_fail("heightfield mesh was not built")
		return

	print("MMORPG_WORLD_EDITOR_TERRAIN_TEST_PASS samples=", generated_a["terrain"]["height_samples"].size(), " water_features=", body_result["terrain"]["water_features"].size())
	_cleanup()
	quit(0)

func _cleanup() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))

func _fail(message: String) -> void:
	push_error("MMORPG_WORLD_EDITOR_TERRAIN_TEST_FAIL: " + message)
	_cleanup()
	quit(1)
