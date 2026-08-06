extends SceneTree

const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd")

func _init() -> void:
	print("asset_processor_headless_test_start")
	_run()

func _run() -> void:
	var failures: Array[String] = []
	var pipeline: RefCounted = PIPELINE_SCRIPT.new()
	var root := "res://assets/source/environment/validation/task_076/source_glb"
	var result: Dictionary = pipeline.scan(root)
	if not bool(result.get("ok", false)):
		failures.append("scan failed: %s" % str(result.get("errors", [])))
	var models: Array = result.get("models", [])
	if models.size() != 22:
		failures.append("expected 22 source models, got %d" % models.size())
	var summary: Dictionary = result.get("summary", {})
	if int(summary.get("triangle_count", 0)) <= 0:
		failures.append("summary triangles missing")
	if int(summary.get("largest_texture", {}).get("width", 0)) <= 0:
		failures.append("largest texture dimensions missing")
	for value in models:
		if not value is Dictionary:
			failures.append("model record is not a Dictionary")
			continue
		var record: Dictionary = value
		for key in ["source_file_size_bytes", "vertex_count", "triangle_count", "face_count", "material_count", "texture_count", "materials", "skeletons", "animations", "dimensions_m"]:
			if not record.has(key):
				failures.append("record missing %s: %s" % [key, record.get("path", "")])
		if record.get("analysis", {}) is Dictionary and not (record["analysis"] as Dictionary).has("budget"):
			failures.append("budget missing: %s" % record.get("path", ""))
	print("asset_processor_headless_test models=%d textures=%d triangles=%d largest_texture=%s failures=%d" % [
		models.size(),
		result.get("textures", []).size(),
		summary.get("triangle_count", 0),
		str(summary.get("largest_texture", {})),
		failures.size(),
	])
	for failure in failures:
		push_error(failure)
	quit(1 if not failures.is_empty() else 0)
