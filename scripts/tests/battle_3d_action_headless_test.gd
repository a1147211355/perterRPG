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
	var enemy := coordinator.get_enemy_actors()[0] as ActorState
	if players.size() != 5 or enemy == null:
		_fail("动作测试队伍数量错误")
		return

	if not coordinator.submit_action(players[0].runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", enemy.runtime_id):
		_fail("攻击动作测试指令提交失败")
		return
	if not coordinator.submit_action(players[1].runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
		_fail("防御动作测试指令提交失败")
		return
	if not coordinator.submit_action(players[2].runtime_id, BattleCommand.ActionType.SKILL, "skill.mage_area_spell"):
		_fail("范围攻击动作测试指令提交失败")
		return
	if not coordinator.submit_action(players[3].runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", enemy.runtime_id):
		_fail("第二个攻击动作测试指令提交失败")
		return
	if not coordinator.submit_action(players[4].runtime_id, BattleCommand.ActionType.SKILL, "skill.support_heal", players[0].runtime_id):
		_fail("辅助指令提交失败")
		return
	coordinator.force_resolve_reaction_window()
	await process_frame

	var active_actions: Dictionary = scene.get("_active_actions")
	if not active_actions.has(players[0].runtime_id) or not active_actions.has(players[1].runtime_id):
		_fail("战斗事件没有分别触发攻击/防御动作")
		return
	var attack_view := scene.get("actor_views").get(players[0].runtime_id) as Node3D
	var defend_view := scene.get("actor_views").get(players[1].runtime_id) as Node3D
	if attack_view == null or defend_view == null \
		or not bool((attack_view.get_node("ActionLabel") as Label3D).visible) \
		or not bool((defend_view.get_node("ActionLabel") as Label3D).visible):
		_fail("攻击/防御动作标签没有显示")
		return

	await create_timer(1.1).timeout
	scene.call("_on_flee_preview_requested")
	await process_frame
	active_actions = scene.get("_active_actions")
	var flee_count := 0
	for action in active_actions.values():
		if str(action) == "flee":
			flee_count += 1
	if flee_count != 8:
		_fail("逃跑演示没有为八个真人模型触发")
		return

	print("BATTLE_3D_ACTION_TEST_PASS")
	print("attack_defend_triggered=true flee_models=%d" % flee_count)
	scene.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("battle_3d_action_headless_test: " + message)
	quit(1)
