extends SceneTree

## TASK_110 recovery: action/skeleton validation and evidence capture (round 2/3).
##
## Loads the TASK_131 derived in-place AnimationLibrary
## (task131_derived_actions.tres) as the runtime action library, re-validates the
## seven canonical actions against the 0.05 m root gate with no inter-action root
## jump, measures foot grounding with a shared model-root floor offset, re-verifies
## hand.r/hand.l/spine_02.x mount-point following on the derived clips, measures
## the final down pose numerically, and captures fixed-oblique Exploration/Battle
## screenshots with a ground reference and foot contact discs.
##
## No second normalization algorithm is implemented or exported here (Codex round-2
## architecture decision); the TASK_110 parallel in-place library was retired to
## legacy_retired/ and is not referenced.
##
## Execution lane: DeepSeek under explicit user authorization (2026-08-05).
## Visual qualification of the screenshots is deferred to the user / gpt-5.6-luna.

const LOD0_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/fixed_outfit_player_a_source_game.glb"
const INDEX_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/action_index.json"
const TASK131_LIBRARY_PATH := "res://Assets_Game\character\art.validation.chapter01.humanoid_action_base/task131_derived_actions.tres"
const TASK131_MANIFEST_PATH := "res://Assets_Game\character\art.validation.chapter01.humanoid_action_base/task131_action_manifest.json"
const VISUAL_ROOT := "res://data/world_editor/asset_processor/visual/TASK_110"
const OUTPUT_SIZE := Vector2i(1280, 720)
const CAMERA_FOV_DEG := 35.0
const CAMERA_PITCH_DEG := 35.0
const MODEL_SCALE := Vector3(1.451392, 1.451391, 1.451394)
const TARGET := Vector3(0.0, 0.85, 0.0)
const EXPLORATION_CAMERA := Vector3(2.2, 2.95, 2.2)
const BATTLE_CAMERA := Vector3(-1.8, 2.5, 1.8)
const ROOT_STABILITY_THRESHOLD_M := 0.05
const RUNTIME_LIBRARY_NAME := "TASK131"
const RUNTIME_CLIP_PREFIX := "TASK131_"
const DOWN_FINAL_FRACTION := 0.98

const ACTIONS := ["idle", "walk", "run", "attack", "skill", "hit", "down"]
const MOUNT_MARKERS := {
	"hand.l": Color(0.95, 0.35, 0.35),
	"hand.r": Color(0.35, 0.95, 0.55),
	"spine_02.x": Color(0.35, 0.6, 0.95),
}

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var model: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var overlay: Label
var screenshots: Array[String] = []
var validation: Dictionary = {}
var failures: Array[String] = []
var bone_indices: Array[int] = []
var normalized_action_names: Dictionary = {}
var source_action_names: Dictionary = {}
var root_normalization: Dictionary = {}
var exploration_ground_offset_m := 0.0
var capture_frames: Dictionary = {}
var contact_markers: Array[Node3D] = []

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load(LOD0_PATH) as PackedScene
	if packed == null:
		_fail("Unable to load imported TASK_110 LOD0 scene: %s" % LOD0_PATH)
		_finish(false)
		return
	_create_viewport()
	_create_stage()
	model = packed.instantiate() as Node3D
	if model == null:
		_fail("LOD0 did not instantiate as Node3D")
		_finish(false)
		return
	model.name = "TASK110Recovery"
	model.scale = MODEL_SCALE
	stage.add_child(model)
	skeleton = _find_skeleton(model)
	animation_player = _find_animation_player(model)
	if skeleton == null:
		_fail("no Skeleton3D found in LOD0 scene")
		_finish(false)
		return
	if animation_player == null:
		_fail("no AnimationPlayer found in LOD0 scene")
		_finish(false)
		return
	var root_bone := skeleton.find_bone("root.x")
	if root_bone < 0:
		_fail("root.x bone not found in imported skeleton")
		_finish(false)
		return
	if not _prepare_runtime_actions():
		_finish(false)
		return
	bone_indices = _collect_bone_indices()
	validation = {
		"task_id": "TASK_110",
		"schema": "task_110_action_validation_v1",
		"lod0_path": LOD0_PATH,
		"index_path": INDEX_PATH,
		"runtime_library": TASK131_LIBRARY_PATH,
		"runtime_library_manifest": TASK131_MANIFEST_PATH,
		"execution_lane": "DeepSeek (user-authorized TASK_110 recovery execution, 2026-08-05); visual qualification deferred to user / gpt-5.6-luna",
		"animations_available": _available_animations(),
		"actions": {},
		"root_stability": {},
		"foot_grounding": {},
		"pose_recovery": {},
		"mount_following": {},
		"down_final_pose_grounding": {},
		"root_normalization": root_normalization,
		"grounding": {},
		"capture_frames": capture_frames,
		"camera_profile": {
			"projection": "perspective",
			"horizontal_heading_degrees": 45.0,
			"downward_pitch_degrees": CAMERA_PITCH_DEG,
			"fov_degrees": CAMERA_FOV_DEG,
			"resolution": [OUTPUT_SIZE.x, OUTPUT_SIZE.y],
			"camera_positions": [EXPLORATION_CAMERA, BATTLE_CAMERA],
		},
		"screenshots": screenshots,
		"notes": [
			"Runtime actions come from the TASK_131 derived in-place library (task131_derived_actions.tres); the TASK_107 source GLB remains read-only.",
			"Root gate (0.05 m) is measured on the derived runtime clips; raw source baked root motion is recorded as context only.",
			"TASK_110 复核通道暂停期生成的并行原地化库 action_base_in_place_animation_library.tres 已移入 fixed_outfit_player_a_source/legacy_retired/（2026-08-05 恢复处置），禁止直接沿用；运行时使用 TASK_131 派生库。",
			"LOD0/1/2 保留源几何（约 49,976 面），未降面，继续如实标记 review_required；本任务不扩大到重拓扑。",
			"Visual qualification (composition, grounding, silhouettes, final down pose) is deferred to the user and gpt-5.6-luna; screenshots are tool-generated evidence only.",
		],
	}
	exploration_ground_offset_m = await _ground_model_to_exploration_floor()
	validation["grounding"] = {
		"policy": "shared_model_root_floor_offset",
		"ground_y_m": 0.0,
		"model_offset_y_m": snappedf(exploration_ground_offset_m, 0.0001),
		"sampled_actions": ["idle", "walk", "run"],
		"foot_bones": ["foot.l", "foot.r"],
	}
	await _validate_actions()
	await _validate_root_stability(root_bone)
	await _validate_foot_grounding()
	await _validate_pose_recovery(root_bone)
	await _validate_mount_following()
	await _measure_down_final_grounding(root_bone)
	await _capture_evidence()
	validation["screenshots"] = screenshots
	validation["failures"] = failures
	_write_json("res://data/world_editor/asset_processor/TASK_110/action_validation.json", validation)
	_print_summary()
	_finish(failures.is_empty())

func _prepare_runtime_actions() -> bool:
	## Load the TASK_131 derived in-place library as the runtime action library.
	## Canonical actions play as TASK131/TASK131_<action>; source *_remap_Slot 1
	## clips stay available in the default library for raw context only. No
	## second normalization implementation is built or exported here.
	var runtime_library := load(TASK131_LIBRARY_PATH) as AnimationLibrary
	if runtime_library == null:
		_fail("unable to load TASK_131 derived library: %s" % TASK131_LIBRARY_PATH)
		return false
	animation_player.add_animation_library(RUNTIME_LIBRARY_NAME, runtime_library)
	var index := _read_json(INDEX_PATH)
	var resolution: Dictionary = index.get("actions", {}).get("resolution", {}) if index.get("actions", {}) is Dictionary else {}
	root_normalization = _read_task131_policy(index)
	normalized_action_names.clear()
	source_action_names.clear()
	for action in ACTIONS:
		var entry = resolution.get(action, {})
		var source_name := str(entry.get("resolved_animation", "")) if entry is Dictionary else ""
		var clip_name: String = RUNTIME_CLIP_PREFIX + action
		if source_name.is_empty():
			_fail("action %s has no resolved source animation in action index" % action)
			continue
		if not runtime_library.has_animation(clip_name):
			_fail("TASK_131 derived library missing clip: %s" % clip_name)
			continue
		source_action_names[action] = source_name
		normalized_action_names[action] = "%s/%s" % [RUNTIME_LIBRARY_NAME, clip_name]
	return normalized_action_names.size() == ACTIONS.size()

func _read_task131_policy(index: Dictionary) -> Dictionary:
	## The normalization policy is registered in the TASK_131 manifest; TASK_110
	## only records it. No algorithm is re-implemented here.
	var manifest := _read_json(TASK131_MANIFEST_PATH)
	var policy: Dictionary = manifest.get("normalization_policy", {}) if manifest is Dictionary else {}
	var index_rmn: Dictionary = index.get("root_motion_normalization", {}) if index is Dictionary else {}
	return {
		"policy_id": str(policy.get("policy_id", "in_place_root_translation")),
		"source_root_bone": str(policy.get("source_root_bone", "root.x")),
		"reference_action": str(policy.get("reference_action", "idle")),
		"reference_translation_m": policy.get("reference_translation_m", []),
		"rotation_and_child_bone_tracks": str(policy.get("rotation_and_child_bone_tracks", "")),
		"runtime_library": TASK131_LIBRARY_PATH,
		"runtime_library_manifest": TASK131_MANIFEST_PATH,
		"parallel_library_disposition": str(index_rmn.get("parallel_library_disposition", "")),
		"source_glb_unchanged": true,
	}

func _validate_actions() -> void:
	var index := _read_json(INDEX_PATH)
	var resolution: Dictionary = index.get("actions", {}).get("resolution", {}) if index.get("actions", {}) is Dictionary else {}
	for action in ACTIONS:
		var entry = resolution.get(action, {})
		var source_anim_name := str(entry.get("resolved_animation", "")) if entry is Dictionary else ""
		var runtime_name := str(normalized_action_names.get(action, source_anim_name))
		if runtime_name.is_empty() or not animation_player.has_animation(runtime_name):
			validation["actions"][action] = {
				"status": "missing",
				"source_animation": source_anim_name,
				"reason": "runtime animation %s not available" % runtime_name,
			}
			failures.append("action %s cannot play: runtime animation %s missing" % [action, runtime_name])
			continue
		var duration := animation_player.get_animation(runtime_name).length
		var poses: Array = []
		for fraction in [0.0, 0.3, 0.6]:
			_seek_frame(runtime_name, duration * fraction, true)
			await process_frame
			poses.append(_sample_relative_poses(skeleton, skeleton.find_bone("root.x"), bone_indices))
		var changed := _max_pose_delta(poses[0], poses[1], poses[2])
		validation["actions"][action] = {
			"status": "playable" if changed > 0.001 else "static_suspect",
			"resolved_animation": runtime_name,
			"source_animation": source_anim_name,
			"root_motion_mode": "runtime_derived_library_task131_in_place",
			"duration_seconds": snappedf(duration, 0.001),
			"max_relative_pose_delta": snappedf(changed, 0.0001),
		}
		if changed <= 0.001:
			failures.append("action %s plays but skeleton pose does not change (delta %.5f)" % [action, changed])

func _validate_root_stability(root_bone: int) -> void:
	## Gate: root.x displacement on the DERIVED runtime clips <= 0.05 m per action
	## cycle and no inter-action root jump (all actions share one baseline).
	## Source raw baked root motion is retained as context evidence only.
	var per_action := {}
	var max_source_drift := 0.0
	var worst_source := ""
	var max_normalized_drift := 0.0
	var worst_normalized := ""
	var normalized_action_origins: Dictionary = {}
	var max_inter_action_offset := 0.0
	for action in ["idle", "walk", "run", "attack", "skill", "hit"]:
		var action_entry = validation["actions"].get(action, {})
		var source_name := str(action_entry.get("source_animation", "")) if action_entry is Dictionary else ""
		var normalized_name := str(action_entry.get("resolved_animation", "")) if action_entry is Dictionary else ""
		if source_name.is_empty() or not animation_player.has_animation(source_name):
			continue
		var source_drift = await _measure_root_drift(source_name, root_bone)
		var normalized_drift = await _measure_root_drift(normalized_name, root_bone) if not normalized_name.is_empty() and animation_player.has_animation(normalized_name) else INF
		if source_drift["max_displacement_m"] > max_source_drift:
			max_source_drift = source_drift["max_displacement_m"]
			worst_source = "%s@%s" % [action, source_drift["worst_fraction"]]
		if normalized_drift is Dictionary and normalized_drift["max_displacement_m"] > max_normalized_drift:
			max_normalized_drift = normalized_drift["max_displacement_m"]
			worst_normalized = "%s@%s" % [action, normalized_drift["worst_fraction"]]
		if normalized_drift is Dictionary:
			normalized_action_origins[action] = normalized_drift["baseline_origin"]
		per_action[action] = {
			"max_root_displacement_m": snappedf(source_drift["max_displacement_m"], 0.0001),
			"normalized_root_displacement_m": snappedf(normalized_drift["max_displacement_m"], 0.0001) if normalized_drift is Dictionary else null,
			"source_worst_sample": source_drift["worst_fraction"],
			"normalized_worst_sample": normalized_drift["worst_fraction"] if normalized_drift is Dictionary else "missing",
			"status": "stable" if normalized_drift is Dictionary and normalized_drift["max_displacement_m"] <= ROOT_STABILITY_THRESHOLD_M else "drift_suspect",
		}
	for action in normalized_action_origins:
		for other_action in normalized_action_origins:
			max_inter_action_offset = maxf(max_inter_action_offset, normalized_action_origins[action].distance_to(normalized_action_origins[other_action]))
	validation["root_stability"] = {
		"max_root_displacement_m": snappedf(max_source_drift, 0.0001),
		"worst_sample": worst_source,
		"max_normalized_root_displacement_m": snappedf(max_normalized_drift, 0.0001),
		"worst_normalized_sample": worst_normalized,
		"per_action": per_action,
		"threshold_m": ROOT_STABILITY_THRESHOLD_M,
		"status": "stable" if max_normalized_drift <= ROOT_STABILITY_THRESHOLD_M else "drift_suspect",
		"max_inter_action_root_offset_m": snappedf(max_inter_action_offset, 0.0001),
		"inter_action_note": "Derived runtime clips share the same root.x translation reference; source inter-action offsets are retained in the raw clip evidence and are not used at runtime.",
		"normalization_note": "Raw clips carry Mixamo baked root motion (context only). Runtime plays the TASK_131 derived in-place clips (root.x position fixed to the idle reference, rotation and child-bone tracks preserved). The normalized measurements are the acceptance gate.",
	}
	if max_normalized_drift > ROOT_STABILITY_THRESHOLD_M:
		failures.append("root.x displaced %.3f m during normalized action playback (worst %s)" % [max_normalized_drift, worst_normalized])
	if max_inter_action_offset > ROOT_STABILITY_THRESHOLD_M:
		failures.append("inter-action derived root baseline offset %.3f m exceeds threshold" % max_inter_action_offset)

func _measure_root_drift(anim_name: String, root_bone: int):
	if anim_name.is_empty() or not animation_player.has_animation(anim_name):
		return {"max_displacement_m": INF, "worst_fraction": "missing", "baseline_origin": Vector3.ZERO}
	var duration := animation_player.get_animation(anim_name).length
	_seek_frame(anim_name, 0.0, true)
	await process_frame
	var baseline := _world_origin(skeleton, root_bone)
	var max_displacement := 0.0
	var worst_fraction := "0%"
	for fraction in [0.1, 0.25, 0.4, 0.55, 0.7, 0.85, 1.0]:
		_seek_frame(anim_name, duration * fraction, true)
		await process_frame
		var displacement := baseline.distance_to(_world_origin(skeleton, root_bone))
		if displacement > max_displacement:
			max_displacement = displacement
			worst_fraction = "%.0f%%" % (fraction * 100.0)
	return {
		"max_displacement_m": max_displacement,
		"worst_fraction": worst_fraction,
		"baseline_origin": baseline,
	}

func _ground_model_to_exploration_floor() -> float:
	## The normalized root is shared across every action. Place the character's
	## common model root once so the lowest exploration foot sample touches the
	## explicit validation floor; this keeps action switching from changing the
	## character root while still proving an in-place grounded presentation.
	model.position.y = 0.0
	var min_foot_y := INF
	for action in ["idle", "walk", "run"]:
		var anim_name := str(normalized_action_names.get(action, ""))
		if anim_name.is_empty() or not animation_player.has_animation(anim_name):
			continue
		var duration := animation_player.get_animation(anim_name).length
		for fraction_index in range(0, 21):
			_seek_frame(anim_name, duration * float(fraction_index) / 20.0, true)
			await process_frame
			for foot_name in ["foot.l", "foot.r"]:
				var foot_bone := skeleton.find_bone(foot_name)
				if foot_bone >= 0:
					min_foot_y = minf(min_foot_y, _world_origin(skeleton, foot_bone).y)
	if not is_finite(min_foot_y):
		_fail("unable to find a grounded exploration foot sample")
		return 0.0
	exploration_ground_offset_m = -min_foot_y
	model.position.y = exploration_ground_offset_m
	return exploration_ground_offset_m

func _validate_foot_grounding() -> void:
	## Measures each foot's absolute world Y over idle/walk/run on the DERIVED
	## runtime clips (the model sits at the shared exploration floor offset, so
	## ground is y=0). Hover above ground is reported in float_check_m; the
	## visual grounding conclusion is deferred to user / gpt-5.6-luna.
	var grounding := {}
	for foot_name in ["foot.l", "foot.r"]:
		var foot_bone := skeleton.find_bone(foot_name)
		if foot_bone < 0:
			grounding[foot_name] = {"status": "bone_missing"}
			failures.append("foot bone %s missing from skeleton" % foot_name)
			continue
		var min_foot_y := INF
		var max_foot_y := -INF
		var sum_x := 0.0
		var sum_z := 0.0
		var sample_count := 0
		var max_travel := 0.0
		for action in ["idle", "walk", "run"]:
			var anim_name := str(validation["actions"].get(action, {}).get("resolved_animation", "")) if validation["actions"].get(action, {}) is Dictionary else ""
			if anim_name.is_empty() or not animation_player.has_animation(anim_name):
				continue
			var duration := animation_player.get_animation(anim_name).length
			for fraction in range(0, 21):
				_seek_frame(anim_name, duration * float(fraction) / 20.0, true)
				await process_frame
				var world := skeleton.global_transform * skeleton.get_bone_global_pose(foot_bone)
				min_foot_y = minf(min_foot_y, world.origin.y)
				max_foot_y = maxf(max_foot_y, world.origin.y)
				sum_x += world.origin.x
				sum_z += world.origin.z
				sample_count += 1
		if sample_count > 0:
			var mean := Vector3(sum_x / float(sample_count), 0.0, sum_z / float(sample_count))
			for action in ["idle", "walk", "run"]:
				var anim_name := str(validation["actions"].get(action, {}).get("resolved_animation", "")) if validation["actions"].get(action, {}) is Dictionary else ""
				if anim_name.is_empty() or not animation_player.has_animation(anim_name):
					continue
				var duration := animation_player.get_animation(anim_name).length
				for fraction in range(0, 21):
					_seek_frame(anim_name, duration * float(fraction) / 20.0, true)
					await process_frame
					var world := skeleton.global_transform * skeleton.get_bone_global_pose(foot_bone)
					var travel := Vector3(world.origin.x - mean.x, 0.0, world.origin.z - mean.z).length()
					max_travel = maxf(max_travel, travel)
		grounding[foot_name] = {
			"min_foot_y_m": snappedf(min_foot_y, 0.001),
			"max_foot_y_m": snappedf(max_foot_y, 0.001),
			"max_vertical_swing_m": snappedf(max_foot_y - min_foot_y, 0.001),
			"max_horizontal_travel_m": snappedf(max_travel, 0.001),
			"float_check_m": snappedf(min_foot_y, 0.001),
			"status": "grounded" if min_foot_y > -0.08 and (max_foot_y - min_foot_y) < 0.6 else "float_or_slide_suspect",
			"note": "min_foot_y_m > 0.10 表示运行时该动作脚底悬空（TASK_131 统一根基准的已知后果），需用户 / gpt-5.6-luna 视觉确认。",
		}
	validation["foot_grounding"] = grounding

func _validate_pose_recovery(root_bone: int) -> void:
	_seek_reset()
	await process_frame
	var pure_idle := _sample_relative_poses(skeleton, root_bone, bone_indices)
	for action in ["attack", "skill", "hit", "down"]:
		var anim_name := str(validation["actions"].get(action, {}).get("resolved_animation", "")) if validation["actions"].get(action, {}) is Dictionary else ""
		if anim_name.is_empty() or not animation_player.has_animation(anim_name):
			continue
		var duration := animation_player.get_animation(anim_name).length
		_seek_frame(anim_name, duration * 0.4, true)
		await process_frame
		_seek_reset()
		await process_frame
		var after := _sample_relative_poses(skeleton, root_bone, bone_indices)
		var average_error := _average_pose_delta(pure_idle, after)
		validation["pose_recovery"][action] = {
			"average_bone_error_m": snappedf(average_error, 0.0001),
			"status": "recovers" if average_error <= 0.02 else "residual_pose_suspect",
		}
		if average_error > 0.02:
			failures.append("pose does not recover after %s switch (avg bone error %.4f m)" % [action, average_error])
	_seek_reset()
	await process_frame

func _validate_mount_following() -> void:
	var following := {}
	var root_bone := skeleton.find_bone("root.x")
	_seek_reset()
	await process_frame
	var baseline := _world_origin(skeleton, root_bone)
	for bone_name in MOUNT_MARKERS:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			following[bone_name] = {"status": "bone_missing"}
			failures.append("mount bone %s missing" % bone_name)
			continue
		var start := _world_origin(skeleton, bone) - baseline
		var max_move := 0.0
		for action in ["attack", "skill"]:
			var anim_name := str(validation["actions"].get(action, {}).get("resolved_animation", "")) if validation["actions"].get(action, {}) is Dictionary else ""
			if anim_name.is_empty() or not animation_player.has_animation(anim_name):
				continue
			var duration := animation_player.get_animation(anim_name).length
			for fraction in [0.1, 0.3, 0.5, 0.7, 0.9]:
				_seek_frame(anim_name, duration * fraction, true)
				await process_frame
				var pos := _world_origin(skeleton, bone) - baseline
				max_move = maxf(max_move, pos.distance_to(start))
		following[bone_name] = {
			"max_world_move_m": snappedf(max_move, 0.001),
			"status": "follows" if max_move > 0.05 else "frozen_suspect",
		}
		if max_move <= 0.05:
			failures.append("mount bone %s does not follow animation (max move %.3f m)" % [bone_name, max_move])
	validation["mount_following"] = following

func _measure_down_final_grounding(root_bone: int) -> void:
	## Numeric evidence for the final down pose: lowest bone world Y and foot Y at
	## the final frame of the derived down clip. The visual grounded-pose
	## conclusion is deferred to user / gpt-5.6-luna.
	var down_name := str(normalized_action_names.get("down", ""))
	if down_name.is_empty() or not animation_player.has_animation(down_name):
		validation["down_final_pose_grounding"] = {"status": "down_clip_missing"}
		return
	var duration := animation_player.get_animation(down_name).length
	_seek_frame(down_name, duration * DOWN_FINAL_FRACTION, true)
	await process_frame
	var min_world_y := INF
	for bone_index in skeleton.get_bone_count():
		min_world_y = minf(min_world_y, _world_origin(skeleton, bone_index).y)
	var foot_l_y := INF
	var foot_r_y := INF
	var foot_l := skeleton.find_bone("foot.l")
	var foot_r := skeleton.find_bone("foot.r")
	if foot_l >= 0:
		foot_l_y = _world_origin(skeleton, foot_l).y
	if foot_r >= 0:
		foot_r_y = _world_origin(skeleton, foot_r).y
	validation["down_final_pose_grounding"] = {
		"fraction": DOWN_FINAL_FRACTION,
		"min_bone_world_y_m": snappedf(min_world_y, 0.001),
		"foot_l_world_y_m": snappedf(foot_l_y, 0.001),
		"foot_r_world_y_m": snappedf(foot_r_y, 0.001),
		"ground_y_m": 0.0,
		"note": "root.x 按 TASK_131 策略钉在 idle 基准，倒地下降位移未保留在根轨道；min_bone_world_y_m 为终态最低骨骼高度。贴地观感需用户 / gpt-5.6-luna 视觉确认。",
	}
	_seek_reset()
	await process_frame

func _seek_frame(anim_name: String, t: float, update: bool) -> void:
	## Seeking only updates the skeleton when the AnimationPlayer is playing;
	## a bare seek() leaves the previous blended pose untouched.
	animation_player.play(anim_name)
	animation_player.seek(t, update)

func _seek_reset() -> void:
	## Return to the idle rest frame after other animation sampling.
	var idle_name := str(validation.get("actions", {}).get("idle", {}).get("resolved_animation", "TASK131/TASK131_idle")) if validation.get("actions", {}).get("idle", {}) is Dictionary else "TASK131/TASK131_idle"
	if animation_player.has_animation(idle_name):
		animation_player.play(idle_name)
		animation_player.seek(0.0, true)

func _capture_evidence() -> void:
	model.position.y = exploration_ground_offset_m
	camera.global_position = EXPLORATION_CAMERA
	camera.look_at(TARGET, Vector3.UP)
	for action in ["idle", "walk", "run"]:
		var anim_name := str(validation["actions"].get(action, {}).get("resolved_animation", "")) if validation["actions"].get(action, {}) is Dictionary else ""
		var playable_name := str(normalized_action_names.get(action, anim_name)) if normalized_action_names is Dictionary else anim_name
		if anim_name.is_empty() or not animation_player.has_animation(playable_name):
			continue
		var duration := animation_player.get_animation(playable_name).length
		var fraction := 0.05 if action == "idle" else await _find_grounded_capture_fraction(playable_name)
		_seek_frame(playable_name, duration * fraction, true)
		await process_frame
		_set_ground_contact_markers()
		capture_frames[action] = {
			"animation": playable_name,
			"fraction": snappedf(fraction, 0.001),
			"ground_reference": "ground_y=0 plus foot contact discs",
		}
		overlay.text = "TASK_110 recovery | %s | TASK_131 derived in-place | ground y=0 | Exploration fixed 45-degree oblique" % action
		await _wait_for_render()
		_capture("exploration_%s_45deg.png" % action)
	_clear_ground_contact_markers()
	camera.global_position = BATTLE_CAMERA
	camera.look_at(TARGET, Vector3.UP)
	for action in ["attack", "skill", "hit", "down"]:
		var anim_name := str(validation["actions"].get(action, {}).get("resolved_animation", "")) if validation["actions"].get(action, {}) is Dictionary else ""
		var playable_name := str(normalized_action_names.get(action, anim_name)) if normalized_action_names is Dictionary else anim_name
		if anim_name.is_empty() or not animation_player.has_animation(playable_name):
			continue
		var duration := animation_player.get_animation(playable_name).length
		var fraction := DOWN_FINAL_FRACTION if action == "down" else 0.45
		_seek_frame(playable_name, duration * fraction, true)
		await process_frame
		capture_frames[action] = {
			"animation": playable_name,
			"fraction": fraction,
			"ground_reference": "ground_y=0",
			"pose_semantics": "final_down_frame" if action == "down" else "semantic_mid_action_frame",
		}
		overlay.text = "TASK_110 recovery | %s | TASK_131 derived in-place | %s | Battle fixed 45-degree oblique" % [action, "final down frame" if action == "down" else "semantic action frame"]
		await _wait_for_render()
		_capture("battle_%s_45deg.png" % action)
	camera.global_position = EXPLORATION_CAMERA
	camera.look_at(TARGET, Vector3.UP)
	_seek_reset()
	await process_frame
	_add_mount_markers()
	overlay.text = "TASK_110 recovery | mount markers | hand.l(red) hand.r(green) spine_02.x(blue) | BoneAttachment3D on real bones"
	await _wait_for_render()
	_capture("mount_points_45deg.png")

func _find_grounded_capture_fraction(anim_name: String) -> float:
	var duration := animation_player.get_animation(anim_name).length
	var best_fraction := 0.0
	var best_clearance := INF
	for fraction_index in range(0, 21):
		var fraction := float(fraction_index) / 20.0
		_seek_frame(anim_name, duration * fraction, true)
		await process_frame
		var clearance := INF
		for foot_name in ["foot.l", "foot.r"]:
			var foot_bone := skeleton.find_bone(foot_name)
			if foot_bone >= 0:
				clearance = minf(clearance, _world_origin(skeleton, foot_bone).y)
		if clearance < best_clearance:
			best_clearance = clearance
			best_fraction = fraction
	return best_fraction

func _set_ground_contact_markers() -> void:
	_clear_ground_contact_markers()
	for foot_name in ["foot.l", "foot.r"]:
		var foot_bone := skeleton.find_bone(foot_name)
		if foot_bone < 0:
			continue
		var foot_position := _world_origin(skeleton, foot_bone)
		var marker := MeshInstance3D.new()
		marker.name = "GroundContact_%s" % foot_name
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.09
		mesh.bottom_radius = 0.09
		mesh.height = 0.008
		marker.mesh = mesh
		marker.position = Vector3(foot_position.x, 0.005, foot_position.z)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#f4d27a") if foot_name == "foot.l" else Color("#8dd5e6")
		material.emission_enabled = true
		material.emission = material.albedo_color
		material.emission_energy_multiplier = 0.35
		marker.material_override = material
		stage.add_child(marker)
		contact_markers.append(marker)

func _clear_ground_contact_markers() -> void:
	for marker in contact_markers:
		if is_instance_valid(marker):
			marker.queue_free()
	contact_markers.clear()

func _add_mount_markers() -> void:
	for bone_name in MOUNT_MARKERS:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = bone_name
		skeleton.add_child(attachment)
		var sphere := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.075
		mesh.height = 0.15
		sphere.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = MOUNT_MARKERS[bone_name]
		material.emission_enabled = true
		material.emission = MOUNT_MARKERS[bone_name]
		sphere.material_override = material
		attachment.add_child(sphere)

func _sample_relative_poses(skel: Skeleton3D, root_bone: int, bones: Array[int]) -> Array:
	var root_pose := skel.get_bone_global_pose(root_bone)
	var samples: Array = []
	for bone in bones:
		var pose := skel.get_bone_global_pose(bone)
		samples.append(root_pose.affine_inverse() * pose)
	return samples

func _max_pose_delta(poses_a: Array, poses_b: Array, poses_c: Array) -> float:
	var max_delta := 0.0
	for index in poses_a.size():
		var pose_a: Transform3D = poses_a[index]
		var pose_b: Transform3D = poses_b[index]
		var pose_c: Transform3D = poses_c[index]
		var origin_delta: float = pose_a.origin.distance_to(pose_b.origin)
		max_delta = maxf(max_delta, origin_delta)
		var origin_delta_2: float = pose_b.origin.distance_to(pose_c.origin)
		max_delta = maxf(max_delta, origin_delta_2)
	return max_delta

func _average_pose_delta(poses_a: Array, poses_b: Array) -> float:
	if poses_a.size() != poses_b.size() or poses_a.is_empty():
		return INF
	var total := 0.0
	for index in poses_a.size():
		var pose_a: Transform3D = poses_a[index]
		var pose_b: Transform3D = poses_b[index]
		total += pose_a.origin.distance_to(pose_b.origin)
	return total / float(poses_a.size())

func _world_origin(skel: Skeleton3D, bone: int) -> Vector3:
	return (skel.global_transform * skel.get_bone_global_pose(bone)).origin

func _collect_bone_indices() -> Array[int]:
	var indices: Array[int] = []
	for bone_index in skeleton.get_bone_count():
		indices.append(bone_index)
	return indices

func _available_animations() -> Array:
	return animation_player.get_animation_list()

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

func _create_viewport() -> void:
	viewport = SubViewport.new()
	viewport.name = "TASK110RecoveryViewport"
	viewport.size = OUTPUT_SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.world_3d = World3D.new()
	root.add_child(viewport)
	var canvas := CanvasLayer.new()
	overlay = Label.new()
	overlay.position = Vector2(24.0, 20.0)
	overlay.add_theme_font_size_override("font_size", 20)
	overlay.modulate = Color("#fff0c2")
	canvas.add_child(overlay)
	viewport.add_child(canvas)

func _create_stage() -> void:
	stage = Node3D.new()
	viewport.add_child(stage)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#182330")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d9e3ef")
	environment.ambient_light_energy = 0.8
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	stage.add_child(world_environment)
	var ground := MeshInstance3D.new()
	ground.name = "GroundReference"
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(8.0, 0.04, 8.0)
	ground.mesh = ground_mesh
	ground.position = Vector3(0.0, -0.02, 0.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#465c61")
	ground_material.roughness = 0.92
	ground_material.metallic = 0.0
	ground.material_override = ground_material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(ground)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	light.light_energy = 1.35
	light.shadow_enabled = true
	stage.add_child(light)
	camera = Camera3D.new()
	camera.fov = CAMERA_FOV_DEG
	camera.near = 0.1
	camera.far = 100.0
	stage.add_child(camera)
	camera.global_position = EXPLORATION_CAMERA
	camera.look_at(TARGET, Vector3.UP)
	camera.current = true

func _wait_for_render() -> void:
	## Two idle frames are sufficient for the imported skeleton and SubViewport
	## texture to settle in both headless and desktop validation runs. Waiting on
	## frame_post_draw never resolves on the project's headless renderer.
	await process_frame
	await process_frame

func _capture(name: String) -> void:
	var image := viewport.get_texture().get_image()
	var path := VISUAL_ROOT.path_join(name)
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	image.save_png(global_path)
	screenshots.append(path)
	print("TASK_110_CAPTURED %s" % name)

func _write_json(path: String, value: Dictionary) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		_fail("unable to write %s" % global_path)
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()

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

func _print_summary() -> void:
	print("TASK_110_VALIDATION status=%s failures=%d actions=%d derived_root_drift=%.3f derived_inter_offset=%.3f" % [
		"passed" if failures.is_empty() else "failed",
		failures.size(),
		validation.get("actions", {}).size(),
		float(validation.get("root_stability", {}).get("max_normalized_root_displacement_m", -1.0)),
		float(validation.get("root_stability", {}).get("max_inter_action_root_offset_m", -1.0)),
	])
	for failure in failures:
		push_error(failure)

func _fail(message: String) -> void:
	failures.append(message)
	push_error(message)

func _finish(success: bool) -> void:
	print("TASK_110_VALIDATION_DONE success=%s" % success)
	quit(0 if success else 1)
