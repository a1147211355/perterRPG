@tool
extends RefCounted

## Builds the read-only global Asset Catalog from per-asset metadata files.
##
## Per-asset asset_metadata.json remains the source of truth.  The generated
## index is disposable and may always be rebuilt from those files.

const REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd")
const DEFAULT_CATALOG_PATH := "res://data/world_editor/asset_database.json"

func build_from_root(root_path: String = "res://Assets_Game", options: Dictionary = {}) -> Dictionary:
	var explicit_paths_value = options.get("metadata_paths", [])
	if explicit_paths_value is Array and not explicit_paths_value.is_empty():
		var explicit_paths: Array = explicit_paths_value
		return build_from_metadata_paths(explicit_paths, options)
	var metadata_paths: Array[String] = []
	_collect_metadata_paths(root_path, metadata_paths)
	metadata_paths.sort()
	return build_from_metadata_paths(metadata_paths, options)

func build_from_metadata_paths(metadata_paths: Array, options: Dictionary = {}) -> Dictionary:
	var records: Array[Dictionary] = []
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	var source_files: Array[String] = []
	var stable_id_overrides: Dictionary = options.get("stable_id_overrides", {}) if options.get("stable_id_overrides", {}) is Dictionary else {}
	for index in metadata_paths.size():
		var metadata_path := str(metadata_paths[index]).strip_edges()
		if metadata_path == "":
			continue
		var loaded := _read_json(metadata_path)
		if not bool(loaded.get("ok", false)):
			errors.append(_issue("ASSET_METADATA_READ_FAILED", metadata_path, str(loaded.get("message", "Unable to read asset metadata."))))
			continue
		var loaded_data_value = loaded.get("data", {})
		var record: Dictionary = loaded_data_value if loaded_data_value is Dictionary else {}
		if record.is_empty():
			errors.append(_issue("ASSET_METADATA_EMPTY", metadata_path, "asset_metadata.json is empty."))
			continue
		var override_id := _stable_id_override(record, metadata_path, stable_id_overrides)
		if override_id != "":
			var original_asset_id := str(record.get("asset_id", ""))
			record["asset_id"] = override_id
			record["aliases"] = _merge_aliases(record.get("aliases", []), [original_asset_id])
		record["source_metadata_path"] = metadata_path
		var normalized_result: Dictionary = REGISTRY_SCRIPT.new().normalize_record(record, metadata_path)
		if not bool(normalized_result.get("ok", false)):
			errors.append_array(normalized_result.get("errors", []))
			continue
		var normalized: Dictionary = normalized_result["record"]
		warnings.append_array(normalized_result.get("warnings", []))
		if _is_provisional_id(str(normalized.get("asset_id", ""))):
			errors.append(_issue("ASSET_STABLE_ID_REQUIRED", metadata_path + ".asset_id", "Formal catalog requires an explicit stable semantic asset_id."))
			continue
		if not _metadata_gate_is_usable(record, options):
			var gate_issue := _gate_issue(record, metadata_path)
			if bool(options.get("include_blocked", false)):
				warnings.append(gate_issue)
			else:
				errors.append(gate_issue)
				continue
		records.append(normalized)
		source_files.append(metadata_path)
	var registry_result: Dictionary = REGISTRY_SCRIPT.new().build_registry(records, {"require_stable_id": true})
	errors.append_array(registry_result.get("errors", []))
	warnings.append_array(registry_result.get("warnings", []))
	var catalog_records: Array = registry_result.get("records", [])
	var catalog := {
		"schema_version": 2,
		"schema": "mmorpg_asset_catalog",
		"catalog_version": 1,
		"generated_by": "asset_catalog_builder.v1",
		"read_only": true,
		"assets": catalog_records,
		"source_metadata": source_files,
		"errors": errors,
		"warnings": warnings,
		"counts": {
			"assets": catalog_records.size(),
			"source_files": source_files.size(),
			"errors": errors.size(),
			"warnings": warnings.size()
		}
	}
	return {"ok": errors.is_empty(), "catalog": catalog, "records": catalog_records, "errors": errors, "warnings": warnings}

func write_catalog(catalog: Dictionary, path: String = DEFAULT_CATALOG_PATH) -> Dictionary:
	if not bool(catalog.get("ok", true)):
		return {"ok": false, "errors": catalog.get("errors", [])}
	var data: Dictionary = catalog.get("catalog", catalog)
	var normalized_path := path.strip_edges()
	if normalized_path == "":
		return {"ok": false, "errors": [_issue("ASSET_CATALOG_PATH_MISSING", "path", "Catalog path cannot be empty.")]}
	var absolute_path := ProjectSettings.globalize_path(normalized_path)
	var parent := absolute_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(parent) != OK and not DirAccess.dir_exists_absolute(parent):
		return {"ok": false, "errors": [_issue("ASSET_CATALOG_DIRECTORY_FAILED", normalized_path, "Unable to create catalog directory.")]}
	var temp_path := absolute_path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "errors": [_issue("ASSET_CATALOG_WRITE_FAILED", normalized_path, "Unable to write temporary catalog.")]}
	file.store_string(JSON.stringify(data, "\t") + "\n")
	file.close()
	if FileAccess.file_exists(absolute_path) and DirAccess.remove_absolute(absolute_path) != OK:
		DirAccess.remove_absolute(temp_path)
		return {"ok": false, "errors": [_issue("ASSET_CATALOG_REPLACE_FAILED", normalized_path, "Unable to replace the previous catalog.")]}
	if DirAccess.rename_absolute(temp_path, absolute_path) != OK:
		return {"ok": false, "errors": [_issue("ASSET_CATALOG_RENAME_FAILED", normalized_path, "Unable to atomically publish the catalog.")]}
	return {"ok": true, "path": normalized_path, "catalog": data}

func load_catalog(path: String = DEFAULT_CATALOG_PATH) -> Dictionary:
	var result := _read_json(path)
	if not bool(result.get("ok", false)):
		return result
	var data: Dictionary = result.get("data", {})
	if str(data.get("schema", "")) != "mmorpg_asset_catalog" or int(data.get("schema_version", -1)) != 2:
		return {"ok": false, "errors": [_issue("ASSET_CATALOG_SCHEMA_INVALID", path, "Asset Catalog schema_version/schema is not supported.")], "data": data}
	if not bool(data.get("read_only", false)):
		return {"ok": false, "errors": [_issue("ASSET_CATALOG_READ_ONLY_FLAG_MISSING", path, "Asset Catalog must be a generated read-only index.")], "data": data}
	var records: Array = data.get("assets", []) if data.get("assets", []) is Array else []
	var registry_result: Dictionary = REGISTRY_SCRIPT.new().build_registry(records)
	if not bool(registry_result.get("ok", false)):
		return {"ok": false, "errors": registry_result.get("errors", []), "warnings": registry_result.get("warnings", []), "data": data}
	return {"ok": true, "data": data, "records": registry_result.get("records", []), "registry": registry_result}

func query_catalog(catalog: Dictionary, query: Dictionary = {}) -> Dictionary:
	var values: Array = catalog.get("assets", []) if catalog.get("assets", []) is Array else []
	var output: Array = []
	for value in values:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		if not _matches_query(record, query):
			continue
		output.append(record.duplicate(true))
	return {"ok": true, "records": output, "data": catalog}

func _collect_metadata_paths(root_path: String, output: Array[String]) -> void:
	var directory := DirAccess.open(root_path)
	if directory == null:
		return
	directory.list_dir_begin()
	while true:
		var entry := directory.get_next()
		if entry == "":
			break
		if entry.begins_with("."):
			continue
		var path := root_path.path_join(entry)
		if directory.current_is_dir():
			_collect_metadata_paths(path, output)
		elif entry == "asset_metadata.json":
			output.append(path)
	directory.list_dir_end()

func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "message": "Unable to open metadata: %s" % path}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return {"ok": false, "message": "JSON root must be an object: %s" % path}
	return {"ok": true, "data": parsed}

func _stable_id_override(record: Dictionary, metadata_path: String, overrides: Dictionary) -> String:
	for key in [metadata_path, str(record.get("source_path", "")), str(record.get("name", "")), str(record.get("asset_id", ""))]:
		if key != "" and overrides.has(key):
			return str(overrides[key]).strip_edges()
	return ""

func _metadata_gate_is_usable(record: Dictionary, options: Dictionary) -> bool:
	var status := str(record.get("status", "unregistered"))
	if status in ["blocked", "unregistered", "deprecated"]:
		return false
	if bool(record.get("review_required", false)) and bool(options.get("require_confirmed", false)):
		return false
	var collision_value = record.get("collision", {})
	var collision: Dictionary = collision_value if collision_value is Dictionary else {}
	if str(record.get("runtime_scene_path", "")).strip_edges() == "":
		return false
	if not bool(collision.get("enabled", false)):
		return false
	var lod_value = record.get("lod", {})
	var lod: Dictionary = lod_value if lod_value is Dictionary else {}
	if not bool(lod.get("enabled", false)):
		return false
	var paths_value = lod.get("paths", {})
	var paths: Dictionary = paths_value if paths_value is Dictionary else {}
	if str(paths.get("lod0", "")) == "" or str(collision.get("scene_path", "")) == "":
		return false
	if status == "confirmed":
		if not _component_gate_ok(record.get("material_status", {})) or not _component_gate_ok(record.get("import_status", {})):
			return false
	return true

func _component_gate_ok(value) -> bool:
	if not value is Dictionary:
		return false
	var status: Dictionary = value
	return bool(status.get("ok", false))

func _gate_issue(record: Dictionary, metadata_path: String) -> Dictionary:
	var status := str(record.get("status", "unregistered"))
	return _issue("ASSET_GATE_NOT_CONFIRMED", metadata_path, "Asset is not usable for the formal catalog: status=%s, collision/LOD/import gate incomplete." % status)

func _matches_query(record: Dictionary, query: Dictionary) -> bool:
	for key in ["asset_id", "kind", "category", "status", "editor_category"]:
		if query.has(key) and str(query[key]) != "" and str(record.get(key, "")) != str(query[key]):
			return false
	for key in ["suitable_zones", "tags", "allowed_surfaces"]:
		if query.has(key) and query[key] is Array:
			var required: Array = query[key]
			var available: Array = record.get(key, []) if record.get(key, []) is Array else []
			for item in required:
				if not available.has(item):
					return false
	return true

func _merge_aliases(existing, additions: Array) -> Array:
	var output: Array = []
	if existing is Array:
		for value in existing:
			var text := str(value).strip_edges()
			if text != "" and not output.has(text):
				output.append(text)
	for value in additions:
		var text := str(value).strip_edges()
		if text != "" and not output.has(text):
			output.append(text)
	return output

func _is_provisional_id(asset_id: String) -> bool:
	return asset_id.to_lower().begins_with("raw.") or asset_id.to_lower().begins_with("path.")

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
