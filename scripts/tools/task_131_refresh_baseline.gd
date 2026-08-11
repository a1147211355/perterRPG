extends SceneTree

## TASK_131 baseline refresh tool (read-only inputs, writes only the TASK_131
## baseline record). Registers full-file SHA-256 for audit, the byte-gated
## immutable inputs (TASK_107 source GLB, TASK_110 LOD0 GLB) and the canonical
## semantic digest of action_index.json (the gate for shared metadata).

const BASELINE_PATH := "res://data/world_editor/asset_processor/TASK_131/input_hash_baseline.json"
const SOURCE_GLB_PATH := "res://Assets_RAW/Source_GLB/TASK_107_fixed_outfit_player_a.glb"  # migrated by TASK_132; hash-identical to TASK_107 source
const LOD0_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/fixed_outfit_player_a_source_game.glb"
const INDEX_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/action_index.json"
const VALIDATION_PATH := "res://data/world_editor/asset_processor/TASK_110/action_validation.json"
const CANONICAL := preload("res://scripts/tools/task_131_action_index_canonical.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var previous := _read_json(BASELINE_PATH)
	var files: Dictionary = previous.get("files", {}) if previous is Dictionary else {}
	var index := _read_json(INDEX_PATH)
	var canonical_subset := CANONICAL.extract_subset(index)
	var digest := CANONICAL.digest(canonical_subset)

	var entries := {
		"t107_source_glb": {"path": SOURCE_GLB_PATH, "sha256": _sha256(SOURCE_GLB_PATH), "byte_hash_gated": true, "description": "TASK_107 只读源 GLB（严格字节门禁）"},
		"t110_lod0_glb": {"path": LOD0_PATH, "sha256": _sha256(LOD0_PATH), "byte_hash_gated": true, "description": "TASK_110 处理 LOD0 GLB（严格字节门禁）"},
		"t110_action_index": {
			"path": INDEX_PATH,
			"sha256": _sha256(INDEX_PATH),
			"byte_hash_gated": false,
			"full_file_hash_audit": true,
			"observed_full_file_hashes": _append_chain(files, "t110_action_index", _sha256(INDEX_PATH)),
			"description": "TASK_110 共管共享生成 metadata；门禁使用 canonical 语义摘要，完整哈希仅审计（Codex 第 2 轮架构修正）",
		},
		"t110_action_validation": {
			"path": VALIDATION_PATH,
			"sha256": _sha256(VALIDATION_PATH),
			"byte_hash_gated": false,
			"observed_full_file_hashes": _append_chain(files, "t110_action_validation", _sha256(VALIDATION_PATH)),
			"description": "TASK_110 复核通道证据文件；逻辑一致性校验 + 哈希审计，无字节门禁",
		},
	}
	var baseline := {
		"schema": "task_131_input_hash_baseline_v1",
		"task_id": "TASK_131",
		"captured_at": "2026-08-05",
		"verified_at": "2026-08-05",
		"files": entries,
		"action_index_canonical": {
			"definition": [
				"schema",
				"task_id",
				"skeleton_id",
				"source_glb",
				"actions（canonical 顺序 idle,walk,run,attack,skill,hit,down）",
				"resolution.<action>.resolved_animation（七个 canonical 动作）",
				"animations[].duration_seconds（七个 resolved 动画）",
			],
			"extraction_rule": "确定性扁平 dotted-key 序列化：键排序、固定动作顺序、浮点 %.6f；SHA-256。实现唯一来源 scripts/tools/task_131_action_index_canonical.gd。",
			"digest_sha256": digest,
			"note": "七动作源映射或时长变化必须使合同测试失败；无关 metadata 字段变化只进入审计记录，不产生假失败。",
		},
	}
	_write_json(BASELINE_PATH, baseline)
	print("TASK_131_BASELINE_REFRESH_DONE")
	print("TASK_131_CANONICAL_DIGEST %s" % digest)
	print("TASK_131_FULL_HASH t107=%s t110_lod0=%s index=%s validation=%s" % [
		entries["t107_source_glb"]["sha256"].substr(0, 16),
		entries["t110_lod0_glb"]["sha256"].substr(0, 16),
		entries["t110_action_index"]["sha256"].substr(0, 16),
		entries["t110_action_validation"]["sha256"].substr(0, 16),
	])
	quit(0)

func _append_chain(previous_files: Dictionary, key: String, current_hash: String) -> Array:
	var chain: Array = []
	if previous_files.has(key):
		var previous_entry = previous_files[key]
		if previous_entry is Dictionary and previous_entry.has("observed_full_file_hashes") and previous_entry["observed_full_file_hashes"] is Array:
			chain = (previous_entry["observed_full_file_hashes"] as Array).duplicate()
	if chain.is_empty() and previous_files.has(key) and previous_files[key] is Dictionary:
		var old_hash := str(previous_files[key].get("sha256", ""))
		if not old_hash.is_empty():
			chain.append(old_hash)
	if chain.is_empty() or chain[-1] != current_hash:
		chain.append(current_hash)
	return chain

func _sha256(res_path: String) -> String:
	var global_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(global_path):
		return ""
	return FileAccess.get_sha256(global_path)

func _read_json(path: String) -> Dictionary:
	var global_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(global_path):
		return {}
	var file := FileAccess.open(global_path, FileAccess.READ)
	if file == null:
		return {}
	var value = JSON.parse_string(file.get_as_text())
	file.close()
	return value if value is Dictionary else {}

func _write_json(path: String, value: Dictionary) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		print("TASK_131_BASELINE_ERROR unable to write %s" % global_path)
		quit(1)
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()
