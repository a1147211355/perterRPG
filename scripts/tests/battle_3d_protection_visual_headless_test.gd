# PAUSED（2026-08-06）：本测试引用的 res://scenes/battle/debug_5v3_battle_3d.tscn 已被 TASK_074 清理，旧 3D 战斗表现层回归待新场景重建后恢复（见 PROJECT_STATUS）；当前不运行不删除，保留恢复路径。
# 不视为活动回归：运行会因场景缺失失败，属预期。
extends SceneTree


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var packed := load("res://scenes/battle/debug_5v3_battle_3d.tscn") as PackedScene
	if packed == null:
		_fail("3D 战斗场景资源无法加载")
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	await process_frame
	await process_frame
	var coordinator := scene.get_node_or_null("BattleCoordinator") as BattleCoordinator
	if coordinator == null or coordinator.session == null:
		_fail("3D 战斗会话未初始化")
		return
	var players := coordinator.get_player_actors()
	if players.size() != 5:
		_fail("保护表现测试队伍数量错误")
		return
	if not coordinator.submit_action(players[0].runtime_id, BattleCommand.ActionType.SKILL, "skill.tank_group_guard"):
		_fail("群体保护表现测试：坦克指令提交失败")
		return
	for index in range(1, players.size()):
		if not coordinator.submit_action(players[index].runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("群体保护表现测试：队伍指令提交失败")
			return
	coordinator.force_resolve_reaction_window()
	await process_frame
	var actor_views: Dictionary = scene.get("actor_views")
	var ring_count := 0
	for actor in players:
		var view := actor_views.get(actor.runtime_id) as Node3D
		if view != null and view.get_node_or_null("ProtectionValidationFx") != null:
			ring_count += 1
	if ring_count < players.size():
		_fail("群体保护表现没有为五名玩家创建保护环")
		return
	print("BATTLE_3D_PROTECTION_VISUAL_TEST_PASS")
	print("protection_rings=%d altar_instance=%s" % [ring_count, str(scene.get_node_or_null("Arena/WitheredLocustAltarValidation") != null)])
	scene.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("battle_3d_protection_visual_headless_test: " + message)
	quit(1)
