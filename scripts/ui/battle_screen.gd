extends Control
class_name BattleScreen

var coordinator: BattleCoordinator

var phase_label: Label
var round_label: Label
var action_order_label: Label
var player_list: VBoxContainer
var enemy_list: VBoxContainer
var actor_option: OptionButton
var action_option: OptionButton
var target_option: OptionButton
var submit_button: Button
var restart_button: Button
var command_hint: Label
var battle_log: RichTextLabel
var reaction_label: Label
var intent_list: VBoxContainer
var interrupt_actor_option: OptionButton

var _player_rows: Dictionary = {}
var _enemy_rows: Dictionary = {}
var _action_skill_ids: Array[String] = []
var _action_types: Array[int] = []
var _selected_actor_runtime_id: String = ""


func _ready() -> void:
	_build_ui()


func setup(battle_coordinator: BattleCoordinator) -> void:
	coordinator = battle_coordinator
	if not coordinator.phase_changed.is_connected(_on_phase_changed):
		coordinator.phase_changed.connect(_on_phase_changed)
	if not coordinator.state_changed.is_connected(_on_state_changed):
		coordinator.state_changed.connect(_on_state_changed)
	if not coordinator.event_emitted.is_connected(_on_event_emitted):
		coordinator.event_emitted.connect(_on_event_emitted)
	if not coordinator.battle_ended.is_connected(_on_battle_ended):
		coordinator.battle_ended.connect(_on_battle_ended)
	_refresh_all()


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = Color("182231")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8)
	margin.add_child(root_box)

	var header := HBoxContainer.new()
	root_box.add_child(header)
	phase_label = _make_label("战斗阶段：等待", 22)
	header.add_child(phase_label)
	round_label = _make_label("回合：-", 18)
	round_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(round_label)

	action_order_label = _make_label("行动顺序：等待双方指令", 16)
	root_box.add_child(action_order_label)

	var intent_panel := _make_panel("敌方攻击意图 / 反应窗口")
	root_box.add_child(intent_panel)
	reaction_label = _make_label("等待敌方攻击意图", 15)
	intent_panel.add_child(reaction_label)
	intent_list = VBoxContainer.new()
	intent_list.add_theme_constant_override("separation", 3)
	intent_panel.add_child(intent_list)
	var interrupt_row := HBoxContainer.new()
	interrupt_row.add_theme_constant_override("separation", 6)
	intent_panel.add_child(interrupt_row)
	interrupt_actor_option = OptionButton.new()
	interrupt_actor_option.custom_minimum_size = Vector2(210, 30)
	interrupt_actor_option.tooltip_text = "选择执行打断的玩家角色"
	interrupt_row.add_child(interrupt_actor_option)

	var combat_row := HBoxContainer.new()
	combat_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	combat_row.add_theme_constant_override("separation", 20)
	root_box.add_child(combat_row)

	var player_panel := _make_panel("玩家队伍")
	player_panel.custom_minimum_size = Vector2(390, 0)
	combat_row.add_child(player_panel)
	player_list = VBoxContainer.new()
	player_list.add_theme_constant_override("separation", 6)
	player_panel.add_child(player_list)

	var enemy_panel := _make_panel("敌方队伍")
	enemy_panel.custom_minimum_size = Vector2(390, 0)
	combat_row.add_child(enemy_panel)
	enemy_list = VBoxContainer.new()
	enemy_list.add_theme_constant_override("separation", 6)
	enemy_panel.add_child(enemy_list)

	var command_panel := _make_panel("整队指令")
	root_box.add_child(command_panel)
	var command_row := HBoxContainer.new()
	command_row.add_theme_constant_override("separation", 6)
	command_panel.add_child(command_row)

	actor_option = OptionButton.new()
	actor_option.custom_minimum_size = Vector2(210, 34)
	actor_option.tooltip_text = "选择尚未提交指令的玩家角色"
	actor_option.item_selected.connect(_on_actor_selected)
	command_row.add_child(actor_option)

	action_option = OptionButton.new()
	action_option.custom_minimum_size = Vector2(170, 34)
	action_option.item_selected.connect(_on_action_selected)
	command_row.add_child(action_option)

	target_option = OptionButton.new()
	target_option.custom_minimum_size = Vector2(210, 34)
	command_row.add_child(target_option)

	submit_button = Button.new()
	submit_button.text = "提交指令"
	submit_button.custom_minimum_size = Vector2(110, 34)
	submit_button.pressed.connect(_on_submit_pressed)
	command_row.add_child(submit_button)

	restart_button = Button.new()
	restart_button.text = "重新开始"
	restart_button.custom_minimum_size = Vector2(110, 34)
	restart_button.pressed.connect(_on_restart_pressed)
	command_row.add_child(restart_button)

	command_hint = _make_label("先为五名存活角色分别提交指令", 14)
	command_panel.add_child(command_hint)

	var log_panel := _make_panel("战斗日志")
	log_panel.custom_minimum_size = Vector2(0, 170)
	root_box.add_child(log_panel)
	battle_log = RichTextLabel.new()
	battle_log.bbcode_enabled = false
	battle_log.fit_content = false
	battle_log.scroll_following = true
	battle_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.add_child(battle_log)


func _make_panel(title: String) -> VBoxContainer:
	var panel := VBoxContainer.new()
	var title_label := _make_label(title, 17)
	panel.add_child(title_label)
	return panel


func _make_label(text_value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _refresh_all() -> void:
	if coordinator == null or coordinator.session == null:
		return
	_refresh_actor_rows(player_list, coordinator.get_player_actors(), _player_rows)
	_refresh_actor_rows(enemy_list, coordinator.get_enemy_actors(), _enemy_rows)
	_refresh_intent_panel()
	_refresh_actor_options()
	_refresh_phase_and_round()


func _refresh_actor_rows(container: VBoxContainer, actors: Array[ActorState], rows: Dictionary) -> void:
	for actor in actors:
		var row: Label = rows.get(actor.runtime_id) as Label
		if row == null:
			row = _make_label("", 15)
			rows[actor.runtime_id] = row
			container.add_child(row)
		var status := actor.get_status_text()
		var status_suffix := " | " + status if status != "" else ""
		row.text = "%d号位  %s  HP %d/%d  MP %d/%d%s" % [actor.slot_index + 1, actor.data.display_name, actor.current_hp, actor.data.max_hp, actor.current_mp, actor.data.max_mp, status_suffix]
		row.modulate = Color("7f8791") if not actor.is_alive() else Color("f1f4f8")


func _refresh_phase_and_round() -> void:
	var phase_names := {
		BattleSession.Phase.PREPARE: "准备",
		BattleSession.Phase.COMMAND: "玩家指令",
		BattleSession.Phase.ENEMY_COMMAND: "敌方选指令",
		BattleSession.Phase.LOCKED: "指令锁定",
		BattleSession.Phase.REACTION: "反应窗口",
		BattleSession.Phase.RESOLVE: "行动结算",
		BattleSession.Phase.ROUND_END: "回合结束",
		BattleSession.Phase.CHECK_RESULT: "胜负判断",
		BattleSession.Phase.BATTLE_END: "战斗结束",
	}
	phase_label.text = "战斗阶段：" + str(phase_names.get(coordinator.session.phase, "未知"))
	round_label.text = "回合：" + str(coordinator.session.round_number)
	var in_command := coordinator.session.phase == BattleSession.Phase.COMMAND
	var in_reaction := coordinator.session.phase == BattleSession.Phase.REACTION
	command_hint.text = "已提交 %d/%d 名角色" % [coordinator.session.player_commands.size(), coordinator.get_player_actors().size()] if in_command else ("选择玩家并点击打断" if in_reaction else "结算中，请观察日志和行动顺序")
	submit_button.disabled = not in_command or actor_option.item_count == 0
	actor_option.disabled = not in_command or actor_option.item_count == 0
	action_option.disabled = not in_command or actor_option.item_count == 0
	target_option.disabled = not in_command or actor_option.item_count == 0 or target_option.item_count == 0
	if interrupt_actor_option != null:
		interrupt_actor_option.disabled = not in_reaction or interrupt_actor_option.item_count == 0
	restart_button.disabled = false


func _refresh_intent_panel() -> void:
	if coordinator == null or coordinator.session == null or intent_list == null:
		return
	for child in intent_list.get_children():
		child.queue_free()
	interrupt_actor_option.clear()
	for actor in coordinator.get_player_actors():
		if not actor.is_alive():
			continue
		var actor_index := interrupt_actor_option.item_count
		interrupt_actor_option.add_item(actor.data.display_name + "（打断）")
		interrupt_actor_option.set_item_metadata(actor_index, actor.runtime_id)
	if interrupt_actor_option.item_count > 0:
		interrupt_actor_option.select(0)

	var intents := coordinator.get_enemy_intent_snapshots()
	if intents.is_empty():
		reaction_label.text = "当前没有已登记的敌方攻击意图"
		return
	reaction_label.text = "反应窗口剩余：%.1f 秒" % float(coordinator.session.reaction_window_remaining_seconds) if coordinator.session.phase == BattleSession.Phase.REACTION else "敌方本回合攻击意图"
	for intent in intents:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		intent_list.add_child(row)
		var enemy := coordinator.get_actor(str(intent.get("actor_runtime_id", "")))
		var target := coordinator.get_actor(str(intent.get("target_runtime_id", "")))
		var enemy_name := enemy.data.display_name if enemy != null else str(intent.get("actor_runtime_id", "敌人"))
		var target_name := target.data.display_name if target != null else "未知目标"
		var interruptible := bool(intent.get("can_be_interrupted", false))
		var interrupted := bool(intent.get("interrupted", false))
		var status_text := "已打断" if interrupted else ("可打断" if interruptible else "不可打断")
		var line := _make_label("%s：%s → %s（%s）" % [enemy_name, str(intent.get("display_name", "攻击")), target_name, status_text], 14)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
		if interruptible:
			var interrupt_button := Button.new()
			interrupt_button.text = "打断"
			interrupt_button.custom_minimum_size = Vector2(72, 28)
			interrupt_button.disabled = coordinator.session.phase != BattleSession.Phase.REACTION or interrupted or interrupt_actor_option.item_count == 0
			interrupt_button.pressed.connect(_on_interrupt_pressed.bind(str(intent.get("intent_id", ""))))
			row.add_child(interrupt_button)


func _refresh_actor_options() -> void:
	if coordinator == null or coordinator.session == null:
		return
	var previous_id := _selected_actor_runtime_id
	actor_option.clear()
	var selectable: Array[ActorState] = []
	for actor in coordinator.get_player_actors():
		if actor.is_alive() and not coordinator.session.player_commands.has(actor.runtime_id):
			selectable.append(actor)
	for actor in selectable:
		var index := actor_option.item_count
		actor_option.add_item(actor.data.display_name + "（" + str(actor.current_hp) + " HP）")
		actor_option.set_item_metadata(index, actor.runtime_id)
	if selectable.is_empty():
		actor_option.add_item("等待结算")
		_selected_actor_runtime_id = ""
		_refresh_action_options()
		return

	var selected_index := 0
	for index in range(actor_option.item_count):
		if str(actor_option.get_item_metadata(index)) == previous_id:
			selected_index = index
			break
	actor_option.select(selected_index)
	_on_actor_selected(selected_index)


func _refresh_action_options() -> void:
	action_option.clear()
	_action_skill_ids.clear()
	_action_types.clear()
	var actor := coordinator.get_actor(_selected_actor_runtime_id) if _selected_actor_runtime_id != "" else null
	if actor == null:
		action_option.add_item("无可用行动")
		_update_target_options()
		return
	_add_action("普通攻击", "skill.basic_attack", BattleCommand.ActionType.NORMAL_ATTACK)
	_add_action("防御", "skill.defend", BattleCommand.ActionType.DEFEND)
	for skill_id in coordinator.get_skill_ids_for_actor(actor):
		if skill_id == "skill.basic_attack" or skill_id == "skill.defend":
			continue
		var skill := coordinator.get_skill(skill_id)
		if skill != null:
			_add_action(skill.display_name, skill.skill_id, BattleCommand.ActionType.SKILL)
	action_option.select(0)
	_update_target_options()


func _add_action(display_name: String, skill_id: String, action_type: int) -> void:
	action_option.add_item(display_name)
	_action_skill_ids.append(skill_id)
	_action_types.append(action_type)


func _update_target_options() -> void:
	target_option.clear()
	if coordinator == null:
		return
	var skill_id := _get_selected_skill_id()
	var skill := coordinator.get_skill(skill_id)
	var actor := coordinator.get_actor(_selected_actor_runtime_id)
	if skill == null or actor == null:
		target_option.add_item("无需选择目标")
		target_option.disabled = true
		return

	target_option.disabled = false
	match skill.target_type:
		SkillData.TargetType.NONE:
			target_option.add_item("无需选择目标")
			target_option.disabled = true
		SkillData.TargetType.ALL_ENEMIES:
			target_option.add_item("全部敌人")
			target_option.disabled = true
		SkillData.TargetType.ALL_ALLIES:
			target_option.add_item("全部队友")
			target_option.disabled = true
		SkillData.TargetType.SINGLE_ENEMY:
			for target in coordinator.get_enemy_actors():
				if target.is_alive():
					_add_target(target)
		SkillData.TargetType.SINGLE_ALLY:
			for target in coordinator.get_player_actors():
				if target.is_alive() and (skill.effect_type != SkillData.EffectType.GUARD or target.runtime_id != actor.runtime_id):
					_add_target(target)
		_:
			target_option.add_item("目标类型未配置")
			target_option.disabled = true
	if target_option.item_count > 0:
		target_option.select(0)


func _add_target(target: ActorState) -> void:
	var index := target_option.item_count
	target_option.add_item(target.data.display_name + "（" + str(target.current_hp) + " HP）")
	target_option.set_item_metadata(index, target.runtime_id)


func _get_selected_skill_id() -> String:
	var index := action_option.selected
	if index < 0 or index >= _action_skill_ids.size():
		return ""
	return _action_skill_ids[index]


func _on_actor_selected(index: int) -> void:
	if index < 0 or index >= actor_option.item_count:
		return
	_selected_actor_runtime_id = str(actor_option.get_item_metadata(index))
	_refresh_action_options()
	_refresh_phase_and_round()


func _on_action_selected(_index: int) -> void:
	_update_target_options()


func _on_submit_pressed() -> void:
	var action_index := action_option.selected
	if action_index < 0 or action_index >= _action_skill_ids.size():
		return
	var target_id := ""
	if not target_option.disabled and target_option.selected >= 0:
		target_id = str(target_option.get_item_metadata(target_option.selected))
	coordinator.submit_action(_selected_actor_runtime_id, _action_types[action_index], _action_skill_ids[action_index], target_id)


func _on_interrupt_pressed(intent_id: String) -> void:
	if interrupt_actor_option == null or interrupt_actor_option.selected < 0:
		return
	var actor_id := str(interrupt_actor_option.get_item_metadata(interrupt_actor_option.selected))
	coordinator.submit_interrupt(actor_id, intent_id)


func _on_restart_pressed() -> void:
	battle_log.clear()
	coordinator.restart_battle()


func _on_phase_changed(_phase: int) -> void:
	_refresh_all()


func _on_state_changed(snapshot: Dictionary) -> void:
	var order: Array = snapshot.get("action_order", [])
	var names: Array[String] = []
	for runtime_id in order:
		var actor := coordinator.get_actor(str(runtime_id))
		if actor != null:
			names.append(actor.data.display_name)
	var phase := int(snapshot.get("phase", BattleSession.Phase.PREPARE))
	var order_label := "本回合行动顺序：" if phase == BattleSession.Phase.LOCKED or phase == BattleSession.Phase.RESOLVE else "上一回合行动顺序："
	action_order_label.text = order_label + (" → ".join(names) if not names.is_empty() else "等待双方指令")
	_refresh_all()


func _on_event_emitted(event: Dictionary) -> void:
	var message := str(event.get("message", ""))
	if message != "":
		battle_log.append_text(message + "\n")


func _on_battle_ended(result: int) -> void:
	phase_label.text = "战斗阶段：" + ("胜利" if result == BattleSession.BattleResult.PLAYER_WIN else "失败")
