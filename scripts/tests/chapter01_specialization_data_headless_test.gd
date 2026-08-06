extends SceneTree

const ENCOUNTER_PATH := "res://data/encounters/chapter01_specialization_validation_5v3.json"
const EXPECTED_SPECS := [
	"spec.xuange.zhenyue",
	"spec.xuange.pojun",
	"spec.tianlu.wulei",
	"spec.tianlu.xuanzhao",
	"spec.lingqi.ciyou",
	"spec.lingqi.zhenjie",
]

var _events: Array[Dictionary] = []


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var config := _load_json(ENCOUNTER_PATH)
	if config.is_empty():
		_fail("专精验证 encounter 无法读取")
		return
	if str(config.get("content_status", "")) != "validation":
		_fail("专精验证 encounter 状态错误")
		return

	var actor_specs: Dictionary = {}
	var validation_assets: Dictionary = config.get("validation_assets", {})
	for actor_path_value in validation_assets.get("actor_resources", []):
		var actor_path := str(actor_path_value)
		var actor_data := load(actor_path) as ActorData
		if actor_data == null:
			_fail("角色资源无法加载: " + actor_path)
			return
		if actor_data.content_status != "validation":
			_fail("角色资源不是 validation: " + actor_path)
			return
		if actor_data.specialization_id == "" or EXPECTED_SPECS.find(actor_data.specialization_id) < 0:
			_fail("角色缺少合法专精 ID: " + actor_path)
			return
		if actor_data.spec_resource_max != 5:
			_fail("专精资源上限不是 5: " + actor_data.specialization_id)
			return
		if actor_specs.has(actor_data.specialization_id):
			_fail("重复的专精角色定义: " + actor_data.specialization_id)
			return
		actor_specs[actor_data.specialization_id] = actor_data

	if actor_specs.size() != EXPECTED_SPECS.size():
		_fail("六专精角色资源不完整: " + str(actor_specs.keys()))
		return

	var skill_count_by_spec: Dictionary = {}
	for skill_path_value in validation_assets.get("skill_resources", []):
		var skill_path := str(skill_path_value)
		var skill_data := load(skill_path) as SkillData
		if skill_data == null:
			_fail("技能资源无法加载: " + skill_path)
			return
		if skill_data.content_status != "validation":
			_fail("技能资源不是 validation: " + skill_path)
			return
		if EXPECTED_SPECS.find(skill_data.specialization_id) < 0:
			_fail("技能缺少合法专精 ID: " + skill_path)
			return
		skill_count_by_spec[skill_data.specialization_id] = int(skill_count_by_spec.get(skill_data.specialization_id, 0)) + 1

	for specialization_id in EXPECTED_SPECS:
		if int(skill_count_by_spec.get(specialization_id, 0)) < 2:
			_fail("专精可执行技能不足: " + specialization_id)
			return

	var coordinator := BattleCoordinator.new()
	coordinator.encounter_path = ENCOUNTER_PATH
	root.add_child(coordinator)
	coordinator.event_emitted.connect(_on_event_emitted)
	coordinator.start_battle()
	if coordinator.session == null:
		_fail("专精验证战斗会话未创建")
		return
	if coordinator.get_player_actors().size() != 5 or coordinator.get_enemy_actors().size() != 3:
		_fail("专精验证战斗不是五对三")
		return
	for actor in coordinator.get_player_actors():
		if EXPECTED_SPECS.find(actor.data.specialization_id) < 0:
			_fail("运行时角色专精 ID 未加载: " + actor.data.display_name)
			return

	var players := coordinator.get_player_actors()
	var enemy := coordinator.get_enemy_actors()[0]
	if not coordinator.submit_action(players[0].runtime_id, BattleCommand.ActionType.SKILL, "skill.chapter01.zhenyue.single_guard", players[4].runtime_id):
		_fail("镇岳单体保护指令提交失败")
		return
	if not coordinator.submit_action(players[1].runtime_id, BattleCommand.ActionType.SKILL, "skill.chapter01.pojun.pressure_strike", enemy.runtime_id):
		_fail("破军单体积累指令提交失败")
		return
	if not coordinator.submit_action(players[2].runtime_id, BattleCommand.ActionType.SKILL, "skill.chapter01.wulei.thunder_mark", enemy.runtime_id):
		_fail("五雷资源积累指令提交失败")
		return
	if not coordinator.submit_action(players[3].runtime_id, BattleCommand.ActionType.SKILL, "skill.chapter01.xuanzhao.edict_array"):
		_fail("玄诏范围指令提交失败")
		return
	if not coordinator.submit_action(players[4].runtime_id, BattleCommand.ActionType.SKILL, "skill.chapter01.ciyou.team_covenant"):
		_fail("慈佑群体预防指令提交失败")
		return
	if coordinator.session.round_number != 2 or coordinator.session.phase != BattleSession.Phase.COMMAND:
		_fail("专精验证战斗首回合没有正常结束")
		return
	if players[1].get_resource_current() <= 0 or players[2].get_resource_current() <= 0 or players[3].get_resource_current() <= 0:
		_fail("DPS 专精资源没有按技能效果积累")
		return
	if _events.is_empty():
		_fail("专精验证战斗没有产生结算事件")
		return

	print("CHAPTER01_SPECIALIZATION_DATA_TEST_PASS")
	print("specs=%d skills=%d round=%d player_resources=[%d,%d,%d]" % [actor_specs.size(), validation_assets.get("skill_resources", []).size(), coordinator.session.round_number, players[1].get_resource_current(), players[2].get_resource_current(), players[3].get_resource_current()])
	quit(0)


func _load_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _on_event_emitted(event: Dictionary) -> void:
	_events.append(event)


func _fail(message: String) -> void:
	push_error("chapter01_specialization_data_headless_test: " + message)
	quit(1)
