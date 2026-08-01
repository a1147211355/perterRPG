extends RefCounted
class_name BattleSession

enum Phase { PREPARE, COMMAND, ENEMY_COMMAND, LOCKED, RESOLVE, ROUND_END, CHECK_RESULT, BATTLE_END }
enum BattleResult { NONE, PLAYER_WIN, PLAYER_LOSE }

var player_party: PartyState
var enemy_party: PartyState
var round_number: int = 1
var phase: Phase = Phase.PREPARE
var result: BattleResult = BattleResult.NONE
var player_commands: Dictionary = {}
var enemy_commands: Dictionary = {}
var action_queue: Array[BattleCommand] = []
var last_action_order: Array[String] = []
var last_events: Array[Dictionary] = []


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


func clear_round_commands() -> void:
	player_commands.clear()
	enemy_commands.clear()
	action_queue.clear()
