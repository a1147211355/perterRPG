@tool
extends EditorPlugin

const MENU_ITEM := "MMORPG World Editor"
const DOCK_SCENE := preload("res://addons/mmorpg_world_editor/mmorpg_world_editor_dock.tscn")

var _dock: Control

func _enter_tree() -> void:
	add_tool_menu_item(MENU_ITEM, Callable(self, "_on_world_editor_menu_pressed"))
	_dock = DOCK_SCENE.instantiate() as Control
	_dock.name = "MMORPGWorldEditorDock"
	if _dock.has_method("setup"):
		_dock.setup(self, get_editor_interface(), get_undo_redo())
	add_control_to_dock(DOCK_SLOT_LEFT_UL, _dock)

func _exit_tree() -> void:
	remove_tool_menu_item(MENU_ITEM)
	if is_instance_valid(_dock):
		remove_control_from_docks(_dock)
		_dock.queue_free()
	_dock = null

func _on_world_editor_menu_pressed() -> void:
	if not is_instance_valid(_dock):
		return
	_dock.visible = true
	_dock.set_focus_mode(Control.FOCUS_ALL)
	_dock.set_focus_behavior_recursive(Control.FOCUS_BEHAVIOR_ENABLED)
	_dock.grab_focus()
