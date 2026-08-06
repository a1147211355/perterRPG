extends SceneTree

const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd")
const SOURCE_ROOT := "res://assets/source/environment/validation/task_076/source_glb"
const OUTPUT_ROOT := "res://Assets_Game/_task084_task076"
const REPORT_PATH := "res://assets/source/environment/validation/task_076/reports/conversion/TASK_084_asset_processor_batch.json"

func _init() -> void:
	var pipeline: RefCounted = PIPELINE_SCRIPT.new()
	var result: Dictionary = pipeline.process_batch(SOURCE_ROOT, {
		"output_root": OUTPUT_ROOT,
		"quality": "medium",
		"generate_lod": true,
		"generate_collision": true,
		"convert_texture": true,
		"merge_materials": false,
		"texture_quality": 0.82,
	})
	_write_json(REPORT_PATH, result)
	var summary: Dictionary = result.get("summary", {})
	print("TASK_084 batch ok=%s assets=%d completed=%d blocked=%d source_bytes=%d output_bytes=%d source_triangles=%d output_triangles=%d" % [
		str(result.get("ok", false)),
		int(summary.get("asset_count", 0)),
		int(summary.get("completed", 0)),
		int(summary.get("blocked", 0)),
		int(summary.get("source_bytes", 0)),
		int(summary.get("output_bytes", 0)),
		int(summary.get("source_triangles", 0)),
		int(summary.get("output_triangles", 0)),
	])
	for value in result.get("processed", []):
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		print("TASK_084 asset=%s status=%s ok=%s" % [str(record.get("asset_id", "")), str(record.get("status", "")), str(record.get("ok", false))])
	quit(0 if bool(result.get("ok", false)) else 1)

func _write_json(path: String, value: Dictionary) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		push_error("unable to write batch report: %s" % global_path)
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()
