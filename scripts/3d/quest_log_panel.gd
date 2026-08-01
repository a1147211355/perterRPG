extends CanvasLayer

## Quest journal presentation. QuestManager owns all state and progression.

var _quest_system: Node
var _panel: PanelContainer
var _items_column: VBoxContainer


func _ready() -> void:
	layer = 17
	_quest_system = get_parent().get_node_or_null("VillageQuestSystem")
	_build_ui()
	_panel.visible = false
	if _quest_system != null and _quest_system.has_signal("quest_log_updated"):
		_quest_system.quest_log_updated.connect(_on_quest_log_updated)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_quest_log"):
		_panel.visible = not _panel.visible
		_refresh()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _panel != null and _panel.visible


func _on_quest_log_updated(_quest_log: Array) -> void:
	_refresh()


func _refresh() -> void:
	if _quest_system == null or not _quest_system.has_method("get_quest_log_snapshot"):
		return
	var quest_log: Array = _quest_system.call("get_quest_log_snapshot")
	for child in _items_column.get_children():
		child.free()
	if quest_log.is_empty():
		var empty_label := Label.new()
		empty_label.text = "当前没有任务。"
		empty_label.add_theme_font_size_override("font_size", 18)
		_items_column.add_child(empty_label)
		return
	for quest_variant in quest_log:
		if typeof(quest_variant) != TYPE_DICTIONARY:
			continue
		var quest: Dictionary = quest_variant
		var title := Label.new()
		title.text = "任务：%s    [%s]" % [
			str(quest.get("quest_title", "任务")),
			str(quest.get("status_text", "未知")),
		]
		title.add_theme_font_size_override("font_size", 21)
		title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48, 1.0))
		_items_column.add_child(title)

		var details := Label.new()
		details.text = "目标：%s\n奖励：%s\n进度：%d / %d" % [
			str(quest.get("objective_text", "")),
			str(quest.get("reward_text", "")),
			int(quest.get("steps_completed", 0)),
			int(quest.get("steps_total", 0)),
		]
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_theme_font_size_override("font_size", 17)
		details.add_theme_color_override("font_color", Color(0.90, 0.92, 0.86, 1.0))
		_items_column.add_child(details)


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "QuestLogPanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -360.0
	_panel.offset_right = 360.0
	_panel.offset_top = -260.0
	_panel.offset_bottom = 260.0
	_panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	_panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)

	var heading := Label.new()
	heading.text = "任务日志"
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48, 1.0))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)

	var hint := Label.new()
	hint.text = "J 关闭"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.62, 0.68, 0.70, 1.0))
	header.add_child(hint)

	var separator := HSeparator.new()
	column.add_child(separator)

	_items_column = VBoxContainer.new()
	_items_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_items_column.add_theme_constant_override("separation", 10)
	column.add_child(_items_column)


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.065, 0.085, 0.97)
	style.border_color = Color(0.62, 0.48, 0.25, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style
