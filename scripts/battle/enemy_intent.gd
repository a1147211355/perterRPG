extends RefCounted
class_name EnemyIntent

var intent_id: String = ""
var actor_runtime_id: String = ""
var skill_id: String = ""
var display_name: String = ""
var target_runtime_id: String = ""
var can_be_interrupted: bool = false
var danger_level: int = 1
var response_hint: String = ""
var read_time_seconds: float = 0.0
var interrupted: bool = false
var interruptor_runtime_id: String = ""


func _init(
	intent_identifier: String,
	actor_id: String,
	skill_identifier: String,
	name: String,
	target_id: String,
	interruptible: bool,
	danger: int,
	hint: String,
	read_time: float
) -> void:
	intent_id = intent_identifier
	actor_runtime_id = actor_id
	skill_id = skill_identifier
	display_name = name
	target_runtime_id = target_id
	can_be_interrupted = interruptible
	danger_level = danger
	response_hint = hint
	read_time_seconds = read_time


func to_snapshot() -> Dictionary:
	return {
		"intent_id": intent_id,
		"actor_runtime_id": actor_runtime_id,
		"skill_id": skill_id,
		"display_name": display_name,
		"target_runtime_id": target_runtime_id,
		"can_be_interrupted": can_be_interrupted,
		"danger_level": danger_level,
		"response_hint": response_hint,
		"read_time_seconds": read_time_seconds,
		"interrupted": interrupted,
		"interruptor_runtime_id": interruptor_runtime_id,
	}
