@tool
extends RefCounted

## Orchestrates the data contracts without owning the EditorPlugin UI.

const WORLD_SCHEMA_SCRIPT := preload("res://addons/mmorpg_world_editor/data/world_data_schema.gd")
const ASSET_REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd")
const PREFAB_REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/prefab/prefab_registry.gd")
const GAMEPLAY_SCRIPT := preload("res://addons/mmorpg_world_editor/gameplay/gameplay_layer.gd")
const RULE_EXECUTOR_SCRIPT := preload("res://addons/mmorpg_world_editor/rules/world_rule_executor.gd")
const VALIDATOR_SCRIPT := preload("res://addons/mmorpg_world_editor/validation/world_validator.gd")
const STREAM_MANAGER_SCRIPT := preload("res://scripts/map/world_stream_manager.gd")
const ASSET_IMPORT_PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_import_pipeline.gd")
const ASSET_CATALOG_BUILDER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_catalog_builder.gd")
const WORLD_DATA_STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/save_system/world_data_store.gd")
const ASSET_CATALOG_PATH := "res://data/world_editor/asset_database.json"

var asset_registry: Dictionary = {}
var prefab_registry: Dictionary = {}
var asset_database: Dictionary = {}
var asset_catalog: Dictionary = {}

func register_assets(records: Array) -> Dictionary:
	asset_registry = ASSET_REGISTRY_SCRIPT.new().build_registry(records)
	return asset_registry

func build_asset_catalog(root_path: String = "res://Assets_Game", options: Dictionary = {}) -> Dictionary:
	var builder = ASSET_CATALOG_BUILDER_SCRIPT.new()
	var result: Dictionary = builder.build_from_root(root_path, options)
	if not bool(result.get("ok", false)):
		return result
	var write_result: Dictionary = builder.write_catalog(result.get("catalog", {}), str(options.get("catalog_path", ASSET_CATALOG_PATH)))
	if not bool(write_result.get("ok", false)):
		return {"ok": false, "catalog": result.get("catalog", {}), "records": result.get("records", []), "errors": write_result.get("errors", []), "warnings": result.get("warnings", [])}
	asset_catalog = result.get("catalog", {})
	asset_database = asset_catalog
	register_assets(result.get("records", []))
	return result.merged({"catalog_path": write_result.get("path", ASSET_CATALOG_PATH)})

func load_asset_catalog(path: String = ASSET_CATALOG_PATH, confirmed_only: bool = false) -> Dictionary:
	var builder = ASSET_CATALOG_BUILDER_SCRIPT.new()
	var result: Dictionary = builder.load_catalog(path)
	if not bool(result.get("ok", false)):
		return result
	var records: Array = result.get("records", []) if result.get("records", []) is Array else []
	if confirmed_only:
		var confirmed: Array = []
		for value in records:
			if value is Dictionary and str(value.get("status", "")) == "confirmed" and not bool(value.get("review_required", false)):
				confirmed.append(value)
		records = confirmed
	asset_catalog = result.get("data", {})
	asset_database = asset_catalog
	var registry_result: Dictionary = register_assets(records)
	result["records"] = records
	result["registry"] = registry_result
	return result

func import_assets(root_path: String = "", options: Dictionary = {}) -> Dictionary:
	var result: Dictionary = ASSET_IMPORT_PIPELINE_SCRIPT.new().scan(root_path, options)
	if bool(result.get("ok", false)) or not result.get("records", []).is_empty():
		register_assets(result.get("records", []))
	asset_database = result.get("database", {}) if result.get("database", {}) is Dictionary else {}
	return result

func load_asset_database(path: String = "", confirmed_only: bool = false) -> Dictionary:
	var catalog_path := path.strip_edges() if path.strip_edges() != "" else ASSET_CATALOG_PATH
	if (path.strip_edges() == "" or path.strip_edges() == ASSET_CATALOG_PATH) and FileAccess.file_exists(catalog_path):
		var catalog_result: Dictionary = load_asset_catalog(catalog_path, confirmed_only)
		if bool(catalog_result.get("ok", false)):
			return catalog_result
	var importer = ASSET_IMPORT_PIPELINE_SCRIPT.new()
	var result: Dictionary = importer.load_database(path)
	if not bool(result.get("ok", false)):
		return result
	var data: Dictionary = result.get("data", {})
	asset_database = data
	var records: Array = data.get("assets", []) if data.get("assets", []) is Array else []
	if confirmed_only:
		var confirmed_records: Array = []
		for value in records:
			if value is Dictionary and str(value.get("review_status", "pending")) == "confirmed":
				confirmed_records.append(value)
		records = confirmed_records
	register_assets(records)
	result["records"] = records
	return result

func query_asset_database(query: Dictionary = {}) -> Dictionary:
	if not asset_catalog.is_empty():
		var builder = ASSET_CATALOG_BUILDER_SCRIPT.new()
		var catalog_result: Dictionary = builder.query_catalog(asset_catalog, query)
		if bool(catalog_result.get("ok", false)):
			register_assets(catalog_result.get("records", []))
			return catalog_result
	var importer = ASSET_IMPORT_PIPELINE_SCRIPT.new()
	var result: Dictionary = importer.query_database(query)
	if bool(result.get("ok", false)):
		asset_database = result.get("data", {})
		register_assets(result.get("records", []))
	return result

func query_asset_catalog(query: Dictionary = {}) -> Dictionary:
	if asset_catalog.is_empty():
		var loaded: Dictionary = load_asset_catalog()
		if not bool(loaded.get("ok", false)):
			return loaded
	var builder = ASSET_CATALOG_BUILDER_SCRIPT.new()
	var result: Dictionary = builder.query_catalog(asset_catalog, query)
	if bool(result.get("ok", false)):
		register_assets(result.get("records", []))
	return result

func register_prefabs(blueprints: Array) -> Dictionary:
	prefab_registry = PREFAB_REGISTRY_SCRIPT.new().build_registry(blueprints)
	return prefab_registry

func build_world_data(map_id: String, terrain_chunk: Dictionary = {}, object_records: Array = [], gameplay_records: Array = [], rule_set: Dictionary = {}, ai_design: Dictionary = {}) -> Dictionary:
	var warnings: Array[Dictionary] = []
	var errors: Array[Dictionary] = []
	var generated_objects: Array = []
	var generated_gameplay: Array = []
	var preview_plan: Dictionary = {}
	var context: Dictionary = {}
	var asset_ids := _registry_ids(asset_registry)
	var prefab_ids := _registry_ids(prefab_registry)
	if not asset_ids.is_empty():
		context["available_asset_ids"] = asset_ids
	if not prefab_ids.is_empty():
		context["available_prefab_ids"] = prefab_ids
	if not rule_set.is_empty():
		preview_plan = RULE_EXECUTOR_SCRIPT.new().preview(rule_set, context)
		if not bool(preview_plan.get("ok", false)):
			errors.append_array(preview_plan.get("errors", []))
		else:
			generated_objects.append_array(preview_plan.get("objects", []))
			generated_gameplay.append_array(preview_plan.get("gameplay", []))
			warnings.append_array(preview_plan.get("warnings", []))
	elif not ai_design.is_empty():
		preview_plan = RULE_EXECUTOR_SCRIPT.new().preview_ai_design(ai_design, context)
		if not bool(preview_plan.get("ok", false)):
			errors.append_array(preview_plan.get("errors", []))
		else:
			generated_objects.append_array(preview_plan.get("objects", []))
			generated_gameplay.append_array(preview_plan.get("gameplay", []))
			warnings.append_array(preview_plan.get("warnings", []))
	if not errors.is_empty():
		return {"ok": false, "errors": errors, "warnings": warnings, "preview_plan": preview_plan}
	var all_objects: Array = []
	all_objects.append_array(object_records)
	all_objects.append_array(generated_objects)
	var normalized_objects: Array = []
	for index in all_objects.size():
		var normalized := _normalize_object(all_objects[index], map_id, index)
		if not bool(normalized.get("ok", false)):
			errors.append_array(normalized.get("errors", []))
		else:
			normalized_objects.append(normalized["object"])
	var all_gameplay: Array = []
	all_gameplay.append_array(gameplay_records)
	all_gameplay.append_array(generated_gameplay)
	var gameplay_result := GAMEPLAY_SCRIPT.new().build_layer(all_gameplay, _registry_ids(prefab_registry), _object_ids(normalized_objects))
	if not bool(gameplay_result.get("ok", false)):
		errors.append_array(gameplay_result.get("errors", []))
	warnings.append_array(gameplay_result.get("warnings", []))
	if not errors.is_empty():
		return {"ok": false, "errors": errors, "warnings": warnings, "preview_plan": preview_plan}
	var schema = WORLD_SCHEMA_SCRIPT.new()
	var world: Dictionary = schema.create_empty_world(map_id)
	world["schema_version"] = 2
	world["environment"] = str(rule_set.get("environment", "spring")) if not rule_set.is_empty() else "spring"
	world["asset_catalog_path"] = ASSET_CATALOG_PATH
	world["generation"] = {
		"rule_set_id": str(rule_set.get("rule_set_id", "")) if not rule_set.is_empty() else "",
		"seed": int(rule_set.get("seed", ai_design.get("seed", 0))) if not rule_set.is_empty() or not ai_design.is_empty() else 0,
		"source_design_id": str(ai_design.get("design_id", "")),
		"generator_version": "world_editor_pipeline.v1"
	}
	if not terrain_chunk.is_empty():
		world["terrain"]["chunk_resolution"] = int(terrain_chunk.get("resolution", world["terrain"]["chunk_resolution"]))
		world["terrain"]["sample_spacing_m"] = float(terrain_chunk.get("sample_spacing_m", world["terrain"]["sample_spacing_m"]))
		world["terrain"]["material_layers"] = terrain_chunk.get("material_layer_ids", []) if terrain_chunk.get("material_layer_ids", []) is Array else []
		world["zones"] = terrain_chunk.get("zones", []) if terrain_chunk.get("zones", []) is Array else []
	world["chunks"] = _build_chunks(normalized_objects, terrain_chunk, gameplay_result.get("records", []))
	world["objects"] = []
	var gameplay_section := {"points": [], "regions": [], "navigation": [], "links": []}
	for record in gameplay_result.get("records", []):
		if not record is Dictionary:
			continue
		var kind := str(record.get("kind", ""))
		if kind in ["npc_spawn", "interaction_point", "teleport_point"]:
			gameplay_section["points"].append(record)
		else:
			gameplay_section["regions"].append(record)
	world["gameplay"] = gameplay_section
	var schema_result: Dictionary = schema.validate_world_data(world)
	if not bool(schema_result.get("ok", false)):
		errors.append_array(schema_result.get("errors", []))
	warnings.append_array(schema_result.get("warnings", []))
	return {"ok": errors.is_empty(), "data": world, "errors": errors, "warnings": warnings, "preview_plan": preview_plan}

func validate_world_data(world_data: Dictionary, extra_context: Dictionary = {}) -> Dictionary:
	var context := {
		"asset_registry": asset_registry,
		"prefab_registry": prefab_registry,
		"budgets": extra_context.get("budgets", {}) if extra_context.get("budgets", {}) is Dictionary else {},
		"surface_heights": extra_context.get("surface_heights", {}) if extra_context.get("surface_heights", {}) is Dictionary else {},
		"ground_tolerance_m": float(extra_context.get("ground_tolerance_m", 0.2)),
		"enforce_asset_gate": bool(extra_context.get("enforce_asset_gate", false))
	}
	if extra_context.get("gameplay_records", []) is Array:
		context["gameplay_records"] = extra_context.get("gameplay_records", [])
	return VALIDATOR_SCRIPT.new().validate_world(world_data, context)

func save_world_bundle(world_data: Dictionary, bundle_root: String) -> Dictionary:
	return WORLD_DATA_STORE_SCRIPT.new().save_world_v2_bundle(world_data, bundle_root)

func load_world_bundle(bundle_root: String) -> Dictionary:
	return WORLD_DATA_STORE_SCRIPT.new().load_world_v2_bundle(bundle_root)

func create_stream_manager(world_data: Dictionary) -> Dictionary:
	var manager = STREAM_MANAGER_SCRIPT.new()
	var snapshot: Dictionary = manager.configure(world_data)
	return {"ok": true, "manager": manager, "snapshot": snapshot}

func to_json_string(world_data: Dictionary) -> Dictionary:
	var schema_result: Dictionary = WORLD_SCHEMA_SCRIPT.new().validate_world_data(world_data)
	if not bool(schema_result.get("ok", false)):
		return {"ok": false, "errors": schema_result.get("errors", [])}
	return {"ok": true, "json": JSON.stringify(world_data, "\t")}

func _normalize_object(value, map_id: String, index: int) -> Dictionary:
	if not value is Dictionary:
		return {"ok": false, "errors": [_issue("WORLD_OBJECT_INVALID", "objects[%d]" % index, "对象必须是字典。")]} 
	var source: Dictionary = value
	var object_id := str(source.get("object_id", "")).strip_edges()
	if object_id == "":
		object_id = "generated.%s.%04d" % [map_id, index]
	var transform_value = source.get("transform", {})
	var transform: Dictionary = transform_value if transform_value is Dictionary and not (transform_value as Dictionary).is_empty() else {
		"position": _array3(source.get("position", [0.0, 0.0, 0.0])),
		"rotation": _array3(source.get("rotation", [0.0, 0.0, 0.0])),
		"scale": _array3(source.get("scale", [1.0, 1.0, 1.0]))
	}
	var position := _array3(transform.get("position", [0.0, 0.0, 0.0]))
	var object := source.duplicate(true)
	object["object_id"] = object_id
	object["kind"] = str(source.get("kind", "asset"))
	object["source"] = str(source.get("source", "generated"))
	object["locked"] = bool(source.get("locked", object["source"] == "authored"))
	if object["source"] == "authored":
		object["locked"] = true
	object["transform"] = {
		"position": position,
		"rotation": _array3(transform.get("rotation", [0.0, 0.0, 0.0])),
		"scale": _array3(transform.get("scale", [1.0, 1.0, 1.0]))
	}
	object["chunk_key"] = str(source.get("chunk_key", _chunk_key(position)))
	return {"ok": true, "object": object}

func _build_chunks(objects: Array, terrain_chunk: Dictionary, gameplay_records: Array) -> Array:
	var buckets: Dictionary = {}
	for object in objects:
		var key := str(object.get("chunk_key", "Chunk_0_0"))
		if not buckets.has(key):
			buckets[key] = []
		var values: Array = buckets[key]
		values.append(object)
		buckets[key] = values
	for record in gameplay_records:
		if not record is Dictionary:
			continue
		var gameplay_key := str(record.get("chunk_key", "Chunk_0_0"))
		if not buckets.has(gameplay_key):
			buckets[gameplay_key] = []
	var keys: Array = buckets.keys()
	keys.sort()
	var chunks: Array = []
	for key_value in keys:
		var key := str(key_value)
		var coordinate := _coordinate_from_key(key)
		var chunk_objects: Array = buckets[key]
		chunks.append({
			"key": key,
			"coordinate": [coordinate.x, coordinate.y],
			"file": "",
			"terrain_file": "",
			"lod_files": ["", "", ""],
			"objects": chunk_objects,
			"gameplay_ids": [],
			"object_count": chunk_objects.size(),
			"gameplay_count": 0,
			"terrain": terrain_chunk.duplicate(true) if not terrain_chunk.is_empty() and key == "Chunk_0_0" else {}
		})
	return chunks

func _registry_ids(registry: Dictionary) -> Array:
	var by_id = registry.get("by_id", {})
	return by_id.keys() if by_id is Dictionary else []

func _object_ids(objects: Array) -> Array:
	var ids: Array = []
	for object in objects:
		if object is Dictionary:
			ids.append(str(object.get("object_id", "")))
	return ids

func _chunk_key(position: Array) -> String:
	return "Chunk_%d_%d" % [floori((float(position[0]) + 128.0) / 256.0), floori((float(position[2]) + 128.0) / 256.0)]

func _coordinate_from_key(key: String) -> Vector2i:
	var parts := key.trim_prefix("Chunk_").split("_")
	return Vector2i(int(parts[0]), int(parts[1])) if parts.size() == 2 else Vector2i.ZERO

func _array3(value) -> Array:
	if value is Vector3:
		return [value.x, value.y, value.z]
	if value is Array and value.size() >= 3:
		return [float(value[0]), float(value[1]), float(value[2])]
	return [0.0, 0.0, 0.0]

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
