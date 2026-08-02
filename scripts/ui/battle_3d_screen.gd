extends BattleScreen
class_name Battle3DScreen

## Transparent battle UI overlay for the independent 3D validation arena.
## Rules, actor state and command submission remain owned by BattleScreen.

signal flee_preview_requested

const PANEL_COLOR := Color(0.025, 0.045, 0.065, 0.82)
const PANEL_BORDER := Color(0.48, 0.38, 0.22, 0.92)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var tint := ColorRect.new()
	tint.name = "ArenaUiTint"
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.01, 0.02, 0.03, 0.04)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)

	var header := _make_overlay_panel(0.02, 0.02, 0.98, 0.085, "")
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 16)
	header.add_child(header_row)
	phase_label = _make_label("战斗阶段：等待", 20)
	header_row.add_child(phase_label)
	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(header_spacer)
	round_label = _make_label("回合：-", 18)
	header_row.add_child(round_label)

	action_order_label = _make_label("行动顺序：等待双方指令", 16)
	action_order_label.anchor_left = 0.20
	action_order_label.anchor_right = 0.80
	action_order_label.anchor_top = 0.095
	action_order_label.anchor_bottom = 0.135
	action_order_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(action_order_label)

	var enemy_panel := _make_overlay_panel(0.02, 0.16, 0.28, 0.46, "敌方 · 真人模型")
	enemy_panel.name = "EnemyStatusPanel"
	enemy_panel.add_theme_constant_override("separation", 3)
	enemy_list = VBoxContainer.new()
	enemy_list.name = "EnemyActorList"
	enemy_list.add_theme_constant_override("separation", 4)
	enemy_panel.add_child(enemy_list)

	var player_panel := _make_overlay_panel(0.72, 0.16, 0.98, 0.50, "我方 · 真人模型")
	player_panel.name = "PlayerStatusPanel"
	player_panel.add_theme_constant_override("separation", 3)
	player_list = VBoxContainer.new()
	player_list.name = "PlayerActorList"
	player_list.add_theme_constant_override("separation", 4)
	player_panel.add_child(player_list)

	var command_panel := _make_overlay_panel(0.14, 0.70, 0.86, 0.875, "整队指令")
	command_panel.name = "CommandPanel"
	command_panel.add_theme_constant_override("separation", 5)
	var command_row := HBoxContainer.new()
	command_row.add_theme_constant_override("separation", 6)
	command_panel.add_child(command_row)

	actor_option = OptionButton.new()
	actor_option.custom_minimum_size = Vector2(172.0, 34.0)
	actor_option.tooltip_text = "选择尚未提交指令的玩家角色"
	actor_option.item_selected.connect(_on_actor_selected)
	command_row.add_child(actor_option)

	action_option = OptionButton.new()
	action_option.custom_minimum_size = Vector2(142.0, 34.0)
	action_option.item_selected.connect(_on_action_selected)
	command_row.add_child(action_option)

	target_option = OptionButton.new()
	target_option.custom_minimum_size = Vector2(174.0, 34.0)
	command_row.add_child(target_option)

	submit_button = Button.new()
	submit_button.text = "提交指令"
	submit_button.custom_minimum_size = Vector2(98.0, 34.0)
	submit_button.pressed.connect(_on_submit_pressed)
	command_row.add_child(submit_button)

	restart_button = Button.new()
	restart_button.text = "重新开始"
	restart_button.custom_minimum_size = Vector2(98.0, 34.0)
	restart_button.pressed.connect(_on_restart_pressed)
	command_row.add_child(restart_button)

	var flee_preview_button := Button.new()
	flee_preview_button.name = "FleePreviewButton"
	flee_preview_button.text = "逃跑演示"
	flee_preview_button.tooltip_text = "仅播放所有真人模型的逃跑动作，不改变战斗结果"
	flee_preview_button.custom_minimum_size = Vector2(108.0, 34.0)
	flee_preview_button.pressed.connect(_on_flee_preview_pressed)
	command_row.add_child(flee_preview_button)

	command_hint = _make_label("先为五名存活角色分别提交指令", 13)
	command_panel.add_child(command_hint)

	var log_panel := _make_overlay_panel(0.14, 0.88, 0.86, 0.985, "战斗日志")
	log_panel.name = "BattleLogPanel"
	battle_log = RichTextLabel.new()
	battle_log.name = "BattleLog"
	battle_log.bbcode_enabled = false
	battle_log.fit_content = false
	battle_log.scroll_following = true
	battle_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.add_child(battle_log)

	var arena_hint := _make_label("3D 战斗试炼 · 敌左我右 · 错位列阵", 14)
	arena_hint.anchor_left = 0.32
	arena_hint.anchor_right = 0.68
	arena_hint.anchor_top = 0.145
	arena_hint.anchor_bottom = 0.18
	arena_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arena_hint.add_theme_color_override("font_color", Color(0.82, 0.76, 0.58, 0.95))
	add_child(arena_hint)

	var intent_panel := _make_overlay_panel(0.32, 0.19, 0.68, 0.43, "敌方攻击意图")
	intent_panel.name = "IntentPanel"
	reaction_label = _make_label("等待敌方攻击意图", 13)
	reaction_label.add_theme_color_override("font_color", Color(0.96, 0.82, 0.48, 1.0))
	intent_panel.add_child(reaction_label)
	intent_list = VBoxContainer.new()
	intent_list.name = "IntentList"
	intent_list.add_theme_constant_override("separation", 3)
	intent_panel.add_child(intent_list)
	interrupt_actor_option = OptionButton.new()
	interrupt_actor_option.name = "InterruptActorOption"
	interrupt_actor_option.custom_minimum_size = Vector2(150.0, 28.0)
	interrupt_actor_option.tooltip_text = "选择执行打断的玩家角色"
	intent_panel.add_child(interrupt_actor_option)


func _make_overlay_panel(left: float, top: float, right: float, bottom: float, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = left
	panel.anchor_top = top
	panel.anchor_right = right
	panel.anchor_bottom = bottom
	panel.add_theme_stylebox_override("panel", _make_overlay_style())
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 7)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)
	if not title.is_empty():
		var title_label := _make_label(title, 15)
		title_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.56, 1.0))
		box.add_child(title_label)
	return box


func _make_overlay_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = PANEL_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style


func _on_flee_preview_pressed() -> void:
	flee_preview_requested.emit()
