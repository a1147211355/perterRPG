extends RefCounted
class_name BattleAI


func choose_commands(session: BattleSession) -> Array[BattleCommand]:
	var commands: Array[BattleCommand] = []
	var target := _find_lowest_hp_target(session)
	if target == null:
		return commands
	for enemy in session.enemy_party.get_living_members():
		commands.append(BattleCommand.new(
			enemy.runtime_id,
			BattleCommand.ActionType.NORMAL_ATTACK,
			"skill.basic_attack",
			target.runtime_id,
			session.round_number
		))
	return commands


func _find_lowest_hp_target(session: BattleSession) -> ActorState:
	var target: ActorState = null
	for actor in session.player_party.get_living_members():
		if target == null or actor.current_hp < target.current_hp or (actor.current_hp == target.current_hp and actor.slot_index < target.slot_index):
			target = actor
	return target
