extends SceneTree
## TASK_139: 初始场景构建工具
## 用世界生成器（设计模式，三河集 design JSON）+ task_076 现有环境 GLB 生成初始场景。
## 资产为 ~1m validation 比例，工具持有尺寸标定表：资产记录声明真实 runtime_bounds_m
## （生成器 footprint 正确），实例化时节点 scale = 生成器对象 scale × standard_scale。

const GENERATOR_SCRIPT := preload("res://addons/mmorpg_world_editor/generator/world_generator.gd")
const DESIGN_PATH := "res://data/world_editor/maps/map.chapter01.sanhe_market.design.json"
const GAME_ENV_ROOT := "res://Assets_Game/env"
const OUTPUT_DIR := "res://scenes/generated/initial"
const OUTPUT_TSCN := OUTPUT_DIR + "/map.chapter01.sanhe_market.generated.tscn"
const OUTPUT_WORLD := OUTPUT_DIR + "/map.chapter01.sanhe_market.world.json"

# 地标 hint → 资产 slug 覆盖表：design JSON 的 asset_key_hints 不含新标准短 id，
# 这里把设计地标显式绑定到已处理的 GameReady 资产，占位自动升级。
# 仅登记真实对应资产；医棚/粮仓/客舍/使者无对应 GLB 时保持占位。
const LANDMARK_ASSET_OVERRIDES := {
	"landmark.ferry_dock": "art.validation.environment.ferry_dock_htej",
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var design := _read_json(DESIGN_PATH)
	if design.is_empty():
		push_error("TASK_139: 设计 JSON 读取失败: " + DESIGN_PATH)
		quit(1)
		return
	_apply_landmark_overrides(design)
	var asset_records := _build_asset_records()
	var generator = GENERATOR_SCRIPT.new()
	var parameters := {
		"design_path": DESIGN_PATH,
		"building_count": 40,
		"tree_density": 0.5,
		"rock_density": 0.15,
		"effect_density": 0.1,
		"seed": 20260807,
		"chunk_size_m": 160.0,
	}
	var result: Dictionary = generator.generate(parameters, asset_records)
	if not bool(result.get("ok", false)):
		push_error("TASK_139: 生成失败: " + str(result.get("errors", [])))
		quit(1)
		return
	var validation: Dictionary = result.get("validation", {})
	if int(validation.get("counts", {}).get("errors", 0)) > 0:
		push_error("TASK_139: 世界校验失败: " + str(validation.get("errors", [])))
		quit(1)
		return
	print("TASK_139_COUNTS ", JSON.stringify(result.get("counts", {})))
	var scene := _build_scene(result)
	root.add_child(scene)
	await process_frame
	print("TASK_139_CHILDREN before_pack=", scene.get_child_count())
	# PackedScene.pack 只保存 owner 链上的节点；headless 下必须显式递归设置 owner
	_assign_owners(scene, scene)
	var packed := PackedScene.new()
	var pack_result := packed.pack(scene)
	print("TASK_139_PACK result=", pack_result, " children_after=", scene.get_child_count())
	if pack_result != OK:
		push_error("TASK_139: 场景打包失败: %s" % pack_result)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	var save_result := ResourceSaver.save(packed, OUTPUT_TSCN)
	var world_save := _write_json(OUTPUT_WORLD, result.get("world", {}))
	print("TASK_139_SAVE tscn=", save_result, " world=", world_save, " path=", OUTPUT_TSCN)
	quit(0)

func _apply_landmark_overrides(design: Dictionary) -> void:
	## 把 LANDMARK_ASSET_OVERRIDES 的资产 id 注入 design landmarks 的 asset_key_hints，
	## 让生成器的 hint 匹配能命中已处理的 GameReady 资产（短 id 不进 design）。
	var landmarks_value = design.get("landmarks", [])
	var landmarks: Array = landmarks_value if landmarks_value is Array else []
	for value in landmarks:
		if not value is Dictionary:
			continue
		var landmark: Dictionary = value
		var landmark_id := str(landmark.get("landmark_id", ""))
		var override_asset: String = LANDMARK_ASSET_OVERRIDES.get(landmark_id, "")
		if override_asset.is_empty():
			continue
		var hints_value = landmark.get("asset_key_hints", [])
		var hints: Array = hints_value if hints_value is Array else []
		if not hints.has(override_asset):
			hints.append(override_asset)
			landmark["asset_key_hints"] = hints

func _build_asset_records() -> Array:
	var records: Array = []
	# 从 Assets_Game/env/<asset_id>/asset_metadata.json 读取 processor 输出：
	# runtime_bounds_m（真实米）、ground_offset_m、standard_scale（contract 缩放）全部来自 metadata，
	# 不再依赖手写标定表。
	var env_root := ProjectSettings.globalize_path(GAME_ENV_ROOT)
	if not DirAccess.dir_exists_absolute(env_root):
		push_error("TASK_139: GameReady 环境资产目录不存在: " + GAME_ENV_ROOT)
		return records
	for dir_name in DirAccess.get_directories_at(env_root):
		if not dir_name.begins_with("art.validation.environment."):
			continue
		var metadata := _read_json(GAME_ENV_ROOT.path_join(dir_name).path_join("asset_metadata.json"))
		if metadata.is_empty():
			push_warning("TASK_139: 资产无 metadata，跳过: " + dir_name)
			continue
		var asset_id := str(metadata.get("asset_id", dir_name))
		var category := str(metadata.get("category", "prop"))
		var scene_path := str(metadata.get("runtime_scene_path", ""))
		if scene_path.is_empty() or not ResourceLoader.exists(scene_path, "PackedScene"):
			push_warning("TASK_139: 资产无 GameReady 场景，跳过: " + asset_id)
			continue
		# 生成器语义：runtime_bounds_m 为源 1m 尺寸，footprint = 源尺寸 × standard_scale。
		# processor 输出的 runtime_bounds_m 已是真实米（world-space），因此这里传源尺寸
		# dimensions_m，放大倍率取 runtime_scale_xyz（与渲染节点 scale 一致）。
		var source_bounds: Array = metadata.get("dimensions_m", [1.0, 1.0, 1.0])
		var ground_offset: float = float(metadata.get("ground_offset_m", 0.0))
		var standard_scale: float = 1.0
		var runtime_scale: Array = metadata.get("runtime_scale_xyz", [])
		if runtime_scale.size() >= 3:
			standard_scale = float(runtime_scale[0])
		records.append({
			"asset_id": asset_id,
			"name": dir_name,
			"path": scene_path,
			"runtime_scene_path": scene_path,
			"category": category,
			"status": "confirmed",
			"standard_scale": standard_scale,
			"runtime_bounds_m": [float(source_bounds[0]), float(source_bounds[1]), float(source_bounds[2])],
			"ground_offset_m": ground_offset,
		})
	records.sort_custom(func(a: Dictionary, b: Dictionary): return str(a.get("asset_id", "")) < str(b.get("asset_id", "")))
	return records


func _build_scene(result: Dictionary) -> Node3D:
	var root_node := Node3D.new()
	root_node.name = "SanheMarketGenerated"
	var map_size: float = float(result.get("map_size_m", 160.0))

	# 地面基座（灰盒）
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(map_size, 1.0, map_size)
	ground.position = Vector3(map_size / 2.0, -0.5, map_size / 2.0)
	ground.mesh = ground_mesh
	_apply_color(ground, Color(0.42, 0.48, 0.38))
	root_node.add_child(ground)

	var ordinal := 0
	for value in result.get("objects", []):
		if not value is Dictionary:
			continue
		var object: Dictionary = value
		var kind := str(object.get("kind", "asset"))
		var node: Node3D
		if kind == "primitive":
			node = _build_primitive(object)
		else:
			node = _build_asset_object(object)
		if node == null:
			continue
		node.position = _vector3(object.get("position", [0.0, 0.0, 0.0]))
		node.rotation_degrees = _vector3(object.get("rotation", [0.0, 0.0, 0.0]))
		node.scale = _vector3(object.get("scale", [1.0, 1.0, 1.0]))
		# 生成器对象 scale 已含资产 standard_scale（_standard_scale_of），渲染直接使用
		for meta_key in ["object_id", "asset_id", "asset_name", "generator_role", "zone_id", "landmark_id", "exit_id"]:
			if object.has(meta_key):
				node.set_meta(meta_key, object[meta_key])
		root_node.add_child(node)
		ordinal += 1

	# 探索相机（TASK_136 冒烟参数：水平45°/俯角37°/FOV35）
	var camera := Camera3D.new()
	camera.name = "ExplorationCamera"
	camera.fov = 35.0
	camera.position = Vector3(map_size / 2.0 + 18.0, 42.0, map_size / 2.0 - 18.0)
	camera.rotation_degrees = Vector3(-37.0, 45.0, 0.0)
	camera.current = true
	root_node.add_child(camera)

	root_node.set_meta("generated_by", "task139_initial_scene_builder")
	root_node.set_meta("source_design", DESIGN_PATH)
	root_node.set_meta("object_count", ordinal)
	return root_node

func _build_asset_object(object: Dictionary) -> Node3D:
	var scene_path := str(object.get("runtime_scene_path", object.get("asset_path", "")))
	if scene_path == "":
		return null
	# headless 运行时无法加载带内嵌贴图的 GLB（编辑器导入链才支持）；
	# 优先使用编辑器生成的导入缓存（.godot/imported/<name>-<hash>.scn）
	var packed: PackedScene = _load_scene_with_cache(scene_path)
	if packed == null:
		return null
	var instance := packed.instantiate()
	# 实例根节点唯一命名：多个实例的 GLB 内部根同名（node_0/Mesh）会导致
	# 场景加载报"节点名冲突"，此处按对象 id 唯一化
	instance.name = "inst_%s" % str(object.get("object_id", "asset")).replace(".", "_")
	var wrapper := Node3D.new()
	wrapper.name = "%s_%s" % [str(object.get("generator_role", "asset")), str(object.get("asset_name", "obj"))]
	wrapper.add_child(instance)
	return wrapper

func _build_primitive(object: Dictionary) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.name = "%s_%s" % [str(object.get("generator_role", "primitive")), str(object.get("asset_name", "obj"))]
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var dimensions: Array = object.get("dimensions", [1.0, 0.1, 1.0])
	mesh.size = Vector3(float(dimensions[0]), float(dimensions[1]), float(dimensions[2]))
	mesh_instance.mesh = mesh
	var color_value: Array = object.get("color", [0.7, 0.7, 0.7, 1.0])
	_apply_color(mesh_instance, Color(float(color_value[0]), float(color_value[1]), float(color_value[2]), float(color_value[3]) if color_value.size() > 3 else 1.0))
	wrapper.add_child(mesh_instance)
	return wrapper

func _apply_color(mesh_instance: MeshInstance3D, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material

func _load_scene_with_cache(scene_path: String) -> PackedScene:
	if ResourceLoader.exists(scene_path, "PackedScene"):
		var direct: PackedScene = ResourceLoader.load(scene_path, "PackedScene")
		if direct != null:
			return direct
	# 回退：编辑器导入缓存（headless 运行时加载 GLB 失败时可用）
	var file_name := scene_path.get_file()
	var prefix := file_name + "-"
	for cache_name in DirAccess.get_files_at(ProjectSettings.globalize_path(".godot/imported")):
		if cache_name.begins_with(prefix) and cache_name.ends_with(".scn"):
			return ResourceLoader.load(".godot/imported/" + cache_name, "PackedScene") as PackedScene
	return null

func _assign_owners(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_assign_owners(child, owner_node)

func _vector3(value: Variant) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and (value as Array).size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return Vector3.ZERO

func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}

func _write_json(path: String, data: Dictionary) -> bool:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t") + "\n")
	file.close()
	return true
