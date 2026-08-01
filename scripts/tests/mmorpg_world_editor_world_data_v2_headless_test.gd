extends SceneTree

## WorldData v2 schema and v1 compatibility regression test.

const SCHEMA_SCRIPT := preload("res://addons/mmorpg_world_editor/data/world_data_schema.gd")
const COMPATIBILITY_SCRIPT := preload("res://addons/mmorpg_world_editor/data/world_data_compatibility.gd")
const STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/save_system/world_data_store.gd")
const TEST_JSON_PATH := "user://mmorpg_world_editor_world_data_v2_test.json"

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var schema = SCHEMA_SCRIPT.new()
	var compatibility = COMPATIBILITY_SCRIPT.new()
	var empty_world: Dictionary = schema.create_empty_world("schema_test")
	var empty_validation: Dictionary = schema.validate_world_data(empty_world)
	if not bool(empty_validation.get("ok", false)):
		_fail("empty v2 world did not validate: %s" % str(empty_validation.get("errors", [])))
		return

	var v1_data := {
		"format_version": 1,
		"map_name": "legacy_map",
		"objects": [{
			"kind": "asset",
			"asset": "test/tree",
			"asset_path": "res://addons/mmorpg_world_editor/save_system/test_asset.tscn",
			"asset_id": "test.tree",
			"asset_name": "LegacyTree",
			"category": "Trees",
			"position": [140.0, 1.0, 0.0],
			"rotation": [0.0, 25.0, 0.0],
			"scale": [1.0, 1.0, 1.0]
		}]
	}
	var first_migration: Dictionary = compatibility.read_data(v1_data)
	var second_migration: Dictionary = compatibility.read_data(v1_data)
	if not bool(first_migration.get("ok", false)):
		_fail("v1 migration failed: %s" % str(first_migration.get("message", "unknown")))
		return
	if JSON.stringify(first_migration.get("data", {})) != JSON.stringify(second_migration.get("data", {})):
		_fail("v1 migration was not deterministic")
		return
	var migrated_data: Dictionary = first_migration.get("data", {})
	var migrated_objects: Array = first_migration.get("objects", [])
	if migrated_objects.size() != 1 or str(migrated_objects[0].get("chunk_key", "")) != "Chunk_1_0":
		_fail("v1 object was not assigned to the expected Chunk")
		return
	if str(migrated_objects[0].get("object_id", "")) == "":
		_fail("v1 object did not receive a stable migration ID")
		return
	if int(first_migration.get("source_format_version", -1)) != 1:
		_fail("source format version was not retained")
		return

	var invalid_v2: Dictionary = schema.create_empty_world("invalid_test")
	invalid_v2["chunks"] = [{
		"key": "Chunk_0_0",
		"objects": [{
			"object_id": "duplicate",
			"kind": "asset",
			"asset_id": "test.asset",
			"chunk_key": "Chunk_0_0",
			"transform": {
				"position": [0.0, 0.0, 0.0],
				"rotation": [0.0, 0.0, 0.0],
				"scale": [1.0, 1.0, 1.0]
			}
		}, {
			"object_id": "duplicate",
			"kind": "asset",
			"asset_id": "test.asset.2",
			"chunk_key": "Chunk_0_0",
			"transform": {
				"position": [0.0, 0.0, 0.0],
				"rotation": [0.0, 0.0, 0.0],
				"scale": [1.0, 1.0, 1.0]
			}
		}]
	}]
	var invalid_result: Dictionary = schema.validate_world_data(invalid_v2)
	if bool(invalid_result.get("ok", true)) or not _contains_error(invalid_result.get("errors", []), "WORLD_OBJECT_ID_DUPLICATE"):
		_fail("duplicate v2 object ID was not rejected")
		return

	var v2_data: Dictionary = schema.create_empty_world("v2_test")
	v2_data["chunks"] = [{
		"key": "Chunk_0_0",
		"objects": [{
			"object_id": "object.v2.001",
			"kind": "asset",
			"asset_id": "test.asset",
			"asset_path": "res://addons/mmorpg_world_editor/save_system/test_asset.tscn",
			"asset_name": "V2Asset",
			"category": "Props",
			"chunk_key": "Chunk_0_0",
			"transform": {
				"position": [0.0, 0.0, 0.0],
				"rotation": [0.0, 0.0, 0.0],
				"scale": [1.0, 1.0, 1.0]
			}
		}]
	}]
	var v2_result: Dictionary = compatibility.read_data(v2_data)
	if not bool(v2_result.get("ok", false)) or v2_result.get("objects", []).size() != 1:
		_fail("valid v2 world could not be flattened for the editor")
		return

	var file := FileAccess.open(TEST_JSON_PATH, FileAccess.WRITE)
	if file == null:
		_fail("could not write v2 JSON fixture")
		return
	file.store_string(JSON.stringify(v2_data, "\t"))
	file.close()
	var store = STORE_SCRIPT.new()
	var store_result: Dictionary = store.load_world_json(TEST_JSON_PATH)
	if not bool(store_result.get("ok", false)) or int(store_result.get("format_version", -1)) != 2:
		_fail("WorldDataStore did not route v2 JSON through compatibility layer")
		return
	var v2_save_result: Dictionary = store.save_world_v2_json(v2_data, TEST_JSON_PATH)
	if not bool(v2_save_result.get("ok", false)) or int(v2_save_result.get("object_count", 0)) != 1:
		_fail("WorldDataStore v2 JSON writer failed")
		return

	print("MMORPG_WORLD_EDITOR_WORLD_DATA_V2_TEST_PASS migrated_objects=", migrated_objects.size(), " v2_objects=", v2_result.get("objects", []).size())
	_cleanup()
	quit(0)

func _contains_error(errors, code: String) -> bool:
	if not errors is Array:
		return false
	for value in errors:
		if value is Dictionary and str(value.get("code", "")) == code:
			return true
	return false

func _cleanup() -> void:
	if FileAccess.file_exists(TEST_JSON_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_JSON_PATH))

func _fail(message: String) -> void:
	push_error("MMORPG_WORLD_EDITOR_WORLD_DATA_V2_TEST_FAIL: " + message)
	_cleanup()
	quit(1)
