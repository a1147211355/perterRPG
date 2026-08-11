extends SceneTree

## TASK_131: derive a runtime in-place AnimationLibrary from the read-only
## TASK_107/TASK_110 inputs.
##
## Policy (registered, deterministic):
##   in_place_root_translation
##   - root.x position track keys of every canonical action are pinned to the
##     idle action's root.x translation reference (X/Y/Z all fixed).
##   - root.x rotation tracks and every child-bone track are preserved bit-for-bit.
##   - Animation durations and key times are preserved.
## Result: no animation can advance the character's public world transform and
## all seven actions share one switching baseline.
##
## Read-only inputs are never written. Outputs are written only under
## Assets_Game/TASK_131/ and data/world_editor/asset_processor/TASK_131/.

const LOD0_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/fixed_outfit_player_a_source_game.glb"
const INDEX_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/action_index.json"
const SOURCE_GLB_PATH := "res://Assets_RAW/Source_GLB/TASK_107_fixed_outfit_player_a.glb"  # migrated by TASK_132; hash-identical to TASK_107 source
const OUTPUT_DIR := "res://Assets_Game\character\art.validation.chapter01.humanoid_action_base/"
const LIBRARY_PATH := OUTPUT_DIR + "task131_derived_actions.tres"
const MANIFEST_PATH := OUTPUT_DIR + "task131_action_manifest.json"
const DERIVE_REPORT_PATH := "res://data/world_editor/asset_processor/TASK_131/derive_report.json"

const ACTIONS := ["idle", "walk", "run", "attack", "skill", "hit", "down"]
const LIBRARY_PREFIX := "TASK131_"
const CANONICAL := preload("res://scripts/tools/task_131_action_index_canonical.gd")

var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load(LOD0_PATH) as PackedScene
	if packed == null:
		_fail("unable to load LOD0 scene: %s" % LOD0_PATH)
		_finish()
		return
	var model := packed.instantiate() as Node3D
	var animation_player := _find_animation_player(model)
	if animation_player == null:
		_fail("no AnimationPlayer in LOD0 scene")
		_finish()
		return
	var source_library := animation_player.get_animation_library("")
	if source_library == null:
		_fail("no default animation library in LOD0 scene")
		_finish()
		return
	var index := _read_json(INDEX_PATH)
	var resolution: Dictionary = index.get("actions", {}).get("resolution", {}) if index.get("actions", {}) is Dictionary else {}
	var source_names := {}
	for action in ACTIONS:
		var entry = resolution.get(action, {})
		var source_name := str(entry.get("resolved_animation", "")) if entry is Dictionary else ""
		if source_name.is_empty() or not source_library.has_animation(source_name):
			_fail("action %s has no resolved source animation" % action)
			continue
		source_names[action] = source_name

	var idle_name := str(source_names.get("idle", ""))
	if idle_name.is_empty():
		_fail("idle source animation missing; cannot establish root normalization reference")
		_finish()
		return
	var idle_source := source_library.get_animation(idle_name) as Animation
	var root_reference: Vector3 = _root_position_reference(idle_source)
	if root_reference == null:
		_fail("idle source animation has no root.x translation track")
		_finish()
		return

	var derived_library := AnimationLibrary.new()
	var clips := {}
	for action in ACTIONS:
		var source_name := str(source_names.get(action, ""))
		if source_name.is_empty():
			continue
		var source_animation := source_library.get_animation(source_name) as Animation
		var derived := source_animation.duplicate(true) as Animation
		if derived == null:
			_fail("unable to duplicate source animation %s" % source_name)
			continue
		var normalized_count := _pin_root_translation(derived, root_reference)
		if normalized_count < 1:
			_fail("animation %s has no root.x translation track" % source_name)
			continue
		var derived_name := "%s%s" % [LIBRARY_PREFIX, action]
		derived_library.add_animation(derived_name, derived)
		clips[action] = {
			"canonical_action": action,
			"source_animation": source_name,
			"derived_animation": derived_name,
			"duration_seconds": snappedf(derived.length, 0.001),
			"track_count": derived.get_track_count(),
			"root_translation_tracks_pinned": normalized_count,
			"root_reference_m": [root_reference.x, root_reference.y, root_reference.z],
		}
	if clips.size() != ACTIONS.size():
		_fail("derived clips missing: got %d of %d actions" % [clips.size(), ACTIONS.size()])
		_finish()
		return

	var global_output := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(global_output)
	var save_result := ResourceSaver.save(derived_library, LIBRARY_PATH)
	if save_result != OK:
		_fail("ResourceSaver failed for derived library: %s" % save_result)
		_finish()
		return

	var canonical_subset := CANONICAL.extract_subset(index)
	var manifest := {
		"schema": "task_131_derived_animation_library_v1",
		"task_id": "TASK_131",
		"created": "2026-08-05",
		"library_path": LIBRARY_PATH,
		"library_resource": "AnimationLibrary",
		"source_scene": LOD0_PATH,
		"source_glb": SOURCE_GLB_PATH,
		"action_index_path": INDEX_PATH,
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
			"extraction_rule": "确定性扁平 dotted-key 序列化：键排序、固定动作顺序、浮点 %.6f；SHA-256。实现唯一来源 scripts/tools/task_131_action_index_canonical.gd，基线、派生与合同测试共用。",
			"canonical_digest_sha256": CANONICAL.digest(canonical_subset),
			"full_file_hash_audit_sha256": _sha256(INDEX_PATH),
			"gate_policy": "合同测试门禁 canonical digest；action_index.json 完整文件哈希仅作审计（该文件是 TASK_110 复核通道共管的共享生成 metadata，Codex 第 2 轮架构修正）。",
			"t110_parallel_library_note": "TASK_110 复核通道在暂停期自行生成了并行原地化库 action_base_in_place_animation_library.tres；TASK_131 不引用、不合并、不删除该库，重复库由 TASK_110 恢复审核处理。",
		},
		"normalization_policy": {
			"policy_id": "in_place_root_translation",
			"source_root_bone": "root.x",
			"reference_action": "idle",
			"reference_translation_m": [root_reference.x, root_reference.y, root_reference.z],
			"horizontal_components": "fixed_to_idle_reference",
			"vertical_component": "fixed_to_idle_reference",
			"rotation_and_child_bone_tracks": "preserved_bit_for_bit",
			"durations_and_key_times": "preserved",
			"world_transform_policy": "animation_tracks_never_advance_character_public_world_transform",
			"body_semantics_note": "down 动作的根下降位移在本策略下被固定为 idle 基准；倒地姿态由非根骨骼旋转轨道承担。最终贴地姿态与视觉接地属于 TASK_110 恢复后的 Luna 视觉复验范围，本任务不作视觉判断。",
		},
		"clips": clips,
	}
	_write_json(MANIFEST_PATH, manifest)
	var report := {
		"schema": "task_131_derive_report_v1",
		"task_id": "TASK_131",
		"library_path": LIBRARY_PATH,
		"manifest_path": MANIFEST_PATH,
		"root_reference_m": [root_reference.x, root_reference.y, root_reference.z],
		"clips": clips,
		"failures": failures,
		"notes": [
			"Derivation reads the imported TASK_110 LOD0 scene and the TASK_110 action index; no source bytes are modified.",
			"Animation names in the derived library use the TASK131_ prefix plus canonical action names.",
		],
	}
	_write_json(DERIVE_REPORT_PATH, report)
	print("TASK_131_DERIVE_DONE clips=%d library=%s" % [clips.size(), LIBRARY_PATH])
	for failure in failures:
		push_error(failure)
	_finish()

func _pin_root_translation(animation: Animation, reference: Vector3) -> int:
	## Every root.x position track key is pinned to the idle reference. Key
	## times and all other tracks stay untouched.
	var pinned := 0
	for track_index in animation.get_track_count():
		if not _is_root_position_track(animation, track_index):
			continue
		pinned += 1
		for key_index in animation.track_get_key_count(track_index):
			animation.track_set_key_value(track_index, key_index, reference)
		if animation.track_get_key_count(track_index) == 0:
			animation.track_insert_key(track_index, 0.0, reference)
	return pinned

func _root_position_reference(animation: Animation) -> Vector3:
	for track_index in animation.get_track_count():
		if not _is_root_position_track(animation, track_index):
			continue
		if animation.track_get_key_count(track_index) <= 0:
			continue
		var value = animation.track_get_key_value(track_index, 0)
		if value is Vector3:
			return value
	return Vector3(NAN, NAN, NAN)

func _is_root_position_track(animation: Animation, track_index: int) -> bool:
	var path := str(animation.track_get_path(track_index))
	if not path.ends_with(":root.x"):
		return false
	if animation.track_get_type(track_index) != Animation.TYPE_POSITION_3D:
		return false
	if animation.track_get_key_count(track_index) <= 0:
		return false
	return animation.track_get_key_value(track_index, 0) is Vector3

func _sha256(res_path: String) -> String:
	var global_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(global_path):
		return ""
	return FileAccess.get_sha256(global_path)

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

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
		_fail("unable to write %s" % global_path)
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()

func _fail(message: String) -> void:
	failures.append(message)
	push_error(message)

func _finish() -> void:
	print("TASK_131_DERIVE_DONE_FAILURES=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)
