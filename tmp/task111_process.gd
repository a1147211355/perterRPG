extends SceneTree
## TASK_111: Asset Processor batch processing for the 6 specialization action
## masters. One contract-driven gate per asset; outputs Assets_Game/TASK_111/<asset_id>/.

const PIPELINE := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd")

const ASSETS := [
	["zhenyue", "art.validation.chapter01.action.zhenyue_a"],
	["pojun", "art.validation.chapter01.action.pojun_a"],
	["wulei", "art.validation.chapter01.action.wulei_a"],
	["xuanzhao", "art.validation.chapter01.action.xuanzhao_a"],
	["ciyou", "art.validation.chapter01.action.ciyou_a"],
	["zhenjie", "art.validation.chapter01.action.zhenjie_a"],
]

func _init() -> void:
	var failures: Array[String] = []
	var summary: Array[String] = []
	for entry in ASSETS:
		var slug: String = entry[0]
		var asset_id: String = entry[1]
		var contract_path := "res://data/asset_pipeline/contracts/TASK_111/%s/asset_request.json" % asset_id
		var pipeline: RefCounted = PIPELINE.new()
		var batch: Dictionary = pipeline.process_batch("res://Assets_RAW/Source_GLB", {
			"require_asset_request": true,
			"asset_request_path": contract_path,
			"model_filter": "TASK_111_%s_a" % slug,
			"output_root": "res://Assets_Game",
			"quality": "medium",
			"generate_lod": true,
			"generate_collision": true,
			"convert_texture": true,
			"merge_materials": false,
			"texture_quality": 0.82,
		})
		var s: Dictionary = batch.get("summary", {}) if batch.get("summary", {}) is Dictionary else {}
		var line := "TASK111 %s ok=%s status=%s lods=%d backend_calls=%d cache_hits=%d errors=%d warnings=%d out_triangles=%s" % [
			slug, batch.get("ok", false), s.get("completed", 0) > 0 if s.has("completed") else false,
			int(s.get("completed", 0)), int(s.get("backend_calls", 0)), int(s.get("cache_hits", 0)),
			batch.get("errors", []).size(), batch.get("warnings", []).size(), s.get("output_triangles", "?")]
		summary.append(line)
		print(line)
		for e in batch.get("errors", []):
			failures.append("%s: %s" % [slug, str(e)])
		for processed in batch.get("processed", []):
			if processed is Dictionary and not bool(processed.get("ok", false)):
				for e in processed.get("errors", []):
					failures.append("%s: %s" % [slug, str(e)])
	var report := {
		"tool": "TASK_111 batch processing",
		"timestamp": Time.get_datetime_string_from_system(),
		"summary": summary,
		"failures": failures,
	}
	var out := ProjectSettings.globalize_path("res://data/world_editor/asset_processor/TASK_111/batch_report.json")
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t") + "\n")
	file.close()
	print("TASK111_BATCH_DONE failures=%d" % failures.size())
	for f in failures:
		push_error(f)
	quit(0 if failures.is_empty() else 1)
