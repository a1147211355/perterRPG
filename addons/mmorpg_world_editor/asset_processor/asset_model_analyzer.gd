@tool
extends RefCounted

const CONFIG_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd")
const IMPORT_ANALYZER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_scene_analyzer.gd")
const EXTERNAL_INSPECTOR_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_external_inspector.gd")

var _import_analyzer: RefCounted
var _external_inspector: RefCounted

func _init() -> void:
	_import_analyzer = IMPORT_ANALYZER_SCRIPT.new()
	_external_inspector = EXTERNAL_INSPECTOR_SCRIPT.new()

func analyze(path: String, manifest: Dictionary = {}) -> Dictionary:
	var category := CONFIG_SCRIPT.category_from_path(path, manifest)
	var profile := CONFIG_SCRIPT.profile_for(category)
	var imported: Dictionary
	if path.get_extension().to_lower() == "glb":
		# GLB inspection must not force Godot to import a 4K/8K raw asset just to
		# display statistics. The external inspector reads the container directly.
		imported = _external_inspector.inspect_glb(path)
		if not bool(imported.get("ok", false)) and CONFIG_SCRIPT.file_size(path) <= 32 * 1024 * 1024:
			# Keep the existing analyzer as a small-file fallback for projects that
			# do not have the Python runtime available.
			imported = _import_analyzer.analyze(path, manifest)
	else:
		imported = _import_analyzer.analyze(path, manifest)
	var analysis: Dictionary = imported.get("analysis", {}) if imported.get("analysis", {}) is Dictionary else {}
	var dimensions: Array = analysis.get("bounds", {}).get("size", [0.0, 0.0, 0.0]) if analysis.get("bounds", {}) is Dictionary else [0.0, 0.0, 0.0]
	var triangle_count := int(analysis.get("triangle_count", 0))
	var vertex_count := int(analysis.get("vertex_count", 0))
	var target := int(profile.get("max_triangles", 0))
	var ratio := float(target) / float(maxi(triangle_count, 1))
	var recommendation := "within_budget"
	if triangle_count > target and target > 0:
		recommendation = "decimate_to_%d_triangles" % target
	elif triangle_count == 0:
		recommendation = "analysis_pending"
	var scale := CONFIG_SCRIPT.scale_suggestion(category, dimensions, path.get_file())
	analysis["category"] = category
	analysis["budget"] = {
		"max_triangles": target,
		"texture_max": int(profile.get("texture_max", 1024)),
		"recommended_ratio": clampf(ratio, 0.0, 1.0),
		"recommendation": recommendation,
	}
	analysis["scale_suggestion"] = scale
	analysis["asset_kind"] = "model"
	analysis["source_format"] = path.get_extension().to_lower()
	analysis["source_file_size_bytes"] = CONFIG_SCRIPT.file_size(path)
	analysis["face_count"] = triangle_count
	analysis["vertices"] = vertex_count
	analysis["triangles"] = triangle_count
	analysis["faces"] = triangle_count
	return {
		"ok": bool(imported.get("ok", false)),
		"path": path,
		"category": category,
		"profile": profile,
		"analysis": analysis,
		"errors": imported.get("errors", []),
		"warnings": imported.get("warnings", []),
		"source_signature": imported.get("source_signature", {}),
	}
