extends SceneTree

const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd")
const SOURCE_ROOT := "res://assets/source/environment/validation/task_076/source_glb"
const SOURCE_PATH := "res://assets/source/environment/validation/task_076/source_glb/building_tea_house_a_validation_01.glb"
const OUTPUT_ROOT := "res://Assets_Game/_task084_task076"
const OUTPUT_DIRECTORY := "res://Assets_Game/_task084_task076/building_tea_house_a_validation_01"
const REPORT_PATH := "res://data/world_editor/asset_processor/TASK_086_single_asset_processor_report.json"

func _init() -> void:
	var pipeline: RefCounted = PIPELINE_SCRIPT.new()
	var record := {
		"asset_kind": "model",
		"asset_id": "art.validation.environment.building.tea_house_a",
		"name": "building_tea_house_a_validation_01",
		"path": SOURCE_PATH,
		"source_root": SOURCE_ROOT,
		"source_format": "glb",
		"source_file_size_bytes": 76313264,
		"category": "building",
		"type": "building",
		"triangle_count": 999522,
		"vertex_count": 633770,
		"material_count": 1,
		"dimensions_m": [0.882500022649765, 0.724503010511398, 0.491526007652283],
		"analysis": {
			"scale_suggestion": {
				"needed": true,
				"recommended_scale": 6.9,
				"source_height_m": 0.724503010511398,
				"target_height_m": 5.0,
			},
		},
	}
	var result: Dictionary = pipeline.process_record(record, {
		"output_root": OUTPUT_ROOT,
		"quality": "medium",
		"generate_lod": true,
		"generate_collision": true,
		"convert_texture": true,
		"merge_materials": false,
		"texture_quality": 0.82,
	})
	_write_json(REPORT_PATH, result)
	var failures: Array[String] = []
	if not bool(result.get("ok", false)):
		failures.append("asset processor result is not ok: %s" % str(result.get("errors", [])))
	if not FileAccess.file_exists(ProjectSettings.globalize_path(SOURCE_PATH)):
		failures.append("source GLB is missing")
	if not FileAccess.file_exists(ProjectSettings.globalize_path(OUTPUT_DIRECTORY.path_join("building_tea_house_a_validation_01_game.glb"))):
		failures.append("LOD0 output GLB is missing")
	var backend_records: Array = result.get("backend", [])
	if backend_records.size() != 3:
		failures.append("expected three LOD backend records")
	for value in backend_records:
		if not value is Dictionary:
			continue
		var backend: Dictionary = value
		var report: Dictionary = backend.get("backend_report", {}) if backend.get("backend_report", {}) is Dictionary else {}
		var record_result: Dictionary = report.get("record", {}) if report.get("record", {}) is Dictionary else {}
		for texture in record_result.get("texture_records", []):
			if texture is Dictionary and str(texture.get("format_after", "")) != "image/png":
				failures.append("processed PBR texture is not PNG: %s" % str(texture))
	if failures.is_empty():
		print("TASK_086 asset processor vertical slice passed")
	else:
		for failure in failures:
			push_error(failure)
	quit(0 if failures.is_empty() else 1)

func _write_json(path: String, value: Dictionary) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		push_error("unable to write report: %s" % global_path)
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()
