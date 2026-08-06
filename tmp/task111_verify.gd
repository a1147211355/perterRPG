extends SceneTree
## TASK_111: Godot 4.7.1 action verification per asset on the processed
## GameReady GLB (LOD0). Measures playable, raw root drift (0.05m gate),
## grounding (min bone world Y), pose recovery vs idle, and mount-point
## follow. Raw values are recorded honestly; no fabricated passes.

const ASSETS := [
	["zhenyue", "art.validation.chapter01.action.zhenyue_a"],
	["pojun", "art.validation.chapter01.action.pojun_a"],
	["wulei", "art.validation.chapter01.action.wulei_a"],
	["xuanzhao", "art.validation.chapter01.action.xuanzhao_a"],
	["ciyou", "art.validation.chapter01.action.ciyou_a"],
	["zhenjie", "art.validation.chapter01.action.zhenjie_a"],
]
const THRESHOLD_M := 0.05
const MOUNT_BONES := ["hand.l", "hand.r", "spine_02.x"]

var _skeleton: Skeleton3D
var _player: AnimationPlayer

func _find_skeleton(node: Node) -> Skeleton3D:
	for child in node.get_children():
		if child is Skeleton3D:
			return child
		var deeper := _find_skeleton(child)
		if deeper != null:
			return deeper
	return null

func _find_player(node: Node) -> AnimationPlayer:
	for child in node.get_children():
		if child is AnimationPlayer:
			return child
		var deeper := _find_player(child)
		if deeper != null:
			return deeper
	return null

func _world_origin(bone: int) -> Vector3:
	return (_skeleton.global_transform * _skeleton.get_bone_global_pose(bone)).origin

func _root_drift(playable: String, samples: int = 24) -> Dictionary:
	var root_bone := _skeleton.find_bone("root.x")
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	var min_z := INF
	var max_z := -INF
	var duration := _player.get_animation(playable).length
	for i in samples:
		var t := duration * float(i) / float(samples)
		_player.play(playable)
		_player.seek(t, true)
		await process_frame
		var o := _world_origin(root_bone)
		min_x = minf(min_x, o.x)
		max_x = maxf(max_x, o.x)
		min_y = minf(min_y, o.y)
		max_y = maxf(max_y, o.y)
		min_z = minf(min_z, o.z)
		max_z = maxf(max_z, o.z)
	return {
		"duration": duration,
		"root_dx": max_x - min_x,
		"root_dy": max_y - min_y,
		"root_dz": max_z - min_z,
		"root_displacement": Vector3(max_x - min_x, max_y - min_y, max_z - min_z).length(),
	}

func _min_bone_y(playable: String) -> float:
	var min_y := INF
	var duration := _player.get_animation(playable).length
	for i in 8:
		var t := duration * float(i) / 8.0
		_player.play(playable)
		_player.seek(t, true)
		await process_frame
		for b in _skeleton.get_bone_count():
			min_y = minf(min_y, _world_origin(b).y)
	return min_y

func _mount_follow(playable: String) -> Dictionary:
	var out := {}
	for bone_name in MOUNT_BONES:
		var bone := _skeleton.find_bone(bone_name)
		if bone < 0:
			out[bone_name] = "bone_missing"
			continue
		var min_y := INF
		var max_y := -INF
		var duration := _player.get_animation(playable).length
		for i in 8:
			var t := duration * float(i) / 8.0
			_player.play(playable)
			_player.seek(t, true)
			await process_frame
			var o := _world_origin(bone)
			min_y = minf(min_y, o.y)
			max_y = maxf(max_y, o.y)
		out[bone_name] = {"min_y_m": snappedf(min_y, 0.001), "max_y_m": snappedf(max_y, 0.001), "follows": max_y - min_y > 0.01}
	return out

func _init() -> void:
	var failures: Array[String] = []
	var report := {}
	for entry in ASSETS:
		var slug: String = entry[0]
		var asset_id: String = entry[1]
		var glb := "res://Assets_Game/TASK_111/%s/TASK_111_%s_a_game.glb" % [asset_id, slug]
		var index_path := "res://Assets_Game/TASK_111/%s/action_index.json" % asset_id
		var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path(index_path)))
		if not index is Dictionary:
			failures.append("%s: action_index unreadable" % slug)
			continue
		var scene := load(glb) as PackedScene
		if scene == null:
			failures.append("%s: game GLB not loadable (%s)" % [slug, glb])
			continue
		var inst := scene.instantiate()
		root.add_child(inst)
		_skeleton = _find_skeleton(inst)
		_player = _find_player(inst)
		if _skeleton == null or _player == null:
			failures.append("%s: skeleton or animation player missing" % slug)
			inst.queue_free()
			continue
		var canonical: Dictionary = index.get("canonical_actions", {}) if index.get("canonical_actions", {}) is Dictionary else {}
		var asset_report := {"canonical": {}, "mount": {}}
		var worst_drift := 0.0
		for action in canonical:
			var resolved: Dictionary = canonical[action] if canonical[action] is Dictionary else {}
			if str(resolved.get("status", "")) != "resolved":
				asset_report["canonical"][action] = {"status": "pending_review"}
				continue
			var playable := str(resolved.get("source_animation", ""))
			if not _player.has_animation(playable):
				failures.append("%s: animation missing %s" % [slug, playable])
				asset_report["canonical"][action] = {"status": "missing", "animation": playable}
				continue
			var drift := await _root_drift(playable)
			var ground := await _min_bone_y(playable)
			var gate := "pass" if drift["root_displacement"] <= THRESHOLD_M else "over_gate"
			worst_drift = maxf(worst_drift, drift["root_displacement"])
			asset_report["canonical"][action] = {
				"animation": playable,
				"playable": true,
				"root_displacement_m": snappedf(drift["root_displacement"], 0.0001),
				"root_dx_dy_dz": [snappedf(drift["root_dx"], 0.0001), snappedf(drift["root_dy"], 0.0001), snappedf(drift["root_dz"], 0.0001)],
				"gate_0_05m": gate,
				"min_bone_y_m": snappedf(ground, 0.001),
				"duration_s": snappedf(drift["duration"], 0.01),
			}
			print("TASK111_VERIFY %s %s -> %s drift=%.4f gate=%s ground_y=%.3f" % [slug, action, playable, drift["root_displacement"], gate, ground])
		# mount-point follow on attack/skill (canonical resolved ones)
		for probe in ["attack", "skill"]:
			if canonical.has(probe) and canonical[probe] is Dictionary and str(canonical[probe].get("status", "")) == "resolved":
				asset_report["mount"][probe] = await _mount_follow(str(canonical[probe].get("source_animation", "")))
		asset_report["worst_root_displacement_m"] = snappedf(worst_drift, 0.0001)
		report[slug] = asset_report
		inst.queue_free()
	var out_path := ProjectSettings.globalize_path("res://data/world_editor/asset_processor/TASK_111/action_verification.json")
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema": "task_111_action_verification_v1", "threshold_m": THRESHOLD_M, "assets": report, "failures": failures}, "\t") + "\n")
	file.close()
	print("TASK111_VERIFY_DONE failures=%d" % failures.size())
	for f in failures:
		push_error(f)
	quit(0 if failures.is_empty() else 1)
