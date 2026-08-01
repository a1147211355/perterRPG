extends CanvasLayer

## Inventory presentation. The runtime system remains the source of truth.

var _inventory_system: Node
var _panel: PanelContainer
var _header_label: Label
var _items_column: VBoxContainer


func _ready() -> void:
	layer = 16
	_inventory_system = get_parent().get_node_or_null("Player/InventorySystem")
	_build_ui()
	_panel.visible = false
	if _inventory_system != null and _inventory_system.has_signal("inventory_changed"):
		_inventory_system.inventory_changed.connect(_on_inventory_changed)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		_panel.visible = not _panel.visible
		_refresh()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _panel != null and _panel.visible


func _on_inventory_changed(_snapshot: Dictionary) -> void:
	_refresh()


func _refresh() -> void:
	if _inventory_system == null or not _inventory_system.has_method("get_inventory_snapshot"):
		return
	var snapshot: Dictionary = _inventory_system.call("get_inventory_snapshot")
	_header_label.text = "背包  %d / %d 格" % [
		int(snapshot.get("used_slots", 0)),
		int(snapshot.get("capacity", 0)),
	]
	for child in _items_column.get_children():
		child.free()
	var items: Array = snapshot.get("items", [])
	if items.is_empty():
		var empty_label := Label.new()
		empty_label.text = "背包是空的。"
		empty_label.add_theme_font_size_override("font_size", 18)
		_items_column.add_child(empty_label)
		return
	for item_variant in items:
		if typeof(item_variant) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variant
		var row := Label.new()
		row.text = "%s ×%d  [%s]\n%s" % [
			str(item.get("display_name", "物品")),
			int(item.get("quantity", 0)),
			str(item.get("category", "")),
			str(item.get("description", "")),
		]
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_font_size_override("font_size", 18)
		row.add_theme_color_override("font_color", Color(0.90, 0.92, 0.86, 1.0))
		_items_column.add_child(row)


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "InventoryPanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -330.0
	_panel.offset_right = 330.0
	_panel.offset_top = -230.0
	_panel.offset_bottom = 230.0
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

	_header_label = Label.new()
	_header_label.text = "背包"
	_header_label.add_theme_font_size_override("font_size", 26)
	_header_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48, 1.0))
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_header_label)

	var hint := Label.new()
	hint.text = "B 关闭"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.62, 0.68, 0.70, 1.0))
	header.add_child(hint)

	var separator := HSeparator.new()
	column.add_child(separator)

	_items_column = VBoxContainer.new()
	_items_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_items_column.add_theme_constant_override("separation", 12)
	column.add_child(_items_column)


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.065, 0.085, 0.97)
	style.border_color = Color(0.42, 0.56, 0.46, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	return style
