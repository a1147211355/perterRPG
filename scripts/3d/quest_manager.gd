extends Node
class_name QuestManager

## Generic runtime quest registry. Definitions are dictionaries for this small
## slice; a future quest Resource/JSON loader can populate the same interface.

signal quest_updated(snapshot: Dictionary)
signal quest_log_updated(quest_log: Array)

enum QuestState {
	NOT_STARTED,
	IN_PROGRESS,
	READY_TO_TURN_IN,
	COMPLETED,
}

var primary_quest_id: String = ""
var _definitions: Dictionary = {}
var _states: Dictionary = {}


func _ready() -> void:
	_emit_updates()


func register_quest(definition: Dictionary) -> void:
	var quest_id := str(definition.get("id", ""))
	if quest_id.is_empty():
		push_error("QuestManager: quest definition is missing an id")
		return
	if _definitions.has(quest_id):
		push_error("QuestManager: duplicate quest id: " + quest_id)
		return
	_definitions[quest_id] = definition
	_states[quest_id] = {
		"state": QuestState.NOT_STARTED,
		"current_step": 0,
		"reward_granted": false,
	}
	if primary_quest_id.is_empty():
		primary_quest_id = quest_id


func interact_with_npc(npc: Node, character_system: Node = null, inventory_system: Node = null) -> Dictionary:
	if not is_instance_valid(npc):
		return {}

	var npc_id := str(npc.get("npc_id"))
	var npc_name := str(npc.get("display_name"))
	var dialogue_text := str(npc.get("dialogue_text"))
	var matched_quest_id := ""
	var reward_result: Dictionary = {}

	for quest_key in _definitions.keys():
		var quest_id := str(quest_key)
		var definition: Dictionary = _definitions[quest_id]
		var runtime: Dictionary = _states[quest_id]
		var steps: Array = definition.get("steps", [])
		var current_step := int(runtime.get("current_step", 0))
		if current_step >= steps.size():
			continue
		var step: Dictionary = steps[current_step]
		if str(step.get("npc_id", "")) != npc_id:
			continue

		matched_quest_id = quest_id
		runtime["current_step"] = current_step + 1
		runtime["state"] = int(step.get("state_after", QuestState.IN_PROGRESS))
		if int(runtime["state"]) == QuestState.COMPLETED and not bool(runtime.get("reward_granted", false)):
			reward_result = _grant_reward(definition, character_system, inventory_system)
			runtime["reward_granted"] = true
		_states[quest_id] = runtime
		dialogue_text = str(step.get("dialogue_text", dialogue_text))
		_emit_updates()
		break

	var result := get_quest_snapshot(matched_quest_id if not matched_quest_id.is_empty() else primary_quest_id)
	result["npc_name"] = npc_name
	result["dialogue_text"] = dialogue_text
	result["reward_result"] = reward_result
	return result


func get_snapshot() -> Dictionary:
	return get_quest_snapshot(primary_quest_id)


func get_quest_snapshot(quest_id: String) -> Dictionary:
	if quest_id.is_empty() or not _definitions.has(quest_id):
		return {}
	var definition: Dictionary = _definitions[quest_id]
	var runtime: Dictionary = _states[quest_id]
	var steps: Array = definition.get("steps", [])
	var current_step := int(runtime.get("current_step", 0))
	var state := int(runtime.get("state", QuestState.NOT_STARTED))
	var objective_text := str(definition.get("default_objective", ""))
	if state != QuestState.COMPLETED and current_step < steps.size():
		var next_step: Dictionary = steps[current_step]
		objective_text = str(next_step.get("objective_text", objective_text))
	return {
		"quest_id": quest_id,
		"quest_title": str(definition.get("title", quest_id)),
		"state": state,
		"status_text": _get_status_text(state),
		"objective_text": objective_text,
		"reward_text": str(definition.get("reward_text", "")),
		"steps_completed": current_step,
		"steps_total": steps.size(),
	}


func get_quest_log_snapshot() -> Array:
	var quest_log: Array = []
	for quest_key in _definitions.keys():
		quest_log.append(get_quest_snapshot(str(quest_key)))
	return quest_log


func _grant_reward(definition: Dictionary, character_system: Node, inventory_system: Node) -> Dictionary:
	var reward: Dictionary = definition.get("reward", {})
	var result := {"experience": 0, "gold": 0, "items": []}
	var experience := int(reward.get("experience", 0))
	var gold := int(reward.get("gold", 0))
	if character_system != null and character_system.has_method("add_experience"):
		var experience_result: Dictionary = character_system.call("add_experience", experience)
		result["experience"] = int(experience_result.get("amount", experience))
	if character_system != null and character_system.has_method("add_gold"):
		character_system.call("add_gold", gold)
		result["gold"] = gold

	for item_reward_variant in reward.get("items", []):
		if typeof(item_reward_variant) != TYPE_DICTIONARY:
			continue
		var item_reward: Dictionary = item_reward_variant
		var item_id := str(item_reward.get("item_id", ""))
		var quantity := int(item_reward.get("quantity", 0))
		if inventory_system == null or not inventory_system.has_method("add_item"):
			continue
		var add_result: Dictionary = inventory_system.call("add_item", item_id, quantity)
		result["items"].append({
			"item_id": item_id,
			"requested": quantity,
			"added": int(add_result.get("added", 0)),
		})
	return result


func _emit_updates() -> void:
	quest_updated.emit(get_snapshot())
	quest_log_updated.emit(get_quest_log_snapshot())


func _get_status_text(state: int) -> String:
	match state:
		QuestState.NOT_STARTED:
			return "可接取"
		QuestState.IN_PROGRESS:
			return "进行中"
		QuestState.READY_TO_TURN_IN:
			return "待回报"
		QuestState.COMPLETED:
			return "已完成"
	return "未知"
