extends RefCounted
class_name BattleSession

const PROTECTION_STATE_SCRIPT = preload("res://scripts/battle/protection_state.gd")

enum Phase { PREPARE, COMMAND, ENEMY_COMMAND, LOCKED, REACTION, RESOLVE, ROUND_END, CHECK_RESULT, BATTLE_END }
enum BattleResult { NONE, PLAYER_WIN, PLAYER_LOSE }

var player_party: PartyState
var enemy_party: PartyState
var round_number: int = 1
var phase: Phase = Phase.PREPARE
var result: BattleResult = BattleResult.NONE
var player_commands: Dictionary = {}
var enemy_commands: Dictionary = {}
var enemy_intents: Dictionary = {}
var protection_states: Dictionary = {}
var delayed_actions: Dictionary = {}
var action_queue: Array[BattleCommand] = []
var last_action_order: Array[String] = []
var last_events: Array[Dictionary] = []
var reaction_window_remaining_seconds: float = 0.0


func _init(player_party_value: PartyState, enemy_party_value: PartyState) -> void:
	player_party = player_party_value
	enemy_party = enemy_party_value


func get_actor(runtime_id: String) -> ActorState:
	var actor := player_party.get_member_by_runtime_id(runtime_id)
	if actor != null:
		return actor
	return enemy_party.get_member_by_runtime_id(runtime_id)


func get_all_actors() -> Array[ActorState]:
	var actors: Array[ActorState] = []
	actors.append_array(player_party.members)
	actors.append_array(enemy_party.members)
	return actors


func get_all_commands() -> Array[BattleCommand]:
	var commands: Array[BattleCommand] = []
	for value in player_commands.values():
		var player_command := value as BattleCommand
		if player_command != null:
			commands.append(player_command)
	for value in enemy_commands.values():
		var enemy_command := value as BattleCommand
		if enemy_command != null:
			commands.append(enemy_command)
	for delayed_value in delayed_actions.values():
		var delayed_action = delayed_value
		if delayed_action != null and delayed_action.is_ready(round_number):
			commands.append(delayed_action.make_completion_command(round_number))
	return commands


func all_player_commands_submitted() -> bool:
	for actor in player_party.get_living_members():
		if not player_commands.has(actor.runtime_id):
			return false
	return true


func find_guard_source(target: ActorState) -> ActorState:
	for actor in player_party.members:
		if actor.is_guarding_target(target.runtime_id, round_number):
			return actor
	return null


func register_protection(state: RefCounted) -> void:
	if state == null:
		return
	var target_id := str(state.target_runtime_id)
	if target_id == "":
		return
	var bucket: Array = protection_states.get(target_id, [])
	# 同一目标同一来源的新保护覆盖旧保护，避免重复叠加造成不可读的减伤。
	for index in range(bucket.size() - 1, -1, -1):
		var previous = bucket[index]
		if previous != null and str(previous.source_runtime_id) == str(state.source_runtime_id):
			bucket.remove_at(index)
	bucket.append(state)
	protection_states[target_id] = bucket


func get_active_protection(target_runtime_id: String) -> RefCounted:
	var bucket: Array = protection_states.get(target_runtime_id, [])
	var selected: RefCounted = null
	for value in bucket:
		var state := value as RefCounted
		if state == null or not state.is_active(round_number):
			continue
		var source := get_actor(str(state.source_runtime_id))
		if source == null or not source.is_alive():
			continue
		if selected == null or float(state.protection_ratio) > float(selected.protection_ratio):
			selected = state
	return selected


func advance_protection_round_end() -> void:
	for target_id in protection_states.keys():
		var bucket: Array = protection_states.get(target_id, [])
		for index in range(bucket.size() - 1, -1, -1):
			var state = bucket[index]
			if state == null or not state.advance_round_end(round_number):
				bucket.remove_at(index)
		if bucket.is_empty():
			protection_states.erase(target_id)
		else:
			protection_states[target_id] = bucket


func interrupt_delayed_actions(interruptor_runtime_id: String) -> Array:
	var interrupted: Array = []
	for action_id in delayed_actions.keys():
		var delayed_action = delayed_actions.get(action_id)
		if delayed_action == null:
			continue
		delayed_action.interrupted_by_runtime_id = interruptor_runtime_id
		interrupted.append(delayed_action)
		delayed_actions.erase(action_id)
		var actor := get_actor(str(delayed_action.actor_runtime_id))
		if actor != null and actor.active_delayed_action_id == str(action_id):
			actor.active_delayed_action_id = ""
	return interrupted


func clear_round_commands() -> void:
	player_commands.clear()
	enemy_commands.clear()
	enemy_intents.clear()
	action_queue.clear()
	reaction_window_remaining_seconds = 0.0
