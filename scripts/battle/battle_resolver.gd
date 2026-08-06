extends RefCounted
class_name BattleResolver

const DELAYED_ACTION_SCRIPT = preload("res://scripts/battle/delayed_action_state.gd")
const PROTECTION_STATE_SCRIPT = preload("res://scripts/battle/protection_state.gd")

var skills: Dictionary = {}
var _delayed_sequence: int = 0
var _fallback_rng := RandomNumberGenerator.new()


func _init(skill_library: Dictionary) -> void:
	skills = skill_library
	_fallback_rng.randomize()


func resolve_command(session: BattleSession, command: BattleCommand) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var actor := session.get_actor(command.actor_runtime_id)
	if actor == null:
		return [_make_event("error", "找不到行动者", command.actor_runtime_id)]
	if command.is_delayed_completion:
		return _resolve_delayed_completion(session, command)
	if not actor.is_alive():
		return [_make_event("skip", actor.data.display_name + " 已倒地，跳过行动", actor.runtime_id)]
	if command.intent_id != "":
		var intent = session.enemy_intents.get(command.intent_id)
		if intent != null and intent.interrupted:
			return [_make_event("interrupt_resolved", actor.data.display_name + " 的 " + intent.display_name + " 被打断", actor.runtime_id, intent.interruptor_runtime_id)]

	var skill := skills.get(command.skill_id) as SkillData
	if skill == null:
		return [_make_event("error", "缺少技能数据: " + command.skill_id, actor.runtime_id)]
	if actor.faction == "enemy" and skill.interrupts_player_delayed_actions:
		events.append_array(_interrupt_delayed_actions(session, actor))
	if skill.delay_rounds > 0:
		return _start_delayed_action(session, actor, skill, command)

	match skill.effect_type:
		SkillData.EffectType.DEFEND:
			_spend_mp(actor, skill)
			actor.set_defending(skill.damage_reduction_ratio)
			events.append(_make_event("defend", actor.data.display_name + " 进入防御状态", actor.runtime_id))
		SkillData.EffectType.GUARD:
			var guard_target := _resolve_single_target(session, actor, skill, command, events)
			if guard_target == null:
				return events
			if not _spend_resource(actor, skill):
				return [_make_event("error", actor.data.display_name + " 保护资源不足", actor.runtime_id)]
			_spend_mp(actor, skill)
			actor.set_guard(guard_target.runtime_id, skill.protection_ratio, skill.transfer_ratio, skill.duration, session.round_number)
			_register_protection(session, actor, guard_target, skill, skill.transfer_ratio)
			events.append(_make_event("guard", actor.data.display_name + " 护卫 " + guard_target.data.display_name, actor.runtime_id, guard_target.runtime_id))
		SkillData.EffectType.GROUP_GUARD:
			if not _spend_resource(actor, skill):
				return [_make_event("error", actor.data.display_name + " 保护资源不足", actor.runtime_id)]
			_spend_mp(actor, skill)
			var group_targets := session.player_party.get_living_members() if actor.faction == "player" else session.enemy_party.get_living_members()
			var protected_count := 0
			for target in group_targets:
				var transfer_ratio := skill.transfer_ratio if target.runtime_id != actor.runtime_id else 0.0
				_register_protection(session, actor, target, skill, transfer_ratio)
				protected_count += 1
			events.append(_make_event("group_guard", actor.data.display_name + " 为 " + str(protected_count) + " 名队友施加群体保护", actor.runtime_id, "", protected_count))
		SkillData.EffectType.BREAK_ARMOR:
			var armor_target := _resolve_single_target(session, actor, skill, command, events)
			if armor_target == null:
				return events
			if not _spend_resource(actor, skill):
				return [_make_event("error", actor.data.display_name + " 资源不足", actor.runtime_id)]
			_spend_mp(actor, skill)
			var armor_amount := skill.armor_break_amount if skill.armor_break_amount > 0 else 5
			var armor_duration := skill.duration if skill.duration > 0 else 2
			armor_target.set_armor_break(armor_amount, armor_duration, session.round_number)
			actor.gain_resource(skill.resource_gain)
			events.append(_make_event("break_armor", actor.data.display_name + " 使 " + armor_target.data.display_name + " 防御下降 " + str(armor_amount), actor.runtime_id, armor_target.runtime_id, armor_amount))
		SkillData.EffectType.HEAL:
			var heal_target := _resolve_single_target(session, actor, skill, command, events)
			if heal_target == null:
				return events
			if not _spend_resource(actor, skill):
				return [_make_event("error", actor.data.display_name + " 资源不足", actor.runtime_id)]
			_spend_mp(actor, skill)
			var heal_amount := mini(skill.power, heal_target.data.max_hp - heal_target.current_hp)
			heal_amount = maxi(0, heal_amount)
			heal_target.current_hp += heal_amount
			if heal_amount > 0:
				actor.gain_resource(skill.resource_gain)
			events.append(_make_event("heal", actor.data.display_name + " 治疗 " + heal_target.data.display_name + " " + str(heal_amount) + " HP", actor.runtime_id, heal_target.runtime_id, heal_amount))
		SkillData.EffectType.AREA_DAMAGE:
			var area_targets := session.enemy_party.get_living_members() if actor.faction == "player" else session.player_party.get_living_members()
			if area_targets.is_empty():
				return [_make_event("skip", actor.data.display_name + " 没有可攻击的目标", actor.runtime_id)]
			if not _spend_resource(actor, skill):
				return [_make_event("error", actor.data.display_name + " 资源不足", actor.runtime_id)]
			_spend_mp(actor, skill)
			for target in area_targets:
				_apply_damage(session, actor, target, skill, events)
				events.append(_make_event("action", actor.data.display_name + " 对 " + target.data.display_name + " 施放范围法术", actor.runtime_id, target.runtime_id))
			actor.gain_resource(skill.resource_gain)
		SkillData.EffectType.DAMAGE:
			var damage_target := _resolve_single_target(session, actor, skill, command, events)
			if damage_target == null:
				return events
			if not _spend_resource(actor, skill):
				return [_make_event("error", actor.data.display_name + " 资源不足", actor.runtime_id)]
			_spend_mp(actor, skill)
			_apply_damage(session, actor, damage_target, skill, events)
			actor.gain_resource(skill.resource_gain)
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

	var protection = session.get_active_protection(target.runtime_id)
	if protection != null:
		var protection_source := session.get_actor(str(protection.source_runtime_id))
		if protection_source != null:
			var protected_ratio := clampf(float(protection.protection_ratio), 0.0, 1.0)
			var transfer_ratio := clampf(float(protection.transfer_ratio), 0.0, 1.0)
			var protected_damage := maxi(0, int(floor(float(damage) * (1.0 - protected_ratio))))
			var transferred_damage := maxi(0, int(ceil(float(damage) * transfer_ratio)))
			_apply_direct_damage(target, protected_damage, actor.runtime_id, events)
			_apply_direct_damage(protection_source, transferred_damage, actor.runtime_id, events)
			if protected_damage > 0:
				protection_source.gain_protection_resource(int(protection.resource_gain))
			events.append(_make_event("guard_result", protection_source.data.display_name + " 分担了 " + str(transferred_damage) + " 点伤害", actor.runtime_id, protection_source.runtime_id, transferred_damage))
			return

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
	actor.set_skill_cooldown(skill.skill_id, skill.cooldown_rounds)


func _spend_resource(actor: ActorState, skill: SkillData) -> bool:
	return actor.spend_resource(skill.resource_cost)


func _spend_protection_resource(actor: ActorState, skill: SkillData) -> bool:
	# 旧版兼容别名；第一章技能统一使用通用专精资源。
	return _spend_resource(actor, skill)


func _register_protection(session: BattleSession, source: ActorState, target: ActorState, skill: SkillData, transfer_ratio: float) -> void:
	var protection_id := "protect.r%d.%s.%s" % [session.round_number, source.runtime_id, target.runtime_id]
	var protection = PROTECTION_STATE_SCRIPT.new(
		protection_id,
		source.runtime_id,
		target.runtime_id,
		skill.protection_ratio,
		transfer_ratio,
		maxi(1, skill.duration),
		session.round_number,
		skill.resource_gain
	)
	session.register_protection(protection)


func _start_delayed_action(session: BattleSession, actor: ActorState, skill: SkillData, command: BattleCommand) -> Array[Dictionary]:
	if not _spend_resource(actor, skill):
		return [_make_event("error", actor.data.display_name + " 资源不足，无法开始 " + skill.display_name, actor.runtime_id)]
	_spend_mp(actor, skill)
	var delayed_rounds := maxi(1, skill.delay_rounds)
	_delayed_sequence += 1
	var action_id := "delay.r%d.%s.%d" % [session.round_number, actor.runtime_id, _delayed_sequence]
	var delayed_action = DELAYED_ACTION_SCRIPT.new(
		action_id,
		actor.runtime_id,
		skill.skill_id,
		command.target_runtime_id,
		session.round_number,
		session.round_number + delayed_rounds,
		skill.mp_cost,
		actor.data.speed
	)
	session.delayed_actions[action_id] = delayed_action
	actor.active_delayed_action_id = action_id
	return [_make_event("delayed_started", actor.data.display_name + " 开始准备 " + skill.display_name + "，将在第 " + str(delayed_action.completion_round) + " 回合完成", actor.runtime_id, command.target_runtime_id)]


func _resolve_delayed_completion(session: BattleSession, command: BattleCommand) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var delayed_action = session.delayed_actions.get(command.delayed_action_id)
	if delayed_action == null:
		return [_make_event("delayed_failed", "延迟技能状态已失效", command.actor_runtime_id)]
	session.delayed_actions.erase(command.delayed_action_id)
	var actor := session.get_actor(str(delayed_action.actor_runtime_id))
	if actor != null and actor.active_delayed_action_id == command.delayed_action_id:
		actor.active_delayed_action_id = ""
	if actor == null or not actor.is_alive():
		return [_make_event("delayed_failed", "施法者倒地，延迟技能失败", command.actor_runtime_id)]
	var skill := skills.get(str(delayed_action.skill_id)) as SkillData
	if skill == null:
		return [_make_event("delayed_failed", "延迟技能数据缺失", actor.runtime_id)]
	var target := session.get_actor(str(delayed_action.target_runtime_id))
	if target == null or not target.is_alive() or target.faction == actor.faction:
		target = _find_random_living_enemy(session, actor)
		if target != null:
			events.append(_make_event("delayed_retarget", actor.data.display_name + " 的延迟技能转向备用目标 " + target.data.display_name, actor.runtime_id, target.runtime_id))
	if target == null:
		return [_make_event("delayed_failed", "没有合法的备用目标，延迟技能失败", actor.runtime_id)]
	if skill.effect_type == SkillData.EffectType.AREA_DAMAGE:
		var area_targets := session.enemy_party.get_living_members() if actor.faction == "player" else session.player_party.get_living_members()
		for area_target in area_targets:
			_apply_damage(session, actor, area_target, skill, events)
	else:
		_apply_damage(session, actor, target, skill, events)
	actor.gain_resource(skill.resource_gain)
	events.append(_make_event("delayed_action", actor.data.display_name + " 完成 " + skill.display_name, actor.runtime_id, target.runtime_id, skill.power))
	return events


func _interrupt_delayed_actions(session: BattleSession, interruptor: ActorState) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for delayed_action in session.interrupt_delayed_actions(interruptor.runtime_id):
		var delayed_actor := session.get_actor(str(delayed_action.actor_runtime_id))
		var actor_name := delayed_actor.data.display_name if delayed_actor != null else str(delayed_action.actor_runtime_id)
		events.append(_make_event("delayed_interrupted", interruptor.data.display_name + " 的特殊技能打断了 " + actor_name + " 的延迟施法", interruptor.runtime_id, str(delayed_action.actor_runtime_id), int(delayed_action.invested_mp)))
	return events


func _find_random_living_enemy(session: BattleSession, actor: ActorState) -> ActorState:
	var candidates: Array[ActorState] = []
	var actors := session.enemy_party.get_living_members() if actor.faction == "player" else session.player_party.get_living_members()
	for candidate in actors:
		candidates.append(candidate)
	if candidates.is_empty():
		return null
	return candidates[_fallback_rng.randi_range(0, candidates.size() - 1)]


func _make_event(event_type: String, message: String, actor_runtime_id: String = "", target_runtime_id: String = "", amount: int = 0) -> Dictionary:
	return {
		"type": event_type,
		"message": message,
		"actor_runtime_id": actor_runtime_id,
		"target_runtime_id": target_runtime_id,
		"amount": amount,
	}
