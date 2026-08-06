extends CanvasLayer

## Validation dialogue presentation for right-click NPC interaction.
## Text and portrait are local prototype content and are not saved or sent to
## the battle/data layers.

signal battle_trial_requested

const BATTLE_TRIAL_NPC_ID := "npc.sanhe_market.battle_trial_master"

const PORTRAIT_PATH := ""

var _backdrop: ColorRect
var _panel: PanelContainer
var _portrait: TextureRect
var _name_label: Label
var _content_label: Label
var _quest_label: Label
var _battle_button: Button
var _active_npc_id: String = ""

func _ready() -> void:
	_build_ui()
	close_dialogue()

func open_for_npc(npc: Node, dialogue_override: String = "", quest_info: Dictionary = {}) -> void:
	if not is_instance_valid(npc):
		return
	_active_npc_id = str(npc.get("npc_id"))
	var npc_name := str(npc.get("display_name"))
	var npc_text := str(npc.get("dialogue_text"))
	if not dialogue_override.is_empty():
		npc_text = dialogue_override
	if npc_text.is_empty():
		npc_text = _default_dialogue(npc_name)
	_name_label.text = npc_name
	_content_label.text = npc_text
	_update_quest_info(quest_info)
	_battle_button.visible = _active_npc_id == BATTLE_TRIAL_NPC_ID
	_portrait.texture = load(PORTRAIT_PATH) as Texture2D if not PORTRAIT_PATH.is_empty() else null
	_backdrop.visible = true
	_panel.visible = true

func close_dialogue() -> void:
	if _backdrop != null:
		_backdrop.visible = false
	if _panel != null:
		_panel.visible = false
	if _battle_button != null:
		_battle_button.visible = false
	_active_npc_id = ""

func is_open() -> bool:
	return _panel != null and _panel.visible

func _unhandled_input(event: InputEvent) -> void:
	if _panel == null or not _panel.visible:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and key_event.keycode == KEY_ESCAPE:
			close_dialogue()
			get_viewport().set_input_as_handled()

func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "DialogueBackdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.01, 0.015, 0.025, 0.22)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.name = "DialoguePanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -520.0
	_panel.offset_right = 520.0
	_panel.offset_top = -205.0
	_panel.offset_bottom = -28.0
	_panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	_panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	margin.add_child(row)

	_portrait = TextureRect.new()
	_portrait.name = "NpcPortrait"
	_portrait.custom_minimum_size = Vector2(128.0, 148.0)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture = load(PORTRAIT_PATH) as Texture2D if not PORTRAIT_PATH.is_empty() else null
	row.add_child(_portrait)

	var text_column := VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_column.add_theme_constant_override("separation", 8)
	row.add_child(text_column)

	var header := HBoxContainer.new()
	text_column.add_child(header)

	_name_label = Label.new()
	_name_label.name = "NpcName"
	_name_label.add_theme_font_size_override("font_size", 25)
	_name_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.58, 1.0))
	header.add_child(_name_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var close_button := Button.new()
	_battle_button = Button.new()
	_battle_button.name = "BattleTrialButton"
	_battle_button.text = "进入试炼"
	_battle_button.custom_minimum_size = Vector2(112.0, 34.0)
	_battle_button.tooltip_text = "进入真人模型五人对三名普通敌人的 3D 试炼战场"
	_battle_button.visible = false
	_battle_button.pressed.connect(_on_battle_trial_pressed)
	header.add_child(_battle_button)

	close_button.text = "关闭"
	close_button.custom_minimum_size = Vector2(76.0, 34.0)
	close_button.pressed.connect(close_dialogue)
	header.add_child(close_button)

	_content_label = Label.new()
	_content_label.name = "DialogueContent"
	_content_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_label.add_theme_font_size_override("font_size", 20)
	_content_label.add_theme_color_override("font_color", Color(0.92, 0.93, 0.88, 1.0))
	_content_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_column.add_child(_content_label)

	_quest_label = Label.new()
	_quest_label.name = "QuestInfo"
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_label.add_theme_font_size_override("font_size", 15)
	_quest_label.add_theme_color_override("font_color", Color(0.75, 0.84, 0.68, 1.0))
	text_column.add_child(_quest_label)

	var hint := Label.new()
	hint.text = "右键 NPC 交互 · Esc 关闭"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.62, 0.68, 0.70, 1.0))
	text_column.add_child(hint)

func _on_battle_trial_pressed() -> void:
	if _active_npc_id != BATTLE_TRIAL_NPC_ID:
		return
	close_dialogue()
	battle_trial_requested.emit()

func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.065, 0.085, 0.96)
	style.border_color = Color(0.62, 0.48, 0.25, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style


func _update_quest_info(quest_info: Dictionary) -> void:
	if _quest_label == null:
		return
	var quest_title := str(quest_info.get("quest_title", ""))
	if quest_title.is_empty():
		_quest_label.visible = false
		_quest_label.text = ""
		return
	_quest_label.visible = true
	_quest_label.text = "任务：%s · %s\n目标：%s\n奖励：%s" % [
		quest_title,
		str(quest_info.get("status_text", "")),
		str(quest_info.get("objective_text", "")),
		str(quest_info.get("reward_text", "")),
	]

func _default_dialogue(npc_name: String) -> String:
	if npc_name == "村长":
		return "集外的粮道和石桥都已经标记完毕。沿着东路走，便能进入河洛疫线。"
	if npc_name == "田地管事":
		return "今年的稻苗长得不错。小心别踩坏田埂，收成全靠这些水和土。"
	if npc_name == "茶馆掌柜":
		return "客官若要歇脚，茶馆随时留着位置。村里的消息，也都在这一壶茶里。"
	return "欢迎来到三河集。"
