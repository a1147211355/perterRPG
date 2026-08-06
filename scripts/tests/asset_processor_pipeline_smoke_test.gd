extends SceneTree

const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd")

func _init() -> void:
	var pipeline: RefCounted = PIPELINE_SCRIPT.new()
	# TASK_132 unified raw sources: scan the flat Source_GLB directory and pick a
	# static asset for the pipeline smoke run.
	var source_root := "res://Assets_RAW/Source_GLB"
	var scan: Dictionary = pipeline.scan(source_root)
	var selected: Dictionary = {}
	for value in scan.get("models", []):
		if value is Dictionary and str(value.get("name", "")).begins_with("TASK_108_xuange_shield_a"):
			selected = value
			break
	if selected.is_empty():
		push_error("smoke test asset was not found")
		quit(1)
	var output: Dictionary = pipeline.process_record(selected, {
		"output_root": "res://Assets_Game/_processor_validation",
		"quality": "medium",
		"generate_lod": true,
		"generate_collision": true,
		"convert_texture": true,
		"merge_materials": false,
	})
	var failures: Array[String] = []
	if not bool(output.get("ok", false)):
		failures.append("pipeline output is not ok: %s" % str(output.get("errors", [])))
	var paths: Dictionary = output.get("output_paths", {})
	for level in ["lod0", "lod1", "lod2"]:
		if not paths.has(level) or not FileAccess.file_exists(ProjectSettings.globalize_path(str(paths[level]))):
			failures.append("missing %s" % level)
	var collision: Dictionary = output.get("collision", {})
	if collision.is_empty() or not FileAccess.file_exists(ProjectSettings.globalize_path(str(collision.get("shape_path", "")))):
		failures.append("collision shape missing")
	if not FileAccess.file_exists(ProjectSettings.globalize_path(str(output.get("metadata_path", "")))):
		failures.append("asset_metadata.json missing")
	print("asset_processor_pipeline_smoke models=%d lods=%d collision=%s failures=%d" % [
		scan.get("models", []).size(), paths.size(), not collision.is_empty(), failures.size()
	])
	for failure in failures:
		push_error(failure)
	quit(1 if not failures.is_empty() else 0)
