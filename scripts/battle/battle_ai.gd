extends RefCounted
class_name BattleAI

const ENEMY_INTENT_SCRIPT = preload("res://scripts/battle/enemy_intent.gd")


func choose_commands(session: BattleSession) -> Array[BattleCommand]:
	var commands: Array[BattleCommand] = []
	var target := _find_lowest_hp_target(session)
	if target == null:
		return commands
	for enemy in session.enemy_party.get_living_members():
		var use_heavy_strike := enemy.slot_index == 0 \
			and session.round_number % 2 == 1 \
			and enemy.data.skill_ids.has("skill.enemy_heavy_strike")
		var skill_id := "skill.enemy_heavy_strike" if use_heavy_strike else "skill.basic_attack"
		var action_type := BattleCommand.ActionType.SKILL if use_heavy_strike else BattleCommand.ActionType.NORMAL_ATTACK
		var intent_id := "intent.r%d.%s" % [session.round_number, enemy.runtime_id]
		commands.append(BattleCommand.new(
			enemy.runtime_id,
			action_type,
			skill_id,
			target.runtime_id,
			session.round_number,
			intent_id
		))
	return commands


func build_intents(session: BattleSession, commands: Array[BattleCommand]) -> Dictionary:
	var intents: Dictionary = {}
	for command in commands:
		var enemy := session.get_actor(command.actor_runtime_id)
		if enemy == null:
			continue
		var is_heavy := command.skill_id == "skill.enemy_heavy_strike"
		var intent = ENEMY_INTENT_SCRIPT.new(
			command.intent_id,
			enemy.runtime_id,
			command.skill_id,
			"蓄力重击" if is_heavy else "普通攻击",
			command.target_runtime_id,
			is_heavy,
			3 if is_heavy else 1,
			"打断或使用保护" if is_heavy else "观察目标",
			3.0 if is_heavy else 0.0
		)
		intents[intent.intent_id] = intent
	return intents


func _find_lowest_hp_target(session: BattleSession) -> ActorState:
	var target: ActorState = null
	for actor in session.player_party.get_living_members():
		if target == null or actor.current_hp < target.current_hp or (actor.current_hp == target.current_hp and actor.slot_index < target.slot_index):
			target = actor
	return target
