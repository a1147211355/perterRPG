extends SceneTree


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var coordinator := BattleCoordinator.new()
	root.add_child(coordinator)
	coordinator.start_battle()
	if coordinator.session == null:
		_fail("战斗会话未创建")
		return

	var tank := coordinator.get_player_actors()[0]
	var warrior := coordinator.get_player_actors()[1]
	var mage_a := coordinator.get_player_actors()[2]
	var enemy := coordinator.get_enemy_actors()[0]

	var stale_command := BattleCommand.new(
		tank.runtime_id,
		BattleCommand.ActionType.NORMAL_ATTACK,
		"skill.basic_attack",
		enemy.runtime_id,
		coordinator.session.round_number - 1
	)
	if coordinator.submit_command(stale_command):
		_fail("旧回合指令被错误接受")
		return

	mage_a.current_mp = 0
	if coordinator.submit_action(mage_a.runtime_id, BattleCommand.ActionType.SKILL, "skill.mage_area_spell"):
		_fail("MP 不足的技能被错误接受")
		return
	if coordinator.session.player_commands.size() != 0:
		_fail("无效指令改变了已提交指令")
		return

	var support := coordinator.get_player_actors()[4]
	if coordinator.submit_action(support.runtime_id, BattleCommand.ActionType.SKILL, "skill.support_heal", enemy.runtime_id):
		_fail("错误阵营的治疗目标被错误接受")
		return

	var unknown_action := BattleCommand.new(
		tank.runtime_id,
		99 as BattleCommand.ActionType,
		"skill.basic_attack",
		enemy.runtime_id,
		coordinator.session.round_number
	)
	if coordinator.submit_command(unknown_action):
		_fail("未知行动类型被错误接受")
		return

	coordinator.restart_battle()
	if coordinator.session.phase != BattleSession.Phase.COMMAND or coordinator.session.round_number != 1:
		_fail("普通重开没有恢复初始阶段")
		return

	for target in coordinator.get_enemy_actors():
		target.current_hp = 1
	var fresh_tank := coordinator.get_player_actors()[0]
	var fresh_warrior := coordinator.get_player_actors()[1]
	var fresh_mage_a := coordinator.get_player_actors()[2]
	var fresh_mage_b := coordinator.get_player_actors()[3]
	var fresh_support := coordinator.get_player_actors()[4]
	var fresh_enemy := coordinator.get_enemy_actors()[0]
	if not coordinator.submit_action(fresh_tank.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", fresh_enemy.runtime_id):
		_fail("胜利测试：坦克指令提交失败")
		return
	if not coordinator.submit_action(fresh_warrior.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", fresh_enemy.runtime_id):
		_fail("胜利测试：战士指令提交失败")
		return
	if not coordinator.submit_action(fresh_mage_a.runtime_id, BattleCommand.ActionType.SKILL, "skill.mage_area_spell"):
		_fail("胜利测试：范围法术提交失败")
		return
	if not coordinator.submit_action(fresh_mage_b.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", fresh_enemy.runtime_id):
		_fail("胜利测试：法师指令提交失败")
		return
	if not coordinator.submit_action(fresh_support.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", fresh_enemy.runtime_id):
		_fail("胜利测试：辅助指令提交失败")
		return
	if coordinator.session.result != BattleSession.BattleResult.PLAYER_WIN or coordinator.session.phase != BattleSession.Phase.BATTLE_END:
		_fail("胜利结算没有进入 BATTLE_END")
		return

	coordinator.restart_battle()
	if coordinator.session.result != BattleSession.BattleResult.NONE or coordinator.session.phase != BattleSession.Phase.COMMAND:
		_fail("胜利后重开没有清理战斗结果")
		return
	for actor in coordinator.get_player_actors():
		if actor.current_hp != actor.data.max_hp or actor.current_mp != actor.data.max_mp:
			_fail("重开后玩家运行时状态未重置")
			return
	for target in coordinator.get_enemy_actors():
		if target.current_hp != target.data.max_hp:
			_fail("重开后敌人运行时状态未重置")
			return

	for actor in coordinator.get_player_actors():
		actor.current_hp = 1
	for actor in coordinator.get_player_actors():
		if not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("失败测试：首回合防御指令提交失败")
			return
	if coordinator.session.result != BattleSession.BattleResult.NONE:
		_fail("失败测试在首回合过早结束")
		return

	for actor in coordinator.get_player_actors():
		if actor.is_alive() and not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("失败测试：后续存活角色指令提交失败")
			return
	if coordinator.session.result != BattleSession.BattleResult.PLAYER_LOSE or coordinator.session.phase != BattleSession.Phase.BATTLE_END:
		_fail("失败结算没有进入 BATTLE_END")
		return

	coordinator.restart_battle()
	if coordinator.session.result != BattleSession.BattleResult.NONE or coordinator.session.round_number != 1:
		_fail("失败后重开没有恢复初始状态")
		return

	print("BATTLE_EDGE_CASES_TEST_PASS")
	quit(0)


func _fail(message: String) -> void:
	push_error("battle_edge_cases_test: " + message)
	quit(1)
