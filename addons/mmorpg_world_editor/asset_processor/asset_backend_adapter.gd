@tool
extends RefCounted

const CONFIG_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd")
const BACKEND_SCRIPT_PATH := "res://scripts/tools/asset_processor_backend.py"

func optimize_glb(source_path: String, output_path: String, report_path: String, target_triangles: int, max_texture_size: int, texture_quality: float = 0.82, preserve_geometry: bool = false, material_policy: Dictionary = {}, geometry_method: String = "") -> Dictionary:
	return optimize_glb_lods(source_path, [{
		"level": "lod0",
		"output": output_path,
		"report": report_path,
		"target": target_triangles,
		"preserve": preserve_geometry,
	}], max_texture_size, texture_quality, material_policy, geometry_method, "").get("levels", [{}]).front()

## One backend call serves every LOD level: static QEM levels share a single
## Blender session and skinned/preserved levels are processed once and copied.
## Each level result keeps the exact shape of a historical single-level result.
func optimize_glb_lods(source_path: String, levels: Array, max_texture_size: int, texture_quality: float = 0.82, material_policy: Dictionary = {}, geometry_method: String = "", cache_marker_path: String = "") -> Dictionary:
	var result := {
		"ok": false,
		"status": "blocked",
		"source_path": source_path,
		"cache": {"hit": false},
		"timing": {},
		"backend_call_count": 0,
		"errors": [],
		"warnings": [],
		"levels": [],
	}
	if levels.is_empty():
		result["errors"].append(_issue("BACKEND_LEVELS_EMPTY", source_path, "没有请求任何 LOD 输出档位。"))
		return result
	if source_path.get_extension().to_lower() != "glb":
		result["errors"].append(_issue("BACKEND_FORMAT_UNSUPPORTED", source_path, "内置后端当前只导出 GLB。GLTF/FBX 需配置专用外部转换器。"))
		return result
	if not FileAccess.file_exists(ProjectSettings.globalize_path(source_path)):
		result["errors"].append(_issue("BACKEND_SOURCE_MISSING", source_path, "源 GLB 不存在。"))
		return result
	for level_spec in levels:
		var output_path := str(level_spec.get("output", ""))
		if not _path_inside_game_root(output_path):
			result["errors"].append(_issue("BACKEND_OUTPUT_OUTSIDE_GAME_ROOT", output_path, "输出必须位于 Assets_Game/，以保护源资产。"))
			return result
	var python_executable := _python_executable()
	if python_executable == "":
		result["errors"].append(_issue("BACKEND_PYTHON_MISSING", "ASSET_PROCESSOR_PYTHON", "未找到 Python；可设置 ASSET_PROCESSOR_PYTHON 环境变量。"))
		return result
	if not FileAccess.file_exists(ProjectSettings.globalize_path(BACKEND_SCRIPT_PATH)):
		result["errors"].append(_issue("BACKEND_SCRIPT_MISSING", BACKEND_SCRIPT_PATH, "内置资产处理后端脚本不存在。"))
		return result
	var args := [
		"-B",
		ProjectSettings.globalize_path(BACKEND_SCRIPT_PATH),
		"--input", ProjectSettings.globalize_path(source_path),
		"--output", ProjectSettings.globalize_path(str(levels[0].get("output", ""))),
		"--report", ProjectSettings.globalize_path(str(levels[0].get("report", ""))),
		"--target-triangles", str(maxi(int(levels[0].get("target", 1)), 1)),
		"--max-texture-size", str(maxi(max_texture_size, 0)),
		"--texture-quality", str(clampf(texture_quality, 0.5, 1.0)),
	]
	var preserve_all := bool(levels[0].get("preserve", false))
	for level_spec in levels:
		preserve_all = preserve_all and bool(level_spec.get("preserve", false))
	for index in range(1, levels.size()):
		var level_spec: Dictionary = levels[index]
		args.append("--extra-lod-output")
		args.append(ProjectSettings.globalize_path(str(level_spec.get("output", ""))))
		args.append("--extra-lod-target")
		args.append(str(maxi(int(level_spec.get("target", 1)), 1)))
		args.append("--extra-lod-report")
		args.append(ProjectSettings.globalize_path(str(level_spec.get("report", ""))))
		args.append("--extra-lod-preserve")
		args.append("true" if bool(level_spec.get("preserve", false)) else "false")
	if not material_policy.is_empty():
		if bool(material_policy.get("non_metal", false)):
			args.append("--material-non-metal")
		args.append("--metallic-policy")
		args.append(str(material_policy.get("metallic_policy", "")))
		args.append("--roughness-range")
		var roughness_range: Array = material_policy.get("roughness_range", [0.65, 0.9]) if material_policy.get("roughness_range", [0.65, 0.9]) is Array else [0.65, 0.9]
		args.append("%s,%s" % [str(roughness_range[0]), str(roughness_range[1])])
		args.append("--specular-range")
		var specular_range: Array = material_policy.get("specular_range", [0.25, 0.5]) if material_policy.get("specular_range", [0.25, 0.5]) is Array else [0.25, 0.5]
		args.append("%s,%s" % [str(specular_range[0]), str(specular_range[1])])
	if bool(levels[0].get("preserve", false)) or preserve_all:
		args.append("--preserve-geometry")
	if geometry_method in ["rig_safe_character_preserve", "character_deformation_safe_preserve", "cloth_deformation_safe_preserve"]:
		args.append("--rig-safe-character")
	if not geometry_method.is_empty():
		args.append("--geometry-method")
		args.append(geometry_method)
	if not cache_marker_path.is_empty():
		args.append("--cache-marker")
		args.append(ProjectSettings.globalize_path(cache_marker_path))
	var stdout: Array[String] = []
	var started_msec := Time.get_ticks_msec()
	var exit_code := OS.execute(python_executable, args, stdout, true)
	var elapsed_ms := Time.get_ticks_msec() - started_msec
	var stdout_text := "\n".join(stdout)
	result["exit_code"] = exit_code
	result["stdout"] = stdout_text
	result["backend_call_count"] = 1
	result["timing"] = {"call_wall_ms": elapsed_ms}
	var envelope := _parse_stdout_envelope(stdout_text)
	if not envelope.is_empty():
		result["cache"] = envelope.get("cache", {"hit": false})
		var envelope_timing = envelope.get("timing", {})
		if envelope_timing is Dictionary:
			result["timing"]["backend_total_ms"] = int(envelope_timing.get("total_ms", 0))
		result["warnings"].append_array(envelope.get("warnings", []))
		result["errors"].append_array(envelope.get("errors", []))
	var all_ok := exit_code == 0
	for level_spec in levels:
		var output_path := str(level_spec.get("output", ""))
		var report_path := str(level_spec.get("report", ""))
		var level_result := {
			"ok": false,
			"status": "blocked",
			"level": str(level_spec.get("level", "")),
			"source_path": source_path,
			"output_path": output_path,
			"report_path": report_path,
			"cache_hit": false,
			"copied_from_lod0": false,
			"errors": [],
			"warnings": [],
		}
		var report := _read_json(report_path)
		if not report.is_empty():
			level_result["backend_report"] = report
			level_result["warnings"].append_array(report.get("warnings", []))
			level_result["errors"].append_array(report.get("errors", []))
			level_result["copied_from_lod0"] = bool(report.get("copied_from_lod0", false))
			level_result["cache_hit"] = bool(result["cache"].get("hit", false)) if result["cache"] is Dictionary else false
			level_result["ok"] = FileAccess.file_exists(ProjectSettings.globalize_path(output_path)) and str(report.get("status", "")) == "completed"
			level_result["status"] = "completed" if level_result["ok"] else "blocked"
		all_ok = all_ok and level_result["ok"]
		result["levels"].append(level_result)
	result["ok"] = all_ok and result["errors"].is_empty()
	result["status"] = "completed" if result["ok"] else "blocked"
	return result

func _parse_stdout_envelope(stdout_text: String) -> Dictionary:
	for line in stdout_text.split("\n"):
		var trimmed := line.strip_edges()
		if trimmed.begins_with("{"):
			var value = JSON.parse_string(trimmed)
			if value is Dictionary:
				return value
	return {}

func _python_executable() -> String:
	var configured := OS.get_environment("ASSET_PROCESSOR_PYTHON").strip_edges()
	if configured != "":
		return configured
	if OS.get_name() == "Windows":
		return "python.exe"
	return "python3"

func _path_inside_game_root(path: String) -> bool:
	var root := ProjectSettings.globalize_path(CONFIG_SCRIPT.GAME_ROOT).replace("\\", "/").trim_suffix("/").to_lower()
	var candidate := ProjectSettings.globalize_path(path).replace("\\", "/").to_lower()
	return candidate.begins_with(root + "/")

func _read_json(path: String) -> Dictionary:
	var global_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(global_path):
		return {}
	var file := FileAccess.open(global_path, FileAccess.READ)
	if file == null:
		return {}
	var value = JSON.parse_string(file.get_as_text())
	file.close()
	return value if value is Dictionary else {}

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
