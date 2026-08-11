@tool
extends RefCounted

## Scan -> analyze -> classify -> persist facade for editor asset imports.
## It does not instantiate assets or mutate a formal map scene.

const ANALYZER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_scene_analyzer.gd")
const CLASSIFIER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_ai_classifier.gd")
const DATABASE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_database.gd")

const PRIMARY_ASSET_ROOT := "res://Assets"
# ASSET_DIRECTORY_STANDARD v1.0：源 GLB 位于 Assets_RAW/Source_GLB/<category>/（.gdignore 保护，
# 不作为编辑器可加载资源）；编辑器资产导入/分析使用正式 GameReady 输出 Assets_Game/。
const PROJECT_ASSET_ROOT := "res://Assets_Game"
const DATABASE_PATH := "res://data/world_editor/legacy_asset_database.json"
const SUPPORTED_EXTENSIONS := ["glb", "gltf", "tscn"]

var analyzer: RefCounted
var classifier: RefCounted
var database: RefCounted
var last_database: Dictionary = {}

func _init() -> void:
	analyzer = ANALYZER_SCRIPT.new()
	classifier = CLASSIFIER_SCRIPT.new()
	database = DATABASE_SCRIPT.new()

func default_asset_root() -> String:
	return PRIMARY_ASSET_ROOT if _directory_exists_exact(PRIMARY_ASSET_ROOT) else PROJECT_ASSET_ROOT

func scan(root_path: String = "", options: Dictionary = {}) -> Dictionary:
	var selected_root := root_path.strip_edges()
	if selected_root == "":
		selected_root = default_asset_root()
	var result := {
		"ok": true,
		"asset_root": selected_root,
		"records": [],
		"errors": [],
		"warnings": [],
		"database": {},
		"scanned_count": 0,
		"analyzed_count": 0,
		"pending_count": 0,
		"confirmed_count": 0
	}
	if not _directory_exists(selected_root):
		result["ok"] = false
		result["errors"].append(_issue("ASSET_ROOT_MISSING", selected_root, "资产根目录不存在。"))
		return result
	var manifest_index := _build_manifest_index(selected_root)
	var paths: Array[String] = []
	_scan_asset_directory(selected_root, paths)
	paths.sort()
	var existing_database_result: Dictionary = database.load_database()
	if not bool(existing_database_result.get("ok", false)):
		result["warnings"].append_array(existing_database_result.get("errors", []))
	var records: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	var should_classify := bool(options.get("classify", true))
	var should_persist := bool(options.get("persist", true))
	for path in paths:
		var manifest: Dictionary = manifest_index.get(path, {}) if manifest_index.get(path, {}) is Dictionary else {}
		var analyzed := _build_record(path, manifest)
		if not bool(analyzed.get("ok", false)):
			result["warnings"].append_array(analyzed.get("errors", []))
		var record: Dictionary = analyzed["record"]
		# 同目录存在 processor 的 asset_metadata.json（Assets_Game 扫描路径）→ 合并放置字段，
		# 打通生成器高度/尺寸数据（processor 自动 ground_offset/runtime_bounds/status）
		_merge_processor_metadata(record)
		var asset_id := str(record.get("asset_id", ""))
		if seen_ids.has(asset_id):
			result["errors"].append(_issue("ASSET_ID_DUPLICATE", path, "扫描结果中 asset_id 重复：%s。" % asset_id))
		else:
			seen_ids[asset_id] = path
		var existing_result: Dictionary = database.load_metadata(asset_id, path)
		if not bool(existing_result.get("ok", false)):
			result["warnings"].append_array(existing_result.get("errors", []))
		var existing: Dictionary = existing_result.get("data", {}) if existing_result.get("data", {}) is Dictionary else {}
		var classification: Dictionary = classifier.classify(record)
		var suggestion: Dictionary = classification.get("suggestion", {}) if classification.get("suggestion", {}) is Dictionary else {}
		if should_classify:
			record = database.merge_analyzed_record(record, existing, suggestion)
		else:
			record = database.merge_analyzed_record(record, existing, {})
		if not existing.is_empty() and str(existing.get("review_status", "")) == "confirmed":
			record["review_status"] = "confirmed"
		elif str(record.get("review_status", "pending")) == "":
			record["review_status"] = "pending"
		if str(record.get("preview_path", "")) == "":
			record["preview_path"] = database.preview_path_for(asset_id, path)
		_normalize_world_editor_block(record)
		record["metadata_file"] = database.metadata_path_for(asset_id, path)
		record["classification_prompt"] = classification.get("prompt", {})
		record["selection_ready"] = str(record.get("review_status", "pending")) == "confirmed"
		records.append(record)
		result["scanned_count"] = int(result["scanned_count"]) + 1
		if bool(analyzed.get("ok", false)):
			result["analyzed_count"] = int(result["analyzed_count"]) + 1
		if str(record.get("review_status", "pending")) == "confirmed":
			result["confirmed_count"] = int(result["confirmed_count"]) + 1
		else:
			result["pending_count"] = int(result["pending_count"]) + 1
	result["records"] = records
	if should_persist and result["errors"].is_empty():
		var saved: Dictionary = database.save_database(records, selected_root)
		if not bool(saved.get("ok", false)):
			result["ok"] = false
			result["errors"].append_array(saved.get("errors", []))
		else:
			last_database = saved.get("data", {})
			result["database"] = last_database
	else:
		result["ok"] = result["errors"].is_empty()
		result["database"] = _database_preview(records, selected_root)
	if not result["errors"].is_empty():
		result["ok"] = false
	return result

func classify_record(record: Dictionary, external_suggestion: Dictionary = {}) -> Dictionary:
	var classification: Dictionary = classifier.classify(record)
	var suggestion: Dictionary = classification.get("suggestion", {}) if classification.get("suggestion", {}) is Dictionary else {}
	if not external_suggestion.is_empty():
		suggestion = classifier.normalize_suggestion(external_suggestion, suggestion)
	var output := record.duplicate(true)
	output["ai_suggestion"] = suggestion
	if str(output.get("review_status", "pending")) != "confirmed":
		output["review_status"] = "pending"
	_normalize_world_editor_block(output)
	var save_result: Dictionary = database.save_metadata(output)
	return {
		"ok": bool(save_result.get("ok", false)),
		"record": output,
		"suggestion": suggestion,
		"prompt": classification.get("prompt", {}),
		"errors": save_result.get("errors", [])
	}

func confirm_record(record: Dictionary, edits: Dictionary) -> Dictionary:
	var confirmed: Dictionary = database.apply_manual_confirmation(record, edits)
	_normalize_world_editor_block(confirmed)
	var save_result: Dictionary = database.save_metadata(confirmed)
	return {
		"ok": bool(save_result.get("ok", false)),
		"record": confirmed,
		"errors": save_result.get("errors", [])
	}

func save_database(records: Array, asset_root: String = "") -> Dictionary:
	var root := asset_root if asset_root != "" else default_asset_root()
	var result: Dictionary = database.save_database(records, root)
	if bool(result.get("ok", false)):
		last_database = result.get("data", {})
	return result

func load_database(path: String = "") -> Dictionary:
	var result: Dictionary = database.load_database(path if path != "" else DATABASE_PATH)
	if bool(result.get("ok", false)):
		last_database = result.get("data", {})
	return result

func query_database(query: Dictionary = {}) -> Dictionary:
	var loaded: Dictionary = load_database()
	if not bool(loaded.get("ok", false)):
		return loaded
	var data: Dictionary = loaded.get("data", {})
	var values: Array = data.get("assets", []) if data.get("assets", []) is Array else []
	var output: Array[Dictionary] = []
	for value in values:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		if bool(query.get("confirmed_only", false)) and str(record.get("review_status", "pending")) != "confirmed":
			continue
		if str(query.get("type", "")) != "" and str(record.get("type", "")) != str(query["type"]):
			continue
		if str(query.get("category", "")) != "" and str(record.get("category", "")) != str(query["category"]):
			continue
		var zone := str(query.get("zone", ""))
		if zone != "" and (not record.get("allowed_zone", []) is Array or not (record.get("allowed_zone", []) as Array).has(zone)):
			continue
		output.append(record)
	return {"ok": true, "records": output, "data": data, "errors": []}

func _build_record(path: String, manifest: Dictionary) -> Dictionary:
	var analysis_result: Dictionary = analyzer.analyze(path, manifest)
	var analysis: Dictionary = analysis_result.get("analysis", {})
	var bounds: Dictionary = analysis.get("bounds", {}) if analysis.get("bounds", {}) is Dictionary else {}
	var runtime_dimensions := _array3(bounds.get("size", [0.0, 0.0, 0.0]), [0.0, 0.0, 0.0])
	var dimensions := _manifest_dimensions(manifest, runtime_dimensions)
	var name := str(manifest.get("name", path.get_file().get_basename()))
	var asset_id := str(manifest.get("asset_id", "")).strip_edges()
	if asset_id == "":
		asset_id = _generated_asset_id(path)
	var manifest_category := str(manifest.get("category", ""))
	var editor_category := _infer_editor_category(path, manifest_category)
	var record := {
		"format_version": 1,
		"schema": "mmorpg_asset_metadata",
		"asset_id": asset_id,
		"path": path,
		"name": name,
		"source_type": str(analysis_result.get("source_type", path.get_extension().to_lower())),
		"source_signature": analysis_result.get("source_signature", {}),
		"source_manifest": manifest.duplicate(true),
		"status": str(manifest.get("status", "unregistered")),
		"analysis": analysis,
		"dimensions_m": dimensions,
		"runtime_dimensions_m": runtime_dimensions,
		"bounds_m": runtime_dimensions,
		"pivot": analysis.get("pivot", [0.0, 0.0, 0.0]),
		"mesh_count": int(analysis.get("mesh_count", 0)),
		"triangle_count": int(analysis.get("triangle_count", 0)),
		"material_count": int(analysis.get("material_count", 0)),
		"texture_count": int(analysis.get("texture_count", 0)),
		"bone_count": int(analysis.get("bone_count", 0)),
		"animation_count": int(analysis.get("animation_count", 0)),
		"collision_count": int(analysis.get("collision_shape_count", 0)),
		"editor_category": editor_category,
		"category": manifest_category,
		"type": _type_from_manifest(manifest_category, path) if manifest_category != "" else "",
		"style": str(manifest.get("style", "")),
		"tags": _string_array(manifest.get("tags", [])),
		"allowed_zone": [],
		"placement": [],
		"placement_rules": {},
		"preview_path": str(manifest.get("preview", manifest.get("preview_file", ""))),
		"error": "",
		"import_status": "ok" if bool(analysis_result.get("ok", false)) else "error"
	}
	if record["preview_path"] == "" and manifest.get("source", {}) is Dictionary:
		var source: Dictionary = manifest.get("source", {})
		record["preview_path"] = str(source.get("preview_file", ""))
	if not bool(analysis_result.get("ok", false)):
		var messages: Array[String] = []
		for error in analysis_result.get("errors", []):
			if error is Dictionary:
				messages.append(str(error.get("message", "导入分析失败")))
		record["error"] = "; ".join(messages)
	return {"ok": bool(analysis_result.get("ok", false)), "record": record, "errors": analysis_result.get("errors", [])}

## 合并 processor 输出（Assets_Game/.../asset_metadata.json）的放置字段到扫描记录。
## 必须在 _normalize_world_editor_block 之前调用：ground_offset_m 写入
## world_editor.placement 会被 _normalize 保留；runtime_bounds_m/status 供
## 生成器门禁与 footprint 使用。
func _merge_processor_metadata(record: Dictionary) -> void:
	var metadata_path := str(record.get("path", "")).get_base_dir().path_join("asset_metadata.json")
	if metadata_path == "" or not FileAccess.file_exists(metadata_path):
		return
	var file := FileAccess.open(metadata_path, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return
	var metadata: Dictionary = parsed
	if metadata.has("ground_offset_m"):
		var world_value = record.get("world_editor", {})
		var world: Dictionary = world_value if world_value is Dictionary else {}
		var placement_value = world.get("placement", {})
		var placement: Dictionary = placement_value if placement_value is Dictionary else {}
		placement["ground_offset_m"] = float(metadata.get("ground_offset_m", 0.0))
		world["placement"] = placement
		record["world_editor"] = world
	if metadata.has("runtime_bounds_m"):
		record["runtime_bounds_m"] = metadata.get("runtime_bounds_m", [1.0, 1.0, 1.0])
	if metadata.has("status"):
		record["status"] = str(metadata.get("status", "unregistered"))

func _normalize_world_editor_block(record: Dictionary) -> void:
	var type_value := str(record.get("type", "decoration")).to_lower()
	var kind := "prop"
	if type_value == "building":
		kind = "building"
	elif type_value == "tree":
		kind = "vegetation"
	elif type_value == "terrain":
		kind = "terrain"
	elif type_value == "water":
		kind = "water"
	elif type_value == "npc":
		kind = "npc"
	var placement_rules: Dictionary = record.get("placement_rules", {}) if record.get("placement_rules", {}) is Dictionary else {}
	var max_slope := 12.0 if kind in ["building", "structure"] else 35.0
	if bool(placement_rules.get("rough_ground", false)):
		max_slope = 45.0
	var existing_world: Dictionary = record.get("world_editor", {}) if record.get("world_editor", {}) is Dictionary else {}
	var existing_placement: Dictionary = existing_world.get("placement", {}) if existing_world.get("placement", {}) is Dictionary else {}
	var placement := {
		"surface": str(existing_placement.get("surface", "terrain")),
		"snap": "ground" if bool(placement_rules.get("flat_ground", true)) else str(existing_placement.get("snap", "ground")),
		"max_slope_deg": float(existing_placement.get("max_slope_deg", max_slope)),
		"ground_offset_m": float(existing_placement.get("ground_offset_m", 0.0)),
		"clearance_m": maxf(float(existing_placement.get("clearance_m", 0.0)), 0.0),
		"allow_rotation_y": bool(existing_placement.get("allow_rotation_y", true)),
		"allow_mirror": bool(existing_placement.get("allow_mirror", false)),
		"allow_overlap": not bool(placement_rules.get("avoid_overlap", true))
	}
	record["world_editor"] = {
		"kind": kind,
		"tags": record.get("tags", []),
		"suitable_zones": record.get("allowed_zone", []),
		"bounds_m": record.get("bounds_m", record.get("dimensions_m", [1.0, 1.0, 1.0])),
		"pivot": record.get("pivot", [0.0, 0.0, 0.0]),
		"placement": placement,
		"connectors": existing_world.get("connectors", []),
		"lod": {
			"lod_assets": existing_world.get("lod", {}).get("lod_assets", ["", "", ""]) if existing_world.get("lod", {}) is Dictionary else ["", "", ""],
			"distances_m": existing_world.get("lod", {}).get("distances_m", [0.0, 80.0, 220.0]) if existing_world.get("lod", {}) is Dictionary else [0.0, 80.0, 220.0]
		},
		"cost": {
			"triangle_estimate": int(record.get("triangle_count", 0)),
			"draw_call_estimate": int(record.get("mesh_count", 0)),
			"collision_shape_count": int(record.get("collision_count", 0))
		}
	}

func _build_manifest_index(root_path: String) -> Dictionary:
	var index: Dictionary = {}
	_index_manifest_directory(root_path, index)
	return index

func _index_manifest_directory(path: String, index: Dictionary) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not file_name.begins_with("."):
			var child_path := path.path_join(file_name)
			if directory.current_is_dir():
				_index_manifest_directory(child_path, index)
			elif file_name.to_lower().contains("manifest") and file_name.to_lower().ends_with(".json"):
				_index_manifest_file(child_path, index)
		file_name = directory.get_next()
	directory.list_dir_end()

func _index_manifest_file(path: String, index: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed != null:
		_index_manifest_value(parsed, index, {})

func _index_manifest_value(value, index: Dictionary, inherited: Dictionary) -> void:
	if value is Dictionary:
		var current: Dictionary = inherited.duplicate(true)
		for field in ["asset_id", "name", "category", "status", "style", "tags", "dimensions_m", "approximate_dimensions_m", "world_editor", "preview", "preview_file"]:
			if value.has(field):
				current[field] = value[field]
		for field in ["export_file", "runtime_glb", "path", "godot_scene"]:
			var candidate := str(value.get(field, ""))
			if candidate.begins_with("res://") and SUPPORTED_EXTENSIONS.has(candidate.get_extension().to_lower()):
				index[candidate] = current.duplicate(true)
		for child in value.values():
			_index_manifest_value(child, index, current)
	elif value is Array:
		for child in value:
			_index_manifest_value(child, index, inherited)

func _scan_asset_directory(path: String, paths: Array[String]) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not file_name.begins_with("."):
			var child_path := path.path_join(file_name)
			if directory.current_is_dir():
				_scan_asset_directory(child_path, paths)
			elif _is_supported_asset(file_name):
				paths.append(child_path)
		file_name = directory.get_next()
	directory.list_dir_end()

func _is_supported_asset(file_name: String) -> bool:
	return SUPPORTED_EXTENSIONS.has(file_name.get_extension().to_lower())

func _database_preview(records: Array, root_path: String) -> Dictionary:
	return {
		"format_version": 1,
		"schema": "mmorpg_asset_database",
		"asset_root": root_path,
		"generated_at": "",
		"assets": records,
		"stats": {"asset_count": records.size()}
	}

func _manifest_dimensions(manifest: Dictionary, fallback: Array) -> Array:
	var value = manifest.get("dimensions_m", manifest.get("approximate_dimensions_m", fallback))
	if value is Dictionary:
		return [float(value.get("width", fallback[0])), float(value.get("height", fallback[1])), float(value.get("depth", fallback[2]))]
	return _array3(value, fallback)

func _type_from_manifest(category: String, path: String) -> String:
	var text := (category + " " + path).to_lower()
	if text.contains("building") or text.contains("house") or text.contains("shrine") or text.contains("teahouse"):
		return "building"
	if text.contains("tree") or text.contains("bamboo") or text.contains("reed") or text.contains("nature"):
		return "tree"
	if text.contains("npc") or text.contains("character") or text.contains("player") or text.contains("enemy"):
		return "npc"
	if text.contains("water") or text.contains("river") or text.contains("pond"):
		return "water"
	if text.contains("terrain") or text.contains("ground"):
		return "terrain"
	return "decoration"

func _infer_editor_category(path: String, category: String) -> String:
	var normalized := (path + " " + category).to_lower()
	if normalized.contains("effect") or normalized.contains("vfx") or normalized.contains("particle"):
		return "Effects"
	if normalized.contains("npc") or normalized.contains("character") or normalized.contains("player") or normalized.contains("enemy"):
		return "NPC"
	if normalized.contains("tree") or normalized.contains("bamboo") or normalized.contains("reed") or normalized.contains("nature"):
		return "Trees"
	if normalized.contains("rock") or normalized.contains("stone") or normalized.contains("boulder"):
		return "Rocks"
	if normalized.contains("building") or normalized.contains("house") or normalized.contains("shrine") or normalized.contains("teahouse"):
		return "Buildings"
	return "Props"

func _generated_asset_id(path: String) -> String:
	return "art.auto.%s_%s" % [path.get_file().get_basename().to_lower(), str(abs(path.hash()))]

func _array3(value, fallback: Array) -> Array:
	if value is Vector3:
		return [float(value.x), float(value.y), float(value.z)]
	if value is Array and value.size() >= 3:
		return [float(value[0]), float(value[1]), float(value[2])]
	return fallback.duplicate()

func _string_array(value) -> Array[String]:
	var output: Array[String] = []
	if not value is Array:
		return output
	for child in value:
		var text := str(child).strip_edges()
		if text != "" and not output.has(text):
			output.append(text)
	return output

func _directory_exists(path: String) -> bool:
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))

func _directory_exists_exact(path: String) -> bool:
	if path != PRIMARY_ASSET_ROOT:
		return _directory_exists(path)
	var root := DirAccess.open("res://")
	if root == null:
		return false
	root.list_dir_begin()
	var entry := root.get_next()
	while entry != "":
		if entry == "Assets" and root.current_is_dir():
			root.list_dir_end()
			return true
		entry = root.get_next()
	root.list_dir_end()
	return false

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
