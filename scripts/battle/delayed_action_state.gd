extends RefCounted
class_name DelayedActionState

const BATTLE_COMMAND_SCRIPT = preload("res://scripts/battle/battle_command.gd")

## Runtime state for a player skill that completes in a later round.
## The original MP cost is already invested and is not refunded on failure.

var action_id: String = ""
var actor_runtime_id: String = ""
var skill_id: String = ""
var target_runtime_id: String = ""
var started_round: int = 0
var completion_round: int = 0
var invested_mp: int = 0
var completion_speed: int = 0
var interrupted_by_runtime_id: String = ""


func _init(
	identifier: String,
	actor_id: String,
	skill_identifier: String,
	target_id: String,
	start_round: int,
	finish_round: int,
	mp_invested: int,
	speed_at_completion: int
) -> void:
	action_id = identifier
	actor_runtime_id = actor_id
	skill_id = skill_identifier
	target_runtime_id = target_id
	started_round = start_round
	completion_round = finish_round
	invested_mp = maxi(0, mp_invested)
	completion_speed = speed_at_completion


func is_ready(round_number: int) -> bool:
	return round_number >= completion_round and interrupted_by_runtime_id == ""


func make_completion_command(round_number: int) -> BattleCommand:
	return BATTLE_COMMAND_SCRIPT.new(
		actor_runtime_id,
		BattleCommand.ActionType.SKILL,
		skill_id,
		target_runtime_id,
		round_number,
		"",
		true,
		action_id,
		completion_speed
	)
