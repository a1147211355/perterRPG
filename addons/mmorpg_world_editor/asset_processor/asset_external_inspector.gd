@tool
extends RefCounted

const INSPECTOR_SCRIPT_PATH := "res://scripts/tools/asset_model_inspector.py"

func inspect_glb(path: String) -> Dictionary:
	var result := {"ok": false, "analysis": {}, "errors": [], "warnings": []}
	if path.get_extension().to_lower() != "glb":
		result["errors"].append(_issue("EXTERNAL_INSPECTOR_FORMAT_UNSUPPORTED", path, "外部结构解析器当前只支持 GLB。"))
		return result
	if not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		result["errors"].append(_issue("EXTERNAL_INSPECTOR_SOURCE_MISSING", path, "GLB 文件不存在。"))
		return result
	var executable := OS.get_environment("ASSET_PROCESSOR_PYTHON").strip_edges()
	if executable == "":
		executable = "python.exe" if OS.get_name() == "Windows" else "python3"
	var script_global := ProjectSettings.globalize_path(INSPECTOR_SCRIPT_PATH)
	if not FileAccess.file_exists(script_global):
		result["errors"].append(_issue("EXTERNAL_INSPECTOR_SCRIPT_MISSING", INSPECTOR_SCRIPT_PATH, "外部 GLB 结构解析器不存在。"))
		return result
	var stdout: Array[String] = []
	var exit_code := OS.execute(executable, ["-B", script_global, "--input", ProjectSettings.globalize_path(path)], stdout, true)
	if exit_code != 0:
		result["errors"].append(_issue("EXTERNAL_INSPECTOR_EXECUTION_FAILED", path, "外部 GLB 结构解析失败：%s。" % "\n".join(stdout)))
		return result
	var parsed = JSON.parse_string("\n".join(stdout).strip_edges())
	if not parsed is Dictionary:
		result["errors"].append(_issue("EXTERNAL_INSPECTOR_OUTPUT_INVALID", path, "外部解析器没有返回 JSON。"))
		return result
	result["ok"] = true
	result["analysis"] = _convert_analysis(parsed)
	result["source_signature"] = {"size": int(parsed.get("bytes", 0)), "sha256": str(parsed.get("sha256", ""))}
	if int(parsed.get("skins", 0)) > 0:
		result["warnings"].append(_issue("EXTERNAL_INSPECTOR_SKINNED_ASSET", path, "检测到骨骼蒙皮；当前内置降面后端会保守阻止该资产自动导出。", "warning"))
	if int(parsed.get("animations", 0)) > 0:
		result["warnings"].append(_issue("EXTERNAL_INSPECTOR_ANIMATED_ASSET", path, "检测到动画；当前内置降面后端会保守阻止该资产自动导出。", "warning"))
	return result

func _convert_analysis(raw: Dictionary) -> Dictionary:
	var dimensions: Array = raw.get("dimensions_m", [0.0, 0.0, 0.0])
	var bounds_min := _bounds_array(raw.get("bounds_min_m", []), [0.0, 0.0, 0.0])
	var bounds_max := _bounds_array(raw.get("bounds_max_m", []), dimensions)
	var bounds_size := [
		float(bounds_max[0]) - float(bounds_min[0]),
		float(bounds_max[1]) - float(bounds_min[1]),
		float(bounds_max[2]) - float(bounds_min[2]),
	]
	var texture_details: Array = []
	var images: Array = raw.get("images", []) if raw.get("images", []) is Array else []
	for image in images:
		if not image is Dictionary:
			continue
		texture_details.append({
			"path": str(image.get("name", "")),
			"width": int(image.get("width", 0)),
			"height": int(image.get("height", 0)),
			"format": str(image.get("format", "unknown")),
			"role": str(image.get("role", "unknown")),
			"bytes": int(image.get("bytes", 0)),
		})
	var materials: Array[String] = []
	var material_count := int(raw.get("materials", 0))
	for index in range(material_count):
		materials.append("embedded_material_%d" % index)
	var skeletons: Array[String] = []
	var bone_count := int(raw.get("bones", 0))
	if int(raw.get("skins", 0)) > 0:
		skeletons.append("embedded_skin")
	return {
		"node_count": 1,
		"mesh_count": int(raw.get("meshes", 0)),
		"surface_count": int(raw.get("primitives", 0)),
		"vertex_count": int(raw.get("vertices", 0)),
		"triangle_count": int(raw.get("triangles", 0)),
		"face_count": int(raw.get("faces", raw.get("triangles", 0))),
		# bounds 为世界空间（外部检查器对 POSITION accessor 的 8 角点做节点累积
		# 变换聚合，node 旋转/缩放/平移已计入），与 Godot 渲染尺寸一致。
		# 蒙皮形变资产已被 EXTERNAL_INSPECTOR_SKINNED_ASSET 阻断。
		"bounds": {"min": bounds_min, "max": bounds_max, "size": bounds_size},
		"pivot": [0.0, 0.0, 0.0],
		"pivot_offset_m": [-float(bounds_min[0]), -float(bounds_min[1]), -float(bounds_min[2])],
		"materials": materials,
		"material_count": material_count,
		"textures": texture_details,
		"texture_details": texture_details,
		"texture_count": int(raw.get("textures", images.size())),
		"largest_texture": raw.get("largest_texture", {}),
		"has_uv": bool(raw.get("has_uv", true)),
		"has_normals": bool(raw.get("has_normals", true)),
		"skeletons": skeletons,
		"bone_count": bone_count,
		"animations": [],
		"animation_count": int(raw.get("animations", 0)),
		"collision_shape_count": 0,
		"lod": {"detected": bool(raw.get("lod_detected", false)), "levels": [], "visibility_ranges_m": []},
		"external_inspector": true,
	}

static func _bounds_array(value: Variant, fallback: Array) -> Array:
	if value is Array and (value as Array).size() >= 3:
		var output: Array = []
		var valid := true
		for component in value as Array:
			if not is_finite(float(component)):
				valid = false
				break
			output.append(float(component))
		if valid:
			return output
	return fallback.duplicate()

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
