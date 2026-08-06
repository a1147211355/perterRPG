@tool
extends VBoxContainer

const CONFIG_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd")
const PIPELINE_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd")

var _editor_interface: EditorInterface
var _pipeline: RefCounted
var _root_edit: LineEdit
var _output_edit: LineEdit
var _quality_option: OptionButton
var _category_option: OptionButton
var _lod_check: CheckBox
var _collision_check: CheckBox
var _texture_check: CheckBox
var _atlas_check: CheckBox
var _asset_list: ItemList
var _details: Label
var _status: Label
var _log_view: TextEdit
var _records: Array[Dictionary] = []

func setup(_plugin: EditorPlugin, editor_interface: EditorInterface, _undo_redo: EditorUndoRedoManager) -> void:
	_editor_interface = editor_interface

func _ready() -> void:
	if not Engine.is_editor_hint():
		return
	_pipeline = PIPELINE_SCRIPT.new()
	custom_minimum_size = Vector2(430.0, 560.0)
	set_focus_mode(Control.FOCUS_ALL)
	_build_panel()
	call_deferred("_scan")

func _build_panel() -> void:
	add_theme_constant_override("separation", 6)
	var title_row := HBoxContainer.new()
	add_child(title_row)
	var title := Label.new()
	title.text = "Asset Processor"
	title.add_theme_font_size_override("font_size", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var version := Label.new()
	version.text = "GameReady Pipeline"
	version.modulate = Color(0.65, 0.72, 0.82)
	title_row.add_child(version)

	var description := Label.new()
	description.text = "扫描 Raw Asset → 分析规格 → 优化模型/贴图 → LOD/碰撞 → Game Asset。源文件只读。"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.modulate = Color(0.72, 0.78, 0.86)
	add_child(description)

	var root_row := HBoxContainer.new()
	add_child(root_row)
	var root_label := Label.new()
	root_label.text = "输入"
	root_label.custom_minimum_size.x = 42
	root_row.add_child(root_label)
	_root_edit = LineEdit.new()
	_root_edit.text = CONFIG_SCRIPT.RAW_ROOT
	_root_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_edit.placeholder_text = "res://Assets_RAW/ 或任意 validation 资产目录"
	root_row.add_child(_root_edit)
	var browse_hint := Label.new()
	browse_hint.text = ""
	root_row.add_child(browse_hint)

	var output_row := HBoxContainer.new()
	add_child(output_row)
	var output_label := Label.new()
	output_label.text = "输出"
	output_label.custom_minimum_size.x = 42
	output_row.add_child(output_label)
	_output_edit = LineEdit.new()
	_output_edit.text = CONFIG_SCRIPT.GAME_ROOT
	_output_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	output_row.add_child(_output_edit)

	var profile_row := HBoxContainer.new()
	add_child(profile_row)
	var category_label := Label.new()
	category_label.text = "类别"
	profile_row.add_child(category_label)
	_category_option = OptionButton.new()
	_category_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_category_option.add_item("自动")
	_category_option.set_item_metadata(0, "")
	for category in ["building", "character", "npc", "tree", "prop", "small_prop"]:
		_category_option.add_item(str(CONFIG_SCRIPT.profile_for(category).get("label", category)))
		_category_option.set_item_metadata(_category_option.item_count - 1, category)
	profile_row.add_child(_category_option)
	var quality_label := Label.new()
	quality_label.text = "质量"
	profile_row.add_child(quality_label)
	_quality_option = OptionButton.new()
	_quality_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for quality in ["high", "medium", "low"]:
		_quality_option.add_item(str(CONFIG_SCRIPT.quality_for(quality).get("label", quality)))
		_quality_option.set_item_metadata(_quality_option.item_count - 1, quality)
	_quality_option.selected = 1
	profile_row.add_child(_quality_option)

	var stage_row := HBoxContainer.new()
	add_child(stage_row)
	_lod_check = CheckBox.new()
	_lod_check.text = "LOD"
	_lod_check.button_pressed = true
	stage_row.add_child(_lod_check)
	_collision_check = CheckBox.new()
	_collision_check.text = "碰撞"
	_collision_check.button_pressed = true
	stage_row.add_child(_collision_check)
	_texture_check = CheckBox.new()
	_texture_check.text = "贴图/WebP"
	_texture_check.button_pressed = true
	stage_row.add_child(_texture_check)
	_atlas_check = CheckBox.new()
	_atlas_check.text = "Atlas计划"
	_atlas_check.tooltip_text = "只生成 UV 改写计划；当前不会在 UV 未同步时误启用 Atlas。"
	stage_row.add_child(_atlas_check)

	var action_row := HBoxContainer.new()
	add_child(action_row)
	_add_button(action_row, "Analyze", _on_analyze_pressed, "扫描并分析模型、贴图、材质、骨骼、动画和规格。")
	_add_button(action_row, "Optimize", _on_optimize_pressed, "处理当前选中资产；未选中时处理整个目录。")
	_add_button(action_row, "Generate LOD", _on_lod_pressed, "只生成 LOD0/LOD1/LOD2。")
	_add_button(action_row, "Generate Collision", _on_collision_pressed, "生成碰撞资源和包装场景。")

	var action_row_two := HBoxContainer.new()
	add_child(action_row_two)
	_add_button(action_row_two, "Convert Texture", _on_texture_pressed, "按类别缩放并输出 WebP。")
	_add_button(action_row_two, "Export Game Asset", _on_export_pressed, "执行完整单资产/批处理流水线。")
	_add_button(action_row_two, "Batch Directory", _on_batch_pressed, "处理输入目录下全部模型。")

	_status = Label.new()
	_status.text = "等待扫描。"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.modulate = Color(0.72, 0.84, 0.72)
	add_child(_status)

	_asset_list = ItemList.new()
	_asset_list.name = "AssetProcessorList"
	_asset_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_asset_list.custom_minimum_size.y = 180
	_asset_list.item_selected.connect(_on_asset_selected)
	add_child(_asset_list)

	_details = Label.new()
	_details.text = "选择资产查看统计。"
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.custom_minimum_size.y = 130
	add_child(_details)

	_log_view = TextEdit.new()
	_log_view.name = "AssetProcessorLog"
	_log_view.editable = false
	_log_view.custom_minimum_size.y = 100
	_log_view.placeholder_text = "处理日志"
	add_child(_log_view)

func _add_button(parent: Container, text: String, callback: Callable, tooltip: String) -> void:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)

func _on_analyze_pressed() -> void:
	_scan()

func _on_optimize_pressed() -> void:
	_run_current({"generate_lod": true, "generate_collision": true, "convert_texture": true})

func _on_lod_pressed() -> void:
	_run_current({"generate_lod": true, "generate_collision": false, "convert_texture": false})

func _on_collision_pressed() -> void:
	_run_current({"generate_lod": false, "generate_collision": true, "convert_texture": false})

func _on_texture_pressed() -> void:
	if _pipeline == null:
		return
	var result: Dictionary = _pipeline.convert_all_textures(_root_edit.text.strip_edges(), _output_edit.text.strip_edges())
	_update_from_pipeline("贴图批处理完成：%d 个输出，%d 个错误。" % [result.get("records", []).size(), result.get("errors", []).size()])

func _on_export_pressed() -> void:
	_run_current({"generate_lod": true, "generate_collision": true, "convert_texture": true})

func _on_batch_pressed() -> void:
	if _pipeline == null:
		return
	var result: Dictionary = _pipeline.process_batch(_root_edit.text.strip_edges(), _options())
	_records = _pipeline.last_scan.get("models", [])
	_refresh_asset_list()
	_update_from_pipeline("批处理完成：%s。" % str(result.get("summary", {})))

func _scan() -> void:
	if _pipeline == null or not is_instance_valid(_root_edit):
		return
	var result: Dictionary = _pipeline.scan(_root_edit.text.strip_edges())
	_records = result.get("models", [])
	_refresh_asset_list()
	_update_from_pipeline("扫描完成：%d 个模型，%d 个贴图文件。" % [_records.size(), result.get("textures", []).size()])

func _run_current(overrides: Dictionary) -> void:
	if _pipeline == null:
		return
	var selected := _selected_record()
	var outputs: Array = []
	if selected.is_empty():
		var batch: Dictionary = _pipeline.process_batch(_root_edit.text.strip_edges(), _merge_options(overrides))
		outputs = batch.get("processed", [])
		_records = _pipeline.last_scan.get("models", [])
	else:
		outputs.append(_pipeline.process_record(selected, _merge_options(overrides)))
	_refresh_asset_list()
	_update_from_pipeline("处理完成：%d 个资产。" % outputs.size())
	_refresh_editor_filesystem()

func _options() -> Dictionary:
	var category := str(_category_option.get_item_metadata(_category_option.selected)) if is_instance_valid(_category_option) else ""
	var quality := str(_quality_option.get_item_metadata(_quality_option.selected)) if is_instance_valid(_quality_option) else "medium"
	return {
		"output_root": _output_edit.text.strip_edges(),
		"category_override": category,
		"quality": quality,
		"generate_lod": _lod_check.button_pressed,
		"generate_collision": _collision_check.button_pressed,
		"convert_texture": _texture_check.button_pressed,
		"merge_materials": _atlas_check.button_pressed,
	}

func _merge_options(overrides: Dictionary) -> Dictionary:
	var options := _options()
	for key in overrides.keys():
		options[key] = overrides[key]
	return options

func _selected_record() -> Dictionary:
	if not is_instance_valid(_asset_list):
		return {}
	var selected := _asset_list.get_selected_items()
	if selected.is_empty() or int(selected[0]) >= _records.size():
		return {}
	return _records[int(selected[0])]

func _refresh_asset_list() -> void:
	if not is_instance_valid(_asset_list):
		return
	_asset_list.clear()
	for record in _records:
		var name := str(record.get("name", record.get("path", "asset").get_file()))
		var text := "%s  ·  %s  ·  %s  ·  %s" % [name, str(record.get("category", "prop")), _format_number(int(record.get("triangle_count", 0))) + " tris", CONFIG_SCRIPT.format_bytes(int(record.get("source_file_size_bytes", 0)))]
		_asset_list.add_item(text)
		_asset_list.set_item_tooltip(_asset_list.item_count - 1, str(record.get("path", "")))

func _on_asset_selected(index: int) -> void:
	if index < 0 or index >= _records.size():
		return
	var record: Dictionary = _records[index]
	var analysis: Dictionary = record.get("analysis", {}) if record.get("analysis", {}) is Dictionary else {}
	var bounds: Array = record.get("dimensions_m", [0.0, 0.0, 0.0])
	var largest: Dictionary = record.get("texture_summary", {}).get("largest", {}) if record.get("texture_summary", {}) is Dictionary else {}
	_details.text = "模型：%s\n路径：%s\n大小：%s\n类别：%s\nVertices：%s    Triangles：%s    Faces：%s\nMaterials：%s    Textures：%s    Largest Texture：%sx%s\n尺寸：%.2f × %.2f × %.2f m\n骨骼：%s    动画：%s    碰撞：%s\n建议：%s" % [
		str(record.get("name", "")),
		str(record.get("path", "")),
		CONFIG_SCRIPT.format_bytes(int(record.get("source_file_size_bytes", 0))),
		str(record.get("category", "prop")),
		_format_number(int(record.get("vertex_count", analysis.get("vertex_count", 0)))),
		_format_number(int(record.get("triangle_count", 0))),
		_format_number(int(record.get("face_count", 0))),
		int(record.get("material_count", 0)),
		int(record.get("texture_count", 0)),
		int(largest.get("width", 0)), int(largest.get("height", 0)),
		float(bounds[0]) if bounds.size() > 0 else 0.0, float(bounds[1]) if bounds.size() > 1 else 0.0, float(bounds[2]) if bounds.size() > 2 else 0.0,
		int(record.get("bone_count", 0)), int(record.get("animation_count", 0)), int(record.get("collision_count", 0)),
		str(analysis.get("budget", {}).get("recommendation", "待分析")) if analysis.get("budget", {}) is Dictionary else "待分析",
	]

func _update_from_pipeline(message: String) -> void:
	if is_instance_valid(_status):
		_status.text = message
		_status.modulate = Color(0.72, 0.84, 0.72) if _pipeline != null and _pipeline.logs.is_empty() else Color(0.84, 0.78, 0.62)
	if is_instance_valid(_log_view) and _pipeline != null:
		_log_view.text = "\n".join(_pipeline.logs)

func _refresh_editor_filesystem() -> void:
	if is_instance_valid(_editor_interface):
		var filesystem := _editor_interface.get_resource_filesystem()
		if filesystem != null:
			filesystem.scan()

func _format_number(value: int) -> String:
	return "%.1fK" % (float(value) / 1000.0) if value >= 1000 else str(value)
