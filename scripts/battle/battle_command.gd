extends RefCounted
class_name BattleCommand

enum ActionType { NORMAL_ATTACK, DEFEND, SKILL }

var actor_runtime_id: String = ""
var action_type: ActionType = ActionType.NORMAL_ATTACK
var skill_id: String = ""
var target_runtime_id: String = ""
var submitted_round: int = 0
var intent_id: String = ""
var is_delayed_completion: bool = false
var delayed_action_id: String = ""
var speed_override: int = -1


func _init(
	actor_id: String,
	action: ActionType,
	skill_identifier: String,
	target_id: String = "",
	round_number: int = 0,
	intent_identifier: String = "",
	delayed_completion: bool = false,
	delayed_identifier: String = "",
	completion_speed: int = -1
) -> void:
	actor_runtime_id = actor_id
	action_type = action
	skill_id = skill_identifier
	target_runtime_id = target_id
	submitted_round = round_number
	intent_id = intent_identifier
	is_delayed_completion = delayed_completion
	delayed_action_id = delayed_identifier
	speed_override = completion_speed
