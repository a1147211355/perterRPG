extends SceneTree

## Asset processor auto ground_offset_m regression test (pure-logic, no backend).
## Verifies that _build_metadata derives ground_offset_m from the geometry AABB
## minimum on the placement axis, that authored values override auto values,
## and that invalid/degenerate bounds fall back to 0 with source "default".

const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd")
const CONFIG_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd")
const OUTPUT_ROOT := "user://tmp/ground_offset_test"

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	_remove_recursive(OUTPUT_ROOT)
	_case_y_up_auto()
	_case_world_space_axis()
	_case_negative_offset()
	_case_authored_override()
	_case_bounds_missing()
	_case_bounds_invalid()
	_case_degenerate_sentinel()
	_case_reentry_stable()
	_case_zero_offset_legit()
	_case_no_scale_follow()
	print("ASSET_PROCESSOR_GROUND_OFFSET_TEST_PASS")
	_remove_recursive(OUTPUT_ROOT)
	quit(0)

func _record(asset_name: String, bounds_min: Array, bounds_max: Array, contract: Dictionary = {}) -> Dictionary:
	var dimensions: Array = [0.0, 0.0, 0.0]
	for index in 3:
		dimensions[index] = (float(bounds_max[index]) if bounds_max.size() > index else 0.0) - (float(bounds_min[index]) if bounds_min.size() > index else 0.0)
	var record := {
		"asset_kind": "model",
		"name": asset_name,
		"path": "res://Assets_RAW/Source_GLB/%s.glb" % asset_name,
		"source_root": "res://Assets_RAW",
		"asset_id": "raw." + asset_name,
		"category": "prop",
		"dimensions_m": dimensions,
		"triangle_count": 100,
		"vertex_count": 50,
		"material_count": 1,
		"texture_count": 0,
		"textures": [],
		"analysis": {
			"bounds": {"min": bounds_min, "max": bounds_max, "size": dimensions},
			"scale_suggestion": {"needed": false},
			"texture_details": [],
		},
	}
	if not contract.is_empty():
		record["contract"] = contract.duplicate(true)
	return record

func _process_record_case(record: Dictionary) -> Dictionary:
	var pipeline: RefCounted = PIPELINE_SCRIPT.new()
	var output: Dictionary = pipeline.process_record(record, {
		"output_root": OUTPUT_ROOT,
		"generate_lod": false,
		"convert_texture": false,
		"generate_collision": false,
	})
	if not bool(output.get("ok", false)):
		_fail("process_record failed: " + str(output.get("errors", [])))
		return {}
	var metadata: Dictionary = _read_json(str(output.get("metadata_path", "")))
	return metadata

func _write_metadata(directory: String, data: Dictionary) -> void:
	var global_path := ProjectSettings.globalize_path(directory)
	DirAccess.make_dir_recursive_absolute(global_path)
	var file := FileAccess.open(global_path.path_join("asset_metadata.json"), FileAccess.WRITE)
	if file == null:
		_fail("could not pre-write metadata at " + directory)
		return
	file.store_string(JSON.stringify(data, "\t") + "\n")
	file.close()

func _read_json(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		return {}
	var file := FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.READ)
	if file == null:
		return {}
	var value = JSON.parse_string(file.get_as_text())
	file.close()
	return value if value is Dictionary else {}

func _output_directory_for(asset_name: String) -> String:
	return CONFIG_SCRIPT.output_directory_for("res://Assets_RAW", "res://Assets_RAW/Source_GLB/%s.glb" % asset_name, OUTPUT_ROOT)

func _case_y_up_auto() -> void:
	var metadata := _process_record_case(_record("case_y_up", [0.0, -0.35, 0.0], [2.0, 1.65, 2.0]))
	if not _approx(float(metadata.get("ground_offset_m", -999.0)), 0.35, 0.001):
		_fail("Y-up: expected ground_offset_m 0.35, got %s" % str(metadata.get("ground_offset_m")))
		return
	if str(metadata.get("ground_offset_source", "")) != "auto_bounds_min":
		_fail("Y-up: expected source auto_bounds_min, got %s" % str(metadata.get("ground_offset_source")))
		return
	if str(metadata.get("processor_version", "")) != "1.6.0":
		_fail("Y-up: expected processor_version 1.6.0, got %s" % str(metadata.get("processor_version")))
		return
	var bounds: Array = metadata.get("runtime_bounds_m", [])
	if bounds.size() != 3 or not _approx(float(bounds[0]), 2.0, 0.001) or not _approx(float(bounds[1]), 2.0, 0.001) or not _approx(float(bounds[2]), 2.0, 0.001):
		_fail("Y-up: runtime_bounds_m invariant broken: %s" % str(bounds))
		return

func _case_world_space_axis() -> void:
	# bounds 为世界空间（节点变换已计入，旋转资产的最低点已在 y 轴）。
	# contract 仍带 axis_conversion 证明该字段对 ground_offset 推导是惰性的。
	var metadata := _process_record_case(_record("case_world", [0.0, -0.5, 0.0], [1.0, 1.5, 2.0], {"axis_conversion": "source_z_up_to_godot_y_up_node_rotation"}))
	if not _approx(float(metadata.get("ground_offset_m", -999.0)), 0.5, 0.001):
		_fail("World-space: expected ground_offset_m 0.5 (world Y minimum), got %s" % str(metadata.get("ground_offset_m")))
		return
	var bounds: Array = metadata.get("runtime_bounds_m", [])
	if bounds.size() != 3 or not _approx(float(bounds[0]), 1.0, 0.001) or not _approx(float(bounds[1]), 2.0, 0.001) or not _approx(float(bounds[2]), 2.0, 0.001):
		_fail("World-space: runtime_bounds must equal world bounds size [1,2,2] (no axis swap), got: %s" % str(bounds))
		return
	if str(metadata.get("axis_conversion", "")) != "source_z_up_to_godot_y_up_node_rotation":
		_fail("World-space: axis_conversion must still be recorded for audit")
		return

func _case_negative_offset() -> void:
	# 模型最低点在 y=0.3（悬空），贴地需下沉 → offset 为负
	var metadata := _process_record_case(_record("case_negative", [0.0, 0.3, 0.0], [2.0, 3.3, 2.0]))
	if not _approx(float(metadata.get("ground_offset_m", -999.0)), -0.3, 0.001):
		_fail("Negative offset: expected ground_offset_m -0.3 (origin above ground), got %s" % str(metadata.get("ground_offset_m")))
		return
	if str(metadata.get("ground_offset_source", "")) != "auto_bounds_min":
		_fail("Negative offset: expected source auto_bounds_min, got %s" % str(metadata.get("ground_offset_source")))
		return

func _case_authored_override() -> void:
	var asset_name := "case_authored"
	_write_metadata(_output_directory_for(asset_name), {"ground_offset_m": 1.25, "display_name": "Hand Authored"})
	var metadata := _process_record_case(_record(asset_name, [0.0, -0.35, 0.0], [2.0, 1.65, 2.0]))
	if not _approx(float(metadata.get("ground_offset_m", -999.0)), 1.25, 0.001):
		_fail("Authored: expected ground_offset_m 1.25 (authored override), got %s" % str(metadata.get("ground_offset_m")))
		return
	if str(metadata.get("ground_offset_source", "")) != "authored":
		_fail("Authored: expected source authored, got %s" % str(metadata.get("ground_offset_source")))
		return
	if str(metadata.get("display_name", "")) != "Hand Authored":
		_fail("Authored: authored display_name not preserved")
		return

func _case_bounds_missing() -> void:
	var record := _record("case_missing", [0.0, -0.35, 0.0], [2.0, 1.65, 2.0])
	record.erase("analysis")
	var metadata := _process_record_case(record)
	if not _approx(float(metadata.get("ground_offset_m", -999.0)), 0.0, 0.001):
		_fail("Missing bounds: expected ground_offset_m 0.0, got %s" % str(metadata.get("ground_offset_m")))
		return
	if str(metadata.get("ground_offset_source", "")) != "default":
		_fail("Missing bounds: expected source default, got %s" % str(metadata.get("ground_offset_source")))
		return

func _case_bounds_invalid() -> void:
	var short_record := _record("case_short", [0.0, -0.35], [2.0, 1.65, 2.0])
	var metadata := _process_record_case(short_record)
	if not _approx(float(metadata.get("ground_offset_m", -999.0)), 0.0, 0.001):
		_fail("Invalid bounds (short): expected 0.0, got %s" % str(metadata.get("ground_offset_m")))
		return
	if str(metadata.get("ground_offset_source", "")) != "default":
		_fail("Invalid bounds (short): expected source default")
		return
	# INF 分量会污染 dimensions_m（max-min）导致 JSON 序列化失败，单独构造 record
	var inf_record := _record("case_inf", [0.0, 0.0, 0.0], [2.0, 2.0, 2.0])
	(inf_record["analysis"] as Dictionary)["bounds"] = {"min": [0.0, INF, 0.0], "max": [2.0, 1.65, 2.0], "size": [2.0, 2.0, 2.0]}
	var inf_metadata := _process_record_case(inf_record)
	if not _approx(float(inf_metadata.get("ground_offset_m", -999.0)), 0.0, 0.001):
		_fail("Invalid bounds (inf): expected 0.0, got %s" % str(inf_metadata.get("ground_offset_m")))
		return
	if str(inf_metadata.get("ground_offset_source", "")) != "default":
		_fail("Invalid bounds (inf): expected source default")
		return

func _case_degenerate_sentinel() -> void:
	var metadata := _process_record_case(_record("case_sentinel", [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]))
	if not _approx(float(metadata.get("ground_offset_m", -999.0)), 0.0, 0.001):
		_fail("Sentinel: expected ground_offset_m 0.0, got %s" % str(metadata.get("ground_offset_m")))
		return
	if str(metadata.get("ground_offset_source", "")) != "default":
		_fail("Sentinel: expected source default, got %s" % str(metadata.get("ground_offset_source")))
		return

func _case_reentry_stable() -> void:
	var record := _record("case_reentry", [0.0, -0.35, 0.0], [2.0, 1.65, 2.0])
	var first := _process_record_case(record)
	var second := _process_record_case(record)
	if not _approx(float(first.get("ground_offset_m", -999.0)), 0.35, 0.001) or not _approx(float(second.get("ground_offset_m", -999.0)), 0.35, 0.001):
		_fail("Reentry: expected 0.35 on both runs, got %s / %s" % [str(first.get("ground_offset_m")), str(second.get("ground_offset_m"))])
		return
	if str(second.get("ground_offset_source", "")) != "auto_bounds_min":
		_fail("Reentry: second run must keep auto_bounds_min source, got %s" % str(second.get("ground_offset_source")))
		return

func _case_zero_offset_legit() -> void:
	var metadata := _process_record_case(_record("case_zero_legit", [0.2, 0.0, 0.1], [1.2, 2.0, 1.1]))
	if not _approx(float(metadata.get("ground_offset_m", -999.0)), 0.0, 0.001):
		_fail("Zero-offset legit: expected 0.0, got %s" % str(metadata.get("ground_offset_m")))
		return
	if str(metadata.get("ground_offset_source", "")) != "auto_bounds_min":
		_fail("Zero-offset legit: expected auto_bounds_min (origin on ground), got %s" % str(metadata.get("ground_offset_source")))
		return

func _case_no_scale_follow() -> void:
	# 源尺寸 [2,2,2]，合同目标 [4,4,4] → runtime_scale_xyz=[2,2,2]，
	# 但 ground_offset_m 仍为源米 -min=0.35，不随合同缩放
	var metadata := _process_record_case(_record("case_no_scale", [0.0, -0.35, 0.0], [2.0, 1.65, 2.0], {"target_dimensions_m": [4.0, 4.0, 4.0]}))
	if not _approx(float(metadata.get("ground_offset_m", -999.0)), 0.35, 0.001):
		_fail("No-scale: expected ground_offset_m 0.35 (source meters, no contract_scale), got %s" % str(metadata.get("ground_offset_m")))
		return
	var scale_xyz: Array = metadata.get("runtime_scale_xyz", [])
	if scale_xyz.size() != 3 or not _approx(float(scale_xyz[0]), 2.0, 0.001) or not _approx(float(scale_xyz[1]), 2.0, 0.001):
		_fail("No-scale: runtime_scale_xyz unexpected: %s" % str(scale_xyz))
		return

func _approx(a: float, b: float, tolerance: float) -> bool:
	return absf(a - b) <= tolerance

func _remove_recursive(path: String) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	if DirAccess.dir_exists_absolute(global_path):
		DirAccess.remove_absolute(global_path)

func _fail(message: String) -> void:
	push_error("ASSET_PROCESSOR_GROUND_OFFSET_TEST_FAIL: " + message)
	_remove_recursive(OUTPUT_ROOT)
	quit(1)
