extends RefCounted
class_name ActorState

var data: ActorData
var runtime_id: String = ""
var faction: String = ""
var slot_index: int = 0

var current_hp: int = 0
var current_mp: int = 0

var defending: bool = false
var defense_damage_ratio: float = 0.5

var guard_target_runtime_id: String = ""
var guard_protection_ratio: float = 0.0
var guard_transfer_ratio: float = 0.0
var guard_remaining_rounds: int = 0
var guard_applied_round: int = 0

var armor_break_amount: int = 0
var armor_break_remaining_rounds: int = 0
var armor_break_applied_round: int = 0


func _init(actor_data: ActorData, actor_runtime_id: String, actor_faction: String, actor_slot_index: int) -> void:
	data = actor_data
	runtime_id = actor_runtime_id
	faction = actor_faction
	slot_index = actor_slot_index
	reset_for_battle()


func reset_for_battle() -> void:
	current_hp = data.max_hp
	current_mp = data.max_mp
	defending = false
	defense_damage_ratio = 0.5
	guard_target_runtime_id = ""
	guard_protection_ratio = 0.0
	guard_transfer_ratio = 0.0
	guard_remaining_rounds = 0
	guard_applied_round = 0
	armor_break_amount = 0
	armor_break_remaining_rounds = 0
	armor_break_applied_round = 0


func is_alive() -> bool:
	return current_hp > 0


func get_effective_defense() -> int:
	return maxi(0, data.defense - armor_break_amount)


func set_defending(reduction_ratio: float) -> void:
	defending = true
	defense_damage_ratio = clampf(reduction_ratio, 0.0, 1.0)


func set_guard(target_runtime_id: String, protection_ratio: float, transfer_ratio: float, duration: int, round_number: int) -> void:
	guard_target_runtime_id = target_runtime_id
	guard_protection_ratio = clampf(protection_ratio, 0.0, 1.0)
	guard_transfer_ratio = clampf(transfer_ratio, 0.0, 1.0)
	guard_remaining_rounds = maxi(0, duration)
	guard_applied_round = round_number


func is_guarding_target(target_runtime_id: String, round_number: int) -> bool:
	return is_alive() \
		and guard_target_runtime_id == target_runtime_id \
		and guard_remaining_rounds > 0 \
		and round_number >= guard_applied_round


func set_armor_break(amount: int, duration: int, round_number: int) -> void:
	armor_break_amount = maxi(0, amount)
	armor_break_remaining_rounds = maxi(0, duration)
	armor_break_applied_round = round_number


func advance_round_end(round_number: int) -> void:
	# 施法回合不扣时长，后续完整回合结束时才扣除。
	if guard_remaining_rounds > 0 and guard_applied_round < round_number:
		guard_remaining_rounds -= 1
		if guard_remaining_rounds <= 0:
			guard_target_runtime_id = ""
			guard_protection_ratio = 0.0
			guard_transfer_ratio = 0.0

	if armor_break_remaining_rounds > 0 and armor_break_applied_round < round_number:
		armor_break_remaining_rounds -= 1
		if armor_break_remaining_rounds <= 0:
			armor_break_amount = 0

	defending = false
	defense_damage_ratio = 0.5


func get_status_text() -> String:
	var statuses: Array[String] = []
	if defending:
		statuses.append("防御")
	if guard_target_runtime_id != "" and guard_remaining_rounds > 0:
		statuses.append("护卫")
	if armor_break_remaining_rounds > 0:
		statuses.append("破甲(-" + str(armor_break_amount) + ")")
	if not is_alive():
		statuses.append("倒地")
	return ", ".join(statuses)
