@tool
extends RefCounted

const CONFIG_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd")
const MODEL_ANALYZER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_model_analyzer.gd")

var _model_analyzer: RefCounted

func _init() -> void:
	_model_analyzer = MODEL_ANALYZER_SCRIPT.new()

func scan(root_path: String = CONFIG_SCRIPT.RAW_ROOT, _options: Dictionary = {}) -> Dictionary:
	var result := {
		"ok": true,
		"schema": "mmorpg_asset_processor_scan",
		"version": CONFIG_SCRIPT.PIPELINE_VERSION,
		"root": root_path,
		"models": [],
		"textures": [],
		"records": [],
		"errors": [],
		"warnings": [],
		"summary": {},
	}
	if not _directory_exists(root_path):
		result["ok"] = false
		result["errors"].append(_issue("RAW_ROOT_MISSING", root_path, "Raw Asset 目录不存在。"))
		return result
	var model_paths: Array[String] = []
	var texture_paths: Array[String] = []
	_scan_directory(root_path, model_paths, texture_paths)
	model_paths.sort()
	texture_paths.sort()
	var texture_records: Array[Dictionary] = []
	for texture_path in texture_paths:
		var texture := _scan_texture(texture_path, root_path)
		texture_records.append(texture)
		result["records"].append(texture)
	var model_records: Array[Dictionary] = []
	for model_path in model_paths:
		var analyzed: Dictionary = _model_analyzer.analyze(model_path)
		var record := _build_model_record(model_path, root_path, analyzed, texture_records)
		model_records.append(record)
		result["records"].append(record)
		if not bool(analyzed.get("ok", false)):
			result["warnings"].append_array(analyzed.get("errors", []))
	result["models"] = model_records
	result["textures"] = texture_records
	result["summary"] = _build_summary(model_records, texture_records)
	result["ok"] = result["errors"].is_empty()
	return result

func _build_model_record(path: String, root_path: String, analyzed: Dictionary, texture_records: Array[Dictionary]) -> Dictionary:
	var analysis: Dictionary = analyzed.get("analysis", {}) if analyzed.get("analysis", {}) is Dictionary else {}
	var category := str(analyzed.get("category", CONFIG_SCRIPT.category_from_path(path)))
	var record := {
		"asset_kind": "model",
		"asset_id": "raw.%s" % str(abs(path.hash())),
		"name": path.get_file().get_basename(),
		"path": path,
		"relative_path": CONFIG_SCRIPT.relative_to(root_path, path),
		"source_root": root_path,
		"source_format": path.get_extension().to_lower(),
		"source_file_size_bytes": CONFIG_SCRIPT.file_size(path),
		"source_signature": analyzed.get("source_signature", {}),
		"category": category,
		"type": category,
		"analysis_status": "ok" if bool(analyzed.get("ok", false)) else "blocked",
		"analysis": analysis,
		"triangle_count": int(analysis.get("triangle_count", 0)),
		"vertex_count": int(analysis.get("vertex_count", 0)),
		"face_count": int(analysis.get("face_count", analysis.get("triangle_count", 0))),
		"material_count": int(analysis.get("material_count", 0)),
		"texture_count": int(analysis.get("texture_count", 0)),
		"bone_count": int(analysis.get("bone_count", 0)),
		"animation_count": int(analysis.get("animation_count", 0)),
		"collision_count": int(analysis.get("collision_shape_count", 0)),
		"materials": analysis.get("materials", []),
		"skeletons": analysis.get("skeletons", []),
		"animations": analysis.get("animations", []),
		"dimensions_m": analysis.get("bounds", {}).get("size", [0.0, 0.0, 0.0]) if analysis.get("bounds", {}) is Dictionary else [0.0, 0.0, 0.0],
		"textures": [],
		"related_texture_paths": [],
		"optimization_status": "not_processed",
		"output_paths": {},
		"warnings": analyzed.get("warnings", []),
		"errors": analyzed.get("errors", []),
	}
	var embedded_textures: Array = analysis.get("texture_details", []) if analysis.get("texture_details", []) is Array else []
	record["embedded_textures"] = embedded_textures
	var related := _related_textures(path, texture_records)
	record["related_texture_paths"] = related
	for texture_path in related:
		var texture_record := _texture_by_path(texture_path, texture_records)
		if not texture_record.is_empty():
			record["textures"].append(texture_record)
	var texture_summary := _texture_summary(record["textures"])
	if record["textures"].is_empty() and not embedded_textures.is_empty():
		texture_summary = _texture_summary(embedded_textures)
	record["texture_summary"] = texture_summary
	return record

func _scan_texture(path: String, root_path: String) -> Dictionary:
	var image := Image.new()
	var error := image.load(ProjectSettings.globalize_path(path))
	var role_info: Dictionary = CONFIG_SCRIPT.texture_role_from_path(path)
	var role := str(role_info.get("role", "unknown"))
	var policy: Dictionary = CONFIG_SCRIPT.texture_policy(role)
	var width := image.get_width() if error == OK else 0
	var height := image.get_height() if error == OK else 0
	return {
		"asset_kind": "texture",
		"asset_id": "raw.%s" % str(abs(path.hash())),
		"name": path.get_file().get_basename(),
		"path": path,
		"relative_path": CONFIG_SCRIPT.relative_to(root_path, path),
		"source_root": root_path,
		"source_format": path.get_extension().to_lower(),
		"source_file_size_bytes": CONFIG_SCRIPT.file_size(path),
		"width": width,
		"height": height,
		"channels": 4 if error == OK and image.detect_alpha() else 3,
		"has_alpha": error == OK and image.detect_alpha(),
		"role": role,
		"semantic_role": role,
		"role_source": role_info.get("source", "unknown"),
		"role_confidence": role_info.get("confidence", "none"),
		"semantic_status": "suggestion" if role != "unknown" else "review_required",
		"color_space": policy.get("color_space", "unknown"),
		"requires_lossless": bool(policy.get("requires_lossless", true)),
		"godot_import": policy.get("godot_import", "review_required"),
		"normal_convention": policy.get("normal_convention", ""),
		"load_status": "ok" if error == OK else "error",
		"error": "" if error == OK else "无法读取贴图：%s" % error_string(error),
	}

func _build_summary(models: Array[Dictionary], textures: Array[Dictionary]) -> Dictionary:
	var triangles := 0
	var materials := 0
	var texture_count := 0
	var model_bytes := 0
	var embedded_texture_count := 0
	var embedded_texture_bytes := 0
	var largest_texture := {"path": "", "width": 0, "height": 0}
	for model in models:
		triangles += int(model.get("triangle_count", 0))
		materials += int(model.get("material_count", 0))
		texture_count += int(model.get("texture_count", 0))
		model_bytes += int(model.get("source_file_size_bytes", 0))
		for value in model.get("embedded_textures", []):
			if not value is Dictionary:
				continue
			var embedded: Dictionary = value
			embedded_texture_count += 1
			embedded_texture_bytes += int(embedded.get("bytes", 0))
			var embedded_area := int(embedded.get("width", 0)) * int(embedded.get("height", 0))
			var largest_area := int(largest_texture.get("width", 0)) * int(largest_texture.get("height", 0))
			if embedded_area > largest_area:
				largest_texture = {"path": embedded.get("path", ""), "width": embedded.get("width", 0), "height": embedded.get("height", 0), "bytes": embedded.get("bytes", 0), "format": embedded.get("format", "")}
	for texture in textures:
		var area := int(texture.get("width", 0)) * int(texture.get("height", 0))
		var largest_area := int(largest_texture.get("width", 0)) * int(largest_texture.get("height", 0))
		if area > largest_area:
			largest_texture = {"path": texture.get("path", ""), "width": texture.get("width", 0), "height": texture.get("height", 0)}
	return {
		"model_count": models.size(),
		"texture_file_count": textures.size(),
		"triangle_count": triangles,
		"material_count": materials,
		"referenced_texture_count": texture_count,
		"source_model_bytes": model_bytes,
		"embedded_texture_count": embedded_texture_count,
		"embedded_texture_bytes": embedded_texture_bytes,
		"largest_texture": largest_texture,
	}

func _related_textures(model_path: String, texture_records: Array[Dictionary]) -> Array[String]:
	var output: Array[String] = []
	var model_dir := model_path.get_base_dir()
	var model_stem := model_path.get_file().get_basename().to_lower()
	for texture in texture_records:
		var texture_path := str(texture.get("path", ""))
		if texture_path.get_base_dir() != model_dir:
			continue
		var texture_stem := texture_path.get_file().get_basename().to_lower()
		if texture_stem.begins_with(model_stem) or model_stem.begins_with(texture_stem) or _shares_token(model_stem, texture_stem):
			output.append(texture_path)
	return output

func _shares_token(left: String, right: String) -> bool:
	for token in left.replace("-", "_").split("_"):
		if token.length() >= 4 and right.contains(token):
			return true
	return false

func _texture_by_path(path: String, records: Array[Dictionary]) -> Dictionary:
	for record in records:
		if str(record.get("path", "")) == path:
			return record
	return {}

func _texture_summary(records: Array) -> Dictionary:
	var largest := {"path": "", "width": 0, "height": 0}
	var roles: Dictionary = {}
	for value in records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		var role := str(record.get("role", "unknown"))
		roles[role] = int(roles.get(role, 0)) + 1
		var area := int(record.get("width", 0)) * int(record.get("height", 0))
		var current_area := int(largest.get("width", 0)) * int(largest.get("height", 0))
		if area > current_area:
			largest = {"path": record.get("path", ""), "width": record.get("width", 0), "height": record.get("height", 0)}
	return {"count": records.size(), "roles": roles, "largest": largest}

func _texture_role(path: String) -> String:
	return str(CONFIG_SCRIPT.texture_role_from_path(path).get("role", "unknown"))

func _scan_directory(path: String, models: Array[String], textures: Array[String]) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not file_name.begins_with("."):
			var child_path := path.path_join(file_name)
			if directory.current_is_dir():
				_scan_directory(child_path, models, textures)
			else:
				var extension := file_name.get_extension().to_lower()
				if CONFIG_SCRIPT.MODEL_EXTENSIONS.has(extension):
					models.append(child_path)
				elif CONFIG_SCRIPT.TEXTURE_EXTENSIONS.has(extension):
					textures.append(child_path)
		file_name = directory.get_next()
	directory.list_dir_end()

func _directory_exists(path: String) -> bool:
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))

func _contains_any(text: String, terms: Array) -> bool:
	for term in terms:
		if text.contains(str(term)):
			return true
	return false

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
