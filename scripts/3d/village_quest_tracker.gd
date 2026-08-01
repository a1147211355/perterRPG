extends CanvasLayer

## Small exploration HUD for the single village quest.

var _quest_system: Node
var _panel: PanelContainer
var _title_label: Label
var _status_label: Label
var _objective_label: Label
var _reward_label: Label


func _ready() -> void:
	layer = 12
	_quest_system = get_parent().get_node_or_null("VillageQuestSystem")
	_build_ui()
	if _quest_system != null and _quest_system.has_signal("quest_updated"):
		_quest_system.quest_updated.connect(_on_quest_updated)
	_refresh()


func _on_quest_updated(snapshot: Dictionary) -> void:
	_apply_snapshot(snapshot)


func _refresh() -> void:
	if _quest_system == null or not _quest_system.has_method("get_snapshot"):
		return
	_apply_snapshot(_quest_system.call("get_snapshot"))


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "QuestTrackerPanel"
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_panel.offset_left = -360.0
	_panel.offset_right = -24.0
	_panel.offset_top = 70.0
	_panel.offset_bottom = 215.0
	_panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	_panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	margin.add_child(column)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 19)
	_title_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48, 1.0))
	column.add_child(_title_label)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 14)
	column.add_child(_status_label)

	_objective_label = Label.new()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_font_size_override("font_size", 16)
	_objective_label.add_theme_color_override("font_color", Color(0.90, 0.92, 0.86, 1.0))
	column.add_child(_objective_label)

	_reward_label = Label.new()
	_reward_label.add_theme_font_size_override("font_size", 13)
	_reward_label.add_theme_color_override("font_color", Color(0.66, 0.75, 0.68, 1.0))
	column.add_child(_reward_label)


func _apply_snapshot(snapshot: Dictionary) -> void:
	if _title_label == null:
		return
	_title_label.text = "任务：" + str(snapshot.get("quest_title", "田边的求助"))
	_status_label.text = "状态：" + str(snapshot.get("status_text", "未知"))
	_objective_label.text = str(snapshot.get("objective_text", ""))
	_reward_label.text = "奖励：" + str(snapshot.get("reward_text", ""))


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.065, 0.085, 0.92)
	style.border_color = Color(0.42, 0.56, 0.46, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style
