@tool
extends VBoxContainer

const GENERATOR_VERSION := "0.1.0"
const DEFAULT_ASSET_ROOT := "res://Assets_RAW/Source_GLB"
const DEFAULT_DRAFT_PATH := "res://scenes/generated/validation/scene_generator_draft.tscn"
const DEFAULT_FINAL_PATH := "res://scenes/generated/final/scene_generator_final.tscn"
const DEFAULT_TARGET_SCENE := "res://scenes/3d/expanded_starting_village.tscn"

var _plugin: EditorPlugin
var _editor_interface: EditorInterface
var _undo_redo: EditorUndoRedoManager

var _asset_records: Array[Dictionary] = []
var _asset_list: ItemList
var _asset_preview_container: SubViewportContainer
var _asset_preview_viewport: SubViewport
var _asset_preview_root: Node3D
var _asset_preview_camera: Camera3D
var _asset_metadata_label: Label

var _draft_preview_container: SubViewportContainer
var _draft_preview_viewport: SubViewport
var _draft_preview_root: Node3D
var _draft_preview_camera: Camera3D
var _draft_list: ItemList
var _draft_root: Node3D
var _selected_draft_node: Node3D

var _position_spins: Array[SpinBox] = []
var _rotation_spins: Array[SpinBox] = []
var _scale_spins: Array[SpinBox] = []
var _grid_check: CheckBox
var _grid_spin: SpinBox

var _draft_path_edit: LineEdit
var _target_scene_edit: LineEdit
var _status_label: Label
var _stage_label: Label
var _preview_mode: OptionButton
var _file_dialog: FileDialog

var _selected_asset_index := -1
var _draft_stage := "validation"
var _draft_saved_path := ""
var _pending_apply_path := ""
var _ignore_transform_signals := false

func _ready() -> void:
	if not Engine.is_editor_hint():
		return
	_build_ui()
	_create_preview_worlds()
	_create_new_draft()
	_scan_assets()

func setup(plugin: EditorPlugin, editor_interface: EditorInterface, undo_redo: EditorUndoRedoManager) -> void:
	_plugin = plugin
	_editor_interface = editor_interface
	_undo_redo = undo_redo

func _build_ui() -> void:
	add_theme_constant_override("separation", 6)

	var title := Label.new()
	title.text = "场景生成器"
	title.add_theme_font_size_override("font_size", 18)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "预览 → 修改 → 确认 → 应用"
	subtitle.modulate = Color(0.72, 0.78, 0.86)
	add_child(subtitle)

	var toolbar := HBoxContainer.new()
	add_child(toolbar)
	_add_button(toolbar, "扫描资源", _scan_assets)
	_add_button(toolbar, "新建草稿", _create_new_draft)
	_add_button(toolbar, "保存草稿", _save_validation_draft)
	_add_button(toolbar, "打开草稿", _open_saved_draft)

	var stage_row := HBoxContainer.new()
	add_child(stage_row)
	_stage_label = Label.new()
	_stage_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_row.add_child(_stage_label)
	_add_button(stage_row, "确认最终版", _confirm_final_draft)
	_add_button(stage_row, "应用到场景", _apply_to_target_scene)

	var tab_container := TabContainer.new()
	tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tab_container)

	var assets_tab := VBoxContainer.new()
	assets_tab.name = "资产库"
	tab_container.add_child(assets_tab)
	_build_assets_tab(assets_tab)

	var draft_tab := VBoxContainer.new()
	draft_tab.name = "场景草稿"
	tab_container.add_child(draft_tab)
	_build_draft_tab(draft_tab)

	var target_tab := VBoxContainer.new()
	target_tab.name = "应用与检查"
	tab_container.add_child(target_tab)
	_build_target_tab(target_tab)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size.y = 38
	_status_label.text = "准备扫描资源。"
	add_child(_status_label)

func _build_assets_tab(parent: VBoxContainer) -> void:
	var hint := Label.new()
	hint.text = "扫描 Assets_RAW/Source_GLB 下的 GLB；类别和尺寸可在清单基础上校正。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(hint)

	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(split)

	_asset_list = ItemList.new()
	_asset_list.custom_minimum_size.x = 220
	_asset_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_asset_list.item_selected.connect(_on_asset_selected)
	split.add_child(_asset_list)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)

	_asset_preview_container = _create_viewport_container()
	_asset_preview_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_asset_preview_container)
	_asset_metadata_label = Label.new()
	_asset_metadata_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_right_add_min_height(_asset_metadata_label, 100)
	right.add_child(_asset_metadata_label)

	var add_row := HBoxContainer.new()
	right.add_child(add_row)
	_add_button(add_row, "添加到草稿", _add_selected_asset_to_draft)
	_add_button(add_row, "刷新预览", _refresh_asset_preview)

func _build_draft_tab(parent: VBoxContainer) -> void:
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(split)

	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 210
	split.add_child(left)
	_draft_list = ItemList.new()
	_draft_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_draft_list.item_selected.connect(_on_draft_selected)
	left.add_child(_draft_list)
	var list_row := HBoxContainer.new()
	left.add_child(list_row)
	_add_button(list_row, "删除", _remove_selected_draft_node)
	_add_button(list_row, "贴地", _align_selected_to_ground)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	_draft_preview_container = _create_viewport_container()
	_draft_preview_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_draft_preview_container)

	_preview_mode = OptionButton.new()
	_preview_mode.add_item("预览选中资产")
	_preview_mode.add_item("预览场景草稿")
	_preview_mode.selected = 1
	_preview_mode.item_selected.connect(_on_preview_mode_changed)
	right.add_child(_preview_mode)

	var transform_title := Label.new()
	transform_title.text = "选中对象变换"
	right.add_child(transform_title)
	_build_vector_editor(right, "位置", _position_spins, -1000.0, 1000.0, 0.1, _on_transform_changed)
	_build_vector_editor(right, "旋转", _rotation_spins, -360.0, 360.0, 1.0, _on_transform_changed)
	_build_vector_editor(right, "缩放", _scale_spins, 0.01, 100.0, 0.01, _on_transform_changed)

	var grid_row := HBoxContainer.new()
	right.add_child(grid_row)
	_grid_check = CheckBox.new()
	_grid_check.text = "网格吸附"
	_grid_check.button_pressed = true
	grid_row.add_child(_grid_check)
	_grid_spin = SpinBox.new()
	_grid_spin.min_value = 0.01
	_grid_spin.max_value = 10.0
	_grid_spin.step = 0.01
	_grid_spin.value = 0.5
	_grid_spin.custom_minimum_size.x = 80
	grid_row.add_child(_grid_spin)

func _build_target_tab(parent: VBoxContainer) -> void:
	var hint := Label.new()
	hint.text = "确认最终版后，应用操作会打开目标场景，并把草稿作为独立 GeneratedScene 节点加入；你可以继续检查后再保存目标场景。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(hint)

	var draft_row := HBoxContainer.new()
	parent.add_child(draft_row)
	var draft_label := Label.new()
	draft_label.text = "草稿路径"
	draft_row.add_child(draft_label)
	_draft_path_edit = LineEdit.new()
	_draft_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_path_edit.text = DEFAULT_DRAFT_PATH
	draft_row.add_child(_draft_path_edit)

	var target_row := HBoxContainer.new()
	parent.add_child(target_row)
	var target_label := Label.new()
	target_label.text = "目标场景"
	target_row.add_child(target_label)
	_target_scene_edit = LineEdit.new()
	_target_scene_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_scene_edit.text = DEFAULT_TARGET_SCENE
	target_row.add_child(_target_scene_edit)
	_add_button(target_row, "选择", _choose_target_scene)

	var actions := HBoxContainer.new()
	parent.add_child(actions)
	_add_button(actions, "运行检查", _validate_draft)
	_add_button(actions, "确认并保存 Final", _confirm_final_draft)
	_add_button(actions, "应用到目标场景", _apply_to_target_scene)

	var rules := Label.new()
	rules.text = "应用规则：不删除原节点；生成内容放入独立节点；应用前必须先保存并确认草稿。"
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(rules)

func _create_viewport_container() -> SubViewportContainer:
	var container := SubViewportContainer.new()
	container.custom_minimum_size = Vector2(360, 260)
	container.stretch = true
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 420)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	container.add_child(viewport)
	return container

func _create_preview_worlds() -> void:
	_asset_preview_viewport = _asset_preview_container.get_child(0) as SubViewport
	_asset_preview_root = Node3D.new()
	_asset_preview_root.name = "AssetPreviewRoot"
	_asset_preview_viewport.add_child(_asset_preview_root)
	_asset_preview_camera = _create_preview_camera(_asset_preview_viewport)

	_draft_preview_viewport = _draft_preview_container.get_child(0) as SubViewport
	_draft_preview_root = Node3D.new()
	_draft_preview_root.name = "DraftPreviewRoot"
	_draft_preview_viewport.add_child(_draft_preview_root)
	_draft_preview_camera = _create_preview_camera(_draft_preview_viewport)

func _create_preview_camera(viewport: SubViewport) -> Camera3D:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.075, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.75)
	env.ambient_light_energy = 0.8
	environment.environment = env
	viewport.add_child(environment)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, -35.0, 0.0)
	light.light_energy = 1.5
	viewport.add_child(light)

	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 35.0
	viewport.add_child(camera)
	return camera

func _scan_assets() -> void:
	if not is_instance_valid(_asset_list):
		return
	_asset_records.clear()
	_asset_list.clear()
	var manifest_index := _build_manifest_index(DEFAULT_ASSET_ROOT)
	_scan_directory(DEFAULT_ASSET_ROOT, manifest_index)
	_asset_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	for record in _asset_records:
		var label := "%s  [%s]" % [str(record.get("name", "Unnamed")), str(record.get("category", "unknown"))]
		_asset_list.add_item(label)
		_asset_list.set_item_tooltip(_asset_list.item_count - 1, _format_asset_metadata(record))
		_asset_list.set_item_metadata(_asset_list.item_count - 1, _asset_list.item_count - 1)
	_status("已扫描 %d 个 GLB 资源。" % _asset_records.size())
	if not _asset_records.is_empty():
		_asset_list.select(0)
		_on_asset_selected(0)

func _scan_directory(path: String, manifest_index: Dictionary) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not file_name.begins_with("."):
			var child_path := path.path_join(file_name)
			if directory.current_is_dir():
				_scan_directory(child_path, manifest_index)
			elif file_name.to_lower().ends_with(".glb") or file_name.to_lower().ends_with(".gltf"):
				_asset_records.append(_inspect_asset(child_path, manifest_index.get(child_path, {})))
		file_name = directory.get_next()
	directory.list_dir_end()

func _build_manifest_index(root_path: String) -> Dictionary:
	var index: Dictionary = {}
	_index_manifests_in_directory(root_path, index)
	return index

func _index_manifests_in_directory(path: String, index: Dictionary) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while file_name != "":
		if not file_name.begins_with("."):
			var child_path := path.path_join(file_name)
			if directory.current_is_dir():
				_index_manifests_in_directory(child_path, index)
			elif file_name.to_lower().ends_with(".json") and file_name.to_lower().contains("manifest"):
				_index_manifest_file(child_path, index)
		file_name = directory.get_next()
	directory.list_dir_end()

func _index_manifest_file(path: String, index: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed == null:
		return
	_index_manifest_value(parsed, index)

func _index_manifest_value(value, index: Dictionary) -> void:
	if value is Dictionary:
		var export_file := str(value.get("export_file", ""))
		if export_file == "":
			export_file = str(value.get("runtime_glb", ""))
		if export_file.begins_with("res://"):
			index[export_file] = value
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
	record["manifest_dimensions_m"] = manifest.get("dimensions_m", manifest.get("approximate_dimensions_m", []))
	record["manifest_path"] = str(manifest.get("manifest_path", ""))
	record["dimensions_m"] = []
	record["mesh_count"] = 0
	record["surface_count"] = 0
	record["triangle_count"] = 0
	record["bone_count"] = 0
	record["animations"] = []
	record["collision_count"] = 0

	var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
	if packed == null:
		record["error"] = "Godot 无法加载该资源。"
		return record
	var instance := packed.instantiate()
	if instance == null:
		record["error"] = "无法实例化该资源。"
		return record
	var bounds := _calculate_bounds(instance)
	record["dimensions_m"] = [bounds.size.x, bounds.size.y, bounds.size.z]
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	for mesh_node in meshes:
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		record["mesh_count"] += 1
		record["surface_count"] += mesh_instance.mesh.get_surface_count()
		for surface_index in mesh_instance.mesh.get_surface_count():
			var arrays := mesh_instance.mesh.surface_get_arrays(surface_index)
			if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				record["triangle_count"] += _estimate_triangle_count(arrays)
	var skeletons := instance.find_children("*", "Skeleton3D", true, false)
	for skeleton_node in skeletons:
		record["bone_count"] += (skeleton_node as Skeleton3D).get_bone_count()
	var animation_players := instance.find_children("*", "AnimationPlayer", true, false)
	for player_node in animation_players:
		var animation_player := player_node as AnimationPlayer
		for library_name in animation_player.get_animation_library_list():
			var library := animation_player.get_animation_library(library_name)
			if library == null:
				continue
			for animation_name in library.get_animation_list():
				record["animations"].append(str(animation_name))
	var collision_nodes := instance.find_children("*", "CollisionShape3D", true, false)
	record["collision_count"] = collision_nodes.size()
	instance.free()
	return record

func _estimate_triangle_count(arrays: Array) -> int:
	if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return int(arrays[Mesh.ARRAY_INDEX].size() / 3)
	if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return int(arrays[Mesh.ARRAY_VERTEX].size() / 3)
	return 0

func _infer_category(path: String) -> String:
	var normalized := path.to_lower()
	if normalized.contains("character") or normalized.contains("player") or normalized.contains("npc") or normalized.contains("enemy"):
		return "character"
	if normalized.contains("building") or normalized.contains("house"):
		return "building"
	if normalized.contains("terrain") or normalized.contains("ground"):
		return "terrain"
	if normalized.contains("water") or normalized.contains("pond") or normalized.contains("stream"):
		return "water"
	if normalized.contains("structure") or normalized.contains("bridge") or normalized.contains("wall"):
		return "structure"
	if normalized.contains("nature") or normalized.contains("tree") or normalized.contains("bamboo") or normalized.contains("reed"):
		return "nature"
	if normalized.contains("prop") or normalized.contains("lantern") or normalized.contains("well"):
		return "prop"
	return "unknown"

func _on_asset_selected(index: int) -> void:
	_selected_asset_index = index
	if index < 0 or index >= _asset_records.size():
		return
	var record: Dictionary = _asset_records[index]
	_asset_metadata_label.text = _format_asset_metadata(record)
	_refresh_asset_preview()

func _format_asset_metadata(record: Dictionary) -> String:
	var dimensions = record.get("dimensions_m", [])
	var manifest_dimensions = record.get("manifest_dimensions_m", [])
	var lines := [
		"名称：%s" % str(record.get("name", "")),
		"类型：%s    状态：%s" % [str(record.get("category", "unknown")), str(record.get("status", "unregistered"))],
		"尺寸：%s" % _format_vector_array(dimensions),
		"清单尺寸：%s" % _format_vector_array(manifest_dimensions),
		"网格：%d    面：%d    三角形：%d" % [int(record.get("mesh_count", 0)), int(record.get("surface_count", 0)), int(record.get("triangle_count", 0))],
		"骨骼：%d    动画：%s" % [int(record.get("bone_count", 0)), ", ".join(record.get("animations", []))],
		"碰撞体：%d" % int(record.get("collision_count", 0)),
		"路径：%s" % str(record.get("path", ""))
	]
	if record.has("error"):
		lines.append("错误：%s" % str(record["error"]))
	return "\n".join(lines)

func _format_vector_array(values) -> String:
	if not values is Array or values.size() < 3:
		return "未记录"
	return "%.3f × %.3f × %.3f m" % [float(values[0]), float(values[1]), float(values[2])]

func _refresh_asset_preview() -> void:
	_clear_node_children(_asset_preview_root)
	if _selected_asset_index < 0 or _selected_asset_index >= _asset_records.size():
		return
	var record: Dictionary = _asset_records[_selected_asset_index]
	var packed := ResourceLoader.load(str(record.get("path", "")), "PackedScene") as PackedScene
	if packed == null:
		return
	var instance := packed.instantiate()
	if instance == null:
		return
	_asset_preview_root.add_child(instance)
	var bounds := _calculate_bounds(instance)
	var center := bounds.position + bounds.size * 0.5
	_asset_preview_camera.look_at_from_position(center + Vector3(max(bounds.size.x, bounds.size.y, bounds.size.z) * 1.8, max(bounds.size.y, 1.0) * 0.8, max(bounds.size.z, 1.0) * 1.8), center, Vector3.UP)
	_preview_mode.selected = 0

func _create_new_draft() -> void:
	if not is_instance_valid(_draft_preview_root):
		return
	_clear_node_children(_draft_preview_root)
	_draft_root = Node3D.new()
	_draft_root.name = "GeneratedScene"
	_draft_root.set_meta("scene_generator_version", GENERATOR_VERSION)
	_draft_root.set_meta("scene_generator_stage", "validation")
	_draft_preview_root.add_child(_draft_root)
	_draft_stage = "validation"
	_draft_saved_path = ""
	_selected_draft_node = null
	_refresh_draft_list()
	_update_stage_label()
	_preview_mode.selected = 1
	_update_draft_preview_camera()
	_status("已创建新的场景草稿。")

func _add_selected_asset_to_draft() -> void:
	if _draft_root == null or _selected_asset_index < 0 or _selected_asset_index >= _asset_records.size():
		_status("请先选择一个资产。", true)
		return
	var record: Dictionary = _asset_records[_selected_asset_index]
	var packed := ResourceLoader.load(str(record.get("path", "")), "PackedScene") as PackedScene
	if packed == null:
		_status("资源无法加载：%s" % str(record.get("path", "")), true)
		return
	var wrapper := Node3D.new()
	wrapper.name = _make_unique_draft_name(str(record.get("name", "Asset")))
	wrapper.set_meta("asset_id", str(record.get("asset_id", "")))
	wrapper.set_meta("source_path", str(record.get("path", "")))
	wrapper.set_meta("category", str(record.get("category", "unknown")))
	wrapper.set_meta("generator_version", GENERATOR_VERSION)
	var instance := packed.instantiate()
	if instance == null:
		_status("资源无法实例化：%s" % str(record.get("path", "")), true)
		return
	wrapper.add_child(instance)
	instance.owner = _draft_root
	wrapper.owner = _draft_root
	var initial_position := Vector3.ZERO
	if _grid_check != null and _grid_check.button_pressed:
		initial_position.x = _snap_value(float(_draft_root.get_child_count()) * _grid_spin.value, _grid_spin.value)
		initial_position.z = 0.0
	wrapper.position = initial_position
	_align_node_to_ground(wrapper)
	_undo_redo.create_action("Add Scene Generator Asset")
	_undo_redo.add_do_method(_draft_root, "add_child", wrapper)
	_undo_redo.add_do_method(wrapper, "set_owner", _draft_root)
	_undo_redo.add_undo_method(_draft_root, "remove_child", wrapper)
	_undo_redo.add_undo_reference(wrapper)
	_undo_redo.commit_action()
	_selected_draft_node = wrapper
	_refresh_draft_list()
	_update_transform_controls()
	_update_draft_preview_camera()
	_preview_mode.selected = 1
	_status("已添加 %s 到草稿。" % str(record.get("name", "")))

func _make_unique_draft_name(base_name: String) -> String:
	var safe_name := base_name.replace(" ", "_").replace("[", "_").replace("]", "_")
	return "%s_%02d" % [safe_name, _draft_root.get_child_count() + 1]

func _refresh_draft_list() -> void:
	if not is_instance_valid(_draft_list):
		return
	_draft_list.clear()
	if _draft_root == null:
		return
	for child in _draft_root.get_children():
		var node := child as Node3D
		if node == null:
			continue
		var category := str(node.get_meta("category", "unknown"))
		_draft_list.add_item("%s  [%s]" % [node.name, category])
		_draft_list.set_item_metadata(_draft_list.item_count - 1, node.get_instance_id())
	if _selected_draft_node != null and is_instance_valid(_selected_draft_node):
		for index in _draft_list.item_count:
			if int(_draft_list.get_item_metadata(index)) == _selected_draft_node.get_instance_id():
				_draft_list.select(index)
				break

func _on_draft_selected(index: int) -> void:
	if _draft_root == null or index < 0 or index >= _draft_list.item_count:
		return
	var node_id := int(_draft_list.get_item_metadata(index))
	_selected_draft_node = instance_from_id(node_id) as Node3D
	_update_transform_controls()
	_update_draft_preview_camera()

func _remove_selected_draft_node() -> void:
	if _selected_draft_node == null or not is_instance_valid(_selected_draft_node):
		return
	var node := _selected_draft_node
	var index := node.get_index()
	_undo_redo.create_action("Remove Scene Generator Asset")
	_undo_redo.add_do_method(_draft_root, "remove_child", node)
	_undo_redo.add_undo_method(_draft_root, "add_child", node)
	_undo_redo.add_undo_method(_draft_root, "move_child", node, index)
	_undo_redo.add_undo_reference(node)
	_undo_redo.commit_action()
	_selected_draft_node = null
	_refresh_draft_list()
	_update_transform_controls()
	_update_draft_preview_camera()
	_status("已从草稿移除对象；可以使用编辑器撤销恢复。")

func _build_vector_editor(parent: VBoxContainer, label_text: String, output: Array[SpinBox], min_value: float, max_value: float, step: float, callback: Callable) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 42
	row.add_child(label)
	for axis in ["X", "Y", "Z"]:
		var axis_label := Label.new()
		axis_label.text = axis
		row.add_child(axis_label)
		var spin := SpinBox.new()
		spin.min_value = min_value
		spin.max_value = max_value
		spin.step = step
		spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spin.value_changed.connect(callback)
		row.add_child(spin)
		output.append(spin)

func _update_transform_controls() -> void:
	_ignore_transform_signals = true
	var position := Vector3.ZERO
	var rotation := Vector3.ZERO
	var scale := Vector3.ONE
	if _selected_draft_node != null and is_instance_valid(_selected_draft_node):
		position = _selected_draft_node.position
		rotation = _selected_draft_node.rotation_degrees
		scale = _selected_draft_node.scale
	_set_vector_spins(_position_spins, position)
	_set_vector_spins(_rotation_spins, rotation)
	_set_vector_spins(_scale_spins, scale)
	_ignore_transform_signals = false

func _set_vector_spins(spins: Array[SpinBox], value: Vector3) -> void:
	if spins.size() < 3:
		return
	spins[0].value = value.x
	spins[1].value = value.y
	spins[2].value = value.z

func _on_transform_changed(_value: float = 0.0) -> void:
	if _ignore_transform_signals or _selected_draft_node == null or not is_instance_valid(_selected_draft_node):
		return
	var old_position := _selected_draft_node.position
	var old_rotation := _selected_draft_node.rotation_degrees
	var old_scale := _selected_draft_node.scale
	var new_position := _read_vector_spins(_position_spins)
	var new_rotation := _read_vector_spins(_rotation_spins)
	var new_scale := _read_vector_spins(_scale_spins)
	if _grid_check != null and _grid_check.button_pressed:
		new_position.x = _snap_value(new_position.x, _grid_spin.value)
		new_position.z = _snap_value(new_position.z, _grid_spin.value)
	_undo_redo.create_action("Transform Scene Generator Asset")
	_undo_redo.add_do_method(_selected_draft_node, "set_position", new_position)
	_undo_redo.add_do_method(_selected_draft_node, "set_rotation_degrees", new_rotation)
	_undo_redo.add_do_method(_selected_draft_node, "set_scale", new_scale)
	_undo_redo.add_undo_method(_selected_draft_node, "set_position", old_position)
	_undo_redo.add_undo_method(_selected_draft_node, "set_rotation_degrees", old_rotation)
	_undo_redo.add_undo_method(_selected_draft_node, "set_scale", old_scale)
	_undo_redo.commit_action()
	_update_draft_preview_camera()

func _read_vector_spins(spins: Array[SpinBox]) -> Vector3:
	if spins.size() < 3:
		return Vector3.ZERO
	return Vector3(float(spins[0].value), float(spins[1].value), float(spins[2].value))

func _align_selected_to_ground() -> void:
	if _selected_draft_node == null or not is_instance_valid(_selected_draft_node):
		return
	_align_node_to_ground(_selected_draft_node)
	_update_transform_controls()
	_update_draft_preview_camera()
	_status("已将选中对象贴到草稿坐标系的地面 Y=0。")

func _align_node_to_ground(node: Node3D) -> void:
	var bounds := _calculate_bounds(node)
	node.position.y -= bounds.position.y

func _on_preview_mode_changed(index: int) -> void:
	if index == 0:
		_asset_preview_container.visible = true
		_draft_preview_container.visible = false
	else:
		_asset_preview_container.visible = false
		_draft_preview_container.visible = true

func _update_draft_preview_camera() -> void:
	if _draft_root == null or not is_instance_valid(_draft_root):
		return
	var bounds := _calculate_bounds(_draft_root)
	if bounds.size.length() < 0.01:
		_draft_preview_camera.look_at_from_position(Vector3(8, 6, 8), Vector3.ZERO, Vector3.UP)
		return
	var center := bounds.position + bounds.size * 0.5
	var distance := max(bounds.size.length() * 1.25, 5.0)
	_draft_preview_camera.look_at_from_position(center + Vector3(distance * 0.7, distance * 0.55, distance * 0.7), center, Vector3.UP)

func _calculate_bounds(root: Node) -> AABB:
	var has_bounds := false
	var result := AABB()
	var mesh_nodes: Array[Node] = []
	if root is MeshInstance3D:
		mesh_nodes.append(root)
	else:
		mesh_nodes.assign(root.find_children("*", "MeshInstance3D", true, false))
	for node in mesh_nodes:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var local_bounds := mesh_instance.mesh.get_aabb()
		var root3d := root as Node3D
		if root3d == null:
			continue
		var transform: Transform3D = root3d.get_global_transform().affine_inverse() * mesh_instance.global_transform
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

func _save_validation_draft() -> void:
	_save_draft(_draft_path_edit.text.strip_edges() if is_instance_valid(_draft_path_edit) else DEFAULT_DRAFT_PATH, "validation")

func _confirm_final_draft() -> void:
	var errors := _validate_draft(false)
	if errors > 0:
		_status("检查未通过，暂不能确认 Final。", true)
		return
	_draft_stage = "final"
	var path := DEFAULT_FINAL_PATH
	if is_instance_valid(_draft_path_edit) and _draft_path_edit.text.strip_edges() != "" and _draft_path_edit.text.contains("/final/"):
		path = _draft_path_edit.text.strip_edges()
	elif is_instance_valid(_draft_path_edit) and _draft_path_edit.text.strip_edges() != "":
		path = _draft_path_edit.text.strip_edges().replace("/validation/", "/final/")
	_draft_path_edit.text = path
	_save_draft(path, "final")
	_update_stage_label()
	_status("草稿已确认并保存为 Final。现在可以应用到目标场景。")

func _save_draft(path: String, stage: String) -> void:
	if _draft_root == null or not is_instance_valid(_draft_root):
		_status("没有可保存的草稿。", true)
		return
	if path == "":
		_status("请填写草稿路径。", true)
		return
	_draft_stage = stage
	_draft_root.set_meta("scene_generator_stage", stage)
	_draft_root.set_meta("scene_generator_version", GENERATOR_VERSION)
	var absolute_dir := ProjectSettings.globalize_path(path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var packed := PackedScene.new()
	var pack_error := packed.pack(_draft_root)
	if pack_error != OK:
		_status("保存草稿失败，PackedScene.pack 错误：%s" % str(pack_error), true)
		return
	var save_error := ResourceSaver.save(packed, path)
	if save_error != OK:
		_status("保存草稿失败，ResourceSaver 错误：%s" % str(save_error), true)
		return
	_draft_saved_path = path
	_draft_path_edit.text = path
	_update_stage_label()
	if is_instance_valid(_editor_interface):
		_editor_interface.get_resource_filesystem().scan()
	_status("草稿已保存：%s" % path)

func _open_saved_draft() -> void:
	if _draft_saved_path == "":
		_save_validation_draft()
	if _draft_saved_path == "" or not ResourceLoader.exists(_draft_saved_path):
		return
	_editor_interface.open_scene_from_path(_draft_saved_path)
	_status("已在 Godot 编辑器中打开草稿，可继续使用标准 3D 编辑器修改。")

func _validate_draft(show_status: bool = true) -> int:
	var errors := 0
	var warnings := 0
	if _draft_root == null or not is_instance_valid(_draft_root):
		errors += 1
	if _draft_root != null:
		if _draft_root.get_child_count() == 0:
			warnings += 1
		for child in _draft_root.get_children():
			var node := child as Node3D
			if node == null:
				continue
			if not node.has_meta("asset_id"):
				warnings += 1
			var source_path := str(node.get_meta("source_path", ""))
			if source_path == "" or not ResourceLoader.exists(source_path):
				errors += 1
			var bounds := _calculate_bounds(node)
			if bounds.size.length() < 0.001:
				warnings += 1
	if show_status:
		_status("检查结果：%d 个错误，%d 个提示。" % [errors, warnings], errors > 0)
	return errors

func _apply_to_target_scene() -> void:
	if _draft_stage != "final" or _draft_saved_path == "" or not ResourceLoader.exists(_draft_saved_path):
		_status("请先运行检查并确认保存 Final 草稿。", true)
		return
	var target_path := _target_scene_edit.text.strip_edges()
	if target_path == "" or not ResourceLoader.exists(target_path):
		_status("目标场景不存在：%s" % target_path, true)
		return
	var edited_root := _editor_interface.get_edited_scene_root()
	if edited_root == null or edited_root.scene_file_path != target_path:
		_pending_apply_path = target_path
		_editor_interface.open_scene_from_path(target_path)
		call_deferred("_finish_pending_apply")
		_status("正在打开目标场景，准备应用草稿。")
		return
	_apply_to_edited_root(edited_root)

func _finish_pending_apply() -> void:
	if _pending_apply_path == "":
		return
	var target_path := _pending_apply_path
	_pending_apply_path = ""
	var edited_root := _editor_interface.get_edited_scene_root()
	if edited_root == null or edited_root.scene_file_path != target_path:
		_status("目标场景尚未准备好，请再次点击应用。", true)
		return
	_apply_to_edited_root(edited_root)

func _apply_to_edited_root(edited_root: Node) -> void:
	var packed := ResourceLoader.load(_draft_saved_path, "PackedScene") as PackedScene
	if packed == null:
		_status("无法加载 Final 草稿。", true)
		return
	var generated := packed.instantiate()
	if generated == null:
		_status("无法实例化 Final 草稿。", true)
		return
	generated.name = "GeneratedScene"
	var existing := edited_root.get_node_or_null(NodePath(generated.name))
	if existing != null:
		generated.name = "GeneratedScene_%d" % (edited_root.get_child_count() + 1)
	var undo_redo := _undo_redo
	undo_redo.create_action("Apply Scene Generator Final Draft")
	undo_redo.add_do_method(edited_root, "add_child", generated)
	undo_redo.add_do_method(generated, "set_owner", edited_root)
	undo_redo.add_undo_method(edited_root, "remove_child", generated)
	undo_redo.add_undo_reference(generated)
	undo_redo.commit_action()
	_editor_interface.mark_scene_as_unsaved()
	_editor_interface.get_selection().clear()
	_editor_interface.get_selection().add_node(generated)
	_status("已应用到当前目标场景的 %s 节点。请检查后保存目标场景。" % generated.name)

func _choose_target_scene() -> void:
	if _file_dialog == null:
		_file_dialog = FileDialog.new()
		_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_file_dialog.access = FileDialog.ACCESS_RESOURCES
		_file_dialog.filters = PackedStringArray(["*.tscn ; Godot Scene"])
		_file_dialog.file_selected.connect(_on_target_file_selected)
		add_child(_file_dialog)
	_file_dialog.popup_centered_ratio(0.7)

func _on_target_file_selected(path: String) -> void:
	_target_scene_edit.text = path

func _update_stage_label() -> void:
	if not is_instance_valid(_stage_label):
		return
	_stage_label.text = "当前草稿阶段：%s    保存路径：%s" % [_draft_stage, _draft_saved_path if _draft_saved_path != "" else "未保存"]

func _status(message: String, is_error: bool = false) -> void:
	if not is_instance_valid(_status_label):
		return
	_status_label.text = message
	_status_label.modulate = Color(1.0, 0.55, 0.55) if is_error else Color(0.78, 0.88, 0.78)

func _add_button(parent: Container, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _right_add_min_height(control: Control, height: float) -> void:
	control.custom_minimum_size.y = height

func _snap_value(value: float, step: float) -> float:
	if step <= 0.0:
		return value
	return snappedf(value, step)

func _exit_tree() -> void:
	if is_instance_valid(_draft_root):
		_draft_root.queue_free()
