extends RefCounted
class_name ActorState

var data: ActorData
var runtime_id: String = ""
var faction: String = ""
var slot_index: int = 0

var current_hp: int = 0
var current_mp: int = 0
var interrupt_cooldown_remaining_rounds: int = 0
# 变量名保留旧版兼容；其运行时含义已扩展为所有专精的通用资源。
var protection_resource_current: int = 0
var skill_cooldowns: Dictionary = {}
var active_delayed_action_id: String = ""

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
	interrupt_cooldown_remaining_rounds = 0
	protection_resource_current = clampi(_resource_start(), 0, _resource_max())
	skill_cooldowns.clear()
	active_delayed_action_id = ""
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


func has_active_delayed_action() -> bool:
	return active_delayed_action_id != ""


func has_skill_cooldown(skill_id: String) -> bool:
	return int(skill_cooldowns.get(skill_id, 0)) > 0


func set_skill_cooldown(skill_id: String, rounds: int) -> void:
	if skill_id == "" or rounds <= 0:
		return
	skill_cooldowns[skill_id] = maxi(int(skill_cooldowns.get(skill_id, 0)), rounds)


func get_skill_cooldown(skill_id: String) -> int:
	return maxi(0, int(skill_cooldowns.get(skill_id, 0)))


func get_resource_name() -> String:
	return data.spec_resource_name if data.spec_resource_name != "" else data.protection_resource_name


func get_resource_max() -> int:
	return data.spec_resource_max if data.spec_resource_max > 0 else data.protection_resource_max


func get_resource_current() -> int:
	return protection_resource_current


func can_spend_resource(amount: int) -> bool:
	return amount <= 0 or protection_resource_current >= amount


func spend_resource(amount: int) -> bool:
	if not can_spend_resource(amount):
		return false
	protection_resource_current = maxi(0, protection_resource_current - maxi(0, amount))
	return true


func gain_resource(amount: int) -> void:
	var resource_max := _resource_max()
	if resource_max <= 0:
		return
	protection_resource_current = mini(resource_max, protection_resource_current + maxi(0, amount))


func clear_resource() -> void:
	protection_resource_current = 0


# 旧版公共方法别名，保持 debug 测试和兼容脚本可用。
func can_spend_protection_resource(amount: int) -> bool:
	return can_spend_resource(amount)


func spend_protection_resource(amount: int) -> bool:
	return spend_resource(amount)


func gain_protection_resource(amount: int) -> void:
	gain_resource(amount)


func _resource_name() -> String:
	return data.spec_resource_name if data.spec_resource_name != "" else data.protection_resource_name


func _resource_max() -> int:
	return data.spec_resource_max if data.spec_resource_max > 0 else data.protection_resource_max


func _resource_start() -> int:
	return data.spec_resource_start if data.spec_resource_max > 0 else data.protection_resource_start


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
	if interrupt_cooldown_remaining_rounds > 0:
		interrupt_cooldown_remaining_rounds -= 1
	for skill_id in skill_cooldowns.keys():
		var remaining := int(skill_cooldowns.get(skill_id, 0))
		if remaining <= 1:
			skill_cooldowns.erase(skill_id)
		else:
			skill_cooldowns[skill_id] = remaining - 1


func get_status_text() -> String:
	var statuses: Array[String] = []
	if defending:
		statuses.append("防御")
	if guard_target_runtime_id != "" and guard_remaining_rounds > 0:
		statuses.append("护卫")
	if armor_break_remaining_rounds > 0:
		statuses.append("破甲(-" + str(armor_break_amount) + ")")
	if interrupt_cooldown_remaining_rounds > 0:
		statuses.append("打断冷却 " + str(interrupt_cooldown_remaining_rounds))
	var resource_max := _resource_max()
	var resource_name := _resource_name()
	if resource_max > 0 and resource_name != "":
		statuses.append(resource_name + " %d/%d" % [protection_resource_current, resource_max])
	for skill_id in skill_cooldowns.keys():
		var remaining := int(skill_cooldowns.get(skill_id, 0))
		if remaining > 0:
			statuses.append("技能冷却 " + str(remaining))
	if active_delayed_action_id != "":
		statuses.append("延迟施法")
	if not is_alive():
		statuses.append("倒地")
	return ", ".join(statuses)
