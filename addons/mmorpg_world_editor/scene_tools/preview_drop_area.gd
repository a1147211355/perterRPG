@tool
extends SubViewportContainer

signal asset_dropped(asset_path: String, local_position: Vector2)
signal preview_input(event: InputEvent, local_position: Vector2)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_focus_mode(Control.FOCUS_ALL)
	set_focus_behavior_recursive(Control.FOCUS_BEHAVIOR_ENABLED)

func _can_drop_data(_position: Vector2, data) -> bool:
	return data is Dictionary and str(data.get("type", "")) == "mmorpg_asset"

func _drop_data(position: Vector2, data) -> void:
	if not _can_drop_data(position, data):
		return
	asset_dropped.emit(str(data.get("path", "")), position)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		preview_input.emit(event, get_local_mouse_position())
		accept_event()
