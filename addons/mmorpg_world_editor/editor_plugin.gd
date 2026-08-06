@tool
extends EditorPlugin

const MENU_ITEM := "MMORPG World Editor"
const DOCK_SCENE := preload("res://addons/mmorpg_world_editor/mmorpg_world_editor_dock.tscn")
const ASSET_PROCESSOR_MENU_ITEM := "Asset Processor"
const ASSET_PROCESSOR_DOCK_SCENE := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_dock.tscn")

var _dock: Control
var _asset_processor_dock: Control

func _enter_tree() -> void:
	add_tool_menu_item(MENU_ITEM, Callable(self, "_on_world_editor_menu_pressed"))
	add_tool_menu_item(ASSET_PROCESSOR_MENU_ITEM, Callable(self, "_on_asset_processor_menu_pressed"))
	_dock = DOCK_SCENE.instantiate() as Control
	_dock.name = "MMORPGWorldEditorDock"
	if _dock.has_method("setup"):
		_dock.setup(self, get_editor_interface(), get_undo_redo())
	add_control_to_dock(DOCK_SLOT_LEFT_UL, _dock)
	_asset_processor_dock = ASSET_PROCESSOR_DOCK_SCENE.instantiate() as Control
	_asset_processor_dock.name = "AssetProcessorDock"
	if _asset_processor_dock.has_method("setup"):
		_asset_processor_dock.setup(self, get_editor_interface(), get_undo_redo())
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _asset_processor_dock)

func _exit_tree() -> void:
	remove_tool_menu_item(MENU_ITEM)
	remove_tool_menu_item(ASSET_PROCESSOR_MENU_ITEM)
	if is_instance_valid(_dock):
		remove_control_from_docks(_dock)
		_dock.queue_free()
	_dock = null
	if is_instance_valid(_asset_processor_dock):
		remove_control_from_docks(_asset_processor_dock)
		_asset_processor_dock.queue_free()
	_asset_processor_dock = null

func _on_world_editor_menu_pressed() -> void:
	if not is_instance_valid(_dock):
		return
	_dock.visible = true
	_dock.set_focus_mode(Control.FOCUS_ALL)
	_dock.set_focus_behavior_recursive(Control.FOCUS_BEHAVIOR_ENABLED)
	_dock.grab_focus()

func _on_asset_processor_menu_pressed() -> void:
	if not is_instance_valid(_asset_processor_dock):
		return
	_asset_processor_dock.visible = true
	_asset_processor_dock.set_focus_mode(Control.FOCUS_ALL)
	_asset_processor_dock.set_focus_behavior_recursive(Control.FOCUS_BEHAVIOR_ENABLED)
	_asset_processor_dock.grab_focus()
