extends RefCounted
class_name BattleCommand

enum ActionType { NORMAL_ATTACK, DEFEND, SKILL }

var actor_runtime_id: String = ""
var action_type: ActionType = ActionType.NORMAL_ATTACK
var skill_id: String = ""
var target_runtime_id: String = ""
var submitted_round: int = 0


func _init(actor_id: String, action: ActionType, skill_identifier: String, target_id: String = "", round_number: int = 0) -> void:
	actor_runtime_id = actor_id
	action_type = action
	skill_id = skill_identifier
	target_runtime_id = target_id
	submitted_round = round_number
