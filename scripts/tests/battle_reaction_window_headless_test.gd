extends SceneTree

var _events: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var coordinator := BattleCoordinator.new()
	coordinator.reaction_window_enabled = true
	coordinator.reaction_window_seconds = 3.0
	root.add_child(coordinator)
	coordinator.event_emitted.connect(_on_event_emitted)
	coordinator.start_battle()
	if coordinator.session == null or coordinator.session.phase != BattleSession.Phase.COMMAND:
		_fail("带反应窗口的战斗没有进入玩家指令阶段")
		return

	var players := coordinator.get_player_actors()
	var enemy := coordinator.get_enemy_actors()[0]
	for actor in players:
		if not coordinator.submit_action(actor.runtime_id, BattleCommand.ActionType.NORMAL_ATTACK, "skill.basic_attack", enemy.runtime_id):
			_fail("玩家指令提交失败：" + actor.data.display_name)
			return

	if coordinator.session.phase != BattleSession.Phase.REACTION:
		_fail("整队锁定后没有进入反应窗口")
		return
	var intents := coordinator.get_enemy_intent_snapshots()
	if intents.is_empty():
		_fail("没有生成敌方攻击意图")
		return
	var interruptible_intent_id := ""
	for intent in intents:
		if bool(intent.get("can_be_interrupted", false)):
			interruptible_intent_id = str(intent.get("intent_id", ""))
			break
	if interruptible_intent_id == "":
		_fail("没有生成可打断的敌方读条")
		return

	var tank := players[0]
	var warrior := players[1]
	if not coordinator.submit_interrupt(tank.runtime_id, interruptible_intent_id):
		_fail("第一次打断没有成功")
		return
	if coordinator.submit_interrupt(warrior.runtime_id, interruptible_intent_id):
		_fail("同一读条被重复判定为成功打断")
		return
	if warrior.interrupt_cooldown_remaining_rounds <= 0:
		_fail("失败的重复打断没有消耗独立冷却")
		return

	coordinator.force_resolve_reaction_window()
	if coordinator.session.phase != BattleSession.Phase.COMMAND:
		_fail("反应窗口结束后没有进入下一回合")
		return
	var saw_resolved_interrupt := false
	for event in _events:
		if str(event.get("type", "")) == "interrupt_resolved":
			saw_resolved_interrupt = true
			break
	if not saw_resolved_interrupt:
		_fail("战斗结算没有记录被打断的敌方行动")
		return

	print("BATTLE_REACTION_WINDOW_TEST_PASS")
	quit(0)


func _on_event_emitted(event: Dictionary) -> void:
	_events.append(event)


func _fail(message: String) -> void:
	push_error("battle_reaction_window_headless_test: " + message)
	quit(1)
