@tool
extends RefCounted

## Legacy editor-side Asset Import database.
##
## TASK_086 formal assets use per-asset Game Asset metadata plus the generated
## Asset Catalog. This API remains available for old import workflows, but it
## must never write the formal asset_database.json or create a second formal
## metadata source.

const FORMAL_CATALOG_PATH := "res://data/world_editor/asset_database.json"
const DATABASE_PATH := "res://data/world_editor/legacy_asset_database.json"
const METADATA_ROOT := "res://data/world_editor/legacy_asset_metadata"
const PREVIEW_ROOT := "res://data/world_editor/legacy_asset_previews"
const DATABASE_SCHEMA := "mmorpg_asset_database"
const METADATA_SCHEMA := "mmorpg_asset_metadata"

func default_database() -> Dictionary:
	return {
		"format_version": 1,
		"schema": DATABASE_SCHEMA,
		"asset_root": "",
		"generated_at": "",
		"assets": [],
		"stats": {"asset_count": 0, "pending_review": 0, "confirmed": 0, "triangle_count": 0}
	}

func load_database(path: String = DATABASE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": true, "data": default_database(), "missing": true, "errors": []}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "data": default_database(), "missing": false, "errors": [_issue("ASSET_DATABASE_OPEN_FAILED", path, "无法打开 Asset Database。" )]}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return {"ok": false, "data": default_database(), "missing": false, "errors": [_issue("ASSET_DATABASE_PARSE_FAILED", path, "Asset Database JSON 解析失败。" )]}
	var database: Dictionary = parsed
	if str(database.get("schema", "")) != DATABASE_SCHEMA:
		return {"ok": false, "data": database, "missing": false, "errors": [_issue("ASSET_DATABASE_SCHEMA_INVALID", path, "Asset Database schema 不匹配。" )]}
	if not database.get("assets", []) is Array:
		return {"ok": false, "data": database, "missing": false, "errors": [_issue("ASSET_DATABASE_ASSETS_INVALID", path, "Asset Database assets 必须是数组。" )]}
	return {"ok": true, "data": database, "missing": false, "errors": []}

func load_metadata(asset_id: String, path: String = "") -> Dictionary:
	var metadata_path := metadata_path_for(asset_id, path)
	if not FileAccess.file_exists(metadata_path):
		return {"ok": true, "missing": true, "path": metadata_path, "data": {}}
	var file := FileAccess.open(metadata_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "missing": false, "path": metadata_path, "data": {}, "errors": [_issue("ASSET_METADATA_OPEN_FAILED", metadata_path, "无法打开资产 Metadata。" )]}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return {"ok": false, "missing": false, "path": metadata_path, "data": {}, "errors": [_issue("ASSET_METADATA_PARSE_FAILED", metadata_path, "资产 Metadata JSON 解析失败。" )]}
	var data: Dictionary = parsed
	return {"ok": true, "missing": false, "path": metadata_path, "data": data, "errors": []}

func save_metadata(record: Dictionary) -> Dictionary:
	var asset_id := str(record.get("asset_id", "")).strip_edges()
	var path := str(record.get("path", "")).strip_edges()
	if asset_id == "" or path == "":
		return {"ok": false, "errors": [_issue("ASSET_METADATA_ID_OR_PATH_MISSING", "record", "Metadata 需要 asset_id 和 path。" )]}
	if not _ensure_directory(METADATA_ROOT):
		return {"ok": false, "errors": [_issue("ASSET_METADATA_DIRECTORY_FAILED", METADATA_ROOT, "无法创建 Metadata 目录。" )]}
	var metadata_path := metadata_path_for(asset_id, path)
	var file := FileAccess.open(metadata_path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "errors": [_issue("ASSET_METADATA_WRITE_FAILED", metadata_path, "无法写入资产 Metadata。" )]}
	var output := record.duplicate(true)
	output["format_version"] = 1
	output["schema"] = METADATA_SCHEMA
	output["metadata_file"] = metadata_path
	file.store_string(JSON.stringify(output, "\t"))
	file.close()
	return {"ok": true, "path": metadata_path, "record": output, "errors": []}

func save_database(records: Array, asset_root: String, path: String = DATABASE_PATH) -> Dictionary:
	if path.strip_edges() == FORMAL_CATALOG_PATH:
		return {"ok": false, "errors": [_issue("LEGACY_CATALOG_WRITE_BLOCKED", path, "Legacy Asset Import cannot overwrite the formal Asset Catalog; use Asset Catalog Builder.")]}
	if not _ensure_directory(path.get_base_dir()):
		return {"ok": false, "errors": [_issue("ASSET_DATABASE_DIRECTORY_FAILED", path.get_base_dir(), "无法创建 Asset Database 目录。" )]}
	var assets: Array[Dictionary] = []
	var pending := 0
	var confirmed := 0
	var triangle_count := 0
	for value in records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		var metadata_result := save_metadata(record)
		if not bool(metadata_result.get("ok", false)):
			return {"ok": false, "errors": metadata_result.get("errors", [])}
		var summary := _database_record(record, str(metadata_result.get("path", "")))
		assets.append(summary)
		if str(record.get("review_status", "pending")) == "confirmed":
			confirmed += 1
		else:
			pending += 1
		var analysis: Dictionary = record.get("analysis", {}) if record.get("analysis", {}) is Dictionary else {}
		triangle_count += int(analysis.get("triangle_count", record.get("triangle_count", 0)))
	var database := default_database()
	database["asset_root"] = asset_root
	database["generated_at"] = Time.get_datetime_string_from_system()
	database["assets"] = assets
	database["stats"] = {
		"asset_count": assets.size(),
		"pending_review": pending,
		"confirmed": confirmed,
		"triangle_count": triangle_count
	}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "errors": [_issue("ASSET_DATABASE_WRITE_FAILED", path, "无法写入 Asset Database。" )]}
	file.store_string(JSON.stringify(database, "\t"))
	file.close()
	return {"ok": true, "path": path, "data": database, "errors": []}

func merge_analyzed_record(analyzed: Dictionary, existing: Dictionary, suggestion: Dictionary = {}) -> Dictionary:
	var output := analyzed.duplicate(true)
	output["format_version"] = 1
	output["schema"] = METADATA_SCHEMA
	output["review_status"] = "pending"
	output["ai_suggestion"] = suggestion.duplicate(true)
	var source_matches := _same_signature(analyzed.get("source_signature", {}), existing.get("source_signature", {}))
	if existing.is_empty():
		return output
	if source_matches and existing.has("ai_suggestion") and existing.get("ai_suggestion", {}) is Dictionary:
		output["ai_suggestion"] = existing.get("ai_suggestion", {}).duplicate(true)
	if str(existing.get("review_status", "")) == "confirmed":
		for field in ["type", "category", "style", "tags", "allowed_zone", "placement", "placement_rules", "confirmed_at", "confirmed_by", "notes", "manual_overrides"]:
			if existing.has(field):
				output[field] = existing[field].duplicate(true) if existing[field] is Array or existing[field] is Dictionary else existing[field]
		output["review_status"] = "confirmed"
	elif source_matches:
		for field in ["notes"]:
			if existing.has(field):
				output[field] = existing[field].duplicate(true) if existing[field] is Array or existing[field] is Dictionary else existing[field]
		output["review_status"] = str(existing.get("review_status", "pending"))
	return output

func apply_manual_confirmation(record: Dictionary, edits: Dictionary) -> Dictionary:
	var output := record.duplicate(true)
	var suggestion: Dictionary = record.get("ai_suggestion", {}) if record.get("ai_suggestion", {}) is Dictionary else {}
	var type_value := str(edits.get("type", record.get("type", suggestion.get("type", "decoration")))).strip_edges().to_lower()
	if type_value == "":
		type_value = "decoration"
	output["type"] = type_value
	output["category"] = str(edits.get("category", record.get("category", suggestion.get("category", "prop")))).strip_edges()
	output["style"] = str(edits.get("style", record.get("style", suggestion.get("style", "unknown")))).strip_edges()
	output["tags"] = _string_array(edits.get("tags", record.get("tags", suggestion.get("tags", []))))
	output["allowed_zone"] = _string_array(edits.get("allowed_zone", record.get("allowed_zone", suggestion.get("allowed_zone", []))))
	output["placement"] = _string_array(edits.get("placement", record.get("placement", suggestion.get("placement", []))))
	output["placement_rules"] = _rules(edits.get("placement_rules", record.get("placement_rules", suggestion.get("placement_rules", {}))))
	output["review_status"] = "confirmed"
	output["confirmed_at"] = Time.get_datetime_string_from_system()
	output["confirmed_by"] = "editor"
	output["manual_overrides"] = {
		"type": true,
		"category": true,
		"style": true,
		"tags": true,
		"allowed_zone": true,
		"placement": true,
		"placement_rules": true
	}
	return output

func metadata_path_for(asset_id: String, path: String = "") -> String:
	var identity := asset_id.strip_edges()
	if identity == "":
		identity = path.get_file().get_basename()
	var safe := _safe_component(identity)
	var suffix := str(abs(identity.hash()))
	return METADATA_ROOT.path_join("%s_%s.json" % [safe, suffix])

func preview_path_for(asset_id: String, path: String = "") -> String:
	var identity := asset_id.strip_edges()
	if identity == "":
		identity = path.get_file().get_basename()
	return PREVIEW_ROOT.path_join("%s_%s.png" % [_safe_component(identity), str(abs(identity.hash()))])

func _database_record(record: Dictionary, metadata_path: String) -> Dictionary:
	var output := {
		"asset_id": str(record.get("asset_id", "")),
		"name": str(record.get("name", "")),
		"path": str(record.get("path", "")),
		"metadata_file": metadata_path,
		"preview_path": str(record.get("preview_path", "")),
		"source_type": str(record.get("source_type", "")),
		"source_signature": record.get("source_signature", {}),
		"dimensions_m": record.get("dimensions_m", record.get("runtime_dimensions_m", [0.0, 0.0, 0.0])),
		"runtime_dimensions_m": record.get("runtime_dimensions_m", []),
		"bounds_m": record.get("bounds_m", []),
		"pivot": record.get("pivot", [0.0, 0.0, 0.0]),
		"mesh_count": int(record.get("mesh_count", 0)),
		"triangle_count": int(record.get("triangle_count", 0)),
		"material_count": int(record.get("material_count", 0)),
		"texture_count": int(record.get("texture_count", 0)),
		"bone_count": int(record.get("bone_count", 0)),
		"animation_count": int(record.get("animation_count", 0)),
		"collision_count": int(record.get("collision_count", 0)),
		"type": str(record.get("type", "")),
		"category": str(record.get("category", "")),
		"style": str(record.get("style", "")),
		"tags": record.get("tags", []),
		"allowed_zone": record.get("allowed_zone", []),
		"placement": record.get("placement", []),
		"placement_rules": record.get("placement_rules", {}),
		"world_editor": record.get("world_editor", {}),
		"review_status": str(record.get("review_status", "pending")),
		"analysis": record.get("analysis", {}),
		"ai_suggestion": record.get("ai_suggestion", {})
	}
	return output

func _same_signature(left, right) -> bool:
	if not left is Dictionary or not right is Dictionary:
		return false
	return int(left.get("size", -1)) == int(right.get("size", -2)) and int(left.get("modified_time", -1)) == int(right.get("modified_time", -2))

func _ensure_directory(path: String) -> bool:
	if path == "":
		return false
	var absolute := ProjectSettings.globalize_path(path)
	return DirAccess.make_dir_recursive_absolute(absolute) == OK

func _safe_component(value: String) -> String:
	var output := value.to_lower()
	for token in ["/", "\\", ":", " ", ".", "@"]:
		output = output.replace(token, "_")
	return output if output != "" else "asset"

func _string_array(value) -> Array[String]:
	var output: Array[String] = []
	if value is String:
		value = value.split(",")
	if not value is Array:
		return output
	for child in value:
		var text := str(child).strip_edges()
		if text != "" and not output.has(text):
			output.append(text)
	return output

func _rules(value) -> Dictionary:
	var output: Dictionary = {}
	if not value is Dictionary:
		return output
	for key in value.keys():
		var name := str(key)
		if name in ["near_road", "flat_ground", "avoid_overlap", "avoid_road", "walkable", "near_water", "terrain_layer", "gameplay_anchor"]:
			output[name] = bool(value[key])
	return output

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
