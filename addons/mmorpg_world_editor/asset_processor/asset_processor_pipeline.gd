@tool
extends RefCounted

const CONFIG_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd")
const SCANNER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_scanner.gd")
const TEXTURE_PROCESSOR_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_texture_processor.gd")
const BACKEND_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_backend_adapter.gd")
const COLLISION_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_collision_generator.gd")
const CONTRACT_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_request_contract.gd")

var scanner: RefCounted
var texture_processor: RefCounted
var backend: RefCounted
var collision_generator: RefCounted
var last_scan: Dictionary = {}
var last_batch: Dictionary = {}
var logs: Array[String] = []

func _init() -> void:
	scanner = SCANNER_SCRIPT.new()
	texture_processor = TEXTURE_PROCESSOR_SCRIPT.new()
	backend = BACKEND_SCRIPT.new()
	collision_generator = COLLISION_SCRIPT.new()

func scan(root_path: String = CONFIG_SCRIPT.RAW_ROOT, options: Dictionary = {}) -> Dictionary:
	var result: Dictionary = scanner.scan(root_path, options)
	last_scan = result
	logs.clear()
	_log("扫描 %s：模型 %d，贴图 %d。" % [root_path, result.get("models", []).size(), result.get("textures", []).size()])
	if not bool(result.get("ok", false)):
		_log("扫描失败：%d 个错误。" % result.get("errors", []).size(), true)
	else:
		_log("扫描完成：%s。" % _summary_text(result.get("summary", {})))
	_write_json(CONFIG_SCRIPT.SCAN_DATABASE_PATH, result)
	return result

func process_record(record: Dictionary, options: Dictionary = {}) -> Dictionary:
	var output := {
		"ok": true,
		"asset_id": str(record.get("asset_id", "")),
		"source_path": str(record.get("path", "")),
		"status": "completed",
		"output_directory": "",
		"output_paths": {},
		"backend": [],
		"textures": [],
		"collision": {},
		"warnings": [],
		"errors": [],
	}
	if str(record.get("asset_kind", "model")) != "model":
		output["status"] = "skipped"
		return output
	var source_path := str(record.get("path", ""))
	var source_root := str(record.get("source_root", CONFIG_SCRIPT.RAW_ROOT))
	var output_root := str(options.get("output_root", CONFIG_SCRIPT.GAME_ROOT))
	var output_directory := CONFIG_SCRIPT.output_directory_for(source_root, source_path, output_root)
	var contract_result: Dictionary = record.get("contract_validation", {}) if record.get("contract_validation", {}) is Dictionary else {}
	var require_contract := bool(options.get("require_asset_request", false))
	var contract_path := str(options.get("asset_request_path", record.get("contract_path", "")))
	if require_contract and not bool(contract_result.get("ok", false)):
		contract_result = CONTRACT_SCRIPT.load_and_validate(contract_path, source_path)
	if require_contract:
		output["contract_validation"] = contract_result.duplicate(true)
		if not bool(contract_result.get("ok", false)):
			output["ok"] = false
			output["status"] = "blocked"
			output["errors"].append_array(contract_result.get("errors", []))
			return output
	var contract: Dictionary = contract_result.get("contract", {}) if contract_result.get("contract", {}) is Dictionary else {}
	var category_suggestion := CONFIG_SCRIPT.normalize_category(str(record.get("category_suggestion", record.get("category", "prop"))))
	var category := category_suggestion
	var profile_name := ""
	if require_contract:
		profile_name = str(contract.get("processing_profile", "")).strip_edges().to_lower()
		category = CONFIG_SCRIPT.normalize_category(profile_name)
		output["asset_id"] = str(contract.get("asset_id", record.get("asset_id", "")))
		output["contract_path"] = contract_path
		output["contract_asset_id"] = str(contract.get("asset_id", ""))
		output["category_suggestion"] = category_suggestion
		var override_value := str(options.get("category_override", "")).strip_edges()
		if not override_value.is_empty() and CONFIG_SCRIPT.normalize_category(override_value) != category:
			output["warnings"].append(_issue("ASSET_REQUEST_CATEGORY_OVERRIDE_IGNORED", source_path, "category_override is only a suggestion; the registered contract controls processing"))
			output["status"] = "review_required"
	# Contract-driven processing owns its Game Asset output layout. Since
	# TASK_132 unified raw sources under Assets_RAW/Source_GLB (flat names
	# `TASK_###_<content_slug>.glb`), the source relative path can no longer
	# carry the `TASK_###/<asset_id>/` hierarchy; the contract (expected_output_dir
	# or task_id + asset_id) is authoritative instead. A contract that declares
	# expected_output_dir under the caller output_root wins, so ASSET_DIRECTORY_STANDARD
	# layouts (Assets_Game/env/<asset_id>/) are honored; an explicit caller
	# output_root still protects scratch/isolated runs that target a foreign
	# root. Non-contract scans keep the legacy source-relative layout.
	if require_contract:
		var explicit_output_root := str(options.get("output_root", "")).strip_edges()
		var expected_output_dir := str(contract.get("expected_output_dir", "")).strip_edges().replace("\\", "/").trim_suffix("/")
		if not explicit_output_root.is_empty() and not expected_output_dir.begins_with(explicit_output_root):
			expected_output_dir = ""
		if expected_output_dir.is_empty():
			var contract_task := str(contract.get("task_id", "")).strip_edges()
			var contract_asset := str(contract.get("asset_id", "")).strip_edges()
			if not contract_task.is_empty() and not contract_asset.is_empty():
				expected_output_dir = output_root.path_join(contract_task).path_join(contract_asset)
		if not expected_output_dir.is_empty():
			output_directory = expected_output_dir
	output["output_directory"] = output_directory
	var profile := CONFIG_SCRIPT.profile_for(category)
	if require_contract and not CONFIG_SCRIPT.has_exact_profile(profile_name):
		output["ok"] = false
		output["status"] = "blocked"
		output["errors"].append(_issue("ASSET_REQUEST_PROFILE_MISSING", contract_path, "contract profile is not registered; processing was stopped"))
		return output
	var quality := str(options.get("quality", "medium"))
	var quality_profile := CONFIG_SCRIPT.quality_for(quality)
	var generate_lod := bool(options.get("generate_lod", true))
	var generate_collision := bool(options.get("generate_collision", true))
	var wearable_bounds_only := require_contract and str(contract.get("physics_collision_policy", "")) == "wearable_bounds_only_no_independent_game_collision"
	if wearable_bounds_only and contract.has("generate_physics_collision"):
		# A component contract is authoritative over a CLI default. It is
		# impossible to accidentally create a game collider for equipment.
		generate_collision = generate_collision and bool(contract.get("generate_physics_collision", false))
	var convert_texture := bool(options.get("convert_texture", true))
	var merge_materials := bool(options.get("merge_materials", false))
	var texture_max_override := int(options.get("texture_max_override", 0))
	var contract_texture_budget: Dictionary = contract.get("texture_budget", {}) if contract.get("texture_budget", {}) is Dictionary else {}
	if require_contract and int(contract_texture_budget.get("max_size", 0)) > 0:
		texture_max_override = int(contract_texture_budget.get("max_size", texture_max_override))
	var preserve_lod0_geometry := bool(options.get("preserve_lod0_geometry", false))
	var preserve_all_lod_geometry := bool(options.get("preserve_all_lod_geometry", false))
	var source_triangles := int(record.get("triangle_count", 0))
	var max_triangles := int(profile.get("max_triangles", 10000))
	var source_ratio := float(quality_profile.get("source_ratio", 0.4))
	var lod0_target := maxi(1, mini(max_triangles, int(round(float(maxi(source_triangles, 1)) * source_ratio))))
	var contract_lod: Dictionary = contract.get("lod_triangles", {}) if contract.get("lod_triangles", {}) is Dictionary else {}
	if require_contract and not contract_lod.is_empty():
		lod0_target = maxi(1, mini(max_triangles, int(contract_lod.get("lod0", lod0_target))))
	var geometry_method := str(contract.get("lod_simplification_method", profile.get("lod_simplification_method", ""))).strip_edges()
	var material_policy: Dictionary = contract_result.get("material_policy", {}) if contract_result.get("material_policy", {}) is Dictionary else {}
	if material_policy.is_empty() and category == "terrain_cliff":
		# Terrain/rock/soil are non-metal by semantic default even when an older
		# caller has not supplied a per-asset contract yet.
		material_policy = {"non_metal": true, "metallic_policy": "forced_zero", "roughness_range": [0.65, 0.9], "specular_range": [0.25, 0.5]}
	var lod_paths: Dictionary = {}
	if generate_lod:
		var level_specs: Array = []
		for level in ["lod0", "lod1", "lod2"]:
			var ratio := float(CONFIG_SCRIPT.LOD_RATIOS.get(level, 1.0))
			var target := maxi(1, int(round(float(lod0_target) * ratio)))
			if require_contract and contract_lod.has(level):
				target = maxi(1, int(contract_lod.get(level, target)))
			var preserve_level_geometry: bool = preserve_all_lod_geometry or (preserve_lod0_geometry and level == "lod0")
			if require_contract and level == "lod0" and target >= source_triangles:
				preserve_level_geometry = true
			var file_stem := str(record.get("name", source_path.get_file().get_basename()))
			var output_name := file_stem + ("_game.glb" if level == "lod0" else "_%s.glb" % level)
			var output_path := output_directory.path_join(output_name)
			var backend_report_path := output_directory.path_join(file_stem + "_backend_%s.json" % level)
			level_specs.append({
				"level": level,
				"output": output_path,
				"report": backend_report_path,
				"target": target,
				"preserve": preserve_level_geometry,
			})
		var cache_marker_path := output_directory.path_join("_source_hash_cache.json")
		var batch_result: Dictionary = backend.optimize_glb_lods(
			source_path,
			level_specs,
			texture_max_override if texture_max_override > 0 else int(profile.get("texture_max", 1024)),
			float(options.get("texture_quality", 0.82)),
			material_policy,
			geometry_method,
			cache_marker_path,
		)
		output["backend_calls"] = int(batch_result.get("backend_call_count", 0))
		var cache_value = batch_result.get("cache", {"hit": false})
		output["cache"] = cache_value if cache_value is Dictionary else {"hit": false}
		output["backend_timing"] = batch_result.get("timing", {}) if batch_result.get("timing", {}) is Dictionary else {}
		var cache_hit := bool(output["cache"].get("hit", false))
		if cache_hit:
			_log("%s 缓存命中：源哈希与处理规格未变化，跳过全部档位处理。" % str(record.get("name", "asset")))
		else:
			_log("%s 使用 1 次后端调用处理 %d 档 LOD。" % [str(record.get("name", "asset")), level_specs.size()])
		output["errors"].append_array(batch_result.get("errors", []) if batch_result.get("errors", []) is Array else [])
		output["warnings"].append_array(batch_result.get("warnings", []) if batch_result.get("warnings", []) is Array else [])
		var level_backends: Array = batch_result.get("levels", []) if batch_result.get("levels", []) is Array else []
		for index in level_backends.size():
			var backend_result: Dictionary = level_backends[index] if level_backends[index] is Dictionary else {}
			var level := str(level_specs[index].get("level", ""))
			var output_path := str(level_specs[index].get("output", ""))
			var target := int(level_specs[index].get("target", 0))
			output["backend"].append(backend_result)
			if bool(backend_result.get("ok", false)):
				var backend_warnings: Array = backend_result.get("warnings", []) if backend_result.get("warnings", []) is Array else []
				output["warnings"].append_array(backend_warnings)
				for backend_warning in backend_warnings:
					if backend_warning is Dictionary and str(backend_warning.get("severity", "")).to_lower() in ["review", "review_required"]:
						output["status"] = "review_required"
				lod_paths[level] = output_path
				output["output_paths"][level] = output_path
				var backend_report: Dictionary = backend_result.get("backend_report", {}) if backend_result.get("backend_report", {}) is Dictionary else {}
				var backend_record: Dictionary = backend_report.get("record", {}) if backend_report.get("record", {}) is Dictionary else {}
				var actual_triangles := int(backend_record.get("output_triangles", 0))
				if actual_triangles < int(round(float(target) * 0.8)):
					output["status"] = "review_required"
					output["warnings"].append(_issue("LOD_QUALITY_BELOW_CONTRACT_BUDGET", output_path, "%s output %d triangles is below the 80%% quality floor for target %d" % [level, actual_triangles, target], "review"))
				if require_contract and actual_triangles > target:
					# Rig-safe and deformation-safe clothing gates may preserve source
					# topology until an approved retopology/bake path exists. Never
					# mislabel that preserved output as meeting the lower LOD budget.
					output["status"] = "review_required"
					output["warnings"].append(_issue("LOD_OUTPUT_ABOVE_CONTRACT_BUDGET", output_path, "%s output %d triangles remains above contract target %d; topology reduction is a separate approved gate" % [level, actual_triangles, target], "review"))
				var material_gate: Dictionary = backend_record.get("material_gate", {}) if backend_record.get("material_gate", {}) is Dictionary else {}
				if str(material_gate.get("status", "")) == "review_required":
					output["status"] = "review_required"
				for texture_value in backend_record.get("texture_records", []):
					if not texture_value is Dictionary:
						continue
					var backend_texture: Dictionary = texture_value
					if str(backend_texture.get("semantic_status", "")) == "review_required":
						output["status"] = "review_required"
						output["warnings"].append(_issue("TEXTURE_ROLE_REVIEW_REQUIRED", str(backend_texture.get("name", output_path)), "embedded texture role is not bound by material semantics; user review is required", "review"))
				_log("%s %s：%s。" % [str(record.get("name", "asset")), level, _format_backend_result(backend_result)])
			else:
				output["warnings"].append_array(backend_result.get("errors", []))
				_log("%s %s 阻断：外部后端未生成有效输出。" % [str(record.get("name", "asset")), level], true)
		if not lod_paths.has("lod0"):
			output["ok"] = false
			output["status"] = "blocked"
	if convert_texture:
		var texture_inputs: Array = record.get("textures", [])
		var analysis: Dictionary = record.get("analysis", {}) if record.get("analysis", {}) is Dictionary else {}
		var embedded_texture_inputs: Array = analysis.get("texture_details", []) if analysis.get("texture_details", []) is Array else []
		# Embedded GLB images are rewritten by the backend. Do not also export
		# every similarly named sidecar texture into the same asset directory.
		if not embedded_texture_inputs.is_empty():
			texture_inputs = []
		var texture_result: Dictionary = texture_processor.process_files(
			texture_inputs,
			output_directory,
			category,
			texture_max_override if texture_max_override > 0 else int(profile.get("texture_max", 1024)),
			contract,
		)
		output["textures"] = texture_result.get("records", [])
		output["warnings"].append_array(texture_result.get("warnings", []))
		output["errors"].append_array(texture_result.get("errors", []))
		output["texture_semantic_summary"] = texture_result.get("semantic_summary", {})
		if str(texture_result.get("status", "")) == "review_required":
			output["status"] = "review_required"
		if not bool(texture_result.get("ok", false)):
			output["ok"] = false
			output["status"] = "completed_with_warnings" if lod_paths.has("lod0") else "blocked"
	if merge_materials:
		var atlas_plan: Dictionary = texture_processor.build_atlas_plan(record.get("textures", []), output_directory, category)
		output["atlas_plan"] = atlas_plan
		_write_json(output_directory.path_join("atlas_plan.json"), atlas_plan)
		output["warnings"].append(_issue("ATLAS_UV_REWRITE_PENDING", output_directory, str(atlas_plan.get("reason", "Atlas 等待 UV 改写适配器。")), "warning"))
	if wearable_bounds_only:
		output["collision"] = _wearable_bounds_record(record, contract)
	elif generate_collision and lod_paths.has("lod0"):
		var collision_mode := str(contract.get("collision_profile", profile.get("collision", "box"))) if require_contract else str(profile.get("collision", "box"))
		var collision_result: Dictionary = collision_generator.generate(record, lod_paths, output_directory, collision_mode)
		output["collision"] = collision_result.get("collision", {})
		output["warnings"].append_array(collision_result.get("warnings", []))
		output["errors"].append_array(collision_result.get("errors", []))
		if not bool(collision_result.get("ok", false)):
			output["ok"] = false
			output["status"] = "completed_with_warnings"
	var metadata := _build_metadata(record, output, category, quality, quality_profile, profile, source_triangles)
	var report := _build_report(record, output, metadata, category, quality, quality_profile, profile, source_triangles)
	_write_json(output_directory.path_join("asset_metadata.json"), metadata)
	_write_json(output_directory.path_join("optimization_report.json"), report)
	output["metadata_path"] = output_directory.path_join("asset_metadata.json")
	output["report_path"] = output_directory.path_join("optimization_report.json")
	if output["ok"] and output["status"] == "completed":
		_log("%s 完成：报告和 asset_metadata.json 已生成。" % str(record.get("name", "asset")))
	else:
		_log("%s 输出为 %s；请查看 optimization_report.json。" % [str(record.get("name", "asset")), output["status"]], true)
	return output

func process_batch(root_path: String = CONFIG_SCRIPT.RAW_ROOT, options: Dictionary = {}) -> Dictionary:
	var require_contract := bool(options.get("require_asset_request", false))
	var contract_path := str(options.get("asset_request_path", "")).strip_edges()
	var contract_result: Dictionary = {}
	if require_contract:
		contract_result = CONTRACT_SCRIPT.load_and_validate(contract_path)
	var scan_result := scan(root_path, options)
	var batch := {
		"ok": bool(scan_result.get("ok", false)),
		"root": root_path,
		"asset_request_path": contract_path,
		"asset_request_validation": contract_result.duplicate(true),
		"processed": [],
		"errors": scan_result.get("errors", []).duplicate(true),
		"warnings": scan_result.get("warnings", []).duplicate(true),
		"summary": {},
	}
	if require_contract and not bool(contract_result.get("ok", false)):
		batch["ok"] = false
		batch["errors"].append_array(contract_result.get("errors", []))
		last_batch = batch
		_write_json(CONFIG_SCRIPT.REPORT_ROOT.path_join("last_batch_report.json"), batch)
		return batch
	if not bool(scan_result.get("ok", false)):
		last_batch = batch
		return batch
	var model_filter := str(options.get("model_filter", "")).strip_edges().to_lower()
	var model_records: Array = scan_result.get("models", [])
	if model_filter != "":
		var filtered: Array = []
		for value in model_records:
			if not value is Dictionary:
				continue
			var candidate: Dictionary = value
			var candidate_name := str(candidate.get("name", "")).to_lower()
			var candidate_path := str(candidate.get("path", "")).to_lower()
			if candidate_name == model_filter or candidate_name.contains(model_filter) or candidate_path.contains(model_filter):
				filtered.append(candidate)
		model_records = filtered
		if model_records.is_empty():
			batch["errors"].append(_issue("MODEL_FILTER_NO_MATCH", root_path, "没有找到符合 model_filter 的源模型：%s" % model_filter))
	for record in model_records:
		if require_contract:
			record["asset_id"] = str(contract_result.get("asset_id", ""))
			record["category_suggestion"] = str(record.get("category", ""))
			record["contract_path"] = contract_path
			record["contract_validation"] = contract_result.duplicate(true)
			record["contract"] = contract_result.get("contract", {}).duplicate(true) if contract_result.get("contract", {}) is Dictionary else {}
			record["category"] = str(contract_result.get("processing_profile", ""))
		var output := process_record(record, options)
		batch["processed"].append(output)
		batch["errors"].append_array(output.get("errors", []))
		batch["warnings"].append_array(output.get("warnings", []))
	batch["summary"] = _batch_summary(batch["processed"])
	var cache_hits := 0
	var backend_calls := 0
	for processed in batch["processed"]:
		if not processed is Dictionary:
			continue
		var cache_value = processed.get("cache", {})
		if cache_value is Dictionary and bool(cache_value.get("hit", false)):
			cache_hits += 1
		backend_calls += int(processed.get("backend_calls", 1))
	batch["summary"]["cache_hits"] = cache_hits
	batch["summary"]["backend_calls"] = backend_calls
	var review_required := int(batch["summary"].get("review_required", 0))
	batch["ok"] = batch["errors"].is_empty() and review_required == 0
	last_batch = batch
	_write_json(CONFIG_SCRIPT.REPORT_ROOT.path_join("last_batch_report.json"), batch)
	return batch

func convert_all_textures(root_path: String = CONFIG_SCRIPT.RAW_ROOT, output_root: String = CONFIG_SCRIPT.GAME_ROOT) -> Dictionary:
	var scan_result := last_scan if str(last_scan.get("root", "")) == root_path else scan(root_path)
	var result := {"ok": true, "records": [], "errors": [], "warnings": []}
	for value in scan_result.get("textures", []):
		if not value is Dictionary:
			continue
		var texture: Dictionary = value
		var relative := CONFIG_SCRIPT.relative_to(root_path, str(texture.get("path", "")))
		var output_directory := output_root.path_join(relative.get_base_dir())
		var category := CONFIG_SCRIPT.category_from_path(str(texture.get("path", "")))
		var processed: Dictionary = texture_processor.process_file(str(texture.get("path", "")), output_directory, category, 0, "", texture)
		result["records"].append(processed)
		result["errors"].append_array(processed.get("errors", []))
		result["warnings"].append_array(processed.get("warnings", []))
	result["ok"] = result["errors"].is_empty()
	_write_json(CONFIG_SCRIPT.REPORT_ROOT.path_join("texture_batch_report.json"), result)
	return result

func _build_metadata(record: Dictionary, output: Dictionary, category: String, quality: String, quality_profile: Dictionary, profile: Dictionary, source_triangles: int) -> Dictionary:
	var lod0_backend := _backend_report_for(output, "lod0")
	var texture_records: Array = _texture_records_for_output(output)
	var output_triangles := int(lod0_backend.get("output_triangles", 0))
	var output_bytes := _file_size(str(output.get("output_paths", {}).get("lod0", "")))
	var dimensions: Array = record.get("dimensions_m", [0.0, 0.0, 0.0])
	var contract: Dictionary = record.get("contract", {}) if record.get("contract", {}) is Dictionary else {}
	var contract_target_dimensions = contract.get("target_dimensions_m", [])
	var has_contract_target_dimensions: bool = contract_target_dimensions is Array and contract_target_dimensions.size() >= 3
	var semantic_target_dimensions = contract.get("semantic_dimensions_m", contract_target_dimensions)
	var has_semantic_target_dimensions: bool = semantic_target_dimensions is Array and semantic_target_dimensions.size() >= 3
	var axis_conversion := str(contract.get("axis_conversion", "")).strip_edges()
	var scale_suggestion: Dictionary = record.get("analysis", {}).get("scale_suggestion", {}) if record.get("analysis", {}) is Dictionary else {}
	# Contract dimensions are authoritative for character and other generated
	# masters. The category-height suggestion is audit-only since 1.6.0: it is
	# NOT applied to contract-less assets, so runtime bounds stay in source
	# meters and the world generator never sees a wrongly scaled footprint.
	var scale := 1.0 if has_contract_target_dimensions else 1.0
	var output_paths: Dictionary = output.get("output_paths", {}) if output.get("output_paths", {}) is Dictionary else {}
	var collision_value = output.get("collision", {})
	var collision: Dictionary = collision_value if collision_value is Dictionary else {}
	var runtime_scene_path := str(collision.get("wrapper_scene", ""))
	var source_dimensions := [float(dimensions[0]), float(dimensions[1]), float(dimensions[2])] if dimensions.size() >= 3 else [1.0, 1.0, 1.0]
	var runtime_bounds := [source_dimensions[0] * scale, source_dimensions[1] * scale, source_dimensions[2] * scale]
	var contract_validation: Dictionary = record.get("contract_validation", {}) if record.get("contract_validation", {}) is Dictionary else {}
	var material_gate: Dictionary = lod0_backend.get("material_gate", {}) if lod0_backend.get("material_gate", {}) is Dictionary else {}
	var output_status := str(output.get("status", "completed"))
	var texture_semantic_summary: Dictionary = output.get("texture_semantic_summary", {}) if output.get("texture_semantic_summary", {}) is Dictionary else {}
	if texture_semantic_summary.is_empty() and not texture_records.is_empty():
		texture_semantic_summary = _texture_semantic_summary_for_records(texture_records)
	var contract_scale_xyz := _contract_scale_xyz(record, source_dimensions)
	var runtime_scale_xyz := [
		contract_scale_xyz[0] * scale,
		contract_scale_xyz[1] * scale,
		contract_scale_xyz[2] * scale,
	]
	# 分析器输出的 bounds 已是世界空间（Godot 放置空间，节点变换已计入），
	# 无需再做源轴→Godot 轴的交换；source_dimensions_m/dimensions_m 随之
	# 为世界尺寸（字段名保留，语义见上）。axis_conversion 仍透传供审计。
	runtime_bounds = [
		source_dimensions[0] * float(runtime_scale_xyz[0]),
		source_dimensions[1] * float(runtime_scale_xyz[1]),
		source_dimensions[2] * float(runtime_scale_xyz[2]),
	]
	# ground_offset_m 从几何 AABB 自动推导（世界 Y 最低点贴地）；人工登记值由
	# authored_fields 循环覆盖。offset 为米、不随 standard_scale/contract_scale
	# 缩放——全库实例化均不应用缩放，缩放反而会导致悬空/陷地。
	var record_analysis_value = record.get("analysis", {})
	var record_analysis: Dictionary = record_analysis_value if record_analysis_value is Dictionary else {}
	var analysis_bounds: Dictionary = record_analysis.get("bounds", {}) if record_analysis.get("bounds", {}) is Dictionary else {}
	var auto_ground := _auto_ground_offset(analysis_bounds.get("min", []), analysis_bounds.get("max", []))
	var metadata := {
		"format_version": 1,
		"schema_version": 2,
		"schema": "mmorpg_game_asset_metadata",
		"processor_version": CONFIG_SCRIPT.PIPELINE_VERSION,
		"status": output_status if output_status != "completed" else ("validation" if bool(output.get("ok", false)) else "blocked"),
		"name": record.get("name", "asset"),
		"asset_id": record.get("asset_id", ""),
		"type": category,
		"category": category,
		"source_path": record.get("path", ""),
		"source_file_size_bytes": int(record.get("source_file_size_bytes", 0)),
		"source_triangles": source_triangles,
		"triangle_count": output_triangles,
		"vertex_count": int(lod0_backend.get("output_vertices", 0)),
		"texture_size": _largest_texture_size(texture_records),
		"texture_count": texture_records.size() if not texture_records.is_empty() else int(record.get("texture_count", 0)),
		"source_texture_bytes": _texture_bytes(texture_records, "source_bytes"),
		"output_texture_bytes": _texture_bytes(texture_records, "output_bytes"),
		"material_count": int(record.get("material_count", 0)),
		"source_dimensions_m": source_dimensions,
		"dimensions_m": dimensions,
		"runtime_bounds_m": runtime_bounds,
		"processor_target_dimensions_m": contract_target_dimensions,
		"semantic_dimensions_m": semantic_target_dimensions,
		"source_axis_order": contract.get("source_axis_order", ""),
		"axis_conversion": axis_conversion,
		"ground_offset_m": float(auto_ground.get("offset_m", 0.0)),
		"ground_offset_source": str(auto_ground.get("source", "default")),
		"contract_scale_xyz": contract_scale_xyz,
		"runtime_scale_xyz": runtime_scale_xyz,
		"contract_dimensions_applied": has_semantic_target_dimensions and _array_close(runtime_bounds, semantic_target_dimensions),
		"standard_scale": scale,
		"scale": scale,
		"scale_suggestion": scale_suggestion,
		"quality": quality,
		"quality_reduction": float(quality_profile.get("reduction", 0.0)),
		"lod": {
			"enabled": output_paths.has("lod1") or output_paths.has("lod2"),
			"ratios": CONFIG_SCRIPT.LOD_RATIOS,
			"distances_m": CONFIG_SCRIPT.LOD_DISTANCES_M,
			"paths": output_paths,
		},
		"collision": {
			"enabled": bool(collision.get("enabled", not collision.is_empty())),
			"mode": collision.get("mode", profile.get("collision", "box")),
			"shape_path": collision.get("shape_path", ""),
			"scene_path": runtime_scene_path,
			"physics_collision_generated": bool(collision.get("physics_collision_generated", not collision.is_empty())),
			"bounds_m": collision.get("bounds_m", []),
			"outer_clearance_m": collision.get("outer_clearance_m", 0.0),
		},
		"runtime_scene_path": runtime_scene_path,
		"material_status": {"processor": "present" if not texture_records.is_empty() else "unknown", "godot_binding": "pending", "ok": false, "gate": material_gate},
		"import_status": {"godot": "pending", "ok": false},
		"content_hash": str(lod0_backend.get("source_sha256", "")),
		"performance_cost": {"triangle_estimate": output_triangles, "draw_call_estimate": int(record.get("material_count", 0)), "collision_shape_count": 1 if bool(collision.get("enabled", not collision.is_empty())) else 0},
		"textures": texture_records,
		"texture_semantics": texture_semantic_summary,
		"texture_semantics_contract": contract.get("texture_semantics", {}),
		"tags": record.get("tags", []),
		"output_file_size_bytes": output_bytes,
		"source_untouched": true,
		"review_required": true,
		"asset_request": {
			"path": str(output.get("contract_path", record.get("contract_path", ""))),
			"asset_id": str(contract.get("asset_id", output.get("asset_id", record.get("asset_id", "")))),
			"plan_source": str(contract.get("plan_source", "")),
			"plan_item_id": str(contract.get("plan_item_id", "")),
			"contract_hash": str(contract_validation.get("contract_hash", "")),
			"status": str(contract_validation.get("status", "not_required")),
		},
		"semantic_category": str(contract.get("semantic_category", "environment/" + category)),
		"material_class": str(contract.get("material_class", "")),
		"metallic_policy": str(contract.get("metallic_policy", "")),
		"roughness_range": contract.get("roughness_range", []),
		"specular_range": contract.get("specular_range", []),
		"texture_channel_packing": contract.get("texture_channel_packing", {}),
		"target_dimensions_m": semantic_target_dimensions if has_semantic_target_dimensions else contract.get("target_dimensions_m", dimensions),
		"lod_contract": contract.get("lod_triangles", {}),
		"processing_profile": str(contract.get("processing_profile", category)),
		"category_suggestion": str(record.get("category_suggestion", "")),
	}
	var previous := _read_json(str(output.get("output_directory", "")).path_join("asset_metadata.json"))
	var authored_fields := [
		"aliases", "display_name", "kind", "editor_category", "review_status",
		"pivot", "ground_offset_m",
		"footprint", "clearance_m", "allowed_surfaces", "suitable_zones", "max_slope_deg", "connectors",
		"tags", "deprecated", "replacement_id"
	]
	for field_name in authored_fields:
		if previous.has(field_name):
			metadata[field_name] = previous[field_name]
	# ground_offset_source 标签：值被人工覆盖时标记 authored；旧 metadata 只有值
	# 无标签（历史人工登记）→ authored；previous 带 auto_bounds_min（上次自动推导）
	# → 保留 auto 标签，重入处理不误标。
	if previous.has("ground_offset_m"):
		metadata["ground_offset_source"] = str(previous.get("ground_offset_source", "authored"))
	return metadata

## 从几何 AABB 推导 ground_offset_m（世界 Y 最低点贴地）。
## bounds 语义为世界空间（两条分析路径一致：外部检查器对 8 角点做节点变换聚合，
## 内置分析器经 root-local 变换聚合），世界 Y 即 Godot 放置轴，无需轴分支。
static func _auto_ground_offset(bounds_min: Variant, bounds_max: Variant) -> Dictionary:
	if not _bounds_array_valid(bounds_min) or not _bounds_array_valid(bounds_max):
		return {"offset_m": 0.0, "source": "default"}
	var min_value := float((bounds_min as Array)[1])
	var max_value := float((bounds_max as Array)[1])
	if not is_finite(min_value) or not is_finite(max_value):
		return {"offset_m": 0.0, "source": "default"}
	if max_value - min_value <= 0.0001:
		# 放置轴无厚度：无 POSITION 哨兵、退化网格、翻转 bounds 均落此
		return {"offset_m": 0.0, "source": "default"}
	return {"offset_m": -min_value, "source": "auto_bounds_min"}

static func _bounds_array_valid(value: Variant) -> bool:
	if not value is Array or (value as Array).size() < 3:
		return false
	for component in value as Array:
		if not is_finite(float(component)):
			return false
	return true

func _contract_scale_xyz(record: Dictionary, source_dimensions: Array) -> Array:
	var contract_value = record.get("contract", {})
	if not contract_value is Dictionary:
		return [1.0, 1.0, 1.0]
	var contract: Dictionary = contract_value
	var target_value = contract.get("target_dimensions_m", [])
	if not target_value is Array or target_value.size() < 3 or source_dimensions.size() < 3:
		return [1.0, 1.0, 1.0]
	var scale_xyz: Array = []
	for index in 3:
		var source_value := float(source_dimensions[index])
		var target_value_axis := float(target_value[index])
		scale_xyz.append(target_value_axis / source_value if source_value > 0.000001 else 1.0)
	return scale_xyz

func _wearable_bounds_record(record: Dictionary, contract: Dictionary) -> Dictionary:
	var source_dimensions: Array = record.get("dimensions_m", []) if record.get("dimensions_m", []) is Array else []
	var target_dimensions: Array = contract.get("semantic_dimensions_m", contract.get("target_dimensions_m", [])) if contract.get("semantic_dimensions_m", contract.get("target_dimensions_m", [])) is Array else []
	var bounds: Array = target_dimensions if target_dimensions.size() >= 3 else source_dimensions
	if bounds.size() < 3:
		bounds = [0.0, 0.0, 0.0]
	var clearance := maxf(float(contract.get("outer_clearance_m", 0.0)), 0.0)
	var bounds_with_clearance := [
		float(bounds[0]) + clearance * 2.0,
		float(bounds[1]) + clearance * 2.0,
		float(bounds[2]) + clearance * 2.0,
	]
	return {
		"enabled": false,
		"mode": "wearable_bounds_only",
		"physics_collision_generated": false,
		"shape_path": "",
		"wrapper_scene": "",
		"bounds_m": bounds_with_clearance,
		"base_bounds_m": [float(bounds[0]), float(bounds[1]), float(bounds[2])],
		"outer_clearance_m": clearance,
		"policy": "wearable_bounds_only_no_independent_game_collision",
		"inspection_only": true,
	}

func _array_close(left: Array, right: Array, epsilon: float = 0.0001) -> bool:
	if left.size() != right.size():
		return false
	for index in left.size():
		if abs(float(left[index]) - float(right[index])) > epsilon:
			return false
	return true

func _build_report(record: Dictionary, output: Dictionary, metadata: Dictionary, category: String, quality: String, quality_profile: Dictionary, profile: Dictionary, source_triangles: int) -> Dictionary:
	var source_bytes := int(record.get("source_file_size_bytes", 0))
	var output_bytes := int(metadata.get("output_file_size_bytes", 0))
	return {
		"schema": "mmorpg_asset_optimization_report",
		"processor_version": CONFIG_SCRIPT.PIPELINE_VERSION,
		"status": output.get("status", "blocked"),
		"source": {"path": record.get("path", ""), "bytes": source_bytes, "triangles": source_triangles, "vertices": int(record.get("vertex_count", 0))},
		"after": {"path": output.get("output_paths", {}).get("lod0", ""), "bytes": output_bytes, "triangles": metadata.get("triangle_count", 0), "vertices": metadata.get("vertex_count", 0)},
		"reduction": {"bytes_percent": _reduction_percent(source_bytes, output_bytes), "triangles_percent": _reduction_percent(source_triangles, int(metadata.get("triangle_count", 0)))},
		"profile": {"category": category, "quality": quality, "quality_reduction": quality_profile.get("reduction", 0.0), "max_triangles": profile.get("max_triangles", 0), "texture_max": profile.get("texture_max", 0)},
		"asset_request": metadata.get("asset_request", {}),
		"semantic_category": metadata.get("semantic_category", ""),
		"material_policy": {
			"material_class": metadata.get("material_class", ""),
			"metallic_policy": metadata.get("metallic_policy", ""),
			"roughness_range": metadata.get("roughness_range", []),
			"specular_range": metadata.get("specular_range", []),
		},
		"contract_lod": metadata.get("lod_contract", {}),
		"target_dimensions_m": metadata.get("target_dimensions_m", []),
		"lod": metadata.get("lod", {}),
		"collision": metadata.get("collision", {}),
		"texture_records": metadata.get("textures", []),
		"texture_semantics": metadata.get("texture_semantics", {}),
		"texture_semantics_contract": metadata.get("texture_semantics_contract", {}),
		"atlas_plan": output.get("atlas_plan", {}),
		"backend": output.get("backend", []),
		"warnings": output.get("warnings", []),
		"errors": output.get("errors", []),
		"source_untouched": true,
	}

func _backend_report_for(output: Dictionary, level: String) -> Dictionary:
	for value in output.get("backend", []):
		if not value is Dictionary:
			continue
		var item: Dictionary = value
		var report: Dictionary = item.get("backend_report", {}) if item.get("backend_report", {}) is Dictionary else {}
		var record: Dictionary = report.get("record", {}) if report.get("record", {}) is Dictionary else {}
		if level == "lod0" and str(item.get("output_path", "")).ends_with("_game.glb"):
			return record
	return {}

func _texture_records_for_output(output: Dictionary) -> Array:
	var records: Array = []
	for value in output.get("textures", []):
		if value is Dictionary:
			records.append(value)
	var lod0_backend := _backend_report_for(output, "lod0")
	for value in lod0_backend.get("texture_records", []):
		if value is Dictionary:
			records.append(value)
	return records

func _texture_semantic_summary_for_records(records: Array) -> Dictionary:
	var summary: Dictionary = {}
	for value in records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		var role := str(record.get("semantic_role", record.get("role", "unknown")))
		var role_summary: Dictionary = summary.get(role, {"count": 0, "formats": [], "color_spaces": [], "lossless": true, "review_required": 0})
		role_summary["count"] = int(role_summary.get("count", 0)) + 1
		var format_after := str(record.get("format_after", ""))
		var formats: Array = role_summary.get("formats", [])
		if not format_after.is_empty() and not formats.has(format_after):
			formats.append(format_after)
		role_summary["formats"] = formats
		var color_space := str(record.get("color_space", "unknown"))
		var color_spaces: Array = role_summary.get("color_spaces", [])
		if not color_space.is_empty() and not color_spaces.has(color_space):
			color_spaces.append(color_space)
		role_summary["color_spaces"] = color_spaces
		var is_lossy := bool(record.get("lossy", format_after == "image/webp"))
		role_summary["lossless"] = bool(role_summary.get("lossless", true)) and not is_lossy
		if str(record.get("semantic_status", "")) == "review_required":
			role_summary["review_required"] = int(role_summary.get("review_required", 0)) + 1
		summary[role] = role_summary
	return summary

func _texture_bytes(records: Array, field: String) -> int:
	var total := 0
	for value in records:
		if value is Dictionary:
			total += int(value.get(field, 0))
	return total

func _largest_texture_size(records: Array) -> Array:
	var largest := [0, 0]
	for value in records:
		if not value is Dictionary:
			continue
		var size: Array = value.get("output_size", [value.get("width", 0), value.get("height", 0)])
		if size.size() >= 2 and int(size[0]) * int(size[1]) > int(largest[0]) * int(largest[1]):
			largest = [int(size[0]), int(size[1])]
	return largest

func _batch_summary(records: Array) -> Dictionary:
	var completed := 0
	var blocked := 0
	var review_required := 0
	var source_bytes := 0
	var output_bytes := 0
	var source_triangles := 0
	var output_triangles := 0
	for value in records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		if bool(record.get("ok", false)):
			completed += 1
		else:
			blocked += 1
		if str(record.get("status", "")) == "review_required":
			review_required += 1
		var metadata: Dictionary = _read_json(str(record.get("metadata_path", "")))
		source_bytes += int(metadata.get("source_file_size_bytes", 0))
		output_bytes += int(metadata.get("output_file_size_bytes", 0))
		source_triangles += int(metadata.get("source_triangles", 0))
		output_triangles += int(metadata.get("triangle_count", 0))
	return {
		"asset_count": records.size(),
		"completed": completed,
		"blocked": blocked,
		"review_required": review_required,
		"source_bytes": source_bytes,
		"output_bytes": output_bytes,
		"source_triangles": source_triangles,
		"output_triangles": output_triangles,
		"bytes_reduction_percent": _reduction_percent(source_bytes, output_bytes),
		"triangles_reduction_percent": _reduction_percent(source_triangles, output_triangles),
	}

func _summary_text(summary: Dictionary) -> String:
	return "%d 个模型，%d 个贴图文件，%d triangles，最大贴图 %s" % [int(summary.get("model_count", 0)), int(summary.get("texture_file_count", 0)), int(summary.get("triangle_count", 0)), str(summary.get("largest_texture", {}).get("width", 0)) + "x" + str(summary.get("largest_texture", {}).get("height", 0))]

func _format_backend_result(value: Dictionary) -> String:
	var report: Dictionary = value.get("backend_report", {}) if value.get("backend_report", {}) is Dictionary else {}
	var record: Dictionary = report.get("record", {}) if report.get("record", {}) is Dictionary else {}
	return "%d triangles，%s" % [int(record.get("output_triangles", 0)), CONFIG_SCRIPT.format_bytes(int(record.get("output_bytes", 0)))]

func _write_json(path: String, data: Dictionary) -> bool:
	if path == "":
		return false
	var global_path := ProjectSettings.globalize_path(path)
	var parent := global_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(parent)
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t") + "\n")
	file.close()
	return true

func _read_json(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		return {}
	var file := FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.READ)
	if file == null:
		return {}
	var value = JSON.parse_string(file.get_as_text())
	file.close()
	return value if value is Dictionary else {}

func _file_size(path: String) -> int:
	return CONFIG_SCRIPT.file_size(path) if path != "" else 0

func _reduction_percent(before: int, after: int) -> float:
	if before <= 0:
		return 0.0
	return snappedf((1.0 - float(after) / float(before)) * 100.0, 0.1)

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}

func _log(message: String, is_error: bool = false) -> void:
	logs.append(("ERROR: " if is_error else "") + message)
