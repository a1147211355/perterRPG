@tool
extends RefCounted

const CONFIG_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd")

## Process one sidecar texture without changing the read-only source.
## `texture_record` may carry a contract/material binding.  A filename is
## only a low-confidence fallback and never overrides an explicit role.
func process_file(source_path: String, output_directory: String, category: String, max_size: int = 0, format: String = "", texture_record: Dictionary = {}) -> Dictionary:
	var role_info: Dictionary = _resolve_role(source_path, texture_record)
	var role := str(role_info.get("role", "unknown"))
	var policy: Dictionary = CONFIG_SCRIPT.texture_policy(role)
	var semantic_status := "review_required" if role == "unknown" else "resolved"
	var result := {
		"ok": false,
		"source_path": source_path,
		"output_path": "",
		"role": role,
		"semantic_role": role,
		"role_source": role_info.get("source", "unknown"),
		"role_confidence": role_info.get("confidence", "none"),
		"semantic_status": semantic_status,
		"status": semantic_status,
		"color_space": policy.get("color_space", "unknown"),
		"godot_import": policy.get("godot_import", "review_required"),
		"normal_convention": policy.get("normal_convention", ""),
		"mipmap": bool(policy.get("mipmap", true)),
		"requires_lossless": bool(policy.get("requires_lossless", true)),
		"channel_packing": policy.get("channel_packing", {}),
		"errors": [],
		"warnings": [],
	}
	if role == "unknown":
		result["warnings"].append(_issue("TEXTURE_ROLE_UNKNOWN_REVIEW", source_path, "texture semantic role is not registered; lossless PNG was emitted for review", "review"))
	if not CONFIG_SCRIPT.TEXTURE_EXTENSIONS.has(source_path.get_extension().to_lower()):
		result["status"] = "blocked"
		result["errors"].append(_issue("TEXTURE_EXTENSION_UNSUPPORTED", source_path, "texture extension is not supported"))
		return result
	var image := Image.new()
	var load_error := image.load(ProjectSettings.globalize_path(source_path))
	if load_error != OK:
		result["status"] = "blocked"
		result["errors"].append(_issue("TEXTURE_LOAD_FAILED", source_path, "texture load failed: %s" % error_string(load_error)))
		return result
	var profile := CONFIG_SCRIPT.profile_for(category)
	var target_size := max_size if max_size > 0 else int(profile.get("texture_max", 1024))
	var before_size := Vector2i(image.get_width(), image.get_height())
	var after_size := before_size
	if maxi(before_size.x, before_size.y) > target_size:
		var ratio := float(target_size) / float(maxi(before_size.x, before_size.y))
		after_size = Vector2i(maxi(1, int(round(before_size.x * ratio))), maxi(1, int(round(before_size.y * ratio))))
		image.resize(after_size.x, after_size.y, Image.INTERPOLATE_LANCZOS)
	var format_result: Dictionary = _select_output_format(role, policy, format, source_path)
	var output_format := str(format_result.get("format", "png"))
	result["format_before"] = _mime_for_extension(source_path.get_extension().to_lower())
	result["format_after"] = _mime_for_extension(output_format)
	result["format"] = output_format
	result["lossy"] = output_format == "webp"
	result["quality"] = float(format_result.get("quality", 1.0))
	result["format_policy"] = format_result.get("policy", "semantic_default")
	result["warnings"].append_array(format_result.get("warnings", []))
	if str(format_result.get("status", "resolved")) == "review_required":
		result["status"] = "review_required"
		result["semantic_status"] = "review_required"
	var output_path := output_directory.path_join("textures").path_join(source_path.get_file().get_basename() + "_optimized." + output_format)
	if not _ensure_directory(output_path.get_base_dir()):
		result["status"] = "blocked"
		result["errors"].append(_issue("TEXTURE_OUTPUT_DIRECTORY_FAILED", output_path, "unable to create texture output directory"))
		return result
	var save_error: Error
	if output_format == "webp":
		save_error = image.save_webp(ProjectSettings.globalize_path(output_path), float(format_result.get("quality", 0.95)))
	else:
		save_error = image.save_png(ProjectSettings.globalize_path(output_path))
	if save_error != OK:
		result["status"] = "blocked"
		result["errors"].append(_issue("TEXTURE_SAVE_FAILED", output_path, "%s save failed: %s" % [output_format.to_upper(), error_string(save_error)]))
		return result
	result["ok"] = true
	result["output_path"] = output_path
	result["source_bytes"] = CONFIG_SCRIPT.file_size(source_path)
	result["output_bytes"] = CONFIG_SCRIPT.file_size(output_path)
	result["source_size"] = [before_size.x, before_size.y]
	result["output_size"] = [after_size.x, after_size.y]
	result["max_size"] = target_size
	result["has_alpha"] = image.detect_alpha()
	result["category"] = CONFIG_SCRIPT.normalize_category(category)
	result["reduction_percent"] = _reduction_percent(int(result["source_bytes"]), int(result["output_bytes"]))
	result["godot_import_evidence"] = {
		"color_space": result["color_space"],
		"mipmap": result["mipmap"],
		"import_mode": result["godot_import"],
		"normal_map": role == "normal",
		"normal_convention": result["normal_convention"],
		"channel_packing": result["channel_packing"],
		"status": "pending_godot_import",
	}
	return result

func process_files(texture_records: Array, output_directory: String, category: String, max_size: int = 0, contract: Dictionary = {}) -> Dictionary:
	var result := {"ok": true, "status": "completed", "records": [], "errors": [], "warnings": [], "review_required": 0, "semantic_summary": {}}
	var seen: Dictionary = {}
	for value in texture_records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		var source_path := str(record.get("path", ""))
		if source_path == "" or seen.has(source_path):
			continue
		seen[source_path] = true
		var semantic_record := record.duplicate(true)
		var contract_semantics: Dictionary = _contract_semantics_for(contract, source_path, record)
		if not contract_semantics.is_empty():
			semantic_record["semantic_role"] = str(contract_semantics.get("role", contract_semantics.get("semantic_role", "unknown")))
			semantic_record["role"] = semantic_record["semantic_role"]
			semantic_record["role_source"] = "contract"
			semantic_record["role_confidence"] = "explicit"
		var processed := process_file(source_path, output_directory, category, max_size, "", semantic_record)
		result["records"].append(processed)
		result["errors"].append_array(processed.get("errors", []))
		result["warnings"].append_array(processed.get("warnings", []))
		if str(processed.get("status", "")) == "review_required":
			result["review_required"] = int(result["review_required"]) + 1
			result["status"] = "review_required"
		var role := str(processed.get("role", "unknown"))
		var summary: Dictionary = result["semantic_summary"]
		var role_summary: Dictionary = summary.get(role, {"count": 0, "formats": [], "color_spaces": [], "lossless": true})
		role_summary["count"] = int(role_summary.get("count", 0)) + 1
		var output_mime := str(processed.get("format_after", ""))
		var formats: Array = role_summary.get("formats", [])
		if not formats.has(output_mime):
			formats.append(output_mime)
		role_summary["formats"] = formats
		var color_spaces: Array = role_summary.get("color_spaces", [])
		var color_space := str(processed.get("color_space", "unknown"))
		if not color_spaces.has(color_space):
			color_spaces.append(color_space)
		role_summary["color_spaces"] = color_spaces
		role_summary["lossless"] = bool(role_summary.get("lossless", true)) and not bool(processed.get("lossy", false))
		summary[role] = role_summary
	if not result["errors"].is_empty():
		result["ok"] = false
		result["status"] = "blocked"
	return result

func build_atlas_plan(texture_records: Array, output_directory: String, category: String) -> Dictionary:
	## Atlas generation is only safe when the model UVs are rewritten together.
	## This plan is intentionally explicit so the future UV adapter can consume it.
	var profile := CONFIG_SCRIPT.profile_for(category)
	var entries: Array = []
	for value in texture_records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		entries.append({
			"source_path": record.get("path", ""),
			"role": record.get("semantic_role", record.get("role", "unknown")),
			"source_size": [record.get("width", 0), record.get("height", 0)],
			"slot": entries.size(),
		})
	var plan := {
		"enabled": false,
		"status": "blocked_pending_uv_rewrite",
		"reason": "Atlas requires a UV rewrite adapter; only a deterministic plan is registered",
		"category": CONFIG_SCRIPT.normalize_category(category),
		"max_texture_size": int(profile.get("texture_max", 1024)),
		"output_directory": output_directory,
		"entries": entries,
		"uv_rewrite_required": true,
	}
	return plan

func _resolve_role(source_path: String, texture_record: Dictionary) -> Dictionary:
	var has_explicit_role := texture_record.has("semantic_role") or texture_record.has("role")
	var explicit_role := str(texture_record.get("semantic_role", texture_record.get("role", ""))).strip_edges()
	if has_explicit_role and not explicit_role.is_empty():
		var normalized_role := CONFIG_SCRIPT.normalize_texture_role(explicit_role)
		return {
			"role": normalized_role,
			"source": str(texture_record.get("role_source", "record")),
			"confidence": str(texture_record.get("role_confidence", "explicit")),
		}
	var inferred: Dictionary = CONFIG_SCRIPT.texture_role_from_path(source_path)
	return inferred

func _contract_semantics_for(contract: Dictionary, source_path: String, record: Dictionary) -> Dictionary:
	var semantics = contract.get("texture_semantics", {})
	if semantics is Dictionary:
		var semantic_map: Dictionary = semantics
		for key in [source_path, source_path.get_file(), record.get("relative_path", ""), record.get("name", "")]:
			if str(key) != "" and semantic_map.get(str(key), null) is Dictionary:
				return semantic_map[str(key)].duplicate(true)
		if semantic_map.has("role") or semantic_map.has("semantic_role"):
			return semantic_map.duplicate(true)
		for role_key in semantic_map.keys():
			var role_value = semantic_map[role_key]
			if role_value is Array and (role_value as Array).has(source_path.get_file()):
				return {"role": str(role_key)}
	elif semantics is Array:
		for value in semantics:
			if not value is Dictionary:
				continue
			var item: Dictionary = value
			var item_path := str(item.get("path", item.get("source_path", item.get("name", ""))))
			if item_path == source_path or item_path == source_path.get_file() or item_path == str(record.get("relative_path", "")):
				return item.duplicate(true)
	return {}

func _select_output_format(role: String, policy: Dictionary, requested: String, source_path: String) -> Dictionary:
	var output_format := str(policy.get("default_format", "png"))
	var quality := 1.0
	var status := "resolved"
	var warnings: Array = []
	var requested_format := requested.to_lower().strip_edges()
	if requested_format.begins_with("."):
		requested_format = requested_format.substr(1)
	if requested_format.is_empty():
		return {"format": output_format, "quality": quality, "status": status, "policy": "semantic_default", "warnings": warnings}
	if requested_format not in ["png", "webp"]:
		warnings.append(_issue("TEXTURE_FORMAT_UNSUPPORTED", source_path, "requested format %s is not part of the semantic policy; PNG selected" % requested_format, "warning"))
		return {"format": output_format, "quality": quality, "status": status, "policy": "semantic_fallback", "warnings": warnings}
	if requested_format == "webp":
		var allowed_lossy: Array = policy.get("allowed_lossy_formats", [])
		if not allowed_lossy.has("webp") or bool(policy.get("requires_lossless", true)):
			warnings.append(_issue("TEXTURE_LOSSY_FORMAT_BLOCKED", source_path, "%s requires lossless output; WebP request was replaced with PNG" % role, "warning"))
			return {"format": output_format, "quality": quality, "status": status, "policy": "lossless_guard", "warnings": warnings}
		output_format = "webp"
		quality = float(policy.get("webp_quality", 0.95))
		status = "review_required"
		warnings.append(_issue("TEXTURE_LOSSY_VISUAL_GATE_REQUIRED", source_path, "Base Color/Emission WebP requires Godot fixed-camera visual confirmation", "review"))
	return {"format": output_format, "quality": quality, "status": status, "policy": "explicit_request", "warnings": warnings}

func _texture_role(path: String) -> String:
	return str(CONFIG_SCRIPT.texture_role_from_path(path).get("role", "unknown"))

func _mime_for_extension(extension: String) -> String:
	match extension.to_lower():
		"png":
			return "image/png"
		"webp":
			return "image/webp"
		"jpg", "jpeg":
			return "image/jpeg"
		"tga":
			return "image/x-tga"
	return "image/%s" % extension.to_lower()

func _ensure_directory(path: String) -> bool:
	return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path)) == OK or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))

func _reduction_percent(before: int, after: int) -> float:
	if before <= 0:
		return 0.0
	return snappedf((1.0 - float(after) / float(before)) * 100.0, 0.1)

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
