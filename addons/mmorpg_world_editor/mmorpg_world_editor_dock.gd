@tool
extends VBoxContainer

const EDITOR_VERSION := "0.8.0"
const PRIMARY_ASSET_ROOT := "res://Assets"
# ASSET_DIRECTORY_STANDARD v1.0：源 GLB 位于 Assets_RAW/Source_GLB/<category>/（.gdignore 保护，
# Godot 不导入，不可作为预览加载源）；Dock 资产浏览/缩略图使用正式 GameReady 输出 Assets_Game/。
const PROJECT_ASSET_ROOT := "res://Assets_Game"
const DOCK_UTILS_SCRIPT := preload("res://addons/mmorpg_world_editor/mmorpg_world_editor_dock_utils.gd")
const ASSET_LIST_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_browser/asset_browser_list.gd")
const DROP_AREA_SCRIPT := preload("res://addons/mmorpg_world_editor/scene_tools/preview_drop_area.gd")
const WORLD_DATA_STORE_SCRIPT := preload("res://addons/mmorpg_world_editor/save_system/world_data_store.gd")
const WORLD_GENERATOR_SCRIPT := preload("res://addons/mmorpg_world_editor/generator/world_generator.gd")
const WORLD_MAP_MANAGER_SCRIPT := preload("res://addons/mmorpg_world_editor/world_map/world_map_manager.gd")
const VEGETATION_PAINTER_SCRIPT := preload("res://addons/mmorpg_world_editor/vegetation/vegetation_painter.gd")
const WORLD_EDITOR_PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/pipeline/world_editor_pipeline.gd")
const ASSET_IMPORT_PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_import/asset_import_pipeline.gd")
const TERRAIN_DATA_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_data.gd")
const TERRAIN_BRUSH_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_brush_engine.gd")
const TERRAIN_LANDFORM_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_landform_generator.gd")
const TERRAIN_MESH_BUILDER_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_mesh_builder.gd")
const TERRAIN_WATER_TOOLS_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_water_tools.gd")
const WORLD_DESIGN_SCHEMA_SCRIPT := preload("res://addons/mmorpg_world_editor/rules/world_design_schema.gd")

var _plugin: EditorPlugin
var _editor_interface: EditorInterface
var _selection: EditorSelection
var _undo_redo: EditorUndoRedoManager
var _world_data_store: RefCounted
var _world_generator: RefCounted
var _world_map_manager: RefCounted
var _vegetation_painter: RefCounted
var _world_editor_pipeline: RefCounted
var _asset_import_pipeline: RefCounted
var _terrain_brush: RefCounted
var _terrain_landform_generator: RefCounted
var _terrain_mesh_builder: RefCounted
var _terrain_water_tools: RefCounted

var _asset_records: Array[Dictionary] = []
var _asset_by_path: Dictionary = {}
var _thumbnail_cache: Dictionary = {}
var _category_filter := ""
var _selected_asset_record: Dictionary = {}
var _selected_preview_node: Node3D

var _asset_root_edit: LineEdit
var _asset_search_edit: LineEdit
var _asset_count_label: Label
var _asset_pipeline_status: Label
var _asset_tree: Tree
var _asset_list: ItemList
var _preview_viewport: SubViewport
var _preview_drop_area: Control
var _preview_camera: Camera3D
var _preview_mode: OptionButton
var _preview_status: Label
var _current_section: VBoxContainer
var _viewport_tabs: TabContainer
var _property_status: Label
var _placed_object_list: ItemList
var _scene_search_edit: LineEdit
var _scene_tree: Tree
var _tool_mode_label: Label
var _grid_snap_check: CheckBox
var _grid_snap_option: OptionButton
var _grid_visible_check: CheckBox
var _view_mode_option: OptionButton
var _editor_summary_label: Label
var _tool_mode := "move"
var _is_transform_dragging := false
var _drag_start_position := Vector3.ZERO
var _drag_start_rotation := Vector3.ZERO
var _drag_start_scale := Vector3.ONE
var _transform_fields_updating := false
var _last_placed_count := -1

var _preview_world_root: Node3D
var _asset_preview_root: Node3D
var _placed_preview_root: Node3D
var _asset_name_field: LineEdit
var _category_field: LineEdit
var _metadata_type_edit: LineEdit
var _metadata_category_edit: LineEdit
var _metadata_style_edit: LineEdit
var _metadata_tags_edit: LineEdit
var _metadata_zone_edit: LineEdit
var _metadata_placement_edit: LineEdit
var _metadata_review_status: Label
var _position_fields: Array[LineEdit] = []
var _rotation_fields: Array[LineEdit] = []
var _scale_fields: Array[LineEdit] = []
var _map_name_edit: LineEdit
var _scene_path_edit: LineEdit
var _json_path_edit: LineEdit
var _generator_type_option: OptionButton
var _generator_size_spin: SpinBox
var _generator_building_spin: SpinBox
var _generator_tree_density_spin: SpinBox
var _generator_seed_spin: SpinBox
var _chunk_x_spin: SpinBox
var _chunk_z_spin: SpinBox
var _chunk_list: ItemList
var _chunk_status: Label
var _selected_chunk_key := ""
var _vegetation_asset_option: OptionButton
var _vegetation_density_spin: SpinBox
var _vegetation_max_spin: SpinBox
var _vegetation_seed_spin: SpinBox
var _vegetation_scale_variation_spin: SpinBox
var _vegetation_rotation_check: CheckBox
var _vegetation_scale_check: CheckBox
var _vegetation_status: Label
var _terrain_resolution_spin: SpinBox
var _terrain_brush_option: OptionButton
var _terrain_brush_radius_spin: SpinBox
var _terrain_brush_strength_spin: SpinBox
var _terrain_material_layer_spin: SpinBox
var _terrain_material_amount_spin: SpinBox
var _terrain_material_mode_option: OptionButton
var _terrain_status: Label
var _terrain_mouse_check: CheckBox
var _terrain_data: Dictionary = {}
var _terrain_mesh_node: MeshInstance3D
var _rule_json_path_edit: LineEdit
var _ai_design_path_edit: LineEdit
var _world_design_status: Label
var _design_json_path_edit: LineEdit

var _preview_grid: MeshInstance3D
var _preview_axes: MeshInstance3D
var _selection_marker: MeshInstance3D
var _preview_camera_target := Vector3.ZERO
var _preview_camera_distance := 16.0
var _preview_camera_yaw := 45.0
var _preview_camera_pitch := 38.0
var _preview_camera_initialized := false
var _preview_camera_orthographic := false
var _camera_navigation_mode := ""
var _camera_last_mouse := Vector2.ZERO
var _is_dirty := false

func setup(plugin: EditorPlugin, editor_interface: EditorInterface, undo_redo: EditorUndoRedoManager) -> void:
	_plugin = plugin
	_editor_interface = editor_interface
	_undo_redo = undo_redo
	_world_data_store = WORLD_DATA_STORE_SCRIPT.new()
	_world_generator = WORLD_GENERATOR_SCRIPT.new()
	_world_map_manager = WORLD_MAP_MANAGER_SCRIPT.new()
	_vegetation_painter = VEGETATION_PAINTER_SCRIPT.new()
	_world_editor_pipeline = WORLD_EDITOR_PIPELINE_SCRIPT.new()
	_asset_import_pipeline = ASSET_IMPORT_PIPELINE_SCRIPT.new()
	_terrain_brush = TERRAIN_BRUSH_SCRIPT.new()
	_terrain_landform_generator = TERRAIN_LANDFORM_SCRIPT.new()
	_terrain_mesh_builder = TERRAIN_MESH_BUILDER_SCRIPT.new()
	_terrain_water_tools = TERRAIN_WATER_TOOLS_SCRIPT.new()
	if is_instance_valid(_editor_interface):
		_selection = _editor_interface.get_selection()
		if not _selection.selection_changed.is_connected(_on_editor_selection_changed):
			_selection.selection_changed.connect(_on_editor_selection_changed)

func _ready() -> void:
	if not Engine.is_editor_hint():
		return
	set_focus_mode(Control.FOCUS_ALL)
	set_focus_behavior_recursive(Control.FOCUS_BEHAVIOR_ENABLED)
	_build_panel()
	_build_preview_world()
	_on_editor_selection_changed()
	call_deferred("_scan_assets")

func _process(_delta: float) -> void:
	if not Engine.is_editor_hint() or not is_instance_valid(_placed_preview_root):
		return
	var current_count := _placed_preview_root.get_child_count()
	if current_count != _last_placed_count:
		_refresh_placed_object_list()
		_sync_chunk_state_from_preview()
	if _selected_preview_node != null and is_instance_valid(_selected_preview_node) and _selected_preview_node.get_parent() != _placed_preview_root:
		_selected_preview_node = null
		_clear_property_panel()

func _exit_tree() -> void:
	if is_instance_valid(_selection) and _selection.selection_changed.is_connected(_on_editor_selection_changed):
		_selection.selection_changed.disconnect(_on_editor_selection_changed)


# ==== 分区 1：UI 构建（面板/工具栏/浏览器/视口/属性） ====
func _build_panel() -> void:
	custom_minimum_size = Vector2(900, 560)
	add_theme_constant_override("separation", 6)

	var header := HBoxContainer.new()
	add_child(header)
	var title := Label.new()
	title.text = "MMORPG World Editor"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var version := Label.new()
	version.text = "Asset Browser %s" % EDITOR_VERSION
	version.modulate = Color(0.65, 0.72, 0.82)
	header.add_child(version)

	var description := Label.new()
	description.text = "工作流升级：场景编辑、资源浏览、规则生成、Chunk 与植被分区协同。"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.modulate = Color(0.72, 0.78, 0.86)
	add_child(description)

	add_child(_build_editor_toolbar())

	var columns := HSplitContainer.new()
	columns.name = "EditorColumns"
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(columns)

	var asset_panel := _build_asset_browser_panel()
	asset_panel.name = "AssetBrowser"
	asset_panel.custom_minimum_size.x = 260
	columns.add_child(asset_panel)

	var viewport_panel := _build_viewport_panel()
	viewport_panel.name = "WorldViewport"
	viewport_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(viewport_panel)

	var property_panel := _build_property_panel()
	property_panel.name = "SelectionInspector"
	property_panel.custom_minimum_size.x = 230
	columns.add_child(property_panel)

func _undo_editor_action() -> void:
	if is_instance_valid(_undo_redo) and is_instance_valid(_placed_preview_root):
		var history_id := _undo_redo.get_object_history_id(_placed_preview_root)
		var history := _undo_redo.get_history_undo_redo(history_id)
		if is_instance_valid(history):
			history.undo()
		_refresh_placed_object_list()
		_update_placed_preview_camera()
		_status("已撤销上一步编辑。")

func _redo_editor_action() -> void:
	if is_instance_valid(_undo_redo) and is_instance_valid(_placed_preview_root):
		var history_id := _undo_redo.get_object_history_id(_placed_preview_root)
		var history := _undo_redo.get_history_undo_redo(history_id)
		if is_instance_valid(history):
			history.redo()
		_refresh_placed_object_list()
		_update_placed_preview_camera()
		_status("已重做上一步编辑。")

func _validate_current_world() -> void:
	if not is_instance_valid(_placed_preview_root):
		_status("预览场景尚未准备好。", true)
		return
	_sync_chunk_state_from_preview()
	if is_instance_valid(_world_editor_pipeline):
		var pipeline_result: Dictionary = _world_editor_pipeline.build_world_data(
			_safe_map_name(_map_name_edit.text) if is_instance_valid(_map_name_edit) else "preview_map",
			_terrain_data,
		_collect_preview_objects()
		)
		if not bool(pipeline_result.get("ok", false)):
			_status("WorldData 组装失败：%d 个问题。" % pipeline_result.get("errors", []).size(), true)
			return
		var validation: Dictionary = _world_editor_pipeline.validate_world_data(pipeline_result["data"], {"budgets": {"max_objects": 10000}})
		var error_count := int(validation.get("counts", {}).get("errors", validation.get("errors", []).size()))
		var warning_count := int(validation.get("counts", {}).get("warnings", validation.get("warnings", []).size()))
		if error_count == 0:
			_status("验证通过：%d 个对象，%d 条提示。" % [int(validation.get("counts", {}).get("objects", 0)), warning_count])
		else:
			_status("验证发现 %d 个错误，%d 条提示；请查看验证报告数据。" % [error_count, warning_count], true)
		return
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var objects := _collect_preview_objects()
	for child in _placed_preview_root.get_children():
		var node := child as Node3D
		if node == null:
			continue
		var object_kind := str(node.get_meta("object_kind", "asset"))
		var asset_path := str(node.get_meta("asset_path", ""))
		if object_kind == "asset" and (asset_path == "" or not ResourceLoader.exists(asset_path, "PackedScene")):
			errors.append("资产引用无效：%s" % node.name)
		if not _is_valid_vector3(node.position) or not _is_valid_vector3(node.rotation_degrees) or not _is_valid_vector3(node.scale):
			errors.append("变换数值无效：%s" % node.name)
		if str(node.get_meta("chunk_key", "")) == "":
			warnings.append("对象未划分 Chunk：%s" % node.name)
		if object_kind == "vegetation_multimesh" and int(node.get_meta("instance_count", 0)) > 10000:
			errors.append("植被实例超过 10000：%s" % node.name)
	if objects.is_empty():
		warnings.append("当前场景没有可保存对象")
	if errors.is_empty():
		var message := "验证通过：%d 个对象" % objects.size()
		if not warnings.is_empty():
			message += "；%d 条提示" % warnings.size()
		_status(message)
	else:
		_status("验证发现 %d 个错误，%d 条提示。" % [errors.size(), warnings.size()], true)

func _is_valid_vector3(value: Vector3) -> bool:
	return WorldEditorDockUtils.is_valid_vector3(value)

func _mark_dirty() -> void:
	_is_dirty = true
	_update_editor_summary()

func _mark_clean() -> void:
	_is_dirty = false
	_update_editor_summary()

func _update_editor_summary() -> void:
	if not is_instance_valid(_editor_summary_label):
		return
	var object_count := _placed_preview_root.get_child_count() if is_instance_valid(_placed_preview_root) else 0
	var map_name := _map_name_edit.text if is_instance_valid(_map_name_edit) else "preview_map"
	var chunk_key := _get_selected_chunk_key()
	if chunk_key == "":
		chunk_key = "未划分"
	var tool_name := {"move": "移动", "rotate": "旋转", "scale": "缩放"}.get(_tool_mode, _tool_mode)
	_editor_summary_label.text = "%s%s  ·  对象 %d  ·  Chunk %s  ·  %s" % [
		"* " if _is_dirty else "",
		map_name,
		object_count,
		chunk_key,
		tool_name
	]

func _build_editor_toolbar() -> HBoxContainer:
	var toolbar := HBoxContainer.new()
	toolbar.name = "EditorToolbar"
	toolbar.add_theme_constant_override("separation", 4)

	var undo_button := Button.new()
	undo_button.text = "撤销"
	undo_button.tooltip_text = "撤销上一次编辑操作"
	undo_button.pressed.connect(_undo_editor_action)
	toolbar.add_child(undo_button)
	var redo_button := Button.new()
	redo_button.text = "重做"
	redo_button.tooltip_text = "重做上一次编辑操作"
	redo_button.pressed.connect(_redo_editor_action)
	toolbar.add_child(redo_button)

	var save_button := Button.new()
	save_button.text = "保存"
	save_button.tooltip_text = "同时保存 Godot 场景和 WorldData JSON"
	save_button.pressed.connect(_save_current_world)
	toolbar.add_child(save_button)
	var validate_button := Button.new()
	validate_button.text = "验证"
	validate_button.tooltip_text = "检查当前预览场景的资产引用、变换和 Chunk 数据"
	validate_button.pressed.connect(_validate_current_world)
	toolbar.add_child(validate_button)

	var separator := VSeparator.new()
	toolbar.add_child(separator)
	var focus_button := Button.new()
	focus_button.text = "聚焦全部"
	focus_button.tooltip_text = "Home：将视口聚焦到当前场景全部对象"
	focus_button.pressed.connect(_frame_all_preview)
	toolbar.add_child(focus_button)
	var focus_selected_button := Button.new()
	focus_selected_button.text = "聚焦选中"
	focus_selected_button.tooltip_text = "F：将视口聚焦到当前对象"
	focus_selected_button.pressed.connect(_frame_selected_preview)
	toolbar.add_child(focus_selected_button)

	var view_label := Label.new()
	view_label.text = "视图"
	view_label.modulate = Color(0.7, 0.76, 0.84)
	toolbar.add_child(view_label)
	_view_mode_option = OptionButton.new()
	_view_mode_option.add_item("透视")
	_view_mode_option.add_item("顶视（正交）")
	_view_mode_option.selected = 0
	_view_mode_option.tooltip_text = "透视和正交顶视切换"
	_view_mode_option.item_selected.connect(_on_view_mode_selected)
	toolbar.add_child(_view_mode_option)

	_editor_summary_label = Label.new()
	_editor_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_editor_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_editor_summary_label.modulate = Color(0.65, 0.73, 0.82)
	toolbar.add_child(_editor_summary_label)
	return toolbar

func _build_asset_browser_panel() -> VBoxContainer:
	var panel := VBoxContainer.new()
	var title := Label.new()
	title.text = "资源浏览器"
	title.add_theme_font_size_override("font_size", 15)
	panel.add_child(title)

	var root_row := HBoxContainer.new()
	panel.add_child(root_row)
	_asset_root_edit = LineEdit.new()
	_asset_root_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_asset_root_edit.text = _default_asset_root()
	_asset_root_edit.tooltip_text = "优先扫描 res://Assets/；当前项目没有该目录时使用 res://Assets_RAW/Source_GLB/。"
	root_row.add_child(_asset_root_edit)
	var scan_button := Button.new()
	scan_button.text = "扫描并分析"
	scan_button.tooltip_text = "扫描 GLB/GLTF/TSCN，更新模型分析、Metadata 和 Asset Database。"
	scan_button.pressed.connect(_scan_assets)
	root_row.add_child(scan_button)
	var classify_button := Button.new()
	classify_button.text = "AI分类选中"
	classify_button.tooltip_text = "生成待人工确认的分类建议，不会直接确认 Metadata。"
	classify_button.pressed.connect(_classify_selected_asset)
	root_row.add_child(classify_button)

	var search_row := HBoxContainer.new()
	panel.add_child(search_row)
	_asset_search_edit = LineEdit.new()
	_asset_search_edit.name = "AssetSearch"
	_asset_search_edit.placeholder_text = "搜索名称、资源 ID 或路径…"
	_asset_search_edit.clear_button_enabled = true
	_asset_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_asset_search_edit.text_changed.connect(_on_asset_search_changed)
	search_row.add_child(_asset_search_edit)
	_asset_count_label = Label.new()
	_asset_count_label.text = "0 个资源"
	_asset_count_label.modulate = Color(0.65, 0.72, 0.8)
	search_row.add_child(_asset_count_label)

	_asset_pipeline_status = Label.new()
	_asset_pipeline_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_asset_pipeline_status.modulate = Color(0.72, 0.78, 0.86)
	_asset_pipeline_status.text = "导入管线尚未运行。"
	panel.add_child(_asset_pipeline_status)

	_asset_tree = Tree.new()
	_asset_tree.name = "AssetCategoryTree"
	_asset_tree.hide_root = true
	_asset_tree.custom_minimum_size.y = 132
	_asset_tree.item_selected.connect(_on_asset_category_selected)
	panel.add_child(_asset_tree)

	_asset_list = ASSET_LIST_SCRIPT.new() as ItemList
	_asset_list.name = "AssetList"
	_asset_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_asset_list.fixed_icon_size = Vector2i(72, 54)
	_asset_list.icon_mode = ItemList.ICON_MODE_TOP
	_asset_list.max_text_lines = 2
	_asset_list.item_selected.connect(_on_asset_selected)
	panel.add_child(_asset_list)

	var footer := Label.new()
	footer.text = "拖动资源到中间 3D 预览区域即可实例化。"
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.modulate = Color(0.68, 0.74, 0.82)
	panel.add_child(footer)
	return panel

func _build_viewport_panel() -> VBoxContainer:
	var panel := VBoxContainer.new()
	var title := Label.new()
	title.text = "地图预览"
	title.add_theme_font_size_override("font_size", 15)
	panel.add_child(title)

	# 语义化分组：每个功能分区一个 tab（ScrollContainer 内垂直滚动），
	# 替代旧的固定索引重组（加控件即偏移，导致界面错乱且无法滚动）
	var tabs := TabContainer.new()
	tabs.name = "WorldEditorWorkspaces"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(tabs)
	_viewport_tabs = tabs
	_begin_section(tabs, "场景编辑")

	_preview_drop_area = DROP_AREA_SCRIPT.new() as Control
	_preview_drop_area.name = "Native3DViewportDropArea"
	_preview_drop_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_drop_area.custom_minimum_size = Vector2(440, 330)
	_preview_drop_area.asset_dropped.connect(_on_asset_dropped)
	_preview_drop_area.preview_input.connect(_on_preview_input)
	_preview_viewport = SubViewport.new()
	_preview_viewport.name = "Native3DViewport"
	_preview_viewport.size = Vector2i(720, 480)
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_preview_viewport.transparent_bg = false
	_preview_drop_area.add_child(_preview_viewport)
	_current_section.add_child(_preview_drop_area)

	var object_title := Label.new()
	object_title.text = "预览场景对象"
	_current_section.add_child(object_title)
	_placed_object_list = ItemList.new()
	_placed_object_list.name = "PlacedObjectList"
	_placed_object_list.custom_minimum_size.y = 0
	_placed_object_list.item_selected.connect(_on_placed_object_selected)
	_current_section.add_child(_placed_object_list)

	var mode_row := HBoxContainer.new()
	_current_section.add_child(mode_row)
	var mode_label := Label.new()
	mode_label.text = "显示"
	mode_row.add_child(mode_label)
	_preview_mode = OptionButton.new()
	_preview_mode.add_item("选中资产预览")
	_preview_mode.add_item("当前场景预览")
	_preview_mode.selected = 0
	_preview_mode.item_selected.connect(_on_preview_mode_changed)
	mode_row.add_child(_preview_mode)

	var tool_row := HBoxContainer.new()
	_current_section.add_child(tool_row)
	var tool_label := Label.new()
	tool_label.text = "工具"
	tool_row.add_child(tool_label)
	var move_button := Button.new()
	move_button.text = "W 移动"
	move_button.pressed.connect(func() -> void: _set_tool_mode("move"))
	tool_row.add_child(move_button)
	var rotate_button := Button.new()
	rotate_button.text = "E 旋转"
	rotate_button.pressed.connect(func() -> void: _set_tool_mode("rotate"))
	tool_row.add_child(rotate_button)
	var scale_button := Button.new()
	scale_button.text = "R 缩放"
	scale_button.pressed.connect(func() -> void: _set_tool_mode("scale"))
	tool_row.add_child(scale_button)
	_tool_mode_label = Label.new()
	_tool_mode_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_row.add_child(_tool_mode_label)

	var snap_row := HBoxContainer.new()
	_current_section.add_child(snap_row)
	_grid_snap_check = CheckBox.new()
	_grid_snap_check.text = "Grid Snap"
	_grid_snap_check.button_pressed = true
	snap_row.add_child(_grid_snap_check)
	_grid_snap_option = OptionButton.new()
	_grid_snap_option.add_item("0.5m")
	_grid_snap_option.add_item("1m")
	_grid_snap_option.add_item("5m")
	_grid_snap_option.selected = 0
	_grid_snap_option.tooltip_text = "移动工具的网格吸附间距"
	snap_row.add_child(_grid_snap_option)
	_grid_visible_check = CheckBox.new()
	_grid_visible_check.text = "显示网格"
	_grid_visible_check.button_pressed = true
	_grid_visible_check.toggled.connect(_on_grid_visibility_toggled)
	snap_row.add_child(_grid_visible_check)
	var duplicate_button := Button.new()
	duplicate_button.text = "Ctrl+D 复制"
	duplicate_button.pressed.connect(_duplicate_selected_preview)
	snap_row.add_child(duplicate_button)
	var delete_button := Button.new()
	delete_button.text = "Delete 删除"
	delete_button.pressed.connect(_delete_selected_preview)
	snap_row.add_child(delete_button)

	_preview_status = Label.new()
	_preview_status.text = "原生 SubViewport 已准备。"
	_preview_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_status.modulate = Color(0.72, 0.78, 0.86)
	_current_section.add_child(_preview_status)

	_begin_section(tabs, "地图保存")
	var save_separator := HSeparator.new()
	_current_section.add_child(save_separator)
	var save_title := Label.new()
	save_title.text = "地图保存（第四阶段）"
	save_title.add_theme_font_size_override("font_size", 14)
	_current_section.add_child(save_title)
	var save_hint := Label.new()
	save_hint.text = "保存为独立 Godot 场景，并同步写入 WorldData JSON。"
	save_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_hint.modulate = Color(0.68, 0.74, 0.82)
	_current_section.add_child(save_hint)

	var map_name_row := HBoxContainer.new()
	_current_section.add_child(map_name_row)
	var map_name_label := Label.new()
	map_name_label.text = "地图名"
	map_name_row.add_child(map_name_label)
	_map_name_edit = LineEdit.new()
	_map_name_edit.text = "preview_map"
	_map_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_name_edit.text_submitted.connect(_on_map_name_changed)
	_map_name_edit.focus_exited.connect(_on_map_name_focus_exited)
	map_name_row.add_child(_map_name_edit)

	var scene_path_row := HBoxContainer.new()
	_current_section.add_child(scene_path_row)
	var scene_path_label := Label.new()
	scene_path_label.text = "场景"
	scene_path_row.add_child(scene_path_label)
	_scene_path_edit = LineEdit.new()
	_scene_path_edit.text = "res://scenes/generated/validation/preview_map.tscn"
	_scene_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene_path_row.add_child(_scene_path_edit)

	var json_path_row := HBoxContainer.new()
	_current_section.add_child(json_path_row)
	var json_path_label := Label.new()
	json_path_label.text = "JSON"
	json_path_row.add_child(json_path_label)
	_json_path_edit = LineEdit.new()
	_json_path_edit.text = "res://WorldData/preview_map.json"
	_json_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	json_path_row.add_child(_json_path_edit)

	var save_action_row := HBoxContainer.new()
	_current_section.add_child(save_action_row)
	var save_button := Button.new()
	save_button.text = "保存场景 + JSON"
	save_button.pressed.connect(_save_current_world)
	save_action_row.add_child(save_button)
	var load_button := Button.new()
	load_button.text = "从 JSON 重建"
	load_button.pressed.connect(_load_world_from_json)
	save_action_row.add_child(load_button)
	var open_button := Button.new()
	open_button.text = "打开保存场景"
	open_button.pressed.connect(_open_saved_world_scene)
	save_action_row.add_child(open_button)

	_begin_section(tabs, "生成器")
	var generator_separator := HSeparator.new()
	_current_section.add_child(generator_separator)
	var generator_title := Label.new()
	generator_title.text = "程序化生成（第五阶段）"
	generator_title.add_theme_font_size_override("font_size", 14)
	_current_section.add_child(generator_title)
	var generator_hint := Label.new()
	generator_hint.text = "按规则生成道路、建筑、树木、装饰和 NPC 出生点；生成后仍可继续手工编辑。"
	generator_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	generator_hint.modulate = Color(0.68, 0.74, 0.82)
	_current_section.add_child(generator_hint)

	var generator_type_row := HBoxContainer.new()
	_current_section.add_child(generator_type_row)
	var generator_type_label := Label.new()
	generator_type_label.text = "地图类型"
	generator_type_row.add_child(generator_type_label)
	_generator_type_option = OptionButton.new()
	for map_type in ["Chinese Village", "Forest", "Mountain", "City"]:
		_generator_type_option.add_item(map_type)
	_generator_type_option.selected = 0
	_generator_type_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	generator_type_row.add_child(_generator_type_option)

	var generator_size_row := HBoxContainer.new()
	_current_section.add_child(generator_size_row)
	var generator_size_label := Label.new()
	generator_size_label.text = "地图大小"
	generator_size_row.add_child(generator_size_label)
	_generator_size_spin = _create_generator_spin(256.0, 16.0, 4096.0, 16.0, "m")
	generator_size_row.add_child(_generator_size_spin)

	var generator_building_row := HBoxContainer.new()
	_current_section.add_child(generator_building_row)
	var generator_building_label := Label.new()
	generator_building_label.text = "建筑数量"
	generator_building_row.add_child(generator_building_label)
	_generator_building_spin = _create_generator_spin(20.0, 0.0, 2000.0, 1.0, "")
	generator_building_row.add_child(_generator_building_spin)

	var generator_density_row := HBoxContainer.new()
	_current_section.add_child(generator_density_row)
	var generator_density_label := Label.new()
	generator_density_label.text = "树木密度"
	generator_density_row.add_child(generator_density_label)
	_generator_tree_density_spin = _create_generator_spin(50.0, 0.0, 100.0, 5.0, "%")
	generator_density_row.add_child(_generator_tree_density_spin)

	var generator_seed_row := HBoxContainer.new()
	_current_section.add_child(generator_seed_row)
	var generator_seed_label := Label.new()
	generator_seed_label.text = "随机种子"
	generator_seed_row.add_child(generator_seed_label)
	_generator_seed_spin = _create_generator_spin(20260730.0, 1.0, 2147483647.0, 1.0, "")
	generator_seed_row.add_child(_generator_seed_spin)

	var generator_design_row := HBoxContainer.new()
	_current_section.add_child(generator_design_row)
	var generator_design_label := Label.new()
	generator_design_label.text = "设计JSON"
	generator_design_row.add_child(generator_design_label)
	_design_json_path_edit = LineEdit.new()
	_design_json_path_edit.text = "res://data/world_editor/maps/map.chapter01.sanhe_market.design.json"
	_design_json_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	generator_design_row.add_child(_design_json_path_edit)
	var generate_design_button := Button.new()
	generate_design_button.text = "按设计生成"
	generate_design_button.pressed.connect(_generate_world_from_design)
	generator_design_row.add_child(generate_design_button)

	var generator_action_row := HBoxContainer.new()
	_current_section.add_child(generator_action_row)
	var generate_button := Button.new()
	generate_button.text = "生成地图"
	generate_button.pressed.connect(_generate_world_from_rules)
	generator_action_row.add_child(generate_button)

	_begin_section(tabs, "地形")
	var terrain_separator := HSeparator.new()
	_current_section.add_child(terrain_separator)
	var terrain_title := Label.new()
	terrain_title.text = "Terrain 地形（数据原型）"
	terrain_title.add_theme_font_size_override("font_size", 14)
	_current_section.add_child(terrain_title)
	var terrain_hint := Label.new()
	terrain_hint.text = "可创建高度场、生成确定性地貌、应用高度/材质笔刷并在预览中显示；碰撞、导航和连续鼠标笔刷仍需运行时整合。"
	terrain_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	terrain_hint.modulate = Color(0.68, 0.74, 0.82)
	_current_section.add_child(terrain_hint)

	var terrain_resolution_row := HBoxContainer.new()
	_current_section.add_child(terrain_resolution_row)
	var terrain_resolution_label := Label.new()
	terrain_resolution_label.text = "分辨率"
	terrain_resolution_row.add_child(terrain_resolution_label)
	_terrain_resolution_spin = _create_generator_spin(33.0, 9.0, 257.0, 8.0, "×")
	terrain_resolution_row.add_child(_terrain_resolution_spin)
	var terrain_create_button := Button.new()
	terrain_create_button.text = "创建/重建"
	terrain_create_button.pressed.connect(_create_preview_terrain)
	terrain_resolution_row.add_child(terrain_create_button)

	var terrain_brush_row := HBoxContainer.new()
	_current_section.add_child(terrain_brush_row)
	var terrain_brush_label := Label.new()
	terrain_brush_label.text = "高度笔刷"
	terrain_brush_row.add_child(terrain_brush_label)
	_terrain_brush_option = OptionButton.new()
	for brush_name in ["raise", "lower", "flatten", "smooth", "terrace"]:
		_terrain_brush_option.add_item(brush_name)
	_terrain_brush_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terrain_brush_row.add_child(_terrain_brush_option)
	_terrain_brush_radius_spin = _create_generator_spin(8.0, 1.0, 128.0, 1.0, "m")
	terrain_brush_row.add_child(_terrain_brush_radius_spin)
	_terrain_brush_strength_spin = _create_generator_spin(1.0, -20.0, 20.0, 0.25, "m")
	terrain_brush_row.add_child(_terrain_brush_strength_spin)
	var terrain_brush_button := Button.new()
	terrain_brush_button.text = "刷中心"
	terrain_brush_button.pressed.connect(_apply_terrain_height_brush)
	terrain_brush_row.add_child(terrain_brush_button)

	var terrain_material_row := HBoxContainer.new()
	_current_section.add_child(terrain_material_row)
	var terrain_material_label := Label.new()
	terrain_material_label.text = "材质"
	terrain_material_row.add_child(terrain_material_label)
	_terrain_material_layer_spin = _create_generator_spin(0.0, 0.0, 3.0, 1.0, "层")
	terrain_material_row.add_child(_terrain_material_layer_spin)
	_terrain_material_amount_spin = _create_generator_spin(0.75, 0.0, 1.0, 0.05, "")
	terrain_material_row.add_child(_terrain_material_amount_spin)
	_terrain_material_mode_option = OptionButton.new()
	for material_mode in ["paint", "erase", "replace"]:
		_terrain_material_mode_option.add_item(material_mode)
	terrain_material_row.add_child(_terrain_material_mode_option)
	var terrain_material_button := Button.new()
	terrain_material_button.text = "刷材质"
	terrain_material_button.pressed.connect(_apply_terrain_material_brush)
	terrain_material_row.add_child(terrain_material_button)

	var terrain_action_row := HBoxContainer.new()
	_current_section.add_child(terrain_action_row)
	var terrain_landform_button := Button.new()
	terrain_landform_button.text = "按种子生成地貌"
	terrain_landform_button.pressed.connect(_generate_preview_landform)
	terrain_action_row.add_child(terrain_landform_button)
	var terrain_river_button := Button.new()
	terrain_river_button.text = "添加中心河流"
	terrain_river_button.pressed.connect(_add_preview_river)
	terrain_action_row.add_child(terrain_river_button)
	_terrain_mouse_check = CheckBox.new()
	_terrain_mouse_check.text = "视口连续高度笔刷"
	_terrain_mouse_check.tooltip_text = "开启后在 Terrain 预览上按住鼠标左键连续刷高度；关闭时保持对象选择/变换。"
	terrain_action_row.add_child(_terrain_mouse_check)
	_terrain_status = Label.new()
	_terrain_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_terrain_status.modulate = Color(0.72, 0.78, 0.86)
	_current_section.add_child(_terrain_status)

	_begin_section(tabs, "规则集")
	var world_design_separator := HSeparator.new()
	_current_section.add_child(world_design_separator)
	var world_design_title := Label.new()
	world_design_title.text = "Rule Set / AI World Designer"
	world_design_title.add_theme_font_size_override("font_size", 14)
	_current_section.add_child(world_design_title)
	var world_design_hint := Label.new()
	world_design_hint.text = "导入本地 JSON 后只生成预览计划；脚本字段、缺失引用和未确认方案会被拦截。"
	world_design_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	world_design_hint.modulate = Color(0.68, 0.74, 0.82)
	_current_section.add_child(world_design_hint)
	var rule_path_row := HBoxContainer.new()
	_current_section.add_child(rule_path_row)
	var rule_path_label := Label.new()
	rule_path_label.text = "Rule"
	rule_path_row.add_child(rule_path_label)
	_rule_json_path_edit = LineEdit.new()
	_rule_json_path_edit.text = "res://data/world_editor/rules/chapter01_sanhe_market.json"
	_rule_json_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule_path_row.add_child(_rule_json_path_edit)
	var rule_preview_button := Button.new()
	rule_preview_button.text = "预览"
	rule_preview_button.pressed.connect(_preview_rule_json_file)
	rule_path_row.add_child(rule_preview_button)
	var ai_path_row := HBoxContainer.new()
	_current_section.add_child(ai_path_row)
	var ai_path_label := Label.new()
	ai_path_label.text = "AI"
	ai_path_row.add_child(ai_path_label)
	_ai_design_path_edit = LineEdit.new()
	_ai_design_path_edit.text = "res://WorldData/ai_design_preview.json"
	_ai_design_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ai_path_row.add_child(_ai_design_path_edit)
	var ai_preview_button := Button.new()
	ai_preview_button.text = "导入预览"
	ai_preview_button.pressed.connect(_preview_ai_design_file)
	ai_path_row.add_child(ai_preview_button)
	_world_design_status = Label.new()
	_world_design_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_world_design_status.modulate = Color(0.72, 0.78, 0.86)
	_current_section.add_child(_world_design_status)

	_begin_section(tabs, "Chunk")
	var chunk_separator := HSeparator.new()
	_current_section.add_child(chunk_separator)
	var chunk_title := Label.new()
	chunk_title.text = "World Map / Chunk（第六阶段）"
	chunk_title.add_theme_font_size_override("font_size", 14)
	_current_section.add_child(chunk_title)
	var chunk_hint := Label.new()
	chunk_hint.text = "每个 Chunk 为 256m × 256m；Chunk_0_0 以世界原点为中心。卸载只移除预览节点，保留内存中的对象数据。"
	chunk_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chunk_hint.modulate = Color(0.68, 0.74, 0.82)
	_current_section.add_child(chunk_hint)

	var chunk_coordinate_row := HBoxContainer.new()
	_current_section.add_child(chunk_coordinate_row)
	var chunk_x_label := Label.new()
	chunk_x_label.text = "坐标 X"
	chunk_coordinate_row.add_child(chunk_x_label)
	_chunk_x_spin = _create_generator_spin(0.0, -9999.0, 9999.0, 1.0, "")
	chunk_coordinate_row.add_child(_chunk_x_spin)
	var chunk_z_label := Label.new()
	chunk_z_label.text = "Z"
	chunk_coordinate_row.add_child(chunk_z_label)
	_chunk_z_spin = _create_generator_spin(0.0, -9999.0, 9999.0, 1.0, "")
	chunk_coordinate_row.add_child(_chunk_z_spin)
	var create_chunk_button := Button.new()
	create_chunk_button.text = "创建 Chunk"
	create_chunk_button.pressed.connect(_create_chunk_from_coordinates)
	chunk_coordinate_row.add_child(create_chunk_button)

	var chunk_partition_row := HBoxContainer.new()
	_current_section.add_child(chunk_partition_row)
	var partition_button := Button.new()
	partition_button.text = "按当前对象划分"
	partition_button.pressed.connect(_partition_current_world)
	chunk_partition_row.add_child(partition_button)
	var refresh_chunk_button := Button.new()
	refresh_chunk_button.text = "刷新列表"
	refresh_chunk_button.pressed.connect(_refresh_chunk_list)
	chunk_partition_row.add_child(refresh_chunk_button)

	_chunk_list = ItemList.new()
	_chunk_list.name = "WorldChunkList"
	_chunk_list.custom_minimum_size.y = 100
	_chunk_list.allow_reselect = true
	_chunk_list.item_selected.connect(_on_chunk_selected)
	_current_section.add_child(_chunk_list)

	var chunk_action_row := HBoxContainer.new()
	_current_section.add_child(chunk_action_row)
	var load_chunk_button := Button.new()
	load_chunk_button.text = "加载选中"
	load_chunk_button.pressed.connect(_load_selected_chunk)
	chunk_action_row.add_child(load_chunk_button)
	var unload_chunk_button := Button.new()
	unload_chunk_button.text = "卸载选中"
	unload_chunk_button.pressed.connect(_unload_selected_chunk)
	chunk_action_row.add_child(unload_chunk_button)
	var edit_chunk_button := Button.new()
	edit_chunk_button.text = "编辑选中"
	edit_chunk_button.pressed.connect(_edit_selected_chunk)
	chunk_action_row.add_child(edit_chunk_button)

	_chunk_status = Label.new()
	_chunk_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chunk_status.modulate = Color(0.72, 0.78, 0.86)
	_current_section.add_child(_chunk_status)

	_begin_section(tabs, "植被")
	var vegetation_separator := HSeparator.new()
	_current_section.add_child(vegetation_separator)
	var vegetation_title := Label.new()
	vegetation_title.text = "Vegetation Painter（第七阶段）"
	vegetation_title.add_theme_font_size_override("font_size", 14)
	_current_section.add_child(vegetation_title)
	var vegetation_hint := Label.new()
	vegetation_hint.text = "在当前 Chunk 生成树木 MultiMesh；道路附近降低密度，河流附近提高密度，最多支持 10000 个实例。"
	vegetation_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vegetation_hint.modulate = Color(0.68, 0.74, 0.82)
	_current_section.add_child(vegetation_hint)

	var vegetation_asset_row := HBoxContainer.new()
	_current_section.add_child(vegetation_asset_row)
	var vegetation_asset_label := Label.new()
	vegetation_asset_label.text = "树木资源"
	vegetation_asset_row.add_child(vegetation_asset_label)
	_vegetation_asset_option = OptionButton.new()
	_vegetation_asset_option.name = "VegetationAssetOption"
	_vegetation_asset_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vegetation_asset_row.add_child(_vegetation_asset_option)

	var vegetation_density_row := HBoxContainer.new()
	_current_section.add_child(vegetation_density_row)
	var vegetation_density_label := Label.new()
	vegetation_density_label.text = "密度"
	vegetation_density_row.add_child(vegetation_density_label)
	_vegetation_density_spin = _create_generator_spin(50.0, 0.0, 100.0, 5.0, "%")
	vegetation_density_row.add_child(_vegetation_density_spin)
	var vegetation_max_label := Label.new()
	vegetation_max_label.text = "上限"
	vegetation_density_row.add_child(vegetation_max_label)
	_vegetation_max_spin = _create_generator_spin(10000.0, 0.0, 10000.0, 100.0, "棵")
	vegetation_density_row.add_child(_vegetation_max_spin)

	var vegetation_seed_row := HBoxContainer.new()
	_current_section.add_child(vegetation_seed_row)
	var vegetation_seed_label := Label.new()
	vegetation_seed_label.text = "种子"
	vegetation_seed_row.add_child(vegetation_seed_label)
	_vegetation_seed_spin = _create_generator_spin(20260730.0, 1.0, 2147483647.0, 1.0, "")
	vegetation_seed_row.add_child(_vegetation_seed_spin)
	var vegetation_variation_label := Label.new()
	vegetation_variation_label.text = "缩放 ±"
	vegetation_seed_row.add_child(vegetation_variation_label)
	_vegetation_scale_variation_spin = _create_generator_spin(20.0, 0.0, 100.0, 5.0, "%")
	vegetation_seed_row.add_child(_vegetation_scale_variation_spin)

	var vegetation_toggle_row := HBoxContainer.new()
	_current_section.add_child(vegetation_toggle_row)
	_vegetation_rotation_check = CheckBox.new()
	_vegetation_rotation_check.text = "随机旋转"
	_vegetation_rotation_check.button_pressed = true
	vegetation_toggle_row.add_child(_vegetation_rotation_check)
	_vegetation_scale_check = CheckBox.new()
	_vegetation_scale_check.text = "随机缩放"
	_vegetation_scale_check.button_pressed = true
	vegetation_toggle_row.add_child(_vegetation_scale_check)

	var vegetation_action_row := HBoxContainer.new()
	_current_section.add_child(vegetation_action_row)
	var paint_button := Button.new()
	paint_button.text = "刷当前 Chunk"
	paint_button.pressed.connect(_paint_current_chunk_vegetation)
	vegetation_action_row.add_child(paint_button)
	var clear_vegetation_button := Button.new()
	clear_vegetation_button.text = "清除当前 Chunk 植被"
	clear_vegetation_button.pressed.connect(_clear_current_chunk_vegetation)
	vegetation_action_row.add_child(clear_vegetation_button)

	_vegetation_status = Label.new()
	_vegetation_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vegetation_status.modulate = Color(0.72, 0.78, 0.86)
	_current_section.add_child(_vegetation_status)
	_set_tool_mode("move")
	return panel

func _begin_section(tabs: TabContainer, name: String) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	_current_section = page

func _build_property_panel() -> VBoxContainer:
	var panel := VBoxContainer.new()
	var title := Label.new()
	title.text = "场景层级 / 对象属性"
	title.add_theme_font_size_override("font_size", 15)
	panel.add_child(title)

	var hint := Label.new()
	hint.text = "按类别组织当前预览对象；点击对象后可在视口中继续使用 W/E/R。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Color(0.68, 0.74, 0.82)
	panel.add_child(hint)

	_scene_search_edit = LineEdit.new()
	_scene_search_edit.name = "SceneObjectSearch"
	_scene_search_edit.placeholder_text = "搜索场景对象…"
	_scene_search_edit.clear_button_enabled = true
	_scene_search_edit.text_changed.connect(_on_scene_search_changed)
	panel.add_child(_scene_search_edit)

	_scene_tree = Tree.new()
	_scene_tree.name = "SceneObjectTree"
	_scene_tree.hide_root = true
	_scene_tree.custom_minimum_size.y = 190
	_scene_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scene_tree.item_selected.connect(_on_scene_tree_selected)
	panel.add_child(_scene_tree)

	var inspector_separator := HSeparator.new()
	panel.add_child(inspector_separator)
	var inspector_title := Label.new()
	inspector_title.text = "检查器"
	inspector_title.add_theme_font_size_override("font_size", 14)
	panel.add_child(inspector_title)

	_asset_name_field = _add_readonly_property(panel, "资源名称")
	_category_field = _add_readonly_property(panel, "分类")
	var metadata_title := Label.new()
	metadata_title.text = "Asset Metadata 审核"
	metadata_title.add_theme_font_size_override("font_size", 14)
	panel.add_child(metadata_title)
	_metadata_type_edit = _add_editable_metadata_property(panel, "类型（building/tree/npc…）")
	_metadata_category_edit = _add_editable_metadata_property(panel, "子分类")
	_metadata_style_edit = _add_editable_metadata_property(panel, "风格")
	_metadata_tags_edit = _add_editable_metadata_property(panel, "标签（逗号分隔）")
	_metadata_zone_edit = _add_editable_metadata_property(panel, "适用区域（逗号分隔）")
	_metadata_placement_edit = _add_editable_metadata_property(panel, "摆放规则（逗号分隔）")
	var metadata_action_row := HBoxContainer.new()
	panel.add_child(metadata_action_row)
	var confirm_metadata_button := Button.new()
	confirm_metadata_button.text = "确认 Metadata"
	confirm_metadata_button.tooltip_text = "保存当前分类、标签、区域和摆放规则，并标记为 confirmed。"
	confirm_metadata_button.pressed.connect(_confirm_selected_asset_metadata)
	metadata_action_row.add_child(confirm_metadata_button)
	var ai_suggestion_button := Button.new()
	ai_suggestion_button.text = "使用 AI 建议"
	ai_suggestion_button.pressed.connect(_classify_selected_asset)
	metadata_action_row.add_child(ai_suggestion_button)
	_metadata_review_status = Label.new()
	_metadata_review_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_metadata_review_status.modulate = Color(0.78, 0.84, 0.9)
	panel.add_child(_metadata_review_status)
	_add_vector_property(panel, "位置", _position_fields)
	_add_vector_property(panel, "旋转", _rotation_fields)
	_add_vector_property(panel, "缩放", _scale_fields)
	_set_transform_fields_editable(false)

	_property_status = Label.new()
	_property_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_property_status.modulate = Color(0.72, 0.78, 0.86)
	panel.add_child(_property_status)
	return panel

func _build_preview_world() -> void:
	if not is_instance_valid(_preview_viewport):
		return
	_preview_world_root = Node3D.new()
	_preview_world_root.name = "PreviewWorld"
	_preview_viewport.add_child(_preview_world_root)

	var environment := WorldEnvironment.new()
	var environment_data := Environment.new()
	environment_data.background_mode = Environment.BG_COLOR
	environment_data.background_color = Color(0.045, 0.06, 0.09)
	environment_data.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment_data.ambient_light_color = Color(0.55, 0.62, 0.75)
	environment_data.ambient_light_energy = 0.8
	environment.environment = environment_data
	_preview_world_root.add_child(environment)

	var light := DirectionalLight3D.new()
	light.name = "PreviewSun"
	light.rotation_degrees = Vector3(-52, -35, 0)
	light.light_energy = 1.2
	_preview_world_root.add_child(light)

	var floor := MeshInstance3D.new()
	floor.name = "PreviewFloor"
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(128, 128)
	floor.mesh = floor_mesh
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.16, 0.22, 0.27)
	floor_material.roughness = 0.92
	floor.material_override = floor_material
	_preview_world_root.add_child(floor)
	_preview_grid = _create_preview_grid(64, 1.0)
	_preview_world_root.add_child(_preview_grid)
	_preview_axes = _create_preview_axes(64.0)
	_preview_world_root.add_child(_preview_axes)

	_asset_preview_root = Node3D.new()
	_asset_preview_root.name = "SelectedAssetPreview"
	_preview_world_root.add_child(_asset_preview_root)
	_placed_preview_root = Node3D.new()
	_placed_preview_root.name = "PlacedPreviewInstances"
	_placed_preview_root.visible = false
	_preview_world_root.add_child(_placed_preview_root)

	_selection_marker = _create_selection_marker()
	_preview_world_root.add_child(_selection_marker)
	_selection_marker.visible = false

	_preview_camera = Camera3D.new()
	_preview_camera.name = "PreviewCamera"
	_preview_camera.position = Vector3(8, 7, 8)
	_preview_camera.fov = 42
	_preview_camera.current = true
	_preview_world_root.add_child(_preview_camera)
	_apply_preview_camera()
	_preview_camera_initialized = false

func _create_preview_grid(half_extent: int, spacing: float) -> MeshInstance3D:
	var grid := MeshInstance3D.new()
	grid.name = "PreviewGrid"
	var immediate := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.28, 0.36, 0.44, 0.42)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	immediate.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for index in range(-half_extent, half_extent + 1):
		var offset := float(index) * spacing
		immediate.surface_add_vertex(Vector3(offset, 0.018, -float(half_extent) * spacing))
		immediate.surface_add_vertex(Vector3(offset, 0.018, float(half_extent) * spacing))
		immediate.surface_add_vertex(Vector3(-float(half_extent) * spacing, 0.019, offset))
		immediate.surface_add_vertex(Vector3(float(half_extent) * spacing, 0.019, offset))
	immediate.surface_end()
	grid.mesh = immediate
	return grid

func _create_preview_axes(half_extent: float) -> MeshInstance3D:
	var axes := MeshInstance3D.new()
	axes.name = "PreviewAxes"
	var immediate := ImmediateMesh.new()
	var x_material := StandardMaterial3D.new()
	x_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	x_material.albedo_color = Color(0.8, 0.22, 0.2, 0.8)
	immediate.surface_begin(Mesh.PRIMITIVE_LINES, x_material)
	immediate.surface_add_vertex(Vector3(-half_extent, 0.025, 0.0))
	immediate.surface_add_vertex(Vector3(half_extent, 0.025, 0.0))
	immediate.surface_end()
	var z_material := StandardMaterial3D.new()
	z_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	z_material.albedo_color = Color(0.22, 0.48, 0.9, 0.8)
	immediate.surface_begin(Mesh.PRIMITIVE_LINES, z_material)
	immediate.surface_add_vertex(Vector3(0.0, 0.026, -half_extent))
	immediate.surface_add_vertex(Vector3(0.0, 0.026, half_extent))
	immediate.surface_end()
	axes.mesh = immediate
	return axes

func _create_selection_marker() -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.name = "SelectionMarker"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.84
	marker.mesh = torus
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.22, 0.78, 1.0, 0.9)
	material.emission_enabled = true
	material.emission = Color(0.08, 0.36, 0.65)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.material_override = material
	return marker

func _default_asset_root() -> String:
	if _directory_exists_exact(PRIMARY_ASSET_ROOT):
		return PRIMARY_ASSET_ROOT
	return PROJECT_ASSET_ROOT


# ==== 分区 2：资产扫描/分类/元数据/树/列表/预览 ====
func _scan_assets() -> void:
	if not is_instance_valid(_asset_list):
		return
	var catalog_path := "res://data/world_editor/asset_database.json"
	if is_instance_valid(_world_editor_pipeline) and FileAccess.file_exists(catalog_path):
		var catalog_result: Dictionary = _world_editor_pipeline.load_asset_catalog(catalog_path)
		var catalog_records: Array = catalog_result.get("records", []) if catalog_result.get("records", []) is Array else []
		if bool(catalog_result.get("ok", false)) and not catalog_records.is_empty():
			_set_catalog_asset_records(catalog_records)
			_asset_root_edit.text = "res://Assets_Game"
			var catalog_status := "Asset Catalog 已加载：%d 个资产；状态由 per-asset metadata 管理。" % _asset_records.size()
			if is_instance_valid(_asset_pipeline_status):
				_asset_pipeline_status.text = catalog_status
			_status(catalog_status)
			if not _asset_records.is_empty():
				_asset_list.select(0)
				_on_asset_selected(0)
			call_deferred("_generate_thumbnails")
			return
	var root_path := _asset_root_edit.text.strip_edges()
	if root_path == "":
		root_path = _default_asset_root()
	_asset_root_edit.text = root_path
	var import_result: Dictionary = _asset_import_pipeline.scan(root_path, {"classify": true, "persist": false})
	_asset_records.clear()
	_asset_by_path.clear()
	_category_filter = ""
	var imported_records: Array = import_result.get("records", []) if import_result.get("records", []) is Array else []
	for value in imported_records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		_asset_records.append(record)
		_asset_by_path[str(record.get("path", ""))] = record
	_asset_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	if is_instance_valid(_world_editor_pipeline):
		_world_editor_pipeline.register_assets(_asset_records)
	_refresh_vegetation_asset_options()
	_rebuild_category_tree()
	_refresh_asset_list()
	var error_count := (import_result.get("errors", []) as Array).size() if import_result.get("errors", []) is Array else 0
	var warning_count := (import_result.get("warnings", []) as Array).size() if import_result.get("warnings", []) is Array else 0
	var status_text := "已扫描 %d 个资源，生成 Asset Database；待审核 %d，已确认 %d。" % [
		_asset_records.size(),
		int(import_result.get("pending_count", 0)),
		int(import_result.get("confirmed_count", 0))
	]
	if error_count > 0:
		status_text += " 错误 %d。" % error_count
	if warning_count > 0:
		status_text += " 警告 %d。" % warning_count
	if is_instance_valid(_asset_pipeline_status):
		_asset_pipeline_status.text = status_text
	_status(status_text, error_count > 0)
	if not _asset_records.is_empty():
		_asset_list.select(0)
		_on_asset_selected(0)
	call_deferred("_generate_thumbnails")

func _set_catalog_asset_records(records: Array) -> void:
	_asset_records.clear()
	_asset_by_path.clear()
	_category_filter = ""
	for value in records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value.duplicate(true)
		_asset_records.append(record)
		for path_key in [str(record.get("path", "")), str(record.get("runtime_scene_path", "")), str(record.get("source_path", ""))]:
			if path_key != "":
				_asset_by_path[path_key] = record
	_asset_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	if is_instance_valid(_world_editor_pipeline):
		_world_editor_pipeline.register_assets(_asset_records)
	_refresh_vegetation_asset_options()
	_rebuild_category_tree()
	_refresh_asset_list()

func _scan_asset_directory(path: String, manifest_index: Dictionary, paths: Dictionary) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not file_name.begins_with("."):
			var child_path := path.path_join(file_name)
			if directory.current_is_dir():
				_scan_asset_directory(child_path, manifest_index, paths)
			elif _is_supported_asset(file_name):
				paths[child_path] = true
		file_name = directory.get_next()
	directory.list_dir_end()

func _is_supported_asset(file_name: String) -> bool:
	return WorldEditorDockUtils.is_supported_asset(file_name)

func _build_manifest_index(root_path: String) -> Dictionary:
	var index: Dictionary = {}
	_index_manifest_directory(root_path, index)
	return index

func _index_manifest_directory(path: String, index: Dictionary) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not file_name.begins_with("."):
			var child_path := path.path_join(file_name)
			if directory.current_is_dir():
				_index_manifest_directory(child_path, index)
			elif file_name.to_lower().contains("manifest") and file_name.to_lower().ends_with(".json"):
				_index_manifest_file(child_path, index)
		file_name = directory.get_next()
	directory.list_dir_end()

func _index_manifest_file(path: String, index: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed != null:
		_index_manifest_value(parsed, index)

func _index_manifest_value(value, index: Dictionary) -> void:
	if value is Dictionary:
		var asset_path := str(value.get("export_file", ""))
		if asset_path == "":
			asset_path = str(value.get("runtime_glb", ""))
		if asset_path.begins_with("res://"):
			index[asset_path] = value
		for child in value.values():
			_index_manifest_value(child, index)
	elif value is Array:
		for child in value:
			_index_manifest_value(child, index)

func _inspect_asset(path: String, manifest: Dictionary) -> Dictionary:
	var record: Dictionary = {}
	record["path"] = path
	record["name"] = path.get_file().get_basename()
	record["asset_id"] = str(manifest.get("asset_id", "art.generated." + record["name"].to_lower()))
	record["category"] = str(manifest.get("category", _infer_category(path)))
	record["status"] = str(manifest.get("status", "unregistered"))
	record["dimensions_m"] = manifest.get("dimensions_m", manifest.get("approximate_dimensions_m", []))
	record["runtime_dimensions_m"] = []
	record["mesh_count"] = 0
	record["animation_count"] = 0
	record["collision_count"] = 0
	record["error"] = ""
	var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
	if packed == null:
		record["error"] = "Godot 无法加载 PackedScene。"
		return record
	var instance := packed.instantiate()
	if instance == null:
		record["error"] = "无法实例化资源。"
		return record
	var bounds := _calculate_bounds(instance)
	record["runtime_dimensions_m"] = [bounds.size.x, bounds.size.y, bounds.size.z]
	record["mesh_count"] = instance.find_children("*", "MeshInstance3D", true, false).size()
	record["animation_count"] = instance.find_children("*", "AnimationPlayer", true, false).size()
	record["collision_count"] = instance.find_children("*", "CollisionShape3D", true, false).size()
	instance.queue_free()
	return record

func _infer_category(path: String) -> String:
	return WorldEditorDockUtils.infer_category(path)

func _normalize_category(record: Dictionary) -> String:
	return WorldEditorDockUtils.normalize_category(record)

func _rebuild_category_tree() -> void:
	_asset_tree.clear()
	var root := _asset_tree.create_item()
	var categories := ["", "Buildings", "Trees", "Rocks", "Props", "NPC", "Effects"]
	for category in categories:
		var item := _asset_tree.create_item(root)
		var count := _count_category(category)
		item.set_text(0, "全部" if category == "" else category)
		item.set_metadata(0, category)
		item.set_tooltip_text(0, "%d 个资源" % count)
	if _asset_tree.get_root() != null:
		_asset_tree.get_root().get_first_child().select(0)

func _count_category(category: String) -> int:
	var count := 0
	for record in _asset_records:
		if category == "" or _normalize_category(record) == category:
			count += 1
	return count

func _refresh_asset_list() -> void:
	if not is_instance_valid(_asset_list):
		return
	_asset_list.clear()
	var visible_records: Array[Dictionary] = []
	var query := _asset_search_edit.text.strip_edges().to_lower() if is_instance_valid(_asset_search_edit) else ""
	for record in _asset_records:
		if _category_filter != "" and _normalize_category(record) != _category_filter:
			continue
		if query != "":
			var search_text := ("%s %s %s" % [
				str(record.get("name", "")),
				str(record.get("asset_id", "")),
				str(record.get("path", ""))
			]).to_lower()
			if not search_text.contains(query):
				continue
		visible_records.append(record)
		var texture := _thumbnail_cache.get(str(record.get("path", "")), _create_category_thumbnail(_normalize_category(record))) as Texture2D
		var item_index := _asset_list.add_item(str(record.get("name", "Unnamed")), texture)
		_asset_list.set_item_metadata(item_index, str(record.get("path", "")))
		_asset_list.set_item_tooltip(item_index, _format_asset_metadata(record))
	if _asset_list.has_method("set_drag_records"):
		_asset_list.set_drag_records(visible_records)
	if is_instance_valid(_asset_count_label):
		_asset_count_label.text = "%d / %d 个资源" % [visible_records.size(), _asset_records.size()]

func _on_asset_search_changed(_text: String = "") -> void:
	_refresh_asset_list()
	if is_instance_valid(_asset_count_label):
		_status("资源列表已过滤。")

func _on_asset_category_selected(item: TreeItem = null, _column: int = 0) -> void:
	if item == null:
		return
	_category_filter = str(item.get_metadata(0))
	_refresh_asset_list()
	_status("当前分类：%s" % ("全部" if _category_filter == "" else _category_filter))

func _on_asset_selected(index: int) -> void:
	var path := str(_asset_list.get_item_metadata(index))
	_selected_asset_record = _asset_by_path.get(path, {})
	if _selected_asset_record.is_empty():
		return
	_selected_preview_node = null
	_refresh_placed_object_list()
	_preview_mode.selected = 0
	_refresh_selected_asset_preview()
	_update_properties_from_record(_selected_asset_record)
	_sync_vegetation_selection_from_asset()
	_preview_status.text = "预览：%s" % str(_selected_asset_record.get("name", ""))

func _classify_selected_asset() -> void:
	if _selected_asset_record.is_empty():
		_status("请先在资源列表中选择一个资产。", true)
		return
	if _is_formal_catalog_record(_selected_asset_record):
		_status("正式 Catalog 为只读索引；请修改该资产自己的 asset_metadata.json 后重新运行 Catalog Builder。", true)
		return
	var result: Dictionary = _asset_import_pipeline.classify_record(_selected_asset_record)
	if not bool(result.get("ok", false)):
		_status("AI 分类建议写入失败：%s" % str(result.get("errors", [])), true)
		return
	var updated: Dictionary = result.get("record", {}) if result.get("record", {}) is Dictionary else {}
	_replace_asset_record(updated)
	var saved: Dictionary = _asset_import_pipeline.save_database(_asset_records, _asset_root_edit.text.strip_edges())
	if not bool(saved.get("ok", false)):
		_status("AI 分类已生成，但 Asset Database 写入失败：%s" % str(saved.get("errors", [])), true)
	else:
		_status("已生成 %s 的 AI 分类建议；请检查右侧字段后确认。" % str(updated.get("name", "")))
	if not updated.is_empty():
		_update_properties_from_record(updated)
		_refresh_asset_list()

func _confirm_selected_asset_metadata() -> void:
	if _selected_asset_record.is_empty():
		_status("请先选择一个资源再确认 Metadata。", true)
		return
	if _is_formal_catalog_record(_selected_asset_record):
		_status("正式资产的 metadata 是只读索引的权威来源；请修改 per-asset asset_metadata.json 后重新运行 Catalog Builder。", true)
		return
	var placement_values := _split_metadata_values(_metadata_placement_edit.text)
	var edits := {
		"type": _metadata_type_edit.text,
		"category": _metadata_category_edit.text,
		"style": _metadata_style_edit.text,
		"tags": _split_metadata_values(_metadata_tags_edit.text),
		"allowed_zone": _split_metadata_values(_metadata_zone_edit.text),
		"placement": placement_values,
		"placement_rules": _placement_rules_from_values(placement_values, _selected_asset_record.get("placement_rules", {}))
	}
	var result: Dictionary = _asset_import_pipeline.confirm_record(_selected_asset_record, edits)
	if not bool(result.get("ok", false)):
		_status("Metadata 确认写入失败：%s" % str(result.get("errors", [])), true)
		return
	var updated: Dictionary = result.get("record", {}) if result.get("record", {}) is Dictionary else {}
	_replace_asset_record(updated)
	var saved: Dictionary = _asset_import_pipeline.save_database(_asset_records, _asset_root_edit.text.strip_edges())
	if not bool(saved.get("ok", false)):
		_status("Metadata 已写入单资产文件，但 Asset Database 更新失败：%s" % str(saved.get("errors", [])), true)
	else:
		_status("已确认 %s 的 Metadata；后续扫描会保留人工分类。" % str(updated.get("name", "")))
	_update_properties_from_record(updated)
	_refresh_asset_list()
	_refresh_vegetation_asset_options()

func _replace_asset_record(updated: Dictionary) -> void:
	if updated.is_empty():
		return
	var path := str(updated.get("path", ""))
	for index in _asset_records.size():
		if str(_asset_records[index].get("path", "")) == path:
			_asset_records[index] = updated
			break
	_asset_by_path[path] = updated
	_selected_asset_record = updated
	if is_instance_valid(_world_editor_pipeline):
		_world_editor_pipeline.register_assets(_asset_records)

func _is_formal_catalog_record(record: Dictionary) -> bool:
	return str(record.get("source_metadata_path", "")).strip_edges() != ""

func _split_metadata_values(text: String) -> Array[String]:
	var output: Array[String] = []
	for value in text.split(","):
		var item := str(value).strip_edges()
		if item != "" and not output.has(item):
			output.append(item)
	return output

func _placement_rules_from_values(values: Array[String], existing) -> Dictionary:
	var output: Dictionary = existing.duplicate(true) if existing is Dictionary else {}
	for value in values:
		var normalized := value.to_lower()
		if normalized in ["near_road", "flat_ground", "avoid_overlap", "avoid_road", "walkable", "near_water", "terrain_layer", "gameplay_anchor"]:
			output[normalized] = true
	return output

func _refresh_vegetation_asset_options() -> void:
	if not is_instance_valid(_vegetation_asset_option):
		return
	_vegetation_asset_option.clear()
	var tree_records: Array[Dictionary] = []
	for value in _asset_records:
		var record: Dictionary = value
		if _normalize_category(record) == "Trees":
			tree_records.append(record)
	if tree_records.is_empty():
		_vegetation_asset_option.add_item("未找到 Trees 资源")
		_vegetation_asset_option.disabled = true
		if is_instance_valid(_vegetation_status):
			_vegetation_status.text = "请先在资源目录中准备 Tree_A 等 Trees 资源。"
		return
	_vegetation_asset_option.disabled = false
	for record in tree_records:
		_vegetation_asset_option.add_item(str(record.get("name", "Tree")))
		var index := _vegetation_asset_option.item_count - 1
		_vegetation_asset_option.set_item_metadata(index, str(record.get("path", "")))
	_sync_vegetation_selection_from_asset()

func _sync_vegetation_selection_from_asset() -> void:
	if not is_instance_valid(_vegetation_asset_option) or _vegetation_asset_option.item_count == 0:
		return
	if _selected_asset_record.is_empty() or _normalize_category(_selected_asset_record) != "Trees":
		return
	var selected_path := str(_selected_asset_record.get("path", ""))
	for index in _vegetation_asset_option.item_count:
		if str(_vegetation_asset_option.get_item_metadata(index)) == selected_path:
			_vegetation_asset_option.select(index)
			return

func _selected_vegetation_asset_record() -> Dictionary:
	if not is_instance_valid(_vegetation_asset_option) or _vegetation_asset_option.item_count == 0 or _vegetation_asset_option.disabled:
		return {}
	var path := str(_vegetation_asset_option.get_item_metadata(_vegetation_asset_option.selected))
	if path != "":
		return _asset_by_path.get(path, {})
	if not _selected_asset_record.is_empty() and _normalize_category(_selected_asset_record) == "Trees":
		return _selected_asset_record
	return {}

func _refresh_selected_asset_preview() -> void:
	_clear_node_children(_asset_preview_root)
	if _selected_asset_record.is_empty():
		return
	var packed := ResourceLoader.load(str(_selected_asset_record.get("path", "")), "PackedScene") as PackedScene
	if packed == null:
		return
	var instance := packed.instantiate()
	if instance == null:
		return
	_asset_preview_root.add_child(instance)
	var bounds := _calculate_bounds(instance)
	_fit_camera_to_bounds(bounds, _preview_camera)

func _on_asset_dropped(asset_path: String, local_position: Vector2) -> void:
	var record: Dictionary = _asset_by_path.get(asset_path, {})
	if record.is_empty():
		_status("拖入的资源不在当前资产目录中。", true)
		return
	var wrapper := _create_preview_wrapper(record, asset_path, _placed_preview_root.get_child_count() + 1)
	if wrapper == null:
		return
	wrapper.position = _snap_position(_drop_position_to_ground(local_position))
	_apply_chunk_metadata_to_node(wrapper)
	_undo_redo.create_action("Add MMORPG World Editor Asset")
	_undo_redo.add_do_method(_placed_preview_root, "add_child", wrapper)
	_undo_redo.add_undo_method(_placed_preview_root, "remove_child", wrapper)
	_undo_redo.add_undo_reference(wrapper)
	_undo_redo.commit_action()
	_mark_dirty()
	_selected_preview_node = wrapper
	_refresh_placed_object_list()
	_preview_mode.selected = 1
	_on_preview_mode_changed(1)
	_update_property_panel_from_node(wrapper)
	_update_placed_preview_camera()
	_status("已实例化 %s；保留 PackedScene 引用，未复制 Mesh。" % str(record.get("name", "")))

func _on_map_name_changed(_text: String = "") -> void:
	_sync_output_paths_from_map_name()

func _on_map_name_focus_exited() -> void:
	_sync_output_paths_from_map_name()

func _sync_output_paths_from_map_name() -> void:
	if not is_instance_valid(_map_name_edit):
		return
	var map_name := _safe_map_name(_map_name_edit.text)
	if map_name == "":
		return
	_map_name_edit.text = map_name
	if is_instance_valid(_scene_path_edit):
		_scene_path_edit.text = "res://scenes/generated/validation/%s.tscn" % map_name
	if is_instance_valid(_json_path_edit):
		_json_path_edit.text = "res://WorldData/%s.json" % map_name
	_mark_dirty()
	_update_editor_summary()


# ==== 分区 3：世界保存/加载/生成器/验证 ====
func _save_current_world() -> void:
	if not is_instance_valid(_world_data_store):
		_status("地图保存模块尚未准备好。", true)
		return
	var map_name := _safe_map_name(_map_name_edit.text)
	if map_name == "":
		_status("请先填写地图名称。", true)
		return
	_map_name_edit.text = map_name
	var objects_to_save: Array = _collect_world_objects_for_save()
	var result: Dictionary = _world_data_store.save_world(
		map_name,
		objects_to_save,
		_scene_path_edit.text,
		_json_path_edit.text
	)
	if not bool(result.get("ok", false)):
		_status(str(result.get("message", "地图保存失败。")), true)
		return
	if is_instance_valid(_editor_interface):
		_editor_interface.get_resource_filesystem().scan()
	_mark_clean()
	_status("已保存 %s：%d 个对象；场景与 JSON 已同步。" % [map_name, int(result.get("object_count", 0))])

func _collect_world_objects_for_save() -> Array:
	if not is_instance_valid(_world_map_manager):
		return _collect_preview_objects()
	_sync_chunk_state_from_preview()
	var map_data: Dictionary = _world_map_manager.build_world_map_data(_map_name_edit.text)
	var objects = map_data.get("objects", [])
	return objects if objects is Array else _collect_preview_objects()

func _open_saved_world_scene() -> void:
	var scene_path := _scene_path_edit.text.strip_edges()
	if scene_path == "" or not ResourceLoader.exists(scene_path, "PackedScene"):
		_status("保存场景不存在，请先保存：%s" % scene_path, true)
		return
	if not is_instance_valid(_editor_interface):
		_status("Godot 编辑器接口尚未准备好。", true)
		return
	_editor_interface.open_scene_from_path(scene_path)
	_status("已打开保存场景：%s；请在 Godot 3D 编辑器中继续检查。" % scene_path)

func _create_generator_spin(default_value: float, minimum: float, maximum: float, step: float, suffix: String) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.step = step
	spin.value = default_value
	spin.suffix = suffix
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spin

func _generate_world_from_rules() -> void:
	if not is_instance_valid(_world_generator):
		_status("程序化生成模块尚未准备好。", true)
		return
	var generator_assets: Array = []
	for value in _asset_records:
		var record: Dictionary = value.duplicate(true)
		record["category"] = _normalize_category(record)
		generator_assets.append(record)
	var selected_map_type := _generator_type_option.get_item_text(_generator_type_option.selected)
	var parameters := {
		"map_type": selected_map_type,
		"map_size_m": _generator_size_spin.value,
		"building_count": int(_generator_building_spin.value),
		"tree_density": _generator_tree_density_spin.value / 100.0,
		"seed": int(_generator_seed_spin.value),
		# 编辑器生成是预览/摆位流程：当前资产库多为未验收（validation/unregistered），
		# 门禁默认只放行 confirmed，预览模式放行未验收资产并在消息中标注
		"allow_validation_preview": true
	}
	var result: Dictionary = _world_generator.generate(parameters, generator_assets)
	if not bool(result.get("ok", false)):
		_status("程序化生成失败：%s" % str(result.get("errors", "未知错误")), true)
		return
	var rebuild_result: Dictionary = _rebuild_preview_objects(result.get("objects", []))
	if not bool(rebuild_result.get("ok", false)):
		_status(str(rebuild_result.get("message", "生成结果无法加入预览。")), true)
		return
	var counts: Dictionary = result.get("counts", {})
	var warnings: Array = result.get("warnings", [])
	var message := "已生成 %s（预览模式，含未验收资产）：道路 %d，建筑 %d，树木 %d，装饰 %d，NPC %d，岩石 %d，特效 %d。" % [
		selected_map_type,
		int(counts.get("roads", 0)),
		int(counts.get("buildings", 0)),
		int(counts.get("trees", 0)),
		int(counts.get("props", 0)),
		int(counts.get("npcs", 0)),
		int(counts.get("rocks", 0)),
		int(counts.get("effects", 0))
	]
	if not warnings.is_empty():
		message += " 提示：" + "；".join(PackedStringArray(warnings))
	_mark_dirty()
	_status(message)
	# 状态消息与预览对象都在「场景编辑」tab，自动切换便于看到结果
	if is_instance_valid(_viewport_tabs):
		_viewport_tabs.current_tab = 0

func _generate_world_from_design() -> void:
	# 入口即切到「场景编辑」tab：状态消息与预览结果都在那里，任何结果都有可见反馈
	if is_instance_valid(_viewport_tabs):
		_viewport_tabs.current_tab = 0
	if not is_instance_valid(_world_generator):
		_status("程序化生成模块尚未准备好。", true)
		return
	if not is_instance_valid(_design_json_path_edit):
		_status("设计 JSON 路径控件尚未准备好。", true)
		return
	var design_path := _design_json_path_edit.text.strip_edges()
	if design_path == "":
		_status("请先填写设计 JSON 路径。", true)
		return
	if not FileAccess.file_exists(design_path):
		_status("设计 JSON 不存在：%s" % design_path, true)
		return
	var generator_assets: Array = []
	for value in _asset_records:
		var record: Dictionary = value.duplicate(true)
		record["category"] = _normalize_category(record)
		generator_assets.append(record)
	var parameters := {
		"design_path": design_path,
		"building_count": int(_generator_building_spin.value),
		"tree_density": _generator_tree_density_spin.value / 100.0,
		"rock_density": 0.15,
		"effect_density": 0.1,
		"seed": int(_generator_seed_spin.value),
		"chunk_size_m": _generator_size_spin.value,
		# 预览模式：见 _generate_world_from_rules 注释
		"allow_validation_preview": true
	}
	var result: Dictionary = _world_generator.generate(parameters, generator_assets)
	if not bool(result.get("ok", false)):
		var validation: Dictionary = result.get("validation", {})
		if not validation.is_empty():
			_status("按设计生成失败：%s" % str(validation.get("errors", result.get("errors", []))), true)
		else:
			_status("按设计生成失败：%s" % str(result.get("errors", "未知错误")), true)
		return
	var rebuild_result: Dictionary = _rebuild_preview_objects(result.get("objects", []))
	if not bool(rebuild_result.get("ok", false)):
		_status(str(rebuild_result.get("message", "生成结果无法加入预览。")), true)
		return
	var counts: Dictionary = result.get("counts", {})
	var warnings: Array = result.get("warnings", [])
	var validation: Dictionary = result.get("validation", {})
	var validation_counts: Dictionary = validation.get("counts", {})
	var skipped_preview := int(rebuild_result.get("skipped_count", 0))
	var loaded_preview := int(rebuild_result.get("loaded_count", 0))
	var message := "已按设计生成 %s（预览模式，含未验收资产）：道路 %d，分区 %d，建筑 %d，地标 %d（占位 %d），出生 %d，出口 %d，树木 %d，岩石 %d，特效 %d，校验错误 %d；实例化 %d，跳过 %d。" % [
		str(result.get("map_id", "")),
		int(counts.get("roads", 0)),
		int(counts.get("zones", 0)),
		int(counts.get("buildings", 0)),
		int(counts.get("landmarks", 0)),
		int(counts.get("placeholders", 0)),
		int(counts.get("spawns", 0)),
		int(counts.get("exits", 0)),
		int(counts.get("trees", 0)),
		int(counts.get("rocks", 0)),
		int(counts.get("effects", 0)),
		int(validation_counts.get("errors", 0)),
		loaded_preview,
		skipped_preview
	]
	if not warnings.is_empty():
		message += " 提示：" + "；".join(PackedStringArray(warnings))
	_mark_dirty()
	_status(message)
	# 状态消息与预览对象都在「场景编辑」tab，自动切换便于看到结果
	if is_instance_valid(_viewport_tabs):
		_viewport_tabs.current_tab = 0

func _preview_rule_json_file() -> void:
	if not is_instance_valid(_rule_json_path_edit):
		return
	var loaded: Dictionary = WORLD_DESIGN_SCHEMA_SCRIPT.new().load_json_file(_rule_json_path_edit.text)
	if not bool(loaded.get("ok", false)):
		_set_world_design_status("Rule Set 校验失败：" + _first_issue_message(loaded.get("errors", [])), true)
		return
	var pipeline_result: Dictionary = _world_editor_pipeline.build_world_data(
		_safe_map_name(_map_name_edit.text) if is_instance_valid(_map_name_edit) else "rule_preview",
		_terrain_data,
		[],
		[],
		loaded.get("data", {})
	)
	if not bool(pipeline_result.get("ok", false)):
		_set_world_design_status("Rule Set 预览被拒绝：" + _first_issue_message(pipeline_result.get("errors", [])), true)
		return
	var plan: Dictionary = pipeline_result.get("preview_plan", {})
	_set_world_design_status("Rule Set 预览就绪：对象 %d，Gameplay %d；尚未写入正式地图。" % [plan.get("objects", []).size(), plan.get("gameplay", []).size()])

func _preview_ai_design_file() -> void:
	if not is_instance_valid(_ai_design_path_edit):
		return
	var loaded: Dictionary = WORLD_DESIGN_SCHEMA_SCRIPT.new().load_ai_design_file(_ai_design_path_edit.text)
	if not bool(loaded.get("ok", false)):
		_set_world_design_status("AI 方案校验失败：" + _first_issue_message(loaded.get("errors", [])), true)
		return
	var pipeline_result: Dictionary = _world_editor_pipeline.build_world_data(
		str(loaded.get("data", {}).get("map_id", "ai_preview")),
		_terrain_data,
		[],
		[],
		{},
		loaded.get("data", {})
	)
	if not bool(pipeline_result.get("ok", false)):
		_set_world_design_status("AI 方案预览被拒绝：" + _first_issue_message(pipeline_result.get("errors", [])), true)
		return
	var plan: Dictionary = pipeline_result.get("preview_plan", {})
	_set_world_design_status("AI 方案预览就绪：对象 %d，Gameplay %d；用户确认前不会提交。" % [plan.get("objects", []).size(), plan.get("gameplay", []).size()])

func _set_world_design_status(message: String, is_error: bool = false) -> void:
	if is_instance_valid(_world_design_status):
		_world_design_status.text = message
		_world_design_status.modulate = Color(1.0, 0.52, 0.46) if is_error else Color(0.72, 0.78, 0.86)
	_status(message, is_error)

func _first_issue_message(issues) -> String:
	return WorldEditorDockUtils.first_issue_message(issues)


# ==== 分区 4：地形/Chunk/植被 ====
func _ensure_terrain_data() -> void:
	if not _terrain_data.is_empty():
		return
	var resolution := 33
	if is_instance_valid(_terrain_resolution_spin):
		resolution = int(_terrain_resolution_spin.value)
	_terrain_data = TERRAIN_DATA_SCRIPT.new().create_chunk("Chunk_0_0", resolution, 2.0)

func _create_preview_terrain() -> void:
	if not is_instance_valid(_terrain_mesh_builder) or not is_instance_valid(_preview_world_root):
		_status("Terrain 预览模块尚未准备好。", true)
		return
	var resolution := int(_terrain_resolution_spin.value) if is_instance_valid(_terrain_resolution_spin) else 33
	_terrain_data = TERRAIN_DATA_SCRIPT.new().create_chunk("Chunk_0_0", resolution, 2.0)
	_refresh_preview_terrain_mesh()
	_mark_dirty()
	if is_instance_valid(_terrain_status):
		_terrain_status.text = "已创建 Chunk_0_0 高度场：%d×%d，材质层 %d。" % [resolution, resolution, _terrain_data.get("material_layer_ids", []).size()]
	_status("已创建 Terrain 高度场；当前为编辑器预览数据。")

func _apply_terrain_height_brush(center_override: Vector2 = Vector2(-1.0, -1.0)) -> void:
	_ensure_terrain_data()
	if not is_instance_valid(_terrain_brush) or _terrain_data.is_empty():
		_status("请先创建 Terrain 高度场。", true)
		return
	var resolution := int(_terrain_data.get("resolution", 0))
	var spacing := float(_terrain_data.get("sample_spacing_m", 1.0))
	var span := float(resolution - 1) * spacing
	var operation := _terrain_brush_option.get_item_text(_terrain_brush_option.selected) if is_instance_valid(_terrain_brush_option) else "raise"
	var brush_center := Vector2(span * 0.5, span * 0.5) if center_override.x < 0.0 or center_override.y < 0.0 else center_override
	var result: Dictionary = _terrain_brush.apply_height_brush(_terrain_data, {
		"center": [brush_center.x, brush_center.y],
		"radius_m": _terrain_brush_radius_spin.value if is_instance_valid(_terrain_brush_radius_spin) else 8.0,
		"strength_m": _terrain_brush_strength_spin.value if is_instance_valid(_terrain_brush_strength_spin) else 1.0,
		"target_height_m": 0.0,
		"terrace_step_m": 1.0,
		"operation": operation
	})
	if not bool(result.get("ok", false)):
		_status("Terrain 高度笔刷失败。", true)
		return
	_terrain_data = result["terrain"]
	_refresh_preview_terrain_mesh()
	_mark_dirty()
	if is_instance_valid(_terrain_status):
		_terrain_status.text = "%s 笔刷修改 %d 个样本，最大高度变化 %.2fm。" % [operation, int(result.get("changed_samples", 0)), float(result.get("max_delta_m", 0.0))]

func _apply_terrain_material_brush(center_override: Vector2 = Vector2(-1.0, -1.0)) -> void:
	_ensure_terrain_data()
	if not is_instance_valid(_terrain_brush) or _terrain_data.is_empty():
		_status("请先创建 Terrain 高度场。", true)
		return
	var layer_index := int(_terrain_material_layer_spin.value) if is_instance_valid(_terrain_material_layer_spin) else 0
	var layer_ids: Array = _terrain_data.get("material_layer_ids", [])
	if layer_index < 0 or layer_index >= layer_ids.size():
		_status("材质层索引超出当前 Terrain 层数。", true)
		return
	var resolution := int(_terrain_data.get("resolution", 0))
	var spacing := float(_terrain_data.get("sample_spacing_m", 1.0))
	var span := float(resolution - 1) * spacing
	var mode := _terrain_material_mode_option.get_item_text(_terrain_material_mode_option.selected) if is_instance_valid(_terrain_material_mode_option) else "paint"
	var brush_center := Vector2(span * 0.5, span * 0.5) if center_override.x < 0.0 or center_override.y < 0.0 else center_override
	var result: Dictionary = _terrain_brush.apply_material_brush(_terrain_data, {
		"center": [brush_center.x, brush_center.y],
		"radius_m": _terrain_brush_radius_spin.value if is_instance_valid(_terrain_brush_radius_spin) else 8.0,
		"amount": _terrain_material_amount_spin.value if is_instance_valid(_terrain_material_amount_spin) else 0.75,
		"layer_index": layer_index,
		"mode": mode
	})
	if not bool(result.get("ok", false)):
		_status("Terrain 材质笔刷失败。", true)
		return
	_terrain_data = result["terrain"]
	_mark_dirty()
	if is_instance_valid(_terrain_status):
		_terrain_status.text = "材质 %s 层使用 %s：修改 %d 个样本，权重已归一化。" % [str(layer_ids[layer_index]), mode, int(result.get("changed_samples", 0))]

func _generate_preview_landform() -> void:
	_ensure_terrain_data()
	if not is_instance_valid(_terrain_landform_generator):
		_status("Terrain 地貌生成模块尚未准备好。", true)
		return
	var seed_value := int(_generator_seed_spin.value) if is_instance_valid(_generator_seed_spin) else 20260730
	var result: Dictionary = _terrain_landform_generator.generate(_terrain_data, {"seed": seed_value, "amplitude_m": 4.0, "landform_type": "rolling", "frequency": 0.02, "octaves": 3})
	if not bool(result.get("ok", false)):
		_status("Terrain 地貌生成失败。", true)
		return
	_terrain_data = result["terrain"]
	_refresh_preview_terrain_mesh()
	_mark_dirty()
	if is_instance_valid(_terrain_status):
		_terrain_status.text = "已按 seed=%d 生成 rolling 地貌；结果可继续刷高/刷材质。" % seed_value

func _add_preview_river() -> void:
	_ensure_terrain_data()
	if not is_instance_valid(_terrain_water_tools) or _terrain_data.is_empty():
		_status("Terrain 水体模块尚未准备好。", true)
		return
	var resolution := int(_terrain_data.get("resolution", 0))
	var spacing := float(_terrain_data.get("sample_spacing_m", 1.0))
	var span := float(resolution - 1) * spacing
	var features: Array = _terrain_data.get("water_features", []) if _terrain_data.get("water_features", []) is Array else []
	var feature_id := "river.preview.%02d" % features.size()
	var result: Dictionary = _terrain_water_tools.add_river(
		_terrain_data,
		feature_id,
		[[span * 0.08, span * 0.18], [span * 0.42, span * 0.5], [span * 0.92, span * 0.78]],
		5.0,
		0.1,
		1.0
	)
	if not bool(result.get("ok", false)):
		_status("Terrain 河流特征添加失败。", true)
		return
	_terrain_data = result["terrain"]
	_mark_dirty()
	if is_instance_valid(_terrain_status):
		_terrain_status.text = "已添加 %s 河流中心线；水面网格/碰撞/通行规则仍由运行时适配器生成。" % feature_id

func _refresh_preview_terrain_mesh() -> void:
	if not is_instance_valid(_terrain_mesh_builder) or not is_instance_valid(_preview_world_root) or _terrain_data.is_empty():
		return
	if is_instance_valid(_terrain_mesh_node):
		_terrain_mesh_node.queue_free()
		_terrain_mesh_node = null
	var mesh: ArrayMesh = _terrain_mesh_builder.build_heightfield_mesh(_terrain_data)
	if mesh == null:
		return
	_terrain_mesh_node = MeshInstance3D.new()
	_terrain_mesh_node.name = "TerrainPreview_Chunk_0_0"
	_terrain_mesh_node.mesh = mesh
	_terrain_mesh_node.set_meta("object_kind", "terrain_preview")
	_terrain_mesh_node.set_meta("terrain_data", _terrain_data.duplicate(true))
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.27, 0.42, 0.2, 1.0)
	material.roughness = 1.0
	_terrain_mesh_node.material_override = material
	var span := float(int(_terrain_data.get("resolution", 2)) - 1) * float(_terrain_data.get("sample_spacing_m", 1.0))
	_terrain_mesh_node.position = Vector3(-span * 0.5, 0.0, -span * 0.5)
	_preview_world_root.add_child(_terrain_mesh_node)

func _sync_chunk_state_from_preview() -> Dictionary:
	if not is_instance_valid(_world_map_manager) or not is_instance_valid(_placed_preview_root):
		return {}
	var result: Dictionary = _world_map_manager.sync_loaded_objects(_collect_preview_objects())
	_apply_chunk_metadata_to_preview()
	_refresh_chunk_list()
	return result

func _apply_chunk_metadata_to_preview() -> void:
	if not is_instance_valid(_world_map_manager) or not is_instance_valid(_placed_preview_root):
		return
	for child in _placed_preview_root.get_children():
		var node := child as Node3D
		if node == null:
			continue
		_apply_chunk_metadata_to_node(node)

func _apply_chunk_metadata_to_node(node: Node3D, _object_data: Dictionary = {}) -> void:
	if node == null or not is_instance_valid(node):
		return
	if not is_instance_valid(_world_map_manager):
		return
	var coordinate: Vector2i = _world_map_manager.world_to_chunk(node.position)
	node.set_meta("chunk_key", _world_map_manager.chunk_key(coordinate))
	node.set_meta("chunk_coordinate", [coordinate.x, coordinate.y])
	node.set_meta("chunk_size_m", 256.0)

func _refresh_chunk_list() -> void:
	if not is_instance_valid(_chunk_list) or not is_instance_valid(_world_map_manager):
		return
	var selected_key := _get_selected_chunk_key()
	_chunk_list.clear()
	for key_value in _world_map_manager.get_chunk_keys():
		var key := str(key_value)
		var chunk: Dictionary = _world_map_manager.get_chunk(key)
		var state := "已加载" if bool(chunk.get("loaded", false)) else "已卸载"
		var edited := " *" if bool(chunk.get("edited", false)) else ""
		var text := "%s  |  %s  |  %d 个对象%s" % [key, state, int(chunk.get("object_count", 0)), edited]
		var index := _chunk_list.add_item(text)
		_chunk_list.set_item_metadata(index, key)
		if key == selected_key:
			_chunk_list.select(index)
	if _chunk_list.item_count == 0:
		_chunk_status.text = "尚未建立 Chunk；点击“按当前对象划分”或创建空 Chunk。"
		return
	if selected_key == "" or not _world_map_manager.get_chunk_keys().has(selected_key):
		_chunk_list.select(0)
		_selected_chunk_key = str(_chunk_list.get_item_metadata(0))
	_chunk_status.text = "共 %d 个 Chunk，已加载 %d 个。" % [
		_world_map_manager.get_chunk_keys().size(),
		_world_map_manager.get_loaded_chunk_keys().size()
	]

func _on_chunk_selected(index: int) -> void:
	if not is_instance_valid(_chunk_list) or index < 0 or index >= _chunk_list.item_count:
		return
	_selected_chunk_key = str(_chunk_list.get_item_metadata(index))
	if is_instance_valid(_world_map_manager):
		_world_map_manager.set_active_chunk(_selected_chunk_key)
		var chunk: Dictionary = _world_map_manager.get_chunk(_selected_chunk_key)
		var coordinate = chunk.get("coordinate", [0, 0])
		if coordinate is Array and coordinate.size() >= 2:
			_chunk_x_spin.value = int(coordinate[0])
			_chunk_z_spin.value = int(coordinate[1])

func _get_selected_chunk_key() -> String:
	if _selected_chunk_key != "":
		return _selected_chunk_key
	if is_instance_valid(_world_map_manager):
		return _world_map_manager.get_active_chunk_key()
	return ""

func _create_chunk_from_coordinates() -> void:
	if not is_instance_valid(_world_map_manager):
		_status("World Map 模块尚未准备好。", true)
		return
	_sync_chunk_state_from_preview()
	var coordinate := Vector2i(int(_chunk_x_spin.value), int(_chunk_z_spin.value))
	var result: Dictionary = _world_map_manager.create_chunk(coordinate, true)
	if not bool(result.get("ok", false)):
		_status(str(result.get("message", "创建 Chunk 失败。")), true)
		return
	_selected_chunk_key = str(result["chunk"].get("key", ""))
	_refresh_chunk_list()
	_mark_dirty()
	_status("已创建空 Chunk：%s；可加载后继续编辑。" % _selected_chunk_key)

func _partition_current_world() -> void:
	if not is_instance_valid(_world_map_manager):
		_status("World Map 模块尚未准备好。", true)
		return
	var result := _sync_chunk_state_from_preview()
	_mark_dirty()
	_status("已按世界坐标划分 %d 个 Chunk，共 %d 个对象。" % [
		int(result.get("chunk_count", 0)),
		int(result.get("object_count", 0))
	])

func _load_selected_chunk() -> void:
	var key := _get_selected_chunk_key()
	if key == "" or not is_instance_valid(_world_map_manager):
		_status("请先选择一个 Chunk。", true)
		return
	var already_loaded: bool = _world_map_manager.is_chunk_loaded(key)
	_sync_chunk_state_from_preview()
	var result: Dictionary = _world_map_manager.load_chunk(key)
	if not bool(result.get("ok", false)):
		_status(str(result.get("message", "加载 Chunk 失败。")), true)
		return
	if already_loaded:
		_refresh_chunk_list()
		_status("Chunk 已经加载：%s。" % key)
		return
	var loaded_result := _append_preview_objects(_world_map_manager.get_chunk_objects(key))
	_refresh_chunk_list()
	_mark_dirty()
	_status("已加载 %s：加入 %d 个对象。" % [key, int(loaded_result.get("loaded_count", 0))])

func _unload_selected_chunk() -> void:
	var key := _get_selected_chunk_key()
	if key == "" or not is_instance_valid(_world_map_manager):
		_status("请先选择一个 Chunk。", true)
		return
	_sync_chunk_state_from_preview()
	var result: Dictionary = _world_map_manager.unload_chunk(key)
	if not bool(result.get("ok", false)):
		_status(str(result.get("message", "卸载 Chunk 失败。")), true)
		return
	if is_instance_valid(_placed_preview_root):
		for child in _placed_preview_root.get_children():
			var node := child as Node3D
			if node == null or str(node.get_meta("chunk_key", "")) != key:
				continue
			if _selected_preview_node == node:
				_selected_preview_node = null
			_placed_preview_root.remove_child(node)
			node.queue_free()
	_clear_property_panel()
	_refresh_placed_object_list()
	_update_placed_preview_camera()
	_refresh_chunk_list()
	_mark_dirty()
	_status("已卸载 %s；对象数据仍保留在 World Map 内存索引中。" % key)

func _edit_selected_chunk() -> void:
	var key := _get_selected_chunk_key()
	if key == "" or not is_instance_valid(_world_map_manager):
		_status("请先选择一个 Chunk。", true)
		return
	if not _world_map_manager.is_chunk_loaded(key):
		_load_selected_chunk()
	_world_map_manager.set_active_chunk(key)
	_refresh_chunk_list()
	_status("当前编辑 Chunk：%s；W/E/R 和属性面板会继续作用于其中的 Node3D 对象。" % key)

func _append_preview_objects(objects) -> Dictionary:
	if not objects is Array:
		return {"ok": false, "message": "Chunk objects 必须是数组。", "loaded_count": 0, "skipped_count": 0}
	var loaded_count := 0
	var skipped_count := 0
	for object_data in objects:
		if not object_data is Dictionary:
			skipped_count += 1
			continue
		var data: Dictionary = object_data
		var object_kind: String = str(data.get("kind", "asset"))
		var wrapper: Node3D
		if object_kind == "vegetation_multimesh":
			wrapper = _create_vegetation_preview_wrapper(data, _placed_preview_root.get_child_count() + 1)
		elif object_kind == "primitive":
			wrapper = _create_procedural_preview_wrapper(data, _placed_preview_root.get_child_count() + 1)
		else:
			var asset_path: String = _world_data_store.resolve_asset_path(
				str(data.get("asset_path", "")),
				str(data.get("asset", ""))
			)
			if asset_path == "":
				skipped_count += 1
				continue
			var record: Dictionary = _asset_by_path.get(asset_path, {})
			if record.is_empty():
				record = {
					"path": asset_path,
					"name": str(data.get("asset_name", asset_path.get_file().get_basename())),
					"asset_id": str(data.get("asset_id", "")),
					"category": str(data.get("category", _infer_category(asset_path))),
					"status": "loaded_from_chunk"
				}
			wrapper = _create_preview_wrapper(record, asset_path, _placed_preview_root.get_child_count() + 1)
		if wrapper == null:
			skipped_count += 1
			continue
		wrapper.position = _vector3_from_value(data.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
		wrapper.rotation_degrees = _vector3_from_value(data.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)
		wrapper.scale = _vector3_from_value(data.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
		_apply_chunk_metadata_to_node(wrapper, data)
		_placed_preview_root.add_child(wrapper)
		loaded_count += 1
		if _selected_preview_node == null:
			_selected_preview_node = wrapper
	_preview_mode.selected = 1
	_on_preview_mode_changed(1)
	_refresh_placed_object_list()
	if _selected_preview_node != null and is_instance_valid(_selected_preview_node):
		_update_property_panel_from_node(_selected_preview_node)
	_update_placed_preview_camera()
	return {"ok": true, "loaded_count": loaded_count, "skipped_count": skipped_count}

func _paint_current_chunk_vegetation() -> void:
	if not is_instance_valid(_vegetation_painter) or not is_instance_valid(_world_map_manager):
		_status("Vegetation Painter 尚未准备好。", true)
		return
	var tree_record := _selected_vegetation_asset_record()
	if tree_record.is_empty():
		_status("请先选择一个 Trees 资源。", true)
		return
	if _world_map_manager.get_chunk_keys().is_empty():
		var create_result: Dictionary = _world_map_manager.create_chunk(Vector2i.ZERO, true)
		if not bool(create_result.get("ok", false)):
			_status(str(create_result.get("message", "无法创建默认 Chunk。")), true)
			return
		_selected_chunk_key = "Chunk_0_0"
	if _get_selected_chunk_key() == "":
		_refresh_chunk_list()
	var key := _get_selected_chunk_key()
	if key == "":
		_status("请先选择一个 Chunk。", true)
		return
	if not _world_map_manager.is_chunk_loaded(key):
		var load_result: Dictionary = _world_map_manager.load_chunk(key)
		if not bool(load_result.get("ok", false)):
			_status(str(load_result.get("message", "无法加载目标 Chunk。")), true)
			return
		_append_preview_objects(_world_map_manager.get_chunk_objects(key))
	_sync_chunk_state_from_preview()
	var chunk: Dictionary = _world_map_manager.get_chunk(key)
	var coordinate = chunk.get("coordinate", [0, 0])
	var map_data: Dictionary = _world_map_manager.build_world_map_data(_map_name_edit.text if is_instance_valid(_map_name_edit) else "preview_map")
	var parameters := {
		"chunk_coordinate": coordinate,
		"chunk_size_m": float(chunk.get("size_m", 256.0)),
		"density": _vegetation_density_spin.value / 100.0,
		"max_instances": int(_vegetation_max_spin.value),
		"seed": int(_vegetation_seed_spin.value),
		"random_rotation": _vegetation_rotation_check.button_pressed,
		"random_scale": _vegetation_scale_check.button_pressed,
		"scale_variation": _vegetation_scale_variation_spin.value / 100.0,
		"road_clearance_m": 12.0,
		"road_reduction_factor": 0.15,
		"river_influence_m": 24.0,
		"river_multiplier": 1.75
	}
	var result: Dictionary = _vegetation_painter.paint(parameters, tree_record, map_data.get("objects", []))
	if not bool(result.get("ok", false)):
		_status(str(result.get("message", "植被生成失败。")), true)
		return
	_clear_vegetation_nodes_in_chunk(key)
	var object_data: Dictionary = result.get("object", {})
	var wrapper := _create_vegetation_preview_wrapper(object_data, _placed_preview_root.get_child_count() + 1)
	if wrapper == null:
		_status("无法从树木资源创建 MultiMesh。", true)
		return
	_placed_preview_root.add_child(wrapper)
	_selected_preview_node = wrapper
	_apply_chunk_metadata_to_node(wrapper)
	_preview_mode.selected = 1
	_on_preview_mode_changed(1)
	_refresh_placed_object_list()
	_update_property_panel_from_node(wrapper)
	_update_placed_preview_camera()
	_sync_chunk_state_from_preview()
	_refresh_chunk_list()
	_mark_dirty()
	var warnings: Array = result.get("warnings", [])
	var message := "已在 %s 刷入 %d 棵树（MultiMesh）。" % [key, int(result.get("instance_count", 0))]
	if not warnings.is_empty():
		message += " 提示：" + "；".join(PackedStringArray(warnings))
	if is_instance_valid(_vegetation_status):
		_vegetation_status.text = message
	_status(message)

func _clear_current_chunk_vegetation() -> void:
	var key := _get_selected_chunk_key()
	if key == "":
		_status("请先选择一个 Chunk。", true)
		return
	_sync_chunk_state_from_preview()
	var removed := _clear_vegetation_nodes_in_chunk(key)
	_sync_chunk_state_from_preview()
	_refresh_chunk_list()
	if removed > 0:
		_mark_dirty()
	var message := "已清除 %s 中的 %d 个植被 MultiMesh 对象。" % [key, removed]
	if is_instance_valid(_vegetation_status):
		_vegetation_status.text = message
	_status(message)

func _clear_vegetation_nodes_in_chunk(key: String) -> int:
	if not is_instance_valid(_placed_preview_root):
		return 0
	var removed := 0
	for child in _placed_preview_root.get_children():
		var node := child as Node3D
		if node == null or str(node.get_meta("chunk_key", "")) != key or str(node.get_meta("object_kind", "asset")) != "vegetation_multimesh":
			continue
		if _selected_preview_node == node:
			_selected_preview_node = null
		_placed_preview_root.remove_child(node)
		node.queue_free()
		removed += 1
	if removed > 0:
		_clear_property_panel()
		_refresh_placed_object_list()
		_update_placed_preview_camera()
	return removed

func _load_world_from_json() -> void:
	if not is_instance_valid(_world_data_store):
		_status("地图保存模块尚未准备好。", true)
		return
	var result: Dictionary = _world_data_store.load_world_json(_json_path_edit.text)
	if not bool(result.get("ok", false)):
		_status(str(result.get("message", "JSON 读取失败。")), true)
		return
	var rebuild_result := _rebuild_preview_objects(result.get("objects", []))
	if not bool(rebuild_result.get("ok", false)):
		_status(str(rebuild_result.get("message", "JSON 重建失败。")), true)
		return
	var loaded_map_name := _safe_map_name(str(result.get("map_name", _map_name_edit.text)))
	if loaded_map_name != "":
		_map_name_edit.text = loaded_map_name
	_mark_clean()
	_status("已从 JSON 重建 %d 个对象。" % int(rebuild_result.get("loaded_count", 0)))

func _collect_preview_objects() -> Array[Dictionary]:
	var objects: Array[Dictionary] = []
	if not is_instance_valid(_placed_preview_root):
		return objects
	for child in _placed_preview_root.get_children():
		var node := child as Node3D
		if node == null:
			continue
		var object_kind: String = str(node.get_meta("object_kind", "asset"))
		var asset_path := str(node.get_meta("asset_path", ""))
		if object_kind != "primitive" and asset_path == "":
			continue
		var object_record: Dictionary = {
			"kind": object_kind,
			"asset": _asset_key_from_path(asset_path) if asset_path != "" else str(node.get_meta("asset_id", "__generated__")),
			"asset_path": asset_path,
			"asset_id": str(node.get_meta("asset_id", "")),
			"asset_name": str(node.get_meta("asset_name", node.name)),
			"category": str(node.get_meta("category", "Props")),
			"position": _vector_to_array(node.position),
			"rotation": _vector_to_array(node.rotation_degrees),
			"scale": _vector_to_array(node.scale),
			"primitive_type": str(node.get_meta("primitive_type", "")),
			"dimensions": node.get_meta("dimensions", [1.0, 0.08, 1.0]),
			"color": node.get_meta("color", [0.25, 0.19, 0.13, 1.0]),
			"generator_role": str(node.get_meta("generator_role", "")),
			"generator_index": int(node.get_meta("generator_index", -1)),
			"generator_version": str(node.get_meta("generator_version", "")),
			"chunk_key": str(node.get_meta("chunk_key", "")),
			"chunk_coordinate": node.get_meta("chunk_coordinate", [0, 0]),
			"chunk_size_m": float(node.get_meta("chunk_size_m", 256.0)),
			"instance_count": int(node.get_meta("instance_count", 0)),
			"instance_transforms": node.get_meta("instance_transforms", []),
			"density": float(node.get_meta("density", 0.0)),
			"max_instances": int(node.get_meta("max_instances", 0)),
			"random_rotation": bool(node.get_meta("random_rotation", false)),
			"random_scale": bool(node.get_meta("random_scale", false)),
			"scale_variation": float(node.get_meta("scale_variation", 0.0)),
			"road_clearance_m": float(node.get_meta("road_clearance_m", 0.0)),
			"road_reduction_factor": float(node.get_meta("road_reduction_factor", 1.0)),
			"river_influence_m": float(node.get_meta("river_influence_m", 0.0)),
			"river_multiplier": float(node.get_meta("river_multiplier", 1.0)),
			"seed": int(node.get_meta("seed", 0)),
			"vegetation_version": str(node.get_meta("vegetation_version", ""))
		}
		objects.append(object_record)
	return objects

func _rebuild_preview_objects(objects) -> Dictionary:
	if not objects is Array:
		return {"ok": false, "message": "JSON 的 objects 字段必须是数组。"}
	if is_instance_valid(_world_map_manager):
		_world_map_manager.reset()
	_selected_chunk_key = ""
	_clear_placed_preview_objects_immediate()
	var loaded_count := 0
	var skipped_count := 0
	for object_data in objects:
		if not object_data is Dictionary:
			skipped_count += 1
			continue
		var object_kind: String = str(object_data.get("kind", "asset"))
		var wrapper: Node3D
		if object_kind == "vegetation_multimesh":
			wrapper = _create_vegetation_preview_wrapper(object_data, loaded_count + 1)
		elif object_kind == "primitive":
			wrapper = _create_procedural_preview_wrapper(object_data, loaded_count + 1)
		else:
			var asset_path: String = _world_data_store.resolve_asset_path(
				str(object_data.get("asset_path", "")),
				str(object_data.get("asset", ""))
			)
			if asset_path == "":
				push_warning("预览对象跳过：资产路径无法解析 %s（%s）" % [str(object_data.get("asset_name", "")), str(object_data.get("asset_id", ""))])
				skipped_count += 1
				continue
			var record: Dictionary = _asset_by_path.get(asset_path, {})
			if record.is_empty():
				record = {
					"path": asset_path,
					"name": str(object_data.get("asset_name", asset_path.get_file().get_basename())),
					"asset_id": str(object_data.get("asset_id", "")),
					"category": str(object_data.get("category", _infer_category(asset_path))),
					"status": "loaded_from_json"
				}
			wrapper = _create_preview_wrapper(record, asset_path, loaded_count + 1)
			if wrapper == null:
				push_warning("预览对象实例化失败：%s" % asset_path)
		if wrapper == null:
			skipped_count += 1
			continue
		wrapper.position = _vector3_from_value(object_data.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
		wrapper.rotation_degrees = _vector3_from_value(object_data.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)
		wrapper.scale = _vector3_from_value(object_data.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
		_apply_chunk_metadata_to_node(wrapper, object_data)
		_placed_preview_root.add_child(wrapper)
		loaded_count += 1
		if loaded_count == 1:
			_selected_preview_node = wrapper
	_preview_mode.selected = 1
	_on_preview_mode_changed(1)
	_refresh_placed_object_list()
	if _selected_preview_node != null and is_instance_valid(_selected_preview_node):
		_update_property_panel_from_node(_selected_preview_node)
	else:
		_clear_property_panel()
	_update_placed_preview_camera()
	_sync_chunk_state_from_preview()
	return {"ok": true, "loaded_count": loaded_count, "skipped_count": skipped_count}

func _clear_placed_preview_objects_immediate() -> void:
	if not is_instance_valid(_placed_preview_root):
		return
	_selected_preview_node = null
	for child in _placed_preview_root.get_children():
		_placed_preview_root.remove_child(child)
		child.queue_free()

func _safe_map_name(value: String) -> String:
	return WorldEditorDockUtils.safe_map_name(value)

func _asset_key_from_path(asset_path: String) -> String:
	for root_path in [PRIMARY_ASSET_ROOT, PROJECT_ASSET_ROOT]:
		var prefix: String = str(root_path) + "/"
		if asset_path.begins_with(prefix):
			return asset_path.trim_prefix(prefix).get_basename()
	return asset_path.trim_prefix("res://").get_basename()

func _vector3_from_value(value, fallback: Vector3) -> Vector3:
	return WorldEditorDockUtils.vector3_from_value(value, fallback)

func _vector_to_array(value: Vector3) -> Array:
	return WorldEditorDockUtils.vector_to_array(value)

func _color_from_value(value, fallback: Color) -> Color:
	return WorldEditorDockUtils.color_from_value(value, fallback)

func _create_procedural_preview_wrapper(object_data: Dictionary, ordinal: int) -> Node3D:
	var primitive_type: String = str(object_data.get("primitive_type", ""))
	if primitive_type not in ["road", "zone", "landmark", "spawn", "exit"]:
		_status("跳过未知程序化对象：%s" % primitive_type, true)
		return null
	var wrapper := Node3D.new()
	var object_name: String = str(object_data.get("asset_name", "Primitive"))
	wrapper.name = "Generated_%s_%02d" % [object_name, ordinal]
	wrapper.set_meta("object_kind", "primitive")
	wrapper.set_meta("primitive_type", primitive_type)
	wrapper.set_meta("asset_id", str(object_data.get("asset_id", "generator.primitive")))
	wrapper.set_meta("asset_path", "")
	wrapper.set_meta("asset_name", object_name)
	wrapper.set_meta("category", str(object_data.get("category", "Props")))
	wrapper.set_meta("dimensions", object_data.get("dimensions", [1.0, 0.08, 1.0]))
	wrapper.set_meta("color", object_data.get("color", [0.25, 0.19, 0.13, 1.0]))
	wrapper.set_meta("generator_role", str(object_data.get("generator_role", primitive_type)))
	wrapper.set_meta("generator_index", int(object_data.get("generator_index", ordinal)))
	wrapper.set_meta("generator_version", str(object_data.get("generator_version", "")))
	wrapper.set_meta("chunk_key", str(object_data.get("chunk_key", "")))
	wrapper.set_meta("chunk_coordinate", object_data.get("chunk_coordinate", [0, 0]))
	wrapper.set_meta("chunk_size_m", float(object_data.get("chunk_size_m", 256.0)))
	# 设计模式附加元数据（landmark/zone/spawn/exit），保证 _collect_preview_objects 回存兼容
	for meta_key in ["landmark_id", "location_zone", "asset_required", "exit_id", "zone_id", "intensity", "to"]:
		if object_data.has(meta_key):
			wrapper.set_meta(meta_key, object_data[meta_key])
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "GeneratedPrimitiveMesh"
	var primitive_mesh := BoxMesh.new()
	var default_size := Vector3(1.0, 0.08, 1.0) if primitive_type == "road" else Vector3(8.0, 0.4, 8.0)
	primitive_mesh.size = _vector3_from_value(object_data.get("dimensions", [default_size.x, default_size.y, default_size.z]), default_size)
	mesh_instance.mesh = primitive_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = _color_from_value(object_data.get("color", _primitive_default_color(primitive_type)), _primitive_default_color(primitive_type))
	material.roughness = 0.95
	if primitive_type == "zone":
		# 分区占位半透明，便于透视后续对象
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.alpha = 0.45
	mesh_instance.material_override = material
	wrapper.add_child(mesh_instance)
	return wrapper

func _primitive_default_color(primitive_type: String) -> Color:
	match primitive_type:
		"zone":
			return Color(0.45, 0.55, 0.7, 0.45)
		"landmark":
			return Color(0.95, 0.55, 0.15, 1.0)
		"spawn":
			return Color(0.25, 0.85, 0.35, 1.0)
		"exit":
			return Color(0.3, 0.5, 0.95, 1.0)
		_:
			return Color(0.25, 0.19, 0.13, 1.0)

func _create_vegetation_preview_wrapper(object_data: Dictionary, ordinal: int) -> Node3D:
	var asset_path := str(object_data.get("asset_path", "")).strip_edges()
	if asset_path == "":
		_status("植被对象缺少树木资源路径。", true)
		return null
	var packed := ResourceLoader.load(asset_path, "PackedScene") as PackedScene
	if packed == null:
		_status("无法加载植被资源：%s" % asset_path, true)
		return null
	var source_instance := packed.instantiate()
	if source_instance == null:
		_status("无法实例化植被资源：%s" % asset_path, true)
		return null
	var source_mesh_instance: MeshInstance3D
	if source_instance is MeshInstance3D:
		source_mesh_instance = source_instance as MeshInstance3D
	else:
		var mesh_nodes: Array[Node] = source_instance.find_children("*", "MeshInstance3D", true, false)
		for node in mesh_nodes:
			var candidate := node as MeshInstance3D
			if candidate != null and candidate.mesh != null:
				source_mesh_instance = candidate
				break
	if source_mesh_instance == null or source_mesh_instance.mesh == null:
		source_instance.queue_free()
		_status("植被资源没有可用 Mesh：%s" % asset_path, true)
		return null
	var wrapper := Node3D.new()
	var asset_name := str(object_data.get("asset_name", asset_path.get_file().get_basename()))
	wrapper.name = "Vegetation_%s_%02d" % [asset_name, ordinal]
	wrapper.set_meta("object_kind", "vegetation_multimesh")
	wrapper.set_meta("primitive_type", "vegetation")
	wrapper.set_meta("asset_id", str(object_data.get("asset_id", "")))
	wrapper.set_meta("asset_path", asset_path)
	wrapper.set_meta("asset_name", asset_name)
	wrapper.set_meta("category", str(object_data.get("category", "Trees")))
	wrapper.set_meta("instance_count", int(object_data.get("instance_count", 0)))
	wrapper.set_meta("instance_transforms", object_data.get("instance_transforms", []))
	wrapper.set_meta("chunk_key", str(object_data.get("chunk_key", "")))
	wrapper.set_meta("chunk_coordinate", object_data.get("chunk_coordinate", [0, 0]))
	wrapper.set_meta("chunk_size_m", float(object_data.get("chunk_size_m", 256.0)))
	wrapper.set_meta("density", float(object_data.get("density", 0.0)))
	wrapper.set_meta("max_instances", int(object_data.get("max_instances", 0)))
	wrapper.set_meta("random_rotation", bool(object_data.get("random_rotation", false)))
	wrapper.set_meta("random_scale", bool(object_data.get("random_scale", false)))
	wrapper.set_meta("scale_variation", float(object_data.get("scale_variation", 0.0)))
	wrapper.set_meta("road_clearance_m", float(object_data.get("road_clearance_m", 0.0)))
	wrapper.set_meta("road_reduction_factor", float(object_data.get("road_reduction_factor", 1.0)))
	wrapper.set_meta("river_influence_m", float(object_data.get("river_influence_m", 0.0)))
	wrapper.set_meta("river_multiplier", float(object_data.get("river_multiplier", 1.0)))
	wrapper.set_meta("seed", int(object_data.get("seed", 0)))
	wrapper.set_meta("generator_role", str(object_data.get("generator_role", "vegetation")))
	wrapper.set_meta("vegetation_version", str(object_data.get("vegetation_version", "")))
	wrapper.position = _vector3_from_value(object_data.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	wrapper.rotation_degrees = _vector3_from_value(object_data.get("rotation", [0.0, 0.0, 0.0]), Vector3.ZERO)
	wrapper.scale = _vector3_from_value(object_data.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
	var multimesh_instance := MultiMeshInstance3D.new()
	multimesh_instance.name = "VegetationMultiMesh"
	multimesh_instance.multimesh = _build_preview_multimesh(source_mesh_instance.mesh, object_data.get("instance_transforms", []))
	if source_mesh_instance.material_override != null:
		multimesh_instance.material_override = source_mesh_instance.material_override
	wrapper.add_child(multimesh_instance)
	source_instance.queue_free()
	return wrapper

func _build_preview_multimesh(source_mesh: Mesh, instance_values) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = false
	var values: Array = instance_values if instance_values is Array else []
	multimesh.instance_count = values.size()
	multimesh.mesh = source_mesh
	for index in values.size():
		multimesh.set_instance_transform(index, _transform_from_instance_value(values[index]))
	return multimesh

func _transform_from_instance_value(value) -> Transform3D:
	if not value is Array or value.size() < 9:
		return Transform3D.IDENTITY
	var position := Vector3(float(value[0]), float(value[1]), float(value[2]))
	var rotation := Vector3(deg_to_rad(float(value[3])), deg_to_rad(float(value[4])), deg_to_rad(float(value[5])))
	var scale := Vector3(float(value[6]), float(value[7]), float(value[8]))
	return Transform3D(Basis.from_euler(rotation).scaled(scale), position)


# ==== 分区 5：预览对象/视口/相机/交互 ====
func _create_preview_wrapper(record: Dictionary, asset_path: String, ordinal: int) -> Node3D:
	var packed := ResourceLoader.load(asset_path, "PackedScene") as PackedScene
	if packed == null:
		_status("无法加载资源：%s" % asset_path, true)
		return null
	var instance := packed.instantiate()
	if instance == null:
		_status("无法实例化资源：%s" % asset_path, true)
		return null
	var wrapper := Node3D.new()
	wrapper.name = "Preview_%s_%02d" % [str(record.get("name", "Asset")), ordinal]
	wrapper.set_meta("asset_id", str(record.get("asset_id", "")))
	wrapper.set_meta("asset_path", asset_path)
	wrapper.set_meta("asset_name", str(record.get("name", "")))
	wrapper.set_meta("category", _normalize_category(record))
	wrapper.set_meta("chunk_key", str(record.get("chunk_key", "")))
	wrapper.set_meta("chunk_coordinate", record.get("chunk_coordinate", [0, 0]))
	wrapper.set_meta("chunk_size_m", float(record.get("chunk_size_m", 256.0)))
	wrapper.add_child(instance)
	return wrapper

func _drop_position_to_ground(local_position: Vector2) -> Vector3:
	if not is_instance_valid(_preview_camera) or not is_instance_valid(_preview_drop_area):
		return Vector3.ZERO
	var area_size := _preview_drop_area.size
	if area_size.x <= 0.0 or area_size.y <= 0.0:
		return Vector3.ZERO
	var viewport_position := Vector2(
		local_position.x / area_size.x * float(_preview_viewport.size.x),
		local_position.y / area_size.y * float(_preview_viewport.size.y)
	)
	var origin := _preview_camera.project_ray_origin(viewport_position)
	var direction := _preview_camera.project_ray_normal(viewport_position)
	if abs(direction.y) < 0.001:
		return Vector3.ZERO
	var distance := -origin.y / direction.y
	return origin + direction * distance

func _terrain_brush_center_from_view(local_position: Vector2) -> Vector2:
	if not is_instance_valid(_terrain_mesh_node) or _terrain_data.is_empty():
		return Vector2(-1.0, -1.0)
	var world_point := _drop_position_to_ground(local_position)
	var terrain_local := world_point - _terrain_mesh_node.position
	var resolution := int(_terrain_data.get("resolution", 0))
	var spacing := float(_terrain_data.get("sample_spacing_m", 1.0))
	var span := float(resolution - 1) * spacing
	if terrain_local.x < 0.0 or terrain_local.z < 0.0 or terrain_local.x > span or terrain_local.z > span:
		return Vector2(-1.0, -1.0)
	return Vector2(terrain_local.x, terrain_local.z)

func _on_preview_mode_changed(index: int) -> void:
	var show_asset := index == 0
	_asset_preview_root.visible = show_asset
	_placed_preview_root.visible = not show_asset
	if is_instance_valid(_selection_marker):
		_selection_marker.visible = not show_asset and _selected_preview_node != null and is_instance_valid(_selected_preview_node)
	if show_asset:
		_refresh_selected_asset_preview()
	else:
		_apply_preview_camera()
		_update_placed_preview_camera()

func _refresh_placed_object_list() -> void:
	if not is_instance_valid(_placed_object_list) or not is_instance_valid(_placed_preview_root):
		return
	_placed_object_list.clear()
	_last_placed_count = _placed_preview_root.get_child_count()
	for child in _placed_preview_root.get_children():
		var node := child as Node3D
		if node == null:
			continue
		var category := str(node.get_meta("category", "未分类"))
		var item_index := _placed_object_list.add_item("%s [%s]" % [node.name, category])
		_placed_object_list.set_item_metadata(item_index, node.get_instance_id())
	if _selected_preview_node != null and is_instance_valid(_selected_preview_node):
		for index in _placed_object_list.item_count:
			if int(_placed_object_list.get_item_metadata(index)) == _selected_preview_node.get_instance_id():
				_placed_object_list.select(index)
				break
	_refresh_scene_tree()

func _refresh_scene_tree() -> void:
	if not is_instance_valid(_scene_tree) or not is_instance_valid(_placed_preview_root):
		return
	_scene_tree.clear()
	var root := _scene_tree.create_item()
	var object_count := _placed_preview_root.get_child_count()
	root.set_text(0, "当前场景  ·  %d 个对象" % object_count)
	var query := _scene_search_edit.text.strip_edges().to_lower() if is_instance_valid(_scene_search_edit) else ""
	var category_items: Dictionary = {}
	var visible_count := 0
	for child in _placed_preview_root.get_children():
		var node := child as Node3D
		if node == null:
			continue
		var category := str(node.get_meta("category", "未分类"))
		var object_name := str(node.get_meta("asset_name", node.name))
		var search_text := "%s %s %s" % [object_name, node.name, category]
		if query != "" and not search_text.to_lower().contains(query):
			continue
		if not category_items.has(category):
			var category_item := _scene_tree.create_item(root)
			category_item.set_text(0, "%s" % category)
			category_item.set_selectable(0, false)
			category_items[category] = category_item
		var parent: TreeItem = category_items[category]
		var item := _scene_tree.create_item(parent)
		item.set_text(0, "%s  ·  %s" % [object_name, node.name])
		item.set_metadata(0, node.get_instance_id())
		item.set_tooltip_text(0, "Chunk：%s\nasset_path：%s" % [
			str(node.get_meta("chunk_key", "未划分")),
			str(node.get_meta("asset_path", "程序化对象"))
		])
		visible_count += 1
		if _selected_preview_node == node:
			item.select(0)
	if visible_count == 0 and object_count > 0:
		var empty_item := _scene_tree.create_item(root)
		empty_item.set_text(0, "没有匹配的对象")
		empty_item.set_selectable(0, false)

func _on_scene_search_changed(_text: String = "") -> void:
	_refresh_scene_tree()

func _on_scene_tree_selected(item: TreeItem = null, _column: int = 0) -> void:
	if item == null:
		return
	var metadata = item.get_metadata(0)
	if metadata == null or not (metadata is int):
		return
	var selected := instance_from_id(int(metadata)) as Node3D
	if selected == null or not is_instance_valid(selected):
		return
	_selected_preview_node = selected
	_preview_mode.selected = 1
	_on_preview_mode_changed(1)
	_update_property_panel_from_node(selected)
	_update_selection_marker()
	_preview_drop_area.grab_focus()

func _on_placed_object_selected(index: int) -> void:
	if index < 0 or index >= _placed_object_list.item_count:
		return
	_selected_preview_node = instance_from_id(int(_placed_object_list.get_item_metadata(index))) as Node3D
	if _selected_preview_node == null or not is_instance_valid(_selected_preview_node):
		return
	_preview_mode.selected = 1
	_on_preview_mode_changed(1)
	_update_property_panel_from_node(_selected_preview_node)
	_preview_drop_area.grab_focus()

func _set_tool_mode(mode: String) -> void:
	if mode not in ["move", "rotate", "scale"]:
		return
	_tool_mode = mode
	if is_instance_valid(_tool_mode_label):
		_tool_mode_label.text = "当前：%s" % {"move": "移动", "rotate": "旋转", "scale": "缩放"}.get(mode, mode)
	if is_instance_valid(_preview_status):
		_preview_status.text = "工具已切换为：%s" % _tool_mode_label.text
	if is_instance_valid(_preview_drop_area) and _preview_drop_area.is_inside_tree():
		call_deferred("_focus_preview_drop_area")

func _focus_preview_drop_area() -> void:
	if not is_instance_valid(_preview_drop_area) or not _preview_drop_area.is_inside_tree():
		return
	_preview_drop_area.set_focus_mode(Control.FOCUS_ALL)
	_preview_drop_area.set_focus_behavior_recursive(Control.FOCUS_BEHAVIOR_ENABLED)
	_preview_drop_area.grab_focus()


# ==== 分区 6：视口交互（输入/相机/选择/变换） ====
func _on_preview_input(event: InputEvent, local_position: Vector2) -> void:
	_preview_drop_area.grab_focus()
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_preview_camera(1.0)
			return
		if mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_preview_camera(-1.0)
			return
		if mouse_button.button_index == MOUSE_BUTTON_MIDDLE:
			_camera_navigation_mode = "pan" if mouse_button.pressed else ""
			_camera_last_mouse = local_position
			return
		if mouse_button.button_index == MOUSE_BUTTON_LEFT and (mouse_button.alt_pressed or _camera_navigation_mode == "orbit"):
			_camera_navigation_mode = "orbit" if mouse_button.pressed else ""
			_camera_last_mouse = local_position
			return
		if mouse_button.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse_button.pressed:
			if is_instance_valid(_terrain_mouse_check) and _terrain_mouse_check.button_pressed and _preview_mode.selected == 1:
				var terrain_center := _terrain_brush_center_from_view(local_position)
				if terrain_center.x >= 0.0:
					_apply_terrain_height_brush(terrain_center)
					return
			if _preview_mode.selected != 1:
				return
			_selected_preview_node = _pick_preview_node(local_position)
			if _selected_preview_node != null:
				_update_property_panel_from_node(_selected_preview_node)
				_refresh_placed_object_list()
				_is_transform_dragging = true
				_drag_start_position = _selected_preview_node.position
				_drag_start_rotation = _selected_preview_node.rotation_degrees
				_drag_start_scale = _selected_preview_node.scale
			else:
				_selected_preview_node = null
				_clear_property_panel()
				_refresh_placed_object_list()
		else:
			if is_instance_valid(_terrain_mouse_check) and _terrain_mouse_check.button_pressed:
				return
			_is_transform_dragging = false
			if _selected_preview_node != null and is_instance_valid(_selected_preview_node):
				_commit_transform_change(_selected_preview_node, _drag_start_position, _drag_start_rotation, _drag_start_scale, "Transform MMORPG World Editor Asset")
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if is_instance_valid(_terrain_mouse_check) and _terrain_mouse_check.button_pressed and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var terrain_center := _terrain_brush_center_from_view(local_position)
			if terrain_center.x >= 0.0:
				_apply_terrain_height_brush(terrain_center)
			return
		if _camera_navigation_mode != "":
			_apply_camera_drag(motion.relative)
			return
		if _is_transform_dragging and _selected_preview_node != null and is_instance_valid(_selected_preview_node):
			_apply_mouse_transform(motion.relative)

func _apply_camera_drag(relative: Vector2) -> void:
	if not is_instance_valid(_preview_camera):
		return
	if _camera_navigation_mode == "orbit":
		_preview_camera_yaw -= relative.x * 0.45
		_preview_camera_pitch = clampf(_preview_camera_pitch + relative.y * 0.35, 10.0, 82.0)
	else:
		var right := _preview_camera.global_transform.basis.x.normalized()
		var forward := -_preview_camera.global_transform.basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var pan_scale := maxf(_preview_camera_distance, 2.0) * 0.002
		_preview_camera_target -= right * relative.x * pan_scale
		_preview_camera_target += forward * relative.y * pan_scale
	_preview_camera_initialized = true
	_apply_preview_camera()

func _zoom_preview_camera(direction: float) -> void:
	if not is_instance_valid(_preview_camera):
		return
	_preview_camera_distance = clampf(_preview_camera_distance * (0.82 if direction > 0.0 else 1.22), 1.5, 10000.0)
	_apply_preview_camera()

func _apply_preview_camera() -> void:
	if not is_instance_valid(_preview_camera):
		return
	var yaw := deg_to_rad(_preview_camera_yaw)
	var pitch := deg_to_rad(_preview_camera_pitch)
	var direction := Vector3(cos(yaw) * cos(pitch), sin(pitch), sin(yaw) * cos(pitch))
	_preview_camera.position = _preview_camera_target + direction * _preview_camera_distance
	_preview_camera.look_at(_preview_camera_target, Vector3.UP)
	if _preview_camera_orthographic:
		_preview_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_preview_camera.size = clampf(_preview_camera_distance * 1.15, 4.0, 10000.0)
	else:
		_preview_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_preview_camera.fov = 42.0

func _on_view_mode_selected(index: int) -> void:
	_preview_camera_orthographic = index == 1
	if _preview_camera_orthographic:
		_preview_camera_pitch = 82.0
		_preview_camera_yaw = 0.0
	else:
		_preview_camera_pitch = 38.0
		_preview_camera_yaw = 45.0
	_apply_preview_camera()
	_status("视图已切换为：%s。" % _view_mode_option.get_item_text(index))

func _on_grid_visibility_toggled(enabled: bool) -> void:
	if is_instance_valid(_preview_grid):
		_preview_grid.visible = enabled
	if is_instance_valid(_preview_axes):
		_preview_axes.visible = enabled

func _frame_all_preview() -> void:
	var focus_scene := is_instance_valid(_preview_mode) and _preview_mode.selected == 1
	var focus_root: Node3D = _placed_preview_root if focus_scene else _asset_preview_root
	if not is_instance_valid(focus_root):
		return
	var bounds := _calculate_bounds(focus_root)
	if bounds.size.length() < 0.01:
		_preview_camera_target = Vector3.ZERO
		_preview_camera_distance = 16.0
	else:
		_preview_camera_target = bounds.position + bounds.size * 0.5
		_preview_camera_distance = maxf(bounds.size.length() * 1.35, 4.0)
	_preview_camera_initialized = true
	_apply_preview_camera()
	_update_selection_marker()
	_status("已聚焦当前场景全部对象。")

func _frame_selected_preview() -> void:
	if _selected_preview_node == null or not is_instance_valid(_selected_preview_node):
		_status("请先选择一个场景对象。", true)
		return
	var bounds := _calculate_bounds(_selected_preview_node)
	var local_center := bounds.position + bounds.size * 0.5
	_preview_camera_target = _selected_preview_node.global_transform * local_center
	_preview_camera_distance = maxf(bounds.size.length() * 1.8, 4.0)
	_preview_camera_initialized = true
	_apply_preview_camera()
	_update_selection_marker()
	_status("已聚焦：%s。" % str(_selected_preview_node.get_meta("asset_name", _selected_preview_node.name)))

func _pick_preview_node(local_position: Vector2) -> Node3D:
	if not is_instance_valid(_preview_camera) or not is_instance_valid(_placed_preview_root):
		return null
	var viewport_position := _to_viewport_position(local_position)
	var ray_origin := _preview_camera.project_ray_origin(viewport_position)
	var ray_direction := _preview_camera.project_ray_normal(viewport_position).normalized()
	var closest_node: Node3D
	var closest_distance := INF
	for child in _placed_preview_root.get_children():
		var node := child as Node3D
		if node == null:
			continue
		var bounds := _calculate_bounds(node)
		if bounds.size.length() < 0.01:
			continue
		var center := node.global_transform * (bounds.position + bounds.size * 0.5)
		var radius: float = float(bounds.size.length()) * 0.5 * maxf(node.scale.x, maxf(node.scale.y, node.scale.z))
		var distance := _ray_sphere_distance(ray_origin, ray_direction, center, max(radius, 0.1))
		if distance >= 0.0 and distance < closest_distance:
			closest_distance = distance
			closest_node = node
	return closest_node

func _ray_sphere_distance(origin: Vector3, direction: Vector3, center: Vector3, radius: float) -> float:
	return WorldEditorDockUtils.ray_sphere_distance(origin, direction, center, radius)

func _apply_mouse_transform(relative: Vector2) -> void:
	if _selected_preview_node == null or not is_instance_valid(_selected_preview_node):
		return
	match _tool_mode:
		"move":
			var position := _selected_preview_node.position + Vector3(relative.x * 0.02, 0.0, relative.y * 0.02)
			_selected_preview_node.position = _snap_position(position)
		"rotate":
			_selected_preview_node.rotation_degrees.y += relative.x * 0.8
		"scale":
			var factor := clamp(1.0 - relative.y * 0.01, 0.1, 10.0)
			_selected_preview_node.scale = _selected_preview_node.scale * factor
	_update_property_panel_from_node(_selected_preview_node)
	_update_placed_preview_camera()

func _snap_position(position: Vector3) -> Vector3:
	if not is_instance_valid(_grid_snap_check) or not _grid_snap_check.button_pressed:
		return position
	var step := _grid_step()
	return Vector3(snappedf(position.x, step), position.y, snappedf(position.z, step))

func _grid_step() -> float:
	if not is_instance_valid(_grid_snap_option):
		return 0.5
	return [0.5, 1.0, 5.0][_grid_snap_option.selected]

func _to_viewport_position(local_position: Vector2) -> Vector2:
	var area_size := _preview_drop_area.size
	if area_size.x <= 0.0 or area_size.y <= 0.0:
		return Vector2.ZERO
	return Vector2(
		local_position.x / area_size.x * float(_preview_viewport.size.x),
		local_position.y / area_size.y * float(_preview_viewport.size.y)
	)

func _commit_transform_change(node: Node3D, old_position: Vector3, old_rotation: Vector3, old_scale: Vector3, action_name: String) -> void:
	if node == null or not is_instance_valid(node):
		return
	var new_position := node.position
	var new_rotation := node.rotation_degrees
	var new_scale := node.scale
	if new_position.is_equal_approx(old_position) and new_rotation.is_equal_approx(old_rotation) and new_scale.is_equal_approx(old_scale):
		return
	_undo_redo.create_action(action_name)
	_undo_redo.add_do_method(node, "set_position", new_position)
	_undo_redo.add_do_method(node, "set_rotation_degrees", new_rotation)
	_undo_redo.add_do_method(node, "set_scale", new_scale)
	_undo_redo.add_undo_method(node, "set_position", old_position)
	_undo_redo.add_undo_method(node, "set_rotation_degrees", old_rotation)
	_undo_redo.add_undo_method(node, "set_scale", old_scale)
	_undo_redo.commit_action()
	_mark_dirty()
	_apply_chunk_metadata_to_node(node)
	_refresh_placed_object_list()
	_update_property_panel_from_node(node)

func _on_transform_field_committed(_text: String = "") -> void:
	_commit_transform_fields()

func _on_transform_field_focus_exited() -> void:
	_commit_transform_fields()

func _commit_transform_fields() -> void:
	if _transform_fields_updating or _selected_preview_node == null or not is_instance_valid(_selected_preview_node):
		return
	var old_position := _selected_preview_node.position
	var old_rotation := _selected_preview_node.rotation_degrees
	var old_scale := _selected_preview_node.scale
	var position := _read_vector_fields(_position_fields, _selected_preview_node.position)
	var rotation := _read_vector_fields(_rotation_fields, _selected_preview_node.rotation_degrees)
	var scale := _read_vector_fields(_scale_fields, _selected_preview_node.scale)
	position = _snap_position(position)
	_selected_preview_node.position = position
	_selected_preview_node.rotation_degrees = rotation
	_selected_preview_node.scale = scale
	_commit_transform_change(_selected_preview_node, old_position, old_rotation, old_scale, "Edit MMORPG World Editor Transform")
	_update_property_panel_from_node(_selected_preview_node)
	_update_placed_preview_camera()

func _read_vector_fields(fields: Array[LineEdit], fallback: Vector3) -> Vector3:
	if fields.size() < 3:
		return fallback
	var values := [fields[0].text, fields[1].text, fields[2].text]
	var output := fallback
	if str(values[0]).is_valid_float():
		output.x = float(values[0])
	if str(values[1]).is_valid_float():
		output.y = float(values[1])
	if str(values[2]).is_valid_float():
		output.z = float(values[2])
	return output

func _duplicate_selected_preview() -> void:
	if _selected_preview_node == null or not is_instance_valid(_selected_preview_node):
		_status("请先选择一个预览对象。", true)
		return
	var asset_path := str(_selected_preview_node.get_meta("asset_path", ""))
	var duplicate: Node3D
	var object_kind := str(_selected_preview_node.get_meta("object_kind", "asset"))
	if object_kind == "primitive":
		var primitive_record := {
			"kind": "primitive",
			"primitive_type": str(_selected_preview_node.get_meta("primitive_type", "road")),
			"asset_id": str(_selected_preview_node.get_meta("asset_id", "generator.road")),
			"asset_name": str(_selected_preview_node.get_meta("asset_name", "Road")),
			"category": str(_selected_preview_node.get_meta("category", "Props")),
			"dimensions": _selected_preview_node.get_meta("dimensions", [1.0, 0.08, 1.0]),
			"color": _selected_preview_node.get_meta("color", [0.25, 0.19, 0.13, 1.0]),
			"generator_role": str(_selected_preview_node.get_meta("generator_role", "road")),
			"generator_index": int(_selected_preview_node.get_meta("generator_index", -1)),
			"generator_version": str(_selected_preview_node.get_meta("generator_version", ""))
		}
		duplicate = _create_procedural_preview_wrapper(primitive_record, _placed_preview_root.get_child_count() + 1)
	elif object_kind == "vegetation_multimesh":
		var vegetation_record := {
			"kind": "vegetation_multimesh",
			"primitive_type": "vegetation",
			"asset_path": asset_path,
			"asset_id": str(_selected_preview_node.get_meta("asset_id", "")),
			"asset_name": str(_selected_preview_node.get_meta("asset_name", "Vegetation")),
			"category": str(_selected_preview_node.get_meta("category", "Trees")),
			"instance_count": int(_selected_preview_node.get_meta("instance_count", 0)),
			"instance_transforms": _selected_preview_node.get_meta("instance_transforms", []),
			"chunk_size_m": float(_selected_preview_node.get_meta("chunk_size_m", 256.0)),
			"density": float(_selected_preview_node.get_meta("density", 0.0)),
			"max_instances": int(_selected_preview_node.get_meta("max_instances", 0)),
			"random_rotation": bool(_selected_preview_node.get_meta("random_rotation", false)),
			"random_scale": bool(_selected_preview_node.get_meta("random_scale", false)),
			"scale_variation": float(_selected_preview_node.get_meta("scale_variation", 0.0)),
			"road_clearance_m": float(_selected_preview_node.get_meta("road_clearance_m", 0.0)),
			"road_reduction_factor": float(_selected_preview_node.get_meta("road_reduction_factor", 1.0)),
			"river_influence_m": float(_selected_preview_node.get_meta("river_influence_m", 0.0)),
			"river_multiplier": float(_selected_preview_node.get_meta("river_multiplier", 1.0)),
			"seed": int(_selected_preview_node.get_meta("seed", 0)),
			"generator_role": str(_selected_preview_node.get_meta("generator_role", "vegetation")),
			"vegetation_version": str(_selected_preview_node.get_meta("vegetation_version", ""))
		}
		duplicate = _create_vegetation_preview_wrapper(vegetation_record, _placed_preview_root.get_child_count() + 1)
	else:
		var record: Dictionary = _asset_by_path.get(asset_path, {})
		if record.is_empty():
			_status("选中对象缺少可用资源引用。", true)
			return
		duplicate = _create_preview_wrapper(record, asset_path, _placed_preview_root.get_child_count() + 1)
	if duplicate == null:
		return
	duplicate.position = _selected_preview_node.position + Vector3(_grid_step(), 0.0, _grid_step())
	duplicate.position = _snap_position(duplicate.position)
	duplicate.rotation_degrees = _selected_preview_node.rotation_degrees
	duplicate.scale = _selected_preview_node.scale
	_apply_chunk_metadata_to_node(duplicate)
	_undo_redo.create_action("Duplicate MMORPG World Editor Asset")
	_undo_redo.add_do_method(_placed_preview_root, "add_child", duplicate)
	_undo_redo.add_undo_method(_placed_preview_root, "remove_child", duplicate)
	_undo_redo.add_undo_reference(duplicate)
	_undo_redo.commit_action()
	_mark_dirty()
	_selected_preview_node = duplicate
	_refresh_placed_object_list()
	_update_property_panel_from_node(duplicate)
	_update_placed_preview_camera()
	_status("已复制预览对象。")

func _delete_selected_preview() -> void:
	if _selected_preview_node == null or not is_instance_valid(_selected_preview_node):
		_status("请先选择一个预览对象。", true)
		return
	var node := _selected_preview_node
	var index := node.get_index()
	_undo_redo.create_action("Delete MMORPG World Editor Asset")
	_undo_redo.add_do_method(_placed_preview_root, "remove_child", node)
	_undo_redo.add_undo_method(_placed_preview_root, "add_child", node)
	_undo_redo.add_undo_method(_placed_preview_root, "move_child", node, index)
	_undo_redo.add_undo_reference(node)
	_undo_redo.commit_action()
	_mark_dirty()
	_selected_preview_node = null
	_refresh_placed_object_list()
	_clear_property_panel()
	_update_placed_preview_camera()
	_status("已删除预览对象；可使用 Ctrl+Z 撤销。")

func _is_text_input_focused() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is SpinBox

func _shortcut_input(event: InputEvent) -> void:
	if not visible or _is_text_input_focused():
		return
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.ctrl_pressed and key_event.keycode == KEY_S:
		_save_current_world()
		get_viewport().set_input_as_handled()
	elif key_event.ctrl_pressed and key_event.keycode == KEY_D:
		_duplicate_selected_preview()
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_DELETE:
		_delete_selected_preview()
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_F:
		_frame_selected_preview()
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_HOME:
		_frame_all_preview()
		get_viewport().set_input_as_handled()
	elif not key_event.ctrl_pressed and key_event.keycode == KEY_W:
		_set_tool_mode("move")
		get_viewport().set_input_as_handled()
	elif not key_event.ctrl_pressed and key_event.keycode == KEY_E:
		_set_tool_mode("rotate")
		get_viewport().set_input_as_handled()
	elif not key_event.ctrl_pressed and key_event.keycode == KEY_R:
		_set_tool_mode("scale")
		get_viewport().set_input_as_handled()

func _update_placed_preview_camera() -> void:
	_update_selection_marker()
	if _preview_camera_initialized:
		return
	_frame_all_preview()

func _update_selection_marker() -> void:
	if not is_instance_valid(_selection_marker):
		return
	if not is_instance_valid(_preview_mode) or _preview_mode.selected != 1 or _selected_preview_node == null or not is_instance_valid(_selected_preview_node):
		_selection_marker.visible = false
		return
	var bounds := _calculate_bounds(_selected_preview_node)
	if bounds.size.length() < 0.01:
		_selection_marker.visible = false
		return
	var local_center := bounds.position + bounds.size * 0.5
	var world_center := _selected_preview_node.global_transform * local_center
	_selection_marker.position = Vector3(world_center.x, 0.035, world_center.z)
	var radius := maxf(maxf(bounds.size.x, bounds.size.z) * 0.5, 0.8)
	_selection_marker.scale = Vector3.ONE * (radius / 0.78)
	_selection_marker.visible = true

func _fit_camera_to_bounds(bounds: AABB, camera: Camera3D) -> void:
	if not is_instance_valid(camera):
		return
	if bounds.size.length() < 0.01:
		camera.look_at_from_position(Vector3(8, 7, 8), Vector3.ZERO, Vector3.UP)
		return
	var center := bounds.position + bounds.size * 0.5
	var distance := max(bounds.size.length() * 1.35, 4.0)
	camera.look_at_from_position(center + Vector3(distance * 0.7, distance * 0.55, distance * 0.7), center, Vector3.UP)

func _generate_thumbnails() -> void:
	for record in _asset_records:
		if not is_instance_valid(self):
			return
		var path := str(record.get("path", ""))
		if _thumbnail_cache.has(path):
			continue
		var texture := await _render_asset_thumbnail(record)
		if texture != null:
			_thumbnail_cache[path] = texture
			_persist_asset_preview(record, texture)
			_refresh_asset_list()

func _persist_asset_preview(record: Dictionary, texture: Texture2D) -> void:
	var preview_path := str(record.get("preview_path", ""))
	if preview_path == "" or not preview_path.begins_with("res://data/world_editor/asset_previews/"):
		return
	var image := texture.get_image()
	if image == null or image.is_empty():
		return
	var directory := preview_path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory)) != OK:
		return
	if image.save_png(preview_path) == OK:
		record["preview_generated"] = true

func _render_asset_thumbnail(record: Dictionary) -> Texture2D:
	var packed := ResourceLoader.load(str(record.get("path", "")), "PackedScene") as PackedScene
	if packed == null:
		return _create_category_thumbnail(_normalize_category(record))
	if DisplayServer.get_name().to_lower().contains("headless"):
		return _create_category_thumbnail(_normalize_category(record))
	var viewport := SubViewport.new()
	viewport.size = Vector2i(144, 108)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	add_child(viewport)
	var environment := WorldEnvironment.new()
	var environment_data := Environment.new()
	environment_data.background_mode = Environment.BG_COLOR
	environment_data.background_color = Color(0.045, 0.06, 0.09)
	environment_data.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment_data.ambient_light_color = Color(0.6, 0.68, 0.8)
	environment_data.ambient_light_energy = 0.85
	environment.environment = environment_data
	viewport.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -35, 0)
	light.light_energy = 1.4
	viewport.add_child(light)
	var root := Node3D.new()
	viewport.add_child(root)
	var instance := packed.instantiate()
	if instance == null:
		viewport.queue_free()
		return _create_category_thumbnail(_normalize_category(record))
	root.add_child(instance)
	var bounds := _calculate_bounds(instance)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 38.0
	root.add_child(camera)
	_fit_camera_to_bounds(bounds, camera)
	await get_tree().process_frame
	await get_tree().process_frame
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	if image == null or image.is_empty():
		return _create_category_thumbnail(_normalize_category(record))
	return ImageTexture.create_from_image(image)

func _create_category_thumbnail(category: String) -> Texture2D:
	var image := Image.create(144, 108, false, Image.FORMAT_RGBA8)
	image.fill(_category_color(category))
	return ImageTexture.create_from_image(image)

func _category_color(category: String) -> Color:
	match category:
		"Buildings": return Color(0.55, 0.28, 0.18)
		"Trees": return Color(0.18, 0.46, 0.24)
		"Rocks": return Color(0.36, 0.4, 0.45)
		"Props": return Color(0.54, 0.42, 0.2)
		"NPC": return Color(0.25, 0.38, 0.68)
		"Effects": return Color(0.55, 0.25, 0.65)
	return Color(0.25, 0.3, 0.35)

func _format_asset_metadata(record: Dictionary) -> String:
	var runtime_dimensions = record.get("runtime_bounds_m", record.get("runtime_dimensions_m", record.get("dimensions_m", [])))
	var manifest_dimensions = record.get("source_dimensions_m", record.get("dimensions_m", []))
	var analysis: Dictionary = record.get("analysis", {}) if record.get("analysis", {}) is Dictionary else {}
	var lod_value = record.get("lod", analysis.get("lod", {}))
	var lod: Dictionary = lod_value if lod_value is Dictionary else {}
	if not lod.has("detected"):
		lod["detected"] = bool(lod.get("enabled", false))
	var collision_value = record.get("collision", {})
	var collision: Dictionary = collision_value if collision_value is Dictionary else {}
	var collision_count := int(record.get("collision_count", 1 if bool(collision.get("enabled", false)) else 0))
	var suitable_zones_value = record.get("suitable_zones", record.get("allowed_zone", []))
	var suitable_zones: Array = suitable_zones_value if suitable_zones_value is Array else []
	var footprint_value = record.get("footprint", record.get("footprint_m", []))
	var footprint: Array = footprint_value if footprint_value is Array else []
	var footprint_text := "未记录"
	if footprint.size() >= 2:
		footprint_text = "%.3f × %.3f m" % [float(footprint[0]), float(footprint[1])]
	var collision_status := "Yes" if bool(collision.get("enabled", false)) else "No"
	var lod_paths_value = lod.get("paths", {})
	var lod_paths: Dictionary = lod_paths_value if lod_paths_value is Dictionary else {}
	var lod_status := "Yes" if bool(lod.get("enabled", false)) and str(lod_paths.get("lod0", "")) != "" else "No"
	var display_type := str(_metadata_display_value(record, "type"))
	var display_category := str(_metadata_display_value(record, "category"))
	var summary := "名称：%s\n类型：%s\n状态：%s\n运行时尺寸：%s\n清单尺寸：%s\n网格：%d\n动画播放器：%d\n碰撞体：%d\n路径：%s" % [
		str(record.get("name", "")),
		"%s / %s" % [display_type, display_category if display_category != "" else _normalize_category(record)],
		"%s / 审核:%s" % [str(record.get("status", "unregistered")), str(record.get("review_status", "pending"))],
		_format_vector_array(runtime_dimensions),
		_format_vector_array(manifest_dimensions),
		int(record.get("mesh_count", 0)),
		int(record.get("animation_count", 0)),
		collision_count,
		str(record.get("path", ""))
	]
	return summary + "\n三角面：%d\n材质/贴图：%d/%d\n骨骼：%d\nLOD：%s\n适合区域：%s\n占地：%s\n碰撞：%s" % [
		int(record.get("triangle_count", analysis.get("triangle_count", 0))),
		int(record.get("material_count", analysis.get("material_count", 0))),
		int(record.get("texture_count", analysis.get("texture_count", 0))),
		int(record.get("bone_count", analysis.get("bone_count", 0))),
		lod_status,
		str(suitable_zones),
		footprint_text,
		collision_status
	]

func _format_vector_array(values) -> String:
	if not values is Array or values.size() < 3:
		return "未记录"
	return "%.3f × %.3f × %.3f m" % [float(values[0]), float(values[1]), float(values[2])]

func _metadata_display_value(record: Dictionary, field: String):
	var current = record.get(field, null)
	if current is String and str(current).strip_edges() != "":
		return current
	if current is Array and not current.is_empty():
		return current
	if current is Dictionary and not current.is_empty():
		return current
	var suggestion: Dictionary = record.get("ai_suggestion", {}) if record.get("ai_suggestion", {}) is Dictionary else {}
	return suggestion.get(field, current)

func _update_properties_from_record(record: Dictionary) -> void:
	_asset_name_field.text = str(record.get("name", ""))
	_category_field.text = str(record.get("editor_category", _normalize_category(record)))
	_metadata_type_edit.text = str(_metadata_display_value(record, "type"))
	_metadata_category_edit.text = str(_metadata_display_value(record, "category"))
	_metadata_style_edit.text = str(_metadata_display_value(record, "style"))
	_metadata_tags_edit.text = _join_metadata_values(_metadata_display_value(record, "tags"))
	_metadata_zone_edit.text = _join_metadata_values(_metadata_display_value(record, "allowed_zone"))
	_metadata_placement_edit.text = _join_metadata_values(_metadata_display_value(record, "placement"))
	_set_metadata_fields_editable(true)
	_metadata_review_status.text = "审核状态：%s\n预览：%s\nMetadata：%s" % [
		str(record.get("review_status", "pending")),
		str(record.get("preview_path", "未生成")),
		str(record.get("metadata_file", "未写入"))
	]
	_set_transform_fields_editable(false)
	_set_vector_fields(_position_fields, Vector3.ZERO)
	_set_vector_fields(_rotation_fields, Vector3.ZERO)
	_set_vector_fields(_scale_fields, Vector3.ONE)
	_property_status.text = _format_asset_metadata(record)

func _on_editor_selection_changed() -> void:
	if not is_instance_valid(_selection):
		return
	var selected_nodes := _selection.get_selected_nodes()
	if selected_nodes.is_empty():
		if _selected_preview_node == null:
			_clear_property_panel()
		return
	var selected := selected_nodes[0]
	if selected is Node3D:
		_update_property_panel_from_node(selected as Node3D)
	else:
		_clear_property_panel()

func _update_property_panel_from_node(node: Node3D) -> void:
	_asset_name_field.text = str(node.get_meta("asset_name", node.name))
	_category_field.text = str(node.get_meta("category", "未分类"))
	_set_metadata_fields_editable(false)
	_metadata_review_status.text = "当前选择的是场景实例；请选择资源库中的资产以审核 Metadata。"
	_set_transform_fields_editable(node.get_parent() == _placed_preview_root)
	_set_vector_fields(_position_fields, node.position)
	_set_vector_fields(_rotation_fields, node.rotation_degrees)
	_set_vector_fields(_scale_fields, node.scale)
	_property_status.text = "已选择：%s\nasset_path：%s\nchunk：%s" % [
		node.name,
		str(node.get_meta("asset_path", "编辑器场景对象")),
		str(node.get_meta("chunk_key", "未划分"))
	]
	_update_selection_marker()

func _clear_property_panel() -> void:
	_asset_name_field.text = ""
	_category_field.text = ""
	_set_metadata_fields_editable(false)
	_metadata_type_edit.text = ""
	_metadata_category_edit.text = ""
	_metadata_style_edit.text = ""
	_metadata_tags_edit.text = ""
	_metadata_zone_edit.text = ""
	_metadata_placement_edit.text = ""
	_metadata_review_status.text = "未选择资产。"
	_set_transform_fields_editable(false)
	_set_vector_fields(_position_fields, Vector3.ZERO)
	_set_vector_fields(_rotation_fields, Vector3.ZERO)
	_set_vector_fields(_scale_fields, Vector3.ONE)
	_property_status.text = "未选择 Node3D。"
	if is_instance_valid(_selection_marker):
		_selection_marker.visible = false

func _add_readonly_property(parent: VBoxContainer, label_text: String) -> LineEdit:
	var label := Label.new()
	label.text = label_text
	parent.add_child(label)
	var field := LineEdit.new()
	field.editable = false
	field.placeholder_text = "未选择对象"
	parent.add_child(field)
	return field

func _add_editable_metadata_property(parent: VBoxContainer, label_text: String) -> LineEdit:
	var label := Label.new()
	label.text = label_text
	parent.add_child(label)
	var field := LineEdit.new()
	field.editable = false
	field.placeholder_text = "选择资源后编辑"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(field)
	return field

func _add_vector_property(parent: VBoxContainer, label_text: String, output: Array[LineEdit]) -> void:
	var label := Label.new()
	label.text = label_text
	parent.add_child(label)
	var row := HBoxContainer.new()
	parent.add_child(row)
	for axis in ["X", "Y", "Z"]:
		var field := LineEdit.new()
		field.editable = true
		field.placeholder_text = axis
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.text_submitted.connect(_on_transform_field_committed)
		field.focus_exited.connect(_on_transform_field_focus_exited)
		row.add_child(field)
		output.append(field)

func _set_transform_fields_editable(enabled: bool) -> void:
	for field in _position_fields:
		field.editable = enabled
	for field in _rotation_fields:
		field.editable = enabled
	for field in _scale_fields:
		field.editable = enabled

func _set_metadata_fields_editable(enabled: bool) -> void:
	for field in [_metadata_type_edit, _metadata_category_edit, _metadata_style_edit, _metadata_tags_edit, _metadata_zone_edit, _metadata_placement_edit]:
		if is_instance_valid(field):
			field.editable = enabled

func _join_metadata_values(value) -> String:
	if value is Array:
		var values: Array[String] = []
		for item in value:
			var text := str(item).strip_edges()
			if text != "":
				values.append(text)
		return ", ".join(values)
	return str(value)

func _set_vector_fields(fields: Array[LineEdit], value: Vector3) -> void:
	if fields.size() < 3:
		return
	fields[0].text = "%.3f" % value.x
	fields[1].text = "%.3f" % value.y
	fields[2].text = "%.3f" % value.z

func _calculate_bounds(root: Node) -> AABB:
	if not root is Node3D:
		return AABB(Vector3.ZERO, Vector3.ZERO)
	var has_bounds := false
	var result := AABB()
	var mesh_nodes: Array[Node] = []
	if root is MeshInstance3D:
		mesh_nodes.append(root)
		mesh_nodes.append_array(root.find_children("*", "MeshInstance3D", true, false))
	elif root is MultiMeshInstance3D:
		mesh_nodes.append(root)
	else:
		mesh_nodes = root.find_children("*", "MeshInstance3D", true, false)
		mesh_nodes.append_array(root.find_children("*", "MultiMeshInstance3D", true, false))
	for node in mesh_nodes:
		var local_bounds := AABB()
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.mesh == null:
				continue
			local_bounds = mesh_instance.mesh.get_aabb()
		elif node is MultiMeshInstance3D:
			var multimesh_instance := node as MultiMeshInstance3D
			if multimesh_instance.multimesh == null or multimesh_instance.multimesh.mesh == null:
				continue
			local_bounds = multimesh_instance.multimesh.mesh.get_aabb()
		else:
			continue
		var transform: Transform3D = _local_transform_from_root(root as Node3D, node as Node3D)
		for corner in _aabb_corners(local_bounds):
			var point: Vector3 = transform * corner
			if not has_bounds:
				result = AABB(point, Vector3.ZERO)
				has_bounds = true
			else:
				result = result.expand(point)
	if not has_bounds:
		return AABB(Vector3.ZERO, Vector3.ZERO)
	return result

func _local_transform_from_root(root: Node3D, node: Node3D) -> Transform3D:
	var chain: Array[Node3D] = []
	var current: Node = node
	while current != null and current != root:
		if current is Node3D:
			chain.push_front(current as Node3D)
		current = current.get_parent()
	var result := Transform3D.IDENTITY
	for chain_node in chain:
		result = result * chain_node.transform
	return result

func _aabb_corners(aabb: AABB) -> Array[Vector3]:
	var p := aabb.position
	var s := aabb.size
	return [
		p,
		p + Vector3(s.x, 0, 0),
		p + Vector3(0, s.y, 0),
		p + Vector3(0, 0, s.z),
		p + Vector3(s.x, s.y, 0),
		p + Vector3(s.x, 0, s.z),
		p + Vector3(0, s.y, s.z),
		p + s
	]

func _clear_node_children(root: Node) -> void:
	for child in root.get_children():
		child.queue_free()

func _directory_exists(path: String) -> bool:
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))

func _directory_exists_exact(path: String) -> bool:
	if path != PRIMARY_ASSET_ROOT:
		return _directory_exists(path)
	var root := DirAccess.open("res://")
	if root == null:
		return false
	root.list_dir_begin()
	var entry := root.get_next()
	while entry != "":
		if entry == "Assets" and root.current_is_dir():
			root.list_dir_end()
			return true
		entry = root.get_next()
	root.list_dir_end()
	return false

func _status(message: String, is_error: bool = false) -> void:
	if is_instance_valid(_preview_status):
		_preview_status.text = message
		_preview_status.modulate = Color(1.0, 0.55, 0.55) if is_error else Color(0.72, 0.86, 0.76)
	_update_editor_summary()
