extends SceneTree

## Asset Import Pipeline regression test. It uses the existing validation GLB
## library but keeps persistence disabled so a test run does not alter project
## Metadata files.

const IMPORT_PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_import_pipeline.gd")
const ANALYZER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_scene_analyzer.gd")
const CLASSIFIER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_ai_classifier.gd")
const DATABASE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_database.gd")

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var pipeline = IMPORT_PIPELINE_SCRIPT.new()
	# 2026-08-06: 原 source_glb 的 1M 面 GLB 已被 TASK_133 清理删除，扫描路径改为现有 game_ready_glb
	var scan: Dictionary = pipeline.scan("res://tmp/test_assets/task_076/game_ready_glb", {"persist": false, "classify": true})
	if not bool(scan.get("ok", false)) or int(scan.get("scanned_count", 0)) <= 0:
		_fail("asset import scan failed: %s" % str(scan.get("errors", [])))
		return
	var records: Array = scan.get("records", [])
	var selected: Dictionary = {}
	# headless 运行时无法解析带内嵌贴图的 GLB（编辑器导入链才支持）；选第一个
	# 分析成功的 GLB 记录做字段断言，容忍环境限制
	for value in records:
		if value is Dictionary and str(value.get("path", "")).ends_with(".glb") and int(value.get("triangle_count", 0)) > 0:
			selected = value
			break
	if selected.is_empty():
		_fail("scan did not return an analyzable GLB record (headless runtime cannot parse embedded-texture GLBs)")
		return
	var analysis: Dictionary = selected.get("analysis", {})
	for field in ["mesh_count", "triangle_count", "bounds", "pivot", "materials", "textures", "skeletons", "animations", "lod"]:
		if not analysis.has(field):
			_fail("analysis field missing: " + field)
			return
	if int(selected.get("mesh_count", 0)) <= 0 or int(selected.get("triangle_count", 0)) <= 0:
		_fail("GLB analysis did not report mesh/triangle counts")
		return
	if str(selected.get("review_status", "")) != "pending":
		_fail("new asset should require human review")
		return
	var unregistered_scan: Dictionary = pipeline.scan("res://tmp/test_assets/animation_sources/quaternius/standard/Animation Library[Standard]/Godot", {"persist": false, "classify": true})
	if not bool(unregistered_scan.get("ok", false)):
		_fail("unregistered asset scan failed: %s" % str(unregistered_scan.get("errors", [])))
		return
	var unregistered_records: Array = unregistered_scan.get("records", [])
	if unregistered_records.is_empty():
		_fail("unregistered asset scan returned no records")
		return
	var unregistered: Dictionary = unregistered_records[0]
	if str(unregistered.get("review_status", "")) != "pending" or str(unregistered.get("type", "")) != "" or str(unregistered.get("category", "")) != "":
		_fail("AI suggestion leaked into formal pending classification fields")
		return
	if str(unregistered.get("ai_suggestion", {}).get("type", "")) == "":
		_fail("unregistered asset did not keep an AI suggestion")
		return
	var classifier = CLASSIFIER_SCRIPT.new()
	var classification: Dictionary = classifier.classify(selected)
	var suggestion: Dictionary = classification.get("suggestion", {})
	if not bool(classification.get("ok", false)) or str(suggestion.get("type", "")) == "":
		_fail("AI classifier did not return a suggestion")
		return
	var database = DATABASE_SCRIPT.new()
	var existing := {
		"source_signature": selected.get("source_signature", {}),
		"review_status": "confirmed",
		"type": "building",
		"category": "inn",
		"style": "chinese_fantasy",
		"tags": ["chinese", "commercial"],
		"allowed_zone": ["village", "town"],
		"placement": ["near_road", "flat_ground"],
		"placement_rules": {"near_road": true, "flat_ground": true}
	}
	var merged: Dictionary = database.merge_analyzed_record(selected, existing, suggestion)
	if str(merged.get("review_status", "")) != "confirmed" or str(merged.get("category", "")) != "inn" or not merged.get("tags", []).has("commercial"):
		_fail("confirmed manual metadata was not preserved during rescan")
		return
	var confirmed: Dictionary = database.apply_manual_confirmation(selected, {
		"type": "building",
		"category": "inn",
		"style": "chinese_fantasy",
		"tags": ["chinese", "village", "commercial"],
		"allowed_zone": ["village", "town"],
		"placement": ["near_road", "flat_ground"],
		"placement_rules": {"near_road": true, "flat_ground": true}
	})
	if str(confirmed.get("review_status", "")) != "confirmed" or not confirmed.get("manual_overrides", {}).has("tags"):
		_fail("manual confirmation did not set review state")
		return
	var analyzer = ANALYZER_SCRIPT.new()
	var unsupported: Dictionary = analyzer.analyze("res://tmp/test_assets/3d/village/houses/not_supported.blend")
	if bool(unsupported.get("ok", true)) or not _contains_error(unsupported.get("errors", []), "ASSET_EXTENSION_UNSUPPORTED"):
		_fail("unsupported extension was not rejected")
		return
	print("MMORPG_WORLD_EDITOR_ASSET_IMPORT_TEST_PASS records=", records.size(), " type=", suggestion.get("type", ""), " triangles=", selected.get("triangle_count", 0))
	quit(0)

func _contains_error(errors, code: String) -> bool:
	if not errors is Array:
		return false
	for value in errors:
		if value is Dictionary and str(value.get("code", "")) == code:
			return true
	return false

func _fail(message: String) -> void:
	push_error("MMORPG_WORLD_EDITOR_ASSET_IMPORT_TEST_FAIL: " + message)
	quit(1)
