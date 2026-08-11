# PAUSED（2026-08-06）：本测试 fixture 为茶馆资产（_task090_task089_tea_house_a），已被 TASK_133 清理删除；TASK_086 垂直切片回归待茶馆或等效单建筑资产重建后恢复。当前不运行不删除，保留恢复路径。
extends SceneTree

## TASK_086 vertical-slice regression test.
##
## This test intentionally keeps the selected asset in validation status. It
## proves the data/runtime wiring without promoting an asset before the
## processor, Godot import and fixed 45-degree visual gate are complete.

const BUILDER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_catalog_builder.gd")
const REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd")
const GENERATOR_SCRIPT := preload("res://addons/mmorpg_world_editor/generator/world_generator.gd")
const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/pipeline/world_editor_pipeline.gd")
const STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/save_system/world_data_store.gd")
const RUNTIME_SCRIPT := preload("res://scripts/map/world_stream_runtime.gd")
const PLAYER_SCRIPT := preload("res://scripts/3d/player_controller.gd")

const METADATA_PATH := "res://Assets_Game/_task090_task089_tea_house_a/building_tea_house_a_validation_01/asset_metadata.json"
const CATALOG_PATH := "res://data/world_editor/asset_database.json"
const BUNDLE_ROOT := "user://mmorpg_world_editor_task086_vertical_slice"

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var metadata := _read_json(METADATA_PATH)
	_assert_true(not metadata.is_empty(), "selected per-asset metadata must be valid JSON")
	_assert_true(str(metadata.get("asset_id", "")) == "art.validation.environment.building.tea_house_a", "asset_id must be stable and semantic")
	_assert_true(str(metadata.get("status", "")) == "validation" and bool(metadata.get("review_required", false)), "visual gate must remain pending")
	var committed_catalog := _read_json(CATALOG_PATH)
	_assert_true(str(committed_catalog.get("schema", "")) == "mmorpg_asset_catalog" and bool(committed_catalog.get("read_only", false)), "committed asset database must be a read-only generated catalog")

	var builder = BUILDER_SCRIPT.new()
	var catalog_result: Dictionary = builder.build_from_metadata_paths([METADATA_PATH], {"require_confirmed": false})
	_assert_true(bool(catalog_result.get("ok", false)), "Catalog Builder must accept the processor-valid validation asset")
	var records: Array = catalog_result.get("records", []) if catalog_result.get("records", []) is Array else []
	_assert_true(records.size() == 1, "vertical slice catalog must contain exactly one selected asset")
	var asset: Dictionary = records[0]
	_assert_true(str(asset.get("runtime_scene_path", "")) != "", "catalog record must expose runtime_scene_path")
	_assert_true(str(asset.get("asset_id", "")).begins_with("art."), "catalog record must not use raw path-hash ID")
	var runtime_bounds_value = asset.get("runtime_bounds_m", [])
	var runtime_bounds: Array = runtime_bounds_value if runtime_bounds_value is Array else []
	var footprint_value = asset.get("footprint", [])
	var footprint: Array = footprint_value if footprint_value is Array else []
	_assert_true(runtime_bounds.size() == 3 and footprint.size() == 2, "catalog record must expose runtime bounds and footprint")

	var second_catalog: Dictionary = builder.build_from_metadata_paths([METADATA_PATH], {"require_confirmed": false})
	_assert_true(JSON.stringify(catalog_result.get("records", [])) == JSON.stringify(second_catalog.get("records", [])), "Catalog rebuild must be deterministic")

	var catalog_writer = PIPELINE_SCRIPT.new()
	var catalog_write_result: Dictionary = catalog_writer.build_asset_catalog("res://Assets_Game", {"metadata_paths": [METADATA_PATH], "require_confirmed": false})
	_assert_true(bool(catalog_write_result.get("ok", false)), "formal Asset Catalog must be published through the existing Registry Builder")
	var published_catalog := _read_json(CATALOG_PATH)
	_assert_true(bool(published_catalog.get("read_only", false)) and str(published_catalog.get("schema", "")) == "mmorpg_asset_catalog", "published Asset Catalog must remain a generated read-only index")

	var raw_result: Dictionary = REGISTRY_SCRIPT.new().build_registry([asset], {"require_stable_id": true})
	_assert_true(bool(raw_result.get("ok", false)), "stable asset ID must pass formal registry validation")
	var raw_asset: Dictionary = asset.duplicate(true)
	raw_asset["asset_id"] = "raw.path_hash_should_not_be_formal"
	var raw_gate: Dictionary = REGISTRY_SCRIPT.new().build_registry([raw_asset], {"require_stable_id": true})
	_assert_true(not bool(raw_gate.get("ok", false)), "raw.* asset IDs must be rejected by the formal catalog gate")

	var generator = GENERATOR_SCRIPT.new()
	var parameters := {
		"vertical_slice": true,
		"map_id": "sanhe_market_vertical_slice",
		"map_size_m": 64.0,
		"chunk_size_m": 64.0,
		"seed": 20260802,
		"allow_validation_preview": true,
		"road_width_m": 4.0
	}
	var generated: Dictionary = generator.generate_single_building(parameters, records, {"budgets": {"max_objects": 8, "max_triangles": 1200000, "max_draw_calls": 32}})
	_assert_true(bool(generated.get("ok", false)), "single-building generator must complete the preview slice")
	var generated_objects: Array = generated.get("objects", []) if generated.get("objects", []) is Array else []
	_assert_true(generated_objects.size() == 2, "vertical slice must contain one road and one building")
	var building_object := _find_asset_object(generated_objects, str(asset.get("asset_id", "")))
	_assert_true(not building_object.is_empty(), "generated building must reference asset_id")
	_assert_true(str(building_object.get("asset_path", "")).ends_with("_game.tscn"), "asset_path is compatibility/debug data only and must point at runtime scene")
	var generated_footprint_value = building_object.get("footprint", [])
	var generated_footprint: Array = generated_footprint_value if generated_footprint_value is Array else []
	var generated_transform_value = building_object.get("transform", {})
	var generated_transform: Dictionary = generated_transform_value if generated_transform_value is Dictionary else {}
	var generated_position_value = generated_transform.get("position", [])
	var generated_position: Array = generated_position_value if generated_position_value is Array else []
	_assert_true(generated_footprint.size() == 2, "generated object must carry measured footprint")
	_assert_true(generated_position.size() == 3, "generated object must use v2 transform")
	var generated_again: Dictionary = generator.generate_single_building(parameters, records, {"budgets": {"max_objects": 8, "max_triangles": 1200000, "max_draw_calls": 32}})
	_assert_true(JSON.stringify(generated_objects) == JSON.stringify(generated_again.get("objects", [])), "same seed must produce identical vertical-slice objects")

	var pipeline = PIPELINE_SCRIPT.new()
	pipeline.register_assets(records)
	var world_result: Dictionary = pipeline.build_world_data("sanhe_market_vertical_slice", {"resolution": 2, "sample_spacing_m": 1.0, "material_layer_ids": ["grass"], "zones": [{"zone_id": "village_center", "kind": "village_center", "allowed_kinds": ["building", "road"]}]}, generated_objects, [], {})
	_assert_true(bool(world_result.get("ok", false)), "WorldData v2 pipeline build must validate")
	var world: Dictionary = world_result.get("data", {})
	var world_chunks_value = world.get("chunks", [])
	var world_chunks: Array = world_chunks_value if world_chunks_value is Array else []
	_assert_true(int(world.get("schema_version", -1)) == 2 and world_chunks.size() == 1, "pipeline result must be v2 and single-chunk")
	var validation: Dictionary = pipeline.validate_world_data(world, {"enforce_asset_gate": false, "surface_heights": {str(building_object.get("object_id", "")): 0.0}, "budgets": {"max_objects": 8, "max_triangles": 1200000, "max_draw_calls": 32}})
	_assert_true(bool(validation.get("ok", false)), "World Validator must have no blocking errors before visual promotion")

	var store = STORE_SCRIPT.new()
	var authored_object := {
		"object_id": "sanhe_market_vertical_slice.authored.sign",
		"kind": "primitive",
		"primitive_type": "road",
		"dimensions": [0.5, 0.1, 0.5],
		"transform": {"position": [8.0, 0.0, 8.0], "rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]},
		"chunk_key": "Chunk_0_0",
		"source": "authored",
		"locked": true
	}
	var world_with_authored: Dictionary = world.duplicate(true)
	var authored_chunks: Array = world_with_authored.get("chunks", []) if world_with_authored.get("chunks", []) is Array else []
	var authored_chunk: Dictionary = authored_chunks[0] if not authored_chunks.is_empty() and authored_chunks[0] is Dictionary else {}
	var authored_chunk_objects: Array = authored_chunk.get("objects", []) if authored_chunk.get("objects", []) is Array else []
	authored_chunk_objects.append(authored_object)
	authored_chunk["objects"] = authored_chunk_objects
	if not authored_chunks.is_empty():
		authored_chunks[0] = authored_chunk
	world_with_authored["chunks"] = authored_chunks
	var local_regeneration: Dictionary = store.regenerate_chunk_locally(world_with_authored, "Chunk_0_0", generated_objects, "TASK_086")
	_assert_true(bool(local_regeneration.get("ok", false)), "local regeneration must preserve authored objects")
	var regenerated_world: Dictionary = local_regeneration.get("data", {})
	var regenerated_chunks: Array = regenerated_world.get("chunks", []) if regenerated_world.get("chunks", []) is Array else []
	var regenerated_chunk: Dictionary = regenerated_chunks[0] if not regenerated_chunks.is_empty() and regenerated_chunks[0] is Dictionary else {}
	var regenerated_objects: Array = regenerated_chunk.get("objects", []) if regenerated_chunk.get("objects", []) is Array else []
	_assert_true(_find_object(regenerated_objects, "sanhe_market_vertical_slice.authored.sign").get("locked", false) == true, "authored locked object must survive local regeneration")
	world = regenerated_world
	_cleanup_bundle()
	var save_result: Dictionary = store.save_world_v2_bundle(world, BUNDLE_ROOT)
	_assert_true(bool(save_result.get("ok", false)), "WorldData v2 bundle save must succeed")
	var load_result: Dictionary = store.load_world_v2_bundle(BUNDLE_ROOT)
	_assert_true(bool(load_result.get("ok", false)), "WorldData v2 bundle reload must succeed")
	var reloaded: Dictionary = load_result.get("data", {})
	var reloaded_objects: Array = load_result.get("objects", []) if load_result.get("objects", []) is Array else []
	_assert_true(reloaded_objects.size() == 3, "bundle reload must preserve generated and authored objects")
	var reloaded_building := _find_asset_object(reloaded_objects, str(asset.get("asset_id", "")))
	_assert_true(str(reloaded_building.get("object_id", "")) == str(building_object.get("object_id", "")), "stable object_id must survive bundle reload")
	_assert_true(str(reloaded_building.get("asset_id", "")) == str(asset.get("asset_id", "")), "asset_id must survive bundle reload")
	_assert_true(int(reloaded.get("schema_version", -1)) == 2, "reloaded bundle must remain schema v2")

	var runtime = RUNTIME_SCRIPT.new()
	root.add_child(runtime)
	var runtime_config: Dictionary = runtime.configure(reloaded, [], catalog_result.get("catalog", {}), {"allow_validation_preview": true})
	_assert_true(bool(runtime_config.get("ok", false)) and bool(runtime_config.get("catalog_loaded", false)), "runtime must accept the Asset Catalog")
	var stream_result: Dictionary = runtime.set_focus_position(Vector3.ZERO)
	_assert_true(bool(stream_result.get("ok", false)), "runtime focus must produce a synchronous load")
	_assert_true(runtime.get_chunk_node("Chunk_0_0") != null, "single chunk must be instantiated")
	_assert_true(runtime.get_stream_manager().get_chunk_state("Chunk_0_0") == "LOADED", "single chunk must reach LOADED")
	var runtime_building := _find_node_by_asset_id(runtime.get_chunk_node("Chunk_0_0"), str(asset.get("asset_id", "")))
	_assert_true(runtime_building != null, "runtime node must retain asset_id metadata")
	_assert_true(absf(runtime_building.scale.x - float(asset.get("standard_scale", 1.0))) < 0.001, "runtime must apply standard_scale after object transform")
	_assert_true(runtime_building.find_children("*", "CollisionShape3D", true, false).size() > 0, "runtime PackedScene must expose collision")
	var player_probe_result: Dictionary = await _run_player_collision_probe(runtime_building)
	_assert_true(bool(player_probe_result.get("ok", false)), str(player_probe_result.get("error", "player collision probe failed")))

	print("MMORPG_WORLD_EDITOR_TASK086_VERTICAL_SLICE_PASS asset_id=", asset.get("asset_id", ""), " objects=", reloaded_objects.size(), " preview_only=", bool(generated.get("preview_only", true)), " player_collision=", player_probe_result.get("collision_count", 0))
	runtime.queue_free()
	_cleanup_bundle()
	quit(0)

func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}

func _find_asset_object(objects: Array, asset_id: String) -> Dictionary:
	for value in objects:
		if value is Dictionary and str(value.get("asset_id", "")) == asset_id:
			return value
	return {}

func _find_object(objects: Array, object_id: String) -> Dictionary:
	for value in objects:
		if value is Dictionary and str(value.get("object_id", "")) == object_id:
			return value
	return {}

func _find_node_by_asset_id(parent: Node, asset_id: String) -> Node3D:
	if parent == null:
		return null
	for child in parent.get_children():
		if child is Node3D and str(child.get_meta("asset_id", "")) == asset_id:
			return child
		var nested := _find_node_by_asset_id(child, asset_id)
		if nested != null:
			return nested
	return null

func _run_player_collision_probe(building: Node3D) -> Dictionary:
	var player := CharacterBody3D.new()
	player.name = "TASK086PlayerProbe"
	player.set_script(PLAYER_SCRIPT)
	player.set("gravity", 0.0)
	player.set("move_speed", 4.8)
	player.set("acceleration", 40.0)
	player.collision_layer = 2
	player.collision_mask = 1
	var animation_player := AnimationPlayer.new()
	animation_player.name = "AnimationPlayer"
	animation_player.add_animation_library("", AnimationLibrary.new())
	player.add_child(animation_player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	player.add_child(collision)
	root.add_child(player)
	await process_frame

	# The generated building occupies the positive-X side of the road. First
	# verify that the existing player controller can move along its open side.
	player.global_position = Vector3(-1.0, 0.0, 4.0)
	var side_start := player.global_position
	Input.action_press("move_forward")
	for _frame in range(45):
		await physics_frame
	Input.action_release("move_forward")
	var side_delta := player.global_position - side_start
	if side_delta.z >= -1.0:
		player.queue_free()
		return {"ok": false, "error": "player could not move around the building side"}

	# Then approach the generated collision from the road side and require a
	# slide collision before the player can cross the building boundary.
	player.global_position = Vector3(-3.0, 0.0, -1.0)
	player.velocity = Vector3.ZERO
	var approach_start := player.global_position
	Input.action_press("move_right")
	for _frame in range(60):
		await physics_frame
	Input.action_release("move_right")
	var collision_count := player.get_slide_collision_count()
	var approach_delta := player.global_position - approach_start
	if collision_count <= 0 or approach_delta.x <= 1.8 or player.global_position.x >= 0.15:
		player.queue_free()
		return {"ok": false, "error": "player did not stop against the runtime building collision", "collision_count": collision_count}

	player.queue_free()
	return {"ok": true, "collision_count": collision_count}

func _cleanup_bundle() -> void:
	var files := [
		BUNDLE_ROOT.path_join("world.json"),
		BUNDLE_ROOT.path_join("zones.json"),
		BUNDLE_ROOT.path_join("gameplay.json"),
		BUNDLE_ROOT.path_join("chunks/0_0.json"),
		BUNDLE_ROOT.path_join("terrain/0_0.json")
	]
	for path in files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for directory in [BUNDLE_ROOT.path_join("chunks"), BUNDLE_ROOT.path_join("terrain"), BUNDLE_ROOT]:
		var absolute := ProjectSettings.globalize_path(directory)
		if DirAccess.dir_exists_absolute(absolute):
			DirAccess.remove_absolute(absolute)

func _assert_true(value: bool, message: String) -> void:
	if not value:
		push_error("MMORPG_WORLD_EDITOR_TASK086_FAIL: " + message)
		_cleanup_bundle()
		quit(1)
		return
