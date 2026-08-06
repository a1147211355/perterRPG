extends CanvasLayer

## Character sheet presentation. It only reads PlayerCharacterSystem.

const DEFAULT_PORTRAIT_PATH := ""

var _character_system: Node
var _panel: PanelContainer
var _portrait: TextureRect
var _name_label: Label
var _role_label: Label
var _level_label: Label
var _progress_label: Label
var _stats_label: Label


func _ready() -> void:
	layer = 18
	_character_system = get_parent().get_node_or_null("Player/CharacterSystem")
	_build_ui()
	_panel.visible = false
	if _character_system != null and _character_system.has_signal("profile_changed"):
		_character_system.profile_changed.connect(_on_profile_changed)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_character_panel"):
		_panel.visible = not _panel.visible
		_refresh()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _panel != null and _panel.visible


func _on_profile_changed(_snapshot: Dictionary) -> void:
	_refresh()


func _refresh() -> void:
	if _character_system == null or not _character_system.has_method("get_profile_snapshot"):
		return
	var snapshot: Dictionary = _character_system.call("get_profile_snapshot")
	if snapshot.is_empty():
		return
	_name_label.text = str(snapshot.get("display_name", "三河行者"))
	_role_label.text = str(snapshot.get("role_name", "重甲战士"))
	_level_label.text = "等级 " + str(snapshot.get("level", 1))
	_progress_label.text = "经验 %d / %d    铜钱 %d" % [
		int(snapshot.get("experience", 0)),
		int(snapshot.get("experience_to_next_level", 100)),
		int(snapshot.get("gold", 0)),
	]
	_stats_label.text = "生命  %d / %d\n法力  %d / %d\n攻击  %d\n防御  %d\n速度  %d" % [
		int(snapshot.get("current_hp", 0)),
		int(snapshot.get("max_hp", 0)),
		int(snapshot.get("current_mp", 0)),
		int(snapshot.get("max_mp", 0)),
		int(snapshot.get("attack", 0)),
		int(snapshot.get("defense", 0)),
		int(snapshot.get("speed", 0)),
	]
	var portrait_path := str(snapshot.get("portrait_path", DEFAULT_PORTRAIT_PATH))
	_portrait.texture = load(portrait_path) as Texture2D if not portrait_path.is_empty() else null


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "CharacterPanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -320.0
	_panel.offset_right = 320.0
	_panel.offset_top = -250.0
	_panel.offset_bottom = 250.0
	_panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	_panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)

	var heading := Label.new()
	heading.text = "人物"
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48, 1.0))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)

	var hint := Label.new()
	hint.text = "C 关闭"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.62, 0.68, 0.70, 1.0))
	header.add_child(hint)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	_portrait = TextureRect.new()
	_portrait.name = "CharacterPortrait"
	_portrait.custom_minimum_size = Vector2(190.0, 250.0)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture = load(DEFAULT_PORTRAIT_PATH) as Texture2D if not DEFAULT_PORTRAIT_PATH.is_empty() else null
	body.add_child(_portrait)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 7)
	body.add_child(details)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 24)
	_name_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.78, 1.0))
	details.add_child(_name_label)

	_role_label = Label.new()
	_role_label.add_theme_font_size_override("font_size", 17)
	_role_label.add_theme_color_override("font_color", Color(0.76, 0.82, 0.78, 1.0))
	details.add_child(_role_label)

	_level_label = Label.new()
	_level_label.add_theme_font_size_override("font_size", 20)
	_level_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48, 1.0))
	details.add_child(_level_label)

	_progress_label = Label.new()
	_progress_label.add_theme_font_size_override("font_size", 16)
	details.add_child(_progress_label)

	var separator := HSeparator.new()
	details.add_child(separator)

	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 18)
	_stats_label.add_theme_color_override("font_color", Color(0.90, 0.92, 0.86, 1.0))
	details.add_child(_stats_label)


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.065, 0.085, 0.97)
	style.border_color = Color(0.62, 0.48, 0.25, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style
