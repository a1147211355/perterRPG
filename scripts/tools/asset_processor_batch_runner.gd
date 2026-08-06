extends SceneTree

## Reusable post-generation gate for every new GLB export.
## Run after a generator has written source files; never point the source at
## an output directory that is also used as the raw/archive directory.

const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd")
const DEFAULT_SOURCE_ROOT := "res://Assets_RAW"
const DEFAULT_OUTPUT_ROOT := "res://Assets_Game"
const DEFAULT_REPORT_PATH := "res://data/world_editor/asset_processor/last_post_generation_gate.json"

func _init() -> void:
	var parsed := _parse_args(OS.get_cmdline_user_args())
	if not bool(parsed.get("ok", false)):
		for error in parsed.get("errors", []):
			push_error(str(error))
		_print_usage()
		quit(2)
		return

	var options: Dictionary = parsed.get("options", {})
	if bool(options.get("help", false)):
		_print_usage()
		quit(0)
		return

	var source_root := str(options.get("source", DEFAULT_SOURCE_ROOT))
	var output_root := str(options.get("output", DEFAULT_OUTPUT_ROOT))
	var report_path := str(options.get("report", DEFAULT_REPORT_PATH))

	if bool(options.get("check_only", false)):
		print("ASSET_PROCESSOR_GATE_CHECK source=%s output=%s report=%s" % [source_root, output_root, report_path])
		quit(0)
		return

	var pipeline: RefCounted = PIPELINE_SCRIPT.new()
	var pipeline_options := {
		"output_root": output_root,
		"quality": str(options.get("quality", "medium")),
		"generate_lod": bool(options.get("generate_lod", true)),
		"generate_collision": bool(options.get("generate_collision", true)),
		"convert_texture": bool(options.get("convert_texture", true)),
		"merge_materials": bool(options.get("merge_materials", false)),
		"texture_quality": float(options.get("texture_quality", 0.82)),
		"texture_max_override": int(options.get("texture_max_override", 0)),
		"preserve_lod0_geometry": bool(options.get("preserve_lod0_geometry", false)),
		"preserve_all_lod_geometry": bool(options.get("preserve_all_lod_geometry", false)),
		"model_filter": str(options.get("model_filter", "")),
		"asset_request_path": str(options.get("asset_request_path", "")),
		"require_asset_request": bool(options.get("require_asset_request", true)),
	}
	var category_override := str(options.get("category_override", ""))
	if not category_override.is_empty():
		pipeline_options["category_override"] = category_override

	var result: Dictionary = pipeline.process_batch(source_root, pipeline_options)
	var summary: Dictionary = result.get("summary", {})
	var gate_report := result.duplicate(true)
	gate_report["post_generation_gate"] = {
		"schema": "asset_processor_post_glb_gate_v1",
		"required": true,
		"status": "review_required" if int(summary.get("review_required", 0)) > 0 else ("passed" if bool(result.get("ok", false)) else "blocked"),
		"source_root": source_root,
		"output_root": output_root,
		"processed_assets": int(summary.get("asset_count", 0)),
		"completed": int(summary.get("completed", 0)),
		"blocked": int(summary.get("blocked", 0)),
		"report_path": report_path,
	}
	if not _write_json(report_path, gate_report):
		push_error("unable to write post-generation gate report: %s" % report_path)
		quit(1)
		return

	print("ASSET_PROCESSOR_GATE status=%s assets=%d completed=%d blocked=%d report=%s" % [
		"passed" if bool(result.get("ok", false)) else "blocked",
		int(summary.get("asset_count", 0)),
		int(summary.get("completed", 0)),
		int(summary.get("blocked", 0)),
		report_path,
	])
	quit(0 if bool(result.get("ok", false)) and int(summary.get("review_required", 0)) == 0 else 1)

func _parse_args(user_args: PackedStringArray) -> Dictionary:
	var options := {
		"source": DEFAULT_SOURCE_ROOT,
		"output": DEFAULT_OUTPUT_ROOT,
		"report": DEFAULT_REPORT_PATH,
		"quality": "medium",
		"category_override": "",
		"texture_quality": 0.82,
		"texture_max_override": 0,
		"preserve_lod0_geometry": false,
		"preserve_all_lod_geometry": false,
		"model_filter": "",
		"asset_request_path": "",
		"require_asset_request": true,
		"generate_lod": true,
		"generate_collision": true,
		"convert_texture": true,
		"merge_materials": false,
		"check_only": false,
		"help": false,
	}
	var errors: Array[String] = []
	var known_keys := [
		"source", "output", "report", "quality", "category_override", "texture_quality",
		"generate_lod", "generate_collision", "convert_texture", "merge_materials", "preserve_lod0_geometry", "preserve_all_lod_geometry",
		"texture_max_override", "model_filter", "asset_request", "require_asset_request",
		"check_only", "help",
	]
	for raw_arg in user_args:
		var token := str(raw_arg).strip_edges()
		if token.is_empty() or token == "--":
			continue
		if not token.begins_with("--"):
			errors.append("unsupported argument: %s" % token)
			continue
		var body := token.substr(2)
		var equal_index := body.find("=")
		var key := body if equal_index < 0 else body.substr(0, equal_index)
		key = key.replace("-", "_").to_lower()
		var value := "true" if equal_index < 0 else body.substr(equal_index + 1)
		if key == "help":
			options["help"] = true
			continue
		if not known_keys.has(key):
			errors.append("unknown argument: --%s" % key)
			continue
		if key in ["generate_lod", "generate_collision", "convert_texture", "merge_materials", "preserve_lod0_geometry", "preserve_all_lod_geometry", "check_only", "require_asset_request"]:
			var bool_result := _parse_bool(value)
			if not bool(bool_result.get("ok", false)):
				errors.append("--%s expects true/false, got %s" % [key, value])
			else:
				options[key] = bool_result.get("value", false)
		elif key == "texture_quality":
			if not value.is_valid_float():
				errors.append("--texture-quality expects a number, got %s" % value)
			else:
				options[key] = clampf(float(value), 0.1, 1.0)
		elif key == "texture_max_override":
			if not value.is_valid_int():
				errors.append("--texture-max-override expects an integer, got %s" % value)
			else:
				options[key] = maxi(int(value), 0)
		else:
			if key == "asset_request":
				options["asset_request_path"] = value
			else:
				options[key] = value
	return {"ok": errors.is_empty(), "options": options, "errors": errors}

func _parse_bool(value: String) -> Dictionary:
	match value.to_lower().strip_edges():
		"true", "1", "yes", "on":
			return {"ok": true, "value": true}
		"false", "0", "no", "off":
			return {"ok": true, "value": false}
	return {"ok": false, "value": false}

func _print_usage() -> void:
	print("Asset Processor post-generation gate")
	print("Usage: Godot --headless --path . --script res://scripts/tools/asset_processor_batch_runner.gd -- [options]")
	print("  --source=res://Assets_RAW/Source_GLB")
	print("  --output=res://Assets_Game/Village")
	print("  --report=res://data/world_editor/asset_processor/village_gate.json")
	print("  --quality=high|medium|low")
	print("  --category-override=building")
	print("  --generate-lod=true|false")
	print("  --generate-collision=true|false")
	print("  --convert-texture=true|false")
	print("  --merge-materials=true|false")
	print("  --texture-quality=0.82")
	print("  --texture-max-override=4096")
	print("  --preserve-lod0-geometry=true")
	print("  --preserve-all-lod-geometry=true")
	print("  --model-filter=building_tea_house_a_validation_01")
	print("  --asset-request=res://assets/source/.../asset_request.json")
	print("  --require-asset-request=true|false")
	print("  --check-only")

func _write_json(path: String, value: Dictionary) -> bool:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()
	return true
