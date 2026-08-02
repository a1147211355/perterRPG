extends SceneTree

var _events: Array[Dictionary] = []
var _group_guard_target_count: int = 0


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var coordinator := BattleCoordinator.new()
	root.add_child(coordinator)
	coordinator.event_emitted.connect(_on_event_emitted)
	coordinator.start_battle()
	if coordinator.session == null:
		_fail("战斗会话未创建")
		return

	var tank := coordinator.get_player_actors()[0]
	var warrior := coordinator.get_player_actors()[1]
	var mage := coordinator.get_player_actors()[2]
	var enemy := coordinator.get_enemy_actors()[0]
	tank.data.speed = 12
	mage.current_hp = 40
	if not coordinator.submit_action(tank.runtime_id, BattleCommand.ActionType.SKILL, "skill.tank_single_guard", mage.runtime_id):
		_fail("单体保护技能提交失败")
		return
	if not coordinator.submit_action(warrior.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
		_fail("单体保护测试：战士指令提交失败")
		return
	if not coordinator.submit_action(mage.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
		_fail("单体保护测试：法师指令提交失败")
		return
	if not coordinator.submit_action(coordinator.get_player_actors()[3].runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
		_fail("单体保护测试：第二法师指令提交失败")
		return
	if not coordinator.submit_action(coordinator.get_player_actors()[4].runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
		_fail("单体保护测试：辅助指令提交失败")
		return
	var protection = coordinator.session.get_active_protection(mage.runtime_id)
	if protection == null:
		_fail("单体保护没有生成运行时保护状态")
		return
	if tank.current_hp >= tank.data.max_hp:
		_fail("单体保护没有产生少量转移承伤")
		return
	if mage.current_hp <= 0 or mage.current_hp >= 40:
		_fail("单体保护目标承伤结果异常")
		return

	coordinator.restart_battle()
	tank = coordinator.get_player_actors()[0]
	if not coordinator.submit_action(tank.runtime_id, BattleCommand.ActionType.SKILL, "skill.tank_group_guard"):
		_fail("群体保护技能提交失败")
		return
	for index in range(1, coordinator.get_player_actors().size()):
		var actor := coordinator.get_player_actors()[index]
		if not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("群体保护测试：玩家指令提交失败")
			return
	if coordinator.session.protection_states.size() < 3:
		_fail("群体保护没有覆盖多个队友")
		return
	_group_guard_target_count = coordinator.session.protection_states.size()

	coordinator.restart_battle()
	_events.clear()
	warrior = coordinator.get_player_actors()[1]
	enemy = coordinator.get_enemy_actors()[0]
	coordinator.get_skill("skill.enemy_heavy_strike").interrupts_player_delayed_actions = false
	var delayed_skill := coordinator.get_skill("skill.warrior_delayed_strike")
	if delayed_skill == null:
		_fail("延迟技能数据未加载")
		return
	delayed_skill.delay_rounds = 1
	var mp_before := warrior.current_mp
	if not coordinator.submit_action(warrior.runtime_id, BattleCommand.ActionType.SKILL, "skill.warrior_delayed_strike", enemy.runtime_id):
		_fail("延迟技能首轮提交失败")
		return
	for index in [0, 2, 3, 4]:
		var actor := coordinator.get_player_actors()[index]
		var action_type := BattleCommand.ActionType.DEFEND
		var skill_id := "skill.defend"
		if not coordinator.submit_action(actor.runtime_id, action_type, skill_id):
			_fail("延迟技能测试：首轮队伍指令提交失败")
			return
	if coordinator.session.delayed_actions.size() != 1 or warrior.current_mp != mp_before - delayed_skill.mp_cost:
		_fail("延迟技能没有保存状态或投入 MP")
		return
	var enemy_hp_before := enemy.current_hp
	if not coordinator.submit_action(warrior.runtime_id, BattleCommand.ActionType.SKILL, "skill.warrior_break_armor", enemy.runtime_id):
		_fail("延迟期间使用其他技能失败")
		return
	for index in [0, 2, 3, 4]:
		var actor := coordinator.get_player_actors()[index]
		if not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("延迟完成测试：第二轮队伍指令提交失败")
			return
	if not coordinator.session.delayed_actions.is_empty():
		_fail("延迟技能完成后没有清理运行时状态")
		return
	if enemy.current_hp >= enemy_hp_before or not _has_event_type("delayed_action"):
		_fail("延迟技能没有在完成时造成伤害")
		return

	coordinator.restart_battle()
	_events.clear()
	warrior = coordinator.get_player_actors()[1]
	enemy = coordinator.get_enemy_actors()[0]
	var backup_enemy := coordinator.get_enemy_actors()[1]
	coordinator.get_skill("skill.enemy_heavy_strike").interrupts_player_delayed_actions = false
	delayed_skill = coordinator.get_skill("skill.warrior_delayed_strike")
	delayed_skill.delay_rounds = 1
	enemy.current_hp = 1
	if not coordinator.submit_action(warrior.runtime_id, BattleCommand.ActionType.SKILL, "skill.warrior_delayed_strike", enemy.runtime_id):
		_fail("目标转移测试：延迟技能提交失败")
		return
	if not coordinator.submit_action(coordinator.get_player_actors()[0].runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
		_fail("目标转移测试：坦克指令提交失败")
		return
	if not coordinator.submit_action(coordinator.get_player_actors()[2].runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", enemy.runtime_id):
		_fail("目标转移测试：击杀原目标的指令提交失败")
		return
	for index in [3, 4]:
		var actor := coordinator.get_player_actors()[index]
		if not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("目标转移测试：首轮队伍指令提交失败")
			return
	if enemy.is_alive():
		_fail("目标转移测试：原目标没有在延迟完成前倒地")
		return
	if not coordinator.submit_action(warrior.runtime_id, BattleCommand.ActionType.SKILL, "skill.warrior_break_armor", backup_enemy.runtime_id):
		_fail("目标转移测试：延迟期间其他技能提交失败")
		return
	for index in [0, 2, 3, 4]:
		var actor := coordinator.get_player_actors()[index]
		if not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("目标转移测试：第二轮队伍指令提交失败")
			return
	var retargeted_runtime_id := ""
	for event in _events:
		if str(event.get("type", "")) == "delayed_retarget":
			retargeted_runtime_id = str(event.get("target_runtime_id", ""))
			break
	var retargeted_enemy := coordinator.get_actor(retargeted_runtime_id)
	if retargeted_enemy == null or retargeted_enemy.faction != "enemy" or not retargeted_enemy.is_alive() or retargeted_enemy.current_hp >= retargeted_enemy.data.max_hp:
		_fail("延迟目标死亡后没有随机转移到备用敌人 events=" + str(_events))
		return

	coordinator.restart_battle()
	_events.clear()
	warrior = coordinator.get_player_actors()[1]
	enemy = coordinator.get_enemy_actors()[0]
	coordinator.get_skill("skill.enemy_heavy_strike").interrupts_player_delayed_actions = false
	delayed_skill = coordinator.get_skill("skill.warrior_delayed_strike")
	delayed_skill.delay_rounds = 1
	warrior.current_hp = 1
	for enemy_command_value in coordinator.session.enemy_commands.values():
		var enemy_command := enemy_command_value as BattleCommand
		if enemy_command != null:
			enemy_command.target_runtime_id = warrior.runtime_id
	if not coordinator.submit_action(warrior.runtime_id, BattleCommand.ActionType.SKILL, "skill.warrior_delayed_strike", enemy.runtime_id):
		_fail("施法者死亡测试：延迟技能提交失败")
		return
	for index in [0, 2, 3, 4]:
		var actor := coordinator.get_player_actors()[index]
		if not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("施法者死亡测试：首轮队伍指令提交失败")
			return
	if warrior.is_alive():
		_fail("施法者死亡测试：敌方攻击没有击倒施法者")
		return
	for index in [0, 2, 3, 4]:
		var actor := coordinator.get_player_actors()[index]
		if not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("施法者死亡测试：第二轮队伍指令提交失败")
			return
	if not coordinator.session.delayed_actions.is_empty() or not _has_event_type("delayed_failed"):
		_fail("施法者死亡后延迟技能没有失败")
		return

	coordinator.restart_battle()
	_events.clear()
	warrior = coordinator.get_player_actors()[1]
	delayed_skill = coordinator.get_skill("skill.warrior_delayed_strike")
	delayed_skill.delay_rounds = 2
	coordinator.get_skill("skill.enemy_heavy_strike").interrupts_player_delayed_actions = true
	if not coordinator.submit_action(warrior.runtime_id, BattleCommand.ActionType.SKILL, "skill.warrior_delayed_strike", coordinator.get_enemy_actors()[0].runtime_id):
		_fail("可被特殊技能打断的延迟技能提交失败")
		return
	for index in [0, 2, 3, 4]:
		var actor := coordinator.get_player_actors()[index]
		if not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.DEFEND, "skill.defend"):
			_fail("延迟打断测试：队伍指令提交失败")
			return
	if not coordinator.session.delayed_actions.is_empty() or warrior.active_delayed_action_id != "":
		_fail("敌方特殊技能没有清除延迟施法")
		return
	if warrior.current_mp != warrior.data.max_mp - delayed_skill.mp_cost or warrior.get_skill_cooldown(delayed_skill.skill_id) <= 0 or not _has_event_type("delayed_interrupted"):
		_fail("延迟技能被打断后的资源损失或事件错误")
		return

	print("BATTLE_PROTECTION_DELAYED_TEST_PASS")
	print("single_guard=true group_guard_targets=%d delayed_complete=true delayed_retarget=true caster_death_fail=true delayed_interrupted=true" % _group_guard_target_count)
	quit(0)


func _has_event_type(event_type: String) -> bool:
	for event in _events:
		if str(event.get("type", "")) == event_type:
			return true
	return false


func _on_event_emitted(event: Dictionary) -> void:
	_events.append(event)


func _fail(message: String) -> void:
	push_error("battle_protection_delayed_headless_test: " + message)
	quit(1)
