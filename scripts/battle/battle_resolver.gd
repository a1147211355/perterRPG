extends RefCounted
class_name BattleResolver

var skills: Dictionary = {}


func _init(skill_library: Dictionary) -> void:
	skills = skill_library


func resolve_command(session: BattleSession, command: BattleCommand) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var actor := session.get_actor(command.actor_runtime_id)
	if actor == null:
		return [_make_event("error", "找不到行动者", command.actor_runtime_id)]
	if not actor.is_alive():
		return [_make_event("skip", actor.data.display_name + " 已倒地，跳过行动", actor.runtime_id)]

	var skill := skills.get(command.skill_id) as SkillData
	if skill == null:
		return [_make_event("error", "缺少技能数据: " + command.skill_id, actor.runtime_id)]

	match skill.effect_type:
		SkillData.EffectType.DEFEND:
			_spend_mp(actor, skill)
			actor.set_defending(skill.damage_reduction_ratio)
			events.append(_make_event("defend", actor.data.display_name + " 进入防御状态", actor.runtime_id))
		SkillData.EffectType.GUARD:
			var guard_target := _resolve_single_target(session, actor, skill, command, events)
			if guard_target == null:
				return events
			_spend_mp(actor, skill)
			actor.set_guard(guard_target.runtime_id, skill.protection_ratio, skill.transfer_ratio, skill.duration, session.round_number)
			events.append(_make_event("guard", actor.data.display_name + " 护卫 " + guard_target.data.display_name, actor.runtime_id, guard_target.runtime_id))
		SkillData.EffectType.BREAK_ARMOR:
			var armor_target := _resolve_single_target(session, actor, skill, command, events)
			if armor_target == null:
				return events
			_spend_mp(actor, skill)
			var armor_amount := skill.armor_break_amount if skill.armor_break_amount > 0 else 5
			var armor_duration := skill.duration if skill.duration > 0 else 2
			armor_target.set_armor_break(armor_amount, armor_duration, session.round_number)
			events.append(_make_event("break_armor", actor.data.display_name + " 使 " + armor_target.data.display_name + " 防御下降 " + str(armor_amount), actor.runtime_id, armor_target.runtime_id, armor_amount))
		SkillData.EffectType.HEAL:
			var heal_target := _resolve_single_target(session, actor, skill, command, events)
			if heal_target == null:
				return events
			_spend_mp(actor, skill)
			var heal_amount := mini(skill.power, heal_target.data.max_hp - heal_target.current_hp)
			heal_amount = maxi(0, heal_amount)
			heal_target.current_hp += heal_amount
			events.append(_make_event("heal", actor.data.display_name + " 治疗 " + heal_target.data.display_name + " " + str(heal_amount) + " HP", actor.runtime_id, heal_target.runtime_id, heal_amount))
		SkillData.EffectType.AREA_DAMAGE:
			var area_targets := session.enemy_party.get_living_members() if actor.faction == "player" else session.player_party.get_living_members()
			if area_targets.is_empty():
				return [_make_event("skip", actor.data.display_name + " 没有可攻击的目标", actor.runtime_id)]
			_spend_mp(actor, skill)
			for target in area_targets:
				_apply_damage(session, actor, target, skill, events)
				events.append(_make_event("action", actor.data.display_name + " 对 " + target.data.display_name + " 施放范围法术", actor.runtime_id, target.runtime_id))
		SkillData.EffectType.DAMAGE:
			var damage_target := _resolve_single_target(session, actor, skill, command, events)
			if damage_target == null:
				return events
			_spend_mp(actor, skill)
			_apply_damage(session, actor, damage_target, skill, events)
			events.append(_make_event("action", actor.data.display_name + " 攻击 " + damage_target.data.display_name, actor.runtime_id, damage_target.runtime_id))
		_:
			return [_make_event("error", "未知技能效果: " + str(skill.effect_type), actor.runtime_id)]

	return events


func _resolve_single_target(session: BattleSession, actor: ActorState, skill: SkillData, command: BattleCommand, events: Array[Dictionary]) -> ActorState:
	var target := session.get_actor(command.target_runtime_id)
	if target != null and target.is_alive() and _is_target_in_skill_scope(actor, skill, target):
		return target

	# 敌方单体攻击的原目标失效时，按相同的最低 HP 规则重新选择；玩家指令不自动改目标。
	if actor.faction == "enemy" and skill.target_type == SkillData.TargetType.SINGLE_ENEMY:
		var replacement := _find_lowest_hp_player(session)
		if replacement != null:
			events.append(_make_event("retarget", actor.data.display_name + " 原目标失效，改为攻击 " + replacement.data.display_name, actor.runtime_id, replacement.runtime_id))
			return replacement

	events.append(_make_event("skip", actor.data.display_name + " 的目标已失效，跳过行动", actor.runtime_id, command.target_runtime_id))
	return null


func _is_target_in_skill_scope(actor: ActorState, skill: SkillData, target: ActorState) -> bool:
	match skill.target_type:
		SkillData.TargetType.SINGLE_ENEMY:
			return target.faction != actor.faction
		SkillData.TargetType.SINGLE_ALLY:
			return target.faction == actor.faction and (skill.effect_type != SkillData.EffectType.GUARD or target.runtime_id != actor.runtime_id)
	return false


func _find_lowest_hp_player(session: BattleSession) -> ActorState:
	var target: ActorState = null
	for actor in session.player_party.get_living_members():
		if target == null or actor.current_hp < target.current_hp or (actor.current_hp == target.current_hp and actor.slot_index < target.slot_index):
			target = actor
	return target


func _apply_damage(session: BattleSession, actor: ActorState, target: ActorState, skill: SkillData, events: Array[Dictionary]) -> void:
	var raw_damage := maxi(1, actor.data.attack + skill.power - target.get_effective_defense())
	var damage := raw_damage
	if target.defending:
		damage = maxi(1, int(floor(float(damage) * (1.0 - target.defense_damage_ratio))))

	var guard_source := session.find_guard_source(target)
	if guard_source != null:
		var protected_ratio := clampf(guard_source.guard_protection_ratio, 0.0, 1.0)
		var transfer_ratio := clampf(guard_source.guard_transfer_ratio, 0.0, 1.0)
		var protected_damage := maxi(0, int(floor(float(damage) * (1.0 - protected_ratio))))
		var transferred_damage := maxi(0, int(ceil(float(damage) * transfer_ratio)))
		_apply_direct_damage(target, protected_damage, actor.runtime_id, events)
		_apply_direct_damage(guard_source, transferred_damage, actor.runtime_id, events)
		events.append(_make_event("guard_result", guard_source.data.display_name + " 分担了 " + str(transferred_damage) + " 点伤害", actor.runtime_id, guard_source.runtime_id, transferred_damage))
		return

	_apply_direct_damage(target, damage, actor.runtime_id, events)


func _apply_direct_damage(target: ActorState, amount: int, source_runtime_id: String, events: Array[Dictionary]) -> void:
	var applied := maxi(0, amount)
	if applied > 0:
		target.current_hp = maxi(0, target.current_hp - applied)
		events.append(_make_event("damage", target.data.display_name + " 受到 " + str(applied) + " 点伤害", source_runtime_id, target.runtime_id, applied))
	if not target.is_alive():
		events.append(_make_event("down", target.data.display_name + " 倒地", source_runtime_id, target.runtime_id))


func _spend_mp(actor: ActorState, skill: SkillData) -> void:
	actor.current_mp = maxi(0, actor.current_mp - skill.mp_cost)


func _make_event(event_type: String, message: String, actor_runtime_id: String = "", target_runtime_id: String = "", amount: int = 0) -> Dictionary:
	return {
		"type": event_type,
		"message": message,
		"actor_runtime_id": actor_runtime_id,
		"target_runtime_id": target_runtime_id,
		"amount": amount,
	}
