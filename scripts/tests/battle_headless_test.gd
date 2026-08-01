extends SceneTree

var _first_locked_order: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var coordinator := BattleCoordinator.new()
	root.add_child(coordinator)
	coordinator.state_changed.connect(_on_state_changed)
	coordinator.start_battle()
	if coordinator.session == null:
		_fail("战斗会话未创建")
		return
	if coordinator.get_player_actors().size() != 5:
		_fail("玩家队伍数量错误")
		return
	if coordinator.get_enemy_actors().size() != 3:
		_fail("敌方队伍数量错误")
		return

	var tank := coordinator.get_player_actors()[0]
	var warrior := coordinator.get_player_actors()[1]
	var mage_a := coordinator.get_player_actors()[2]
	var mage_b := coordinator.get_player_actors()[3]
	var support := coordinator.get_player_actors()[4]
	var enemy := coordinator.get_enemy_actors()[0]

	var invalid_skill_command := BattleCommand.new(
		tank.runtime_id,
		BattleCommand.ActionType.SKILL,
		"skill.warrior_break_armor",
		enemy.runtime_id,
		coordinator.session.round_number
	)
	if coordinator.submit_command(invalid_skill_command):
		_fail("未装备技能被错误接受")
		return

	if not coordinator.submit_action(tank.runtime_id, BattleCommand.ActionType.SKILL, "skill.tank_guard", mage_a.runtime_id):
		_fail("护卫指令提交失败")
		return
	if not coordinator.submit_action(warrior.runtime_id, BattleCommand.ActionType.SKILL, "skill.warrior_break_armor", enemy.runtime_id):
		_fail("破甲指令提交失败")
		return
	if not coordinator.submit_action(mage_a.runtime_id, BattleCommand.ActionType.SKILL, "skill.mage_area_spell"):
		_fail("法师范围法术提交失败")
		return
	if not coordinator.submit_action(mage_b.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
		_fail("防御指令提交失败")
		return
	if not coordinator.submit_action(support.runtime_id, BattleCommand.ActionType.SKILL, "skill.support_heal", tank.runtime_id):
		_fail("治疗指令提交失败")
		return

	if coordinator.session.round_number != 2:
		_fail("首回合结算后没有进入第二回合")
		return
	var expected_order: Array[String] = [
		mage_a.runtime_id,
		mage_b.runtime_id,
		support.runtime_id,
		warrior.runtime_id,
		coordinator.get_enemy_actors()[0].runtime_id,
		coordinator.get_enemy_actors()[1].runtime_id,
		coordinator.get_enemy_actors()[2].runtime_id,
		tank.runtime_id,
	]
	if _first_locked_order != expected_order:
		_fail("SPD 行动顺序或同速固定顺序错误: " + str(_first_locked_order))
		return
	if coordinator.get_action_order_runtime_ids() != expected_order:
		_fail("结算后没有保留最近一次行动顺序")
		return
	if enemy.current_hp >= enemy.data.max_hp:
		_fail("敌人没有受到范围法术伤害")
		return
	if warrior.current_mp != warrior.data.max_mp - 10:
		_fail("破甲 MP 扣除错误")
		return
	if coordinator.session.phase != BattleSession.Phase.COMMAND:
		_fail("首回合结束后阶段错误")
		return
	if not tank.is_guarding_target(mage_a.runtime_id, coordinator.session.round_number):
		_fail("护卫状态没有延续到下一回合")
		return

	# 将受保护目标设为最低 HP，验证下一回合敌方攻击会触发护卫分担。
	mage_a.current_hp = 40
	if not coordinator.submit_action(tank.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", enemy.runtime_id):
		_fail("第二回合坦克指令提交失败")
		return
	if not coordinator.submit_action(warrior.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", enemy.runtime_id):
		_fail("第二回合战士指令提交失败")
		return
	if not coordinator.submit_action(mage_a.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", enemy.runtime_id):
		_fail("第二回合法师指令提交失败")
		return
	if not coordinator.submit_action(mage_b.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", enemy.runtime_id):
		_fail("第二回合法师指令提交失败")
		return
	if not coordinator.submit_action(support.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", enemy.runtime_id):
		_fail("第二回合辅助指令提交失败")
		return
	if mage_a.current_hp >= 40 or mage_a.current_hp <= 0:
		_fail("护卫目标承伤结果错误")
		return
	if tank.current_hp >= tank.data.max_hp:
		_fail("护卫分担伤害没有作用到坦克")
		return

	print("BATTLE_HEADLESS_TEST_PASS")
	print("round=%d enemy_hp=%d mage_a_hp=%d tank_hp=%d warrior_mp=%d" % [coordinator.session.round_number, enemy.current_hp, mage_a.current_hp, tank.current_hp, warrior.current_mp])
	quit(0)


func _fail(message: String) -> void:
	push_error("battle_headless_test: " + message)
	quit(1)


func _on_state_changed(snapshot: Dictionary) -> void:
	if not _first_locked_order.is_empty():
		return
	if int(snapshot.get("phase", -1)) != BattleSession.Phase.LOCKED:
		return
	for runtime_id in snapshot.get("action_order", []):
		_first_locked_order.append(str(runtime_id))
