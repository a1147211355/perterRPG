extends RefCounted
class_name BattleRules

var skills: Dictionary = {}
var randomize_speed_ties: bool = false
var _speed_rng := RandomNumberGenerator.new()


func _init(skill_library: Dictionary, randomize_ties: bool = false) -> void:
	skills = skill_library
	randomize_speed_ties = randomize_ties
	_speed_rng.randomize()


func validate_player_command(session: BattleSession, command: BattleCommand) -> Dictionary:
	if command == null:
		return _invalid("指令为空")
	if session.phase != BattleSession.Phase.COMMAND:
		return _invalid("当前不是玩家指令阶段")
	if command.submitted_round != session.round_number:
		return _invalid("指令回合不匹配")
	var actor := session.get_actor(command.actor_runtime_id)
	if actor == null or actor.faction != "player":
		return _invalid("找不到玩家行动者")
	if not actor.is_alive():
		return _invalid("行动者已经倒地")
	if session.player_commands.has(actor.runtime_id):
		return _invalid("该角色本回合已经提交指令")

	var skill := skills.get(command.skill_id) as SkillData
	if skill == null:
		return _invalid("缺少技能数据: " + command.skill_id)
	if skill.mp_cost > actor.current_mp:
		return _invalid("MP 不足: " + actor.data.display_name)
	if actor.has_skill_cooldown(command.skill_id):
		return _invalid("技能冷却中: " + skill.display_name)
	if skill.resource_cost > 0 and not actor.can_spend_resource(skill.resource_cost):
		return _invalid("专精资源不足: " + actor.data.display_name)
	if skill.delay_rounds > 0 and actor.has_active_delayed_action():
		return _invalid("同一角色同时只能维持一个延迟技能")

	match command.action_type:
		BattleCommand.ActionType.NORMAL_ATTACK:
			if skill.effect_type != SkillData.EffectType.DAMAGE:
				return _invalid("普通攻击技能类型错误")
		BattleCommand.ActionType.DEFEND:
			if skill.effect_type != SkillData.EffectType.DEFEND:
				return _invalid("防御技能类型错误")
		BattleCommand.ActionType.SKILL:
			if command.skill_id == "skill.basic_attack" or command.skill_id == "skill.defend":
				return _invalid("基础行动不能作为职业技能提交")
			if not actor.data.skill_ids.has(command.skill_id):
				return _invalid("角色未装备该技能: " + command.skill_id)
			if skill.specialization_id != "" and skill.specialization_id != actor.data.specialization_id:
				return _invalid("技能不属于当前专精: " + skill.display_name)
		_:
			return _invalid("未知行动类型")

	var target_check := _validate_target(session, actor, skill, command.target_runtime_id)
	if not target_check.valid:
		return target_check
	return {"valid": true, "reason": ""}


func _validate_target(session: BattleSession, actor: ActorState, skill: SkillData, target_id: String) -> Dictionary:
	match skill.target_type:
		SkillData.TargetType.NONE:
			return {"valid": true, "reason": ""}
		SkillData.TargetType.ALL_ENEMIES:
			return {"valid": true, "reason": ""}
		SkillData.TargetType.ALL_ALLIES:
			return {"valid": true, "reason": ""}
		SkillData.TargetType.SINGLE_ENEMY:
			var enemy_target := session.get_actor(target_id)
			if enemy_target == null or enemy_target.faction != "enemy" or not enemy_target.is_alive():
				return _invalid("敌方目标无效")
			return {"valid": true, "reason": ""}
		SkillData.TargetType.SINGLE_ALLY:
			var ally_target := session.get_actor(target_id)
			if ally_target == null or ally_target.faction != actor.faction or not ally_target.is_alive():
				return _invalid("队友目标无效")
			if skill.effect_type == SkillData.EffectType.GUARD and ally_target.runtime_id == actor.runtime_id:
				return _invalid("护卫不能指定自己")
			return {"valid": true, "reason": ""}
	return _invalid("未知目标类型")


func build_action_order(session: BattleSession) -> Array[BattleCommand]:
	var entries: Array = []
	for command in session.get_all_commands():
		var actor := session.get_actor(command.actor_runtime_id)
		if actor == null:
			continue
		var stable_order := actor.slot_index if actor.faction == "player" else 5 + actor.slot_index
		var effective_speed := actor.data.speed if command.speed_override < 0 else command.speed_override
		entries.append({
			"command": command,
			"speed": effective_speed,
			"stable_order": stable_order,
			"tie_breaker": _speed_rng.randf() if randomize_speed_ties else float(stable_order),
		})
	entries.sort_custom(func(left, right):
		if int(left["speed"]) != int(right["speed"]):
			return int(left["speed"]) > int(right["speed"])
		if randomize_speed_ties:
			return float(left["tie_breaker"]) < float(right["tie_breaker"])
		return int(left["stable_order"]) < int(right["stable_order"])
	)

	var result: Array[BattleCommand] = []
	for entry in entries:
		result.append(entry["command"] as BattleCommand)
	return result


func _invalid(reason: String) -> Dictionary:
	return {"valid": false, "reason": reason}
