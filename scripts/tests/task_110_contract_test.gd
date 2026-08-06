extends SceneTree

const CONTRACT_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_request_contract.gd")

func _init() -> void:
	var failures: Array[String] = []
	for contract_path in [
		"res://data/asset_pipeline/contracts/TASK_110/rig.humanoid.chapter01.v1/asset_request.json",
		"res://data/asset_pipeline/contracts/TASK_110/art.validation.chapter01.humanoid_action_base/asset_request.json",
	]:
		var result: Dictionary = CONTRACT_SCRIPT.load_and_validate(contract_path, "res://Assets_RAW/Source_GLB/TASK_107_fixed_outfit_player_a.glb")
		print("CONTRACT %s status=%s ok=%s errors=%d" % [contract_path, result.get("status", ""), result.get("ok", false), result.get("errors", []).size()])
		for error in result.get("errors", []):
			failures.append("%s: %s" % [contract_path, str(error)])
	var negative: Dictionary = CONTRACT_SCRIPT.load_and_validate("res://data/asset_pipeline/contracts/TASK_110/rig.humanoid.chapter01.v1/asset_request.json", "res://Assets_RAW/Source_GLB/TASK_107_fixed_outfit_player_a.glb")
	# Negative test: a fabricated alias target must be rejected.
	var tampered := negative.get("contract", {}).duplicate(true) as Dictionary
	tampered["canonical_bone_aliases"] = {"Hips": {"target": "Hips", "kind": "bone", "semantic": "fake"}}
	var tmp := ProjectSettings.globalize_path("res://data/asset_pipeline/contracts/TASK_110/_negative_test.json")
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	file.store_string(JSON.stringify(tampered) + "\n")
	file.close()
	var negative_result: Dictionary = CONTRACT_SCRIPT.load_and_validate("res://data/asset_pipeline/contracts/TASK_110/_negative_test.json")
	var rejected := false
	for error in negative_result.get("errors", []):
		if str(error).contains("not a real source skin joint"):
			rejected = true
	print("NEGATIVE fabricated alias rejected=%s" % rejected)
	if not rejected:
		failures.append("fabricated alias target was not rejected")
	DirAccess.remove_absolute(tmp)
	print("TASK_110_CONTRACT_TEST failures=%d" % failures.size())
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)
