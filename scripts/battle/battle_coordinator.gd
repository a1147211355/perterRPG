extends Node
class_name BattleCoordinator

signal phase_changed(phase: int)
signal state_changed(snapshot: Dictionary)
signal event_emitted(event: Dictionary)
signal battle_ended(result: int)
signal command_submitted(command: BattleCommand)

@export var encounter_path: String = "res://data/encounters/debug_5v3_initial.json"

var encounter: Dictionary = {}
var session: BattleSession
var skills: Dictionary = {}
var rules: BattleRules
var resolver: BattleResolver
var battle_ai: BattleAI

var _loader := EncounterLoader.new()
var _party_system := PartySystem.new()


func start_battle() -> void:
	encounter = _loader.load_encounter(encounter_path)
	if encounter.is_empty():
		return

	var actor_data_by_id := _load_actor_definitions(encounter)
	skills = _load_skill_definitions(encounter)
	if actor_data_by_id.is_empty() or skills.is_empty():
		push_error("BattleCoordinator: encounter data is incomplete")
		return

	var player_config: Dictionary = encounter.get("player_party", {})
	var enemy_config: Dictionary = encounter.get("enemies", {})
	var player_party := _party_system.create_player_party(player_config, actor_data_by_id)
	var enemy_party := _party_system.create_enemy_party(enemy_config, actor_data_by_id)
	if player_party.members.is_empty() or enemy_party.members.is_empty():
		push_error("BattleCoordinator: encounter has no usable combatants")
		return

	session = BattleSession.new(player_party, enemy_party)
	rules = BattleRules.new(skills)
	resolver = BattleResolver.new(skills)
	battle_ai = BattleAI.new()
	session.phase = BattleSession.Phase.COMMAND
	_emit_event("battle_start", "战斗开始：五名玩家角色对三名普通敌人")
	_emit_phase()
	_publish_state()


func restart_battle() -> void:
	start_battle()


func submit_action(actor_runtime_id: String, action_type: int, skill_id: String, target_runtime_id: String = "") -> bool:
	if session == null:
		return false
	var command := BattleCommand.new(actor_runtime_id, action_type as BattleCommand.ActionType, skill_id, target_runtime_id, session.round_number)
	return submit_command(command)


func submit_command(command: BattleCommand) -> bool:
	if session == null or rules == null or command == null:
		return false
	var validation := rules.validate_player_command(session, command)
	if not bool(validation.get("valid", false)):
		_emit_event("invalid_command", str(validation.get("reason", "指令无效")), command.actor_runtime_id, command.target_runtime_id)
		return false

	session.player_commands[command.actor_runtime_id] = command
	command_submitted.emit(command)
	_emit_event("command_submitted", _command_summary(command), command.actor_runtime_id, command.target_runtime_id)
	_publish_state()

	if session.all_player_commands_submitted():
		_resolve_round()
	return true


func get_player_actors() -> Array[ActorState]:
	if session == null:
		return []
	return session.player_party.members


func get_enemy_actors() -> Array[ActorState]:
	if session == null:
		return []
	return session.enemy_party.members


func get_actor(runtime_id: String) -> ActorState:
	if session == null:
		return null
	return session.get_actor(runtime_id)


func get_skill(skill_id: String) -> SkillData:
	return skills.get(skill_id) as SkillData


func get_skill_ids_for_actor(actor: ActorState) -> Array[String]:
	var ids: Array[String] = ["skill.basic_attack", "skill.defend"]
	for skill_id in actor.data.skill_ids:
		if not ids.has(skill_id):
			ids.append(skill_id)
	return ids


func get_action_order_runtime_ids() -> Array[String]:
	var ids: Array[String] = []
	if session == null:
		return ids
	if session.action_queue.is_empty():
		return session.last_action_order.duplicate()
	for command in session.action_queue:
		ids.append(command.actor_runtime_id)
	return ids


func _resolve_round() -> void:
	session.phase = BattleSession.Phase.ENEMY_COMMAND
	_emit_phase()

	for command in battle_ai.choose_commands(session):
		session.enemy_commands[command.actor_runtime_id] = command

	session.phase = BattleSession.Phase.LOCKED
	session.action_queue = rules.build_action_order(session)
	session.last_action_order.clear()
	for command in session.action_queue:
		session.last_action_order.append(command.actor_runtime_id)
	_emit_phase()
	_publish_state()

	session.phase = BattleSession.Phase.RESOLVE
	_emit_phase()
	for command in session.action_queue:
		if session.result != BattleSession.BattleResult.NONE:
			break
		for event in resolver.resolve_command(session, command):
			_emit_event_dictionary(event)
		if _update_result_if_needed():
			break

	if session.result != BattleSession.BattleResult.NONE:
		_finish_battle()
		return

	session.phase = BattleSession.Phase.ROUND_END
	_emit_phase()
	for actor in session.get_all_actors():
		actor.advance_round_end(session.round_number)

	session.phase = BattleSession.Phase.CHECK_RESULT
	_emit_phase()
	if _update_result_if_needed():
		_finish_battle()
		return

	session.round_number += 1
	session.clear_round_commands()
	session.phase = BattleSession.Phase.COMMAND
	_emit_phase()
	_publish_state()


func _update_result_if_needed() -> bool:
	if session.enemy_party.is_defeated():
		session.result = BattleSession.BattleResult.PLAYER_WIN
		return true
	if session.player_party.is_defeated():
		session.result = BattleSession.BattleResult.PLAYER_LOSE
		return true
	return false


func _finish_battle() -> void:
	session.phase = BattleSession.Phase.BATTLE_END
	if session.result == BattleSession.BattleResult.PLAYER_WIN:
		_emit_event("battle_result", "战斗胜利")
	else:
		_emit_event("battle_result", "战斗失败")
	_emit_phase()
	_publish_state()
	battle_ended.emit(session.result)


func _load_actor_definitions(config: Dictionary) -> Dictionary:
	var definitions: Dictionary = {}
	var player_config: Dictionary = config.get("player_party", {})
	for slot_config in player_config.get("slots", []):
		if typeof(slot_config) != TYPE_DICTIONARY:
			continue
		var actor_id := str(slot_config.get("actor_id", ""))
		var actor_path := str(slot_config.get("resource_path", ""))
		if not definitions.has(actor_id):
			definitions[actor_id] = _loader.load_actor_resource(actor_path, actor_id)

	var enemy_config: Dictionary = config.get("enemies", {})
	var enemy_id := str(enemy_config.get("actor_id", ""))
	if not definitions.has(enemy_id):
		definitions[enemy_id] = _loader.load_actor_resource(str(enemy_config.get("resource_path", "")), enemy_id)
	return definitions


func _load_skill_definitions(config: Dictionary) -> Dictionary:
	var definitions: Dictionary = {}
	for skill_config in config.get("skills", []):
		if typeof(skill_config) != TYPE_DICTIONARY:
			continue
		var skill_id := str(skill_config.get("skill_id", ""))
		var skill_path := str(skill_config.get("resource_path", ""))
		if skill_id == "" or definitions.has(skill_id):
			continue
		definitions[skill_id] = _loader.load_skill_resource(skill_path, skill_id)
	return definitions


func _emit_phase() -> void:
	phase_changed.emit(session.phase)


func _publish_state() -> void:
	if session == null:
		return
	state_changed.emit({
		"round": session.round_number,
		"phase": session.phase,
		"result": session.result,
		"action_order": get_action_order_runtime_ids(),
		"player_command_count": session.player_commands.size(),
		"enemy_command_count": session.enemy_commands.size(),
	})


func _emit_event(event_type: String, message: String, actor_runtime_id: String = "", target_runtime_id: String = "", amount: int = 0) -> void:
	_emit_event_dictionary({
		"type": event_type,
		"message": message,
		"actor_runtime_id": actor_runtime_id,
		"target_runtime_id": target_runtime_id,
		"amount": amount,
	})


func _emit_event_dictionary(event: Dictionary) -> void:
	event_emitted.emit(event)
	_publish_state()


func _command_summary(command: BattleCommand) -> String:
	var actor := get_actor(command.actor_runtime_id)
	var actor_name := actor.data.display_name if actor != null else command.actor_runtime_id
	var skill := get_skill(command.skill_id)
	var skill_name := skill.display_name if skill != null else command.skill_id
	return actor_name + " 选择 " + skill_name
