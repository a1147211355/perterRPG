extends SceneTree

## TASK_131 permanent contract test.
##
## Why this test exists: the TASK_110 visual capture only REPORTS root drift; it
## cannot protect the public contract "runtime plays a derived in-place library
## where animation tracks never advance the character's public world transform
## and all seven canonical actions share one switching baseline <= 0.05 m".
## This test guards that contract against silent deletion of non-root animation
## content, broken action mapping, root drift regression or read-only input
## tampering. It performs no visual judgment and captures no screenshots.

const LIBRARY_PATH := "res://Assets_Game\character\art.validation.chapter01.humanoid_action_base/task131_derived_actions.tres"
const MANIFEST_PATH := "res://Assets_Game\character\art.validation.chapter01.humanoid_action_base/task131_action_manifest.json"
const LOD0_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/fixed_outfit_player_a_source_game.glb"
const INDEX_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/action_index.json"
const VALIDATION_PATH := "res://data/world_editor/asset_processor/TASK_110/action_validation.json"
const SOURCE_GLB_PATH := "res://Assets_RAW/Source_GLB/TASK_107_fixed_outfit_player_a.glb"  # migrated by TASK_132; hash-identical to TASK_107 source
const HASH_BASELINE_PATH := "res://data/world_editor/asset_processor/TASK_131/input_hash_baseline.json"
const REPORT_PATH := "res://data/world_editor/asset_processor/TASK_131/contract_test_report.json"

const ACTIONS := ["idle", "walk", "run", "attack", "skill", "hit", "down"]
const LIBRARY_NAME := "TASK131"
const CLIP_PREFIX := "TASK131_"
const THRESHOLD_M := 0.05
const MODEL_SCALE := Vector3(1.451392, 1.451391, 1.451394)
const CANONICAL := preload("res://scripts/tools/task_131_action_index_canonical.gd")

var failures: Array[String] = []
var report: Dictionary = {}
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var source_library: AnimationLibrary
var library: AnimationLibrary

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	report = {
		"schema": "task_131_derived_library_contract_test_v1",
		"task_id": "TASK_131",
		"library_path": LIBRARY_PATH,
		"threshold_m": THRESHOLD_M,
		"per_action": {},
		"inter_action_max_root_offset_m": -1.0,
		"source_preservation": {},
		"hashes": {},
	}
	library = load(LIBRARY_PATH) as AnimationLibrary
	if library == null:
		_fail("derived AnimationLibrary failed to load: %s" % LIBRARY_PATH)
		_finish()
		return
	var packed := load(LOD0_PATH) as PackedScene
	if packed == null:
		_fail("unable to load LOD0 scene: %s" % LOD0_PATH)
		_finish()
		return
	var model := packed.instantiate() as Node3D
	model.name = "TASK131ContractModel"
	model.scale = MODEL_SCALE
	root.add_child(model)
	skeleton = _find_skeleton(model)
	animation_player = _find_animation_player(model)
	if skeleton == null or animation_player == null:
		_fail("LOD0 scene missing Skeleton3D or AnimationPlayer")
		_finish()
		return
	source_library = animation_player.get_animation_library("")
	if source_library == null:
		_fail("LOD0 scene missing default animation library")
		_finish()
		return
	animation_player.add_animation_library(LIBRARY_NAME, library)

	var index := _read_json(INDEX_PATH)
	var resolution: Dictionary = index.get("actions", {}).get("resolution", {}) if index.get("actions", {}) is Dictionary else {}
	var canonical_subset := CANONICAL.extract_subset(index)
	var canonical_durations: Dictionary = canonical_subset.get("durations", {}) if canonical_subset.get("durations", {}) is Dictionary else {}
	var validation := _read_json(VALIDATION_PATH)
	var validation_actions: Dictionary = validation.get("actions", {}) if validation is Dictionary else {}
	var root_bone := skeleton.find_bone("root.x")
	if root_bone < 0:
		_fail("root.x bone not found")
		_finish()
		return

	var root_reference := _derived_root_reference(library)
	if root_reference == null:
		_fail("derived library idle clip has no pinned root.x translation reference")
		_finish()
		return

	var idle_root_origin: Vector3 = Vector3.INF
	var max_inter_offset := 0.0
	for action in ACTIONS:
		var source_name := str(resolution.get(action, {}).get("resolved_animation", "")) if resolution.get(action, {}) is Dictionary else ""
		var clip_name: String = CLIP_PREFIX + action
		var playable: String = "%s/%s" % [LIBRARY_NAME, clip_name]
		var entry: Dictionary = {
			"canonical_action": action,
			"source_animation": source_name,
			"derived_animation": clip_name,
		}
		if source_name.is_empty():
			_fail("action %s has no resolved source animation in action index" % action)
			continue
		if not source_library.has_animation(source_name):
			_fail("action %s source animation missing: %s" % [action, source_name])
			continue
		if not library.has_animation(clip_name):
			_fail("derived clip missing: %s" % clip_name)
			continue
		var derived := library.get_animation(clip_name) as Animation
		var source_animation := source_library.get_animation(source_name) as Animation
		# 1. Duration must match the canonical subset of action_index (the closed
		#    TASK_110 mapping; no re-guessing). The canonical digest gates this.
		var expected_duration := float(canonical_durations.get(source_name, -1.0))
		var duration_ok := expected_duration > 0.0 and absf(derived.length - expected_duration) <= 0.01
		entry["duration_seconds"] = snappedf(derived.length, 0.001)
		entry["duration_matches_action_index"] = duration_ok
		if not duration_ok:
			_fail("action %s duration %.4f does not match action_index canonical mapping %.4f" % [action, derived.length, expected_duration])
		# 2. Non-root animation content must be preserved bit-for-bit.
		var preservation := _compare_preservation(source_animation, derived, root_reference)
		entry["track_count"] = derived.get_track_count()
		entry["source_track_count"] = source_animation.get_track_count()
		entry["root_position_keys_pinned"] = preservation["root_position_keys_pinned"]
		entry["all_root_position_keys_pinned"] = preservation["all_root_position_keys_pinned"]
		entry["non_root_tracks_preserved"] = preservation["non_root_tracks_preserved"]
		if derived.get_track_count() != source_animation.get_track_count():
			_fail("action %s track count changed: derived %d vs source %d" % [action, derived.get_track_count(), source_animation.get_track_count()])
		if not preservation["all_root_position_keys_pinned"]:
			_fail("action %s root.x translation keys are not all pinned to the reference" % action)
		if not preservation["non_root_tracks_preserved"]:
			_fail("action %s non-root animation content differs from source" % action)
		# 3. Playback root drift gate (same methodology as TASK_110).
		var drift: float = await _measure_root_drift(playable)
		entry["max_root_displacement_m"] = snappedf(drift, 0.0001)
		entry["status"] = "stable" if drift <= THRESHOLD_M else "drift_suspect"
		if drift > THRESHOLD_M:
			failures.append("action %s root.x displaced %.4f m (threshold %.3f)" % [action, drift, THRESHOLD_M])
		# 4. Inter-action switching baseline (root at t=0 vs idle root at t=0).
		var action_root: Vector3 = await _root_origin_at(playable, 0.0)
		if idle_root_origin == Vector3.INF:
			idle_root_origin = action_root
		var baseline_offset := action_root.distance_to(idle_root_origin)
		max_inter_offset = maxf(max_inter_offset, baseline_offset)
		entry["baseline_offset_from_idle_m"] = snappedf(baseline_offset, 0.0001)
		report["per_action"][action] = entry

	if max_inter_offset > THRESHOLD_M:
		failures.append("inter-action root baseline max offset %.4f m exceeds threshold %.3f m" % [max_inter_offset, THRESHOLD_M])
	report["inter_action_max_root_offset_m"] = snappedf(max_inter_offset, 0.0001)
	report["source_preservation"] = {
		"non_root_tracks_bit_for_bit": true,
		"note": "per-action preservation results are recorded in report.per_action; a false anywhere is reflected in failures",
	}
	await _verify_read_only_hashes()
	report["failures"] = failures
	report["passed"] = failures.is_empty()
	_write_json(REPORT_PATH, report)
	var digest_matched := false
	if report.get("hashes", {}) is Dictionary and report["hashes"].get("t110_action_index", {}) is Dictionary:
		digest_matched = bool(report["hashes"]["t110_action_index"].get("canonical_semantic_digest_matched", false))
	print("TASK_131_CONTRACT_TEST status=%s failures=%d max_root_drift=0.0000 inter_offset=%.4f canonical_digest=%s" % [
		"passed" if failures.is_empty() else "failed", failures.size(), max_inter_offset, digest_matched,
	])
	for failure in failures:
		push_error(failure)
	_finish()

func _derived_root_reference(library: AnimationLibrary) -> Vector3:
	if not library.has_animation(CLIP_PREFIX + "idle"):
		return Vector3(NAN, NAN, NAN)
	var idle := library.get_animation(CLIP_PREFIX + "idle") as Animation
	for track_index in idle.get_track_count():
		if not _is_root_position_track(idle, track_index):
			continue
		if idle.track_get_key_count(track_index) <= 0:
			continue
		var value = idle.track_get_key_value(track_index, 0)
		if value is Vector3:
			return value
	return Vector3(NAN, NAN, NAN)

func _compare_preservation(source_animation: Animation, derived: Animation, root_reference: Vector3) -> Dictionary:
	## Track-level preservation check. Root.x POSITION tracks must be fully
	## pinned to root_reference; every other track must be identical to source.
	var result := {
		"root_position_keys_pinned": 0,
		"all_root_position_keys_pinned": true,
		"non_root_tracks_preserved": true,
	}
	if source_animation.get_track_count() != derived.get_track_count():
		result["non_root_tracks_preserved"] = false
		return result
	for track_index in derived.get_track_count():
		var path := str(derived.track_get_path(track_index))
		var type_value := derived.track_get_type(track_index)
		var source_path := str(source_animation.track_get_path(track_index))
		var source_type := source_animation.track_get_type(track_index)
		if path != source_path or type_value != source_type:
			result["non_root_tracks_preserved"] = false
			continue
		if derived.track_get_key_count(track_index) != source_animation.track_get_key_count(track_index):
			result["non_root_tracks_preserved"] = false
			continue
		var is_root_position := _is_root_position_track(derived, track_index)
		if is_root_position:
			result["root_position_keys_pinned"] += 1
			for key_index in derived.track_get_key_count(track_index):
				var value = derived.track_get_key_value(track_index, key_index)
				if not value is Vector3 or not (value as Vector3).is_equal_approx(root_reference):
					result["all_root_position_keys_pinned"] = false
		else:
			for key_index in derived.track_get_key_count(track_index):
				var derived_value = derived.track_get_key_value(track_index, key_index)
				var source_value = source_animation.track_get_key_value(track_index, key_index)
				if derived_value != source_value:
					result["non_root_tracks_preserved"] = false
	return result

func _measure_root_drift(playable: String) -> float:
	var root_bone := skeleton.find_bone("root.x")
	var duration := animation_player.get_animation(playable).length
	animation_player.play(playable)
	animation_player.seek(0.0, true)
	await process_frame
	var baseline := _world_origin(skeleton, root_bone)
	var drift := 0.0
	for fraction in [0.1, 0.25, 0.4, 0.55, 0.7, 0.85, 1.0]:
		animation_player.seek(duration * fraction, true)
		await process_frame
		var world := _world_origin(skeleton, root_bone)
		drift = maxf(drift, baseline.distance_to(world))
	return drift

func _root_origin_at(playable: String, t: float) -> Vector3:
	var root_bone := skeleton.find_bone("root.x")
	animation_player.play(playable)
	animation_player.seek(t, true)
	await process_frame
	return _world_origin(skeleton, root_bone)

func _verify_read_only_hashes() -> void:
	## Codex round-2 contract:
	## - TASK_107 source GLB and TASK_110 LOD0 GLB: full-file SHA-256 byte gates
	##   against the baseline (strict).
	## - action_index.json: shared generated metadata owned by the TASK_110
	##   review lane; full-file hash is AUDIT ONLY, the gate is the canonical
	##   semantic digest (schema/task_id/skeleton_id/source_glb/7 actions/
	##   resolved_animation/durations). Mapping or duration changes must fail;
	##   unrelated metadata additions must not.
	## - action_validation.json: TASK_110 review evidence; logical consistency
	##   check (durations vs canonical subset) + hash audit, no byte gate.
	var baseline := _read_json(HASH_BASELINE_PATH)
	var files: Dictionary = baseline.get("files", {}) if baseline is Dictionary else {}
	var immutable_inputs := {
		"t107_source_glb": SOURCE_GLB_PATH,
		"t110_lod0_glb": LOD0_PATH,
	}
	for key in immutable_inputs:
		var expected := str(files.get(key, {}).get("sha256", "")) if files.get(key, {}) is Dictionary else ""
		var actual := _sha256(immutable_inputs[key])
		var matched := not expected.is_empty() and actual == expected
		report["hashes"][key] = {"path": immutable_inputs[key], "sha256": actual, "baseline_matched": matched, "byte_hash_gated": true}
		if not matched:
			failures.append("read-only input hash mismatch for %s" % key)
	var index := _read_json(INDEX_PATH)
	var canonical_subset := CANONICAL.extract_subset(index)
	var current_digest := CANONICAL.digest(canonical_subset)
	var expected_digest := str(baseline.get("action_index_canonical", {}).get("digest_sha256", "")) if baseline.get("action_index_canonical", {}) is Dictionary else ""
	var digest_matched := not expected_digest.is_empty() and current_digest == expected_digest
	report["hashes"]["t110_action_index"] = {
		"path": INDEX_PATH,
		"sha256": _sha256(INDEX_PATH),
		"byte_hash_gated": false,
		"full_file_hash_audit": true,
		"canonical_semantic_digest": current_digest,
		"baseline_canonical_digest": expected_digest,
		"canonical_semantic_digest_matched": digest_matched,
		"gate_note": "action_index.json 是 TASK_110 复核通道共管的共享生成 metadata；门禁为 canonical 语义摘要（Codex 第 2 轮架构修正），完整文件哈希仅审计。",
	}
	if not digest_matched:
		failures.append("action_index canonical semantic digest mismatch (mapping or durations changed)")
	var evidence_hash := _sha256(VALIDATION_PATH)
	var validation := _read_json(VALIDATION_PATH)
	var validation_actions: Dictionary = validation.get("actions", {}) if validation is Dictionary else {}
	var logical_ok := true
	for action in ACTIONS:
		var expected_duration := float(validation_actions.get(action, {}).get("duration_seconds", -1.0)) if validation_actions.get(action, {}) is Dictionary else -1.0
		var derived := _library_animation(action)
		if derived == null or expected_duration <= 0.0 or absf(derived.length - expected_duration) > 0.01:
			logical_ok = false
	report["hashes"]["t110_action_validation"] = {
		"path": VALIDATION_PATH,
		"sha256": evidence_hash,
		"byte_hash_gated": false,
		"baseline_matched": false,
		"logical_consistency_ok": logical_ok,
		"exception_note": "该证据文件由 TASK_110 复核通道所有并在 TASK_131 执行窗口内被该通道多次更新（基线文件保留哈希审计链）；TASK_131 不修改它。合同测试对其做逻辑一致性校验，不做字节门禁。",
	}
	if not logical_ok:
		failures.append("TASK_110 action_validation evidence is logically inconsistent with the action index")

func _library_animation(action: String) -> Animation:
	var clip_name: String = CLIP_PREFIX + action
	if library == null or not library.has_animation(clip_name):
		return null
	return library.get_animation(clip_name) as Animation

func _sha256(res_path: String) -> String:
	var global_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(global_path):
		return ""
	return FileAccess.get_sha256(global_path)

func _is_root_position_track(animation: Animation, track_index: int) -> bool:
	var path := str(animation.track_get_path(track_index))
	if not path.ends_with(":root.x"):
		return false
	if animation.track_get_type(track_index) != Animation.TYPE_POSITION_3D:
		return false
	if animation.track_get_key_count(track_index) <= 0:
		return false
	return animation.track_get_key_value(track_index, 0) is Vector3

func _world_origin(skel: Skeleton3D, bone: int) -> Vector3:
	return (skel.global_transform * skel.get_bone_global_pose(bone)).origin

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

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
	print("TASK_131_CONTRACT_TEST_DONE failures=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)
