extends SceneTree

const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd")

func _init() -> void:
	var results := {}
	for entry in [
		{
			"name": "player",
			"root": "res://Assets_RAW/Source_GLB",
			"contract": "res://data/asset_pipeline/contracts/TASK_107/art.validation.chapter01.fixed_outfit_player_a/asset_request.json",
			"model_filter": "TASK_107_fixed_outfit_player_a",
			"output_root": "res://Assets_Game/_task130_speed_test/after_player",
		},
		{
			"name": "cliff",
			"root": "res://assets/source/environment/validation/task_094/source_glb",
			"contract": "res://assets/source/environment/validation/task_094/contracts/terrain_cliff_straight_a/asset_request.json",
			"output_root": "res://Assets_Game/_task130_speed_test/after_cliff",
		},
	]:
		var pipeline: RefCounted = PIPELINE_SCRIPT.new()
		var started_msec := Time.get_ticks_msec()
		var batch: Dictionary = pipeline.process_batch(entry.root, {
			"require_asset_request": true,
			"asset_request_path": entry.contract,
			"model_filter": entry.get("model_filter", ""),
			"output_root": entry.output_root,
			"quality": "medium",
			"generate_lod": true,
			"generate_collision": true,
			"convert_texture": true,
			"merge_materials": false,
			"texture_quality": 0.82,
		})
		var elapsed_sec := float(Time.get_ticks_msec() - started_msec) / 1000.0
		var summary: Dictionary = batch.get("summary", {}) if batch.get("summary", {}) is Dictionary else {}
		results[entry.name] = {
			"wall_seconds": snappedf(elapsed_sec, 0.01),
			"backend_calls": int(summary.get("backend_calls", 0)),
			"cache_hits": int(summary.get("cache_hits", 0)),
			"batch_ok": bool(batch.get("ok", false)),
			"summary": summary,
			"errors": batch.get("errors", []),
		}
		print("[AFTER] %s wall_seconds=%.2f backend_calls=%d cache_hits=%d ok=%s" % [entry.name, elapsed_sec, int(summary.get("backend_calls", 0)), int(summary.get("cache_hits", 0)), str(batch.get("ok", false))])
	var output := {"tool": "TASK_130 after-timing run (optimized pipeline)", "timestamp": Time.get_datetime_string_from_system(), "results": results}
	_write_json("res://data/world_editor/asset_processor/TASK_130_after_timing.json", output)
	quit(0)

func _write_json(path: String, value: Dictionary) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		push_error("unable to write: %s" % global_path)
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()
