extends SceneTree
## TASK_136: 三河集灰盒场景生成器（blockout 阶段，primitive 块体）
## 读取 TASK_135 关卡设计 JSON，生成灰盒 .tscn（不装饰）。

const DESIGN_PATH := "res://data/world_editor/maps/map.chapter01.sanhe_market.design.json"
const OUTPUT_PATH := "res://scenes/generated/validation/maps/map.chapter01.sanhe_market.greybox.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var design: Dictionary = _read_json(DESIGN_PATH)
	if design.is_empty():
		push_error("TASK_136: 设计 JSON 读取失败: " + DESIGN_PATH)
		quit(1)
		return
	var scene := _build_scene(design)
	# 节点需进入 tree 后才能完整 pack/save（SceneTree 脚本标准做法）
	root.add_child(scene)
	await process_frame
	print("TASK_136_GREYBOX_NODES children=", scene.get_child_count())
	var packed := PackedScene.new()
	var pack_result := packed.pack(scene)
	print("TASK_136_GREYBOX_PACK ok=", pack_result == OK, " state=", pack_result)
	var save_result := ResourceSaver.save(packed, OUTPUT_PATH)
	print("TASK_136_GREYBOX_SAVE result=", save_result, " path=", OUTPUT_PATH)
	quit(0)

func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}

func _build_scene(design: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "SanheMarketGreybox"

	# 地面（灰盒基座）
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var ground_mesh := BoxMesh.new()
	var map_size: float = float(design.get("map_size_m", 160.0))
	ground_mesh.size = Vector3(map_size, 1.0, map_size)
	ground.position = Vector3(map_size / 2.0, -0.5, map_size / 2.0)
	ground.mesh = ground_mesh
	_apply_grey_material(ground)
	root.add_child(ground)

	# 分区占位（primitive 块体 + zone 标记）
	var zones: Array = design.get("zones", [])
	var zone_positions := _zone_positions(zones.size(), map_size)
	for index in range(zones.size()):
		var zone: Dictionary = zones[index]
		var block := MeshInstance3D.new()
		block.name = "Zone_" + str(zone.get("zone_id", "zone_%d" % index))
		var mesh := BoxMesh.new()
		mesh.size = Vector3(28.0, 4.0, 28.0)
		block.mesh = mesh
		block.position = zone_positions[index]
		block.add_to_group(str(zone.get("zone_id", "")))
		_apply_grey_material(block, index)
		root.add_child(block)

	# 地标占位（小体积 primitive + landmark_id 标记）
	var landmarks: Array = design.get("landmarks", [])
	for landmark in landmarks:
		var marker := Node3D.new()
		marker.name = "Landmark_" + str(landmark.get("landmark_id", "")).replace(".", "_")
		marker.add_to_group(str(landmark.get("landmark_id", "")))
		var lzone: String = str(landmark.get("location_zone", ""))
		var zindex := _zone_index(zones, lzone)
		if zindex >= 0:
			marker.position = zone_positions[zindex] + Vector3(0.0, 3.0, 0.0)
		root.add_child(marker)

	# 出生点
	var spawn_exits: Dictionary = design.get("spawn_exits", {})
	var spawn_data: Dictionary = spawn_exits.get("spawn", {})
	var spawn := Marker3D.new()
	spawn.name = "PlayerSpawn"
	var spawn_pos: Array = spawn_data.get("position_m", [0.0, 0.0, 0.0])
	spawn.position = Vector3(float(spawn_pos[0]), 0.0, float(spawn_pos[2]))
	root.add_child(spawn)

	# 出口
	var exits: Array = spawn_exits.get("exits", [])
	for exit_data in exits:
		var exit_marker := Marker3D.new()
		exit_marker.name = "Exit_" + str(exit_data.get("exit_id", "")).replace(".", "_")
		exit_marker.add_to_group(str(exit_data.get("exit_id", "")))
		exit_marker.position = zone_positions[_zone_index(zones, str(exit_data.get("zone", "")))] if _zone_index(zones, str(exit_data.get("zone", ""))) >= 0 else Vector3.ZERO
		root.add_child(exit_marker)

	# 探索相机（灰盒冒烟用，合同：水平45°/俯角37°/FOV35）
	var camera := Camera3D.new()
	camera.name = "ExplorationCamera"
	camera.fov = 35.0
	camera.position = Vector3(map_size / 2.0 + 18.0, 42.0, map_size / 2.0 - 18.0)
	camera.rotation_degrees = Vector3(-37.0, 45.0, 0.0)
	camera.current = true
	root.add_child(camera)

	root.set_meta("greybox_source_design", DESIGN_PATH)
	return root

func _zone_positions(count: int, map_size: float) -> Array:
	# 3x2 网格布局（按设计分区顺序）
	var positions: Array = []
	var spacing := map_size / 3.0
	for index in range(count):
		var row := index / 3
		var col := index % 3
		positions.append(Vector3((col + 0.5) * spacing, 2.0, (row + 0.5) * spacing))
	return positions

func _zone_index(zones: Array, zone_id: String) -> int:
	for index in range(zones.size()):
		if str(zones[index].get("zone_id", "")) == zone_id:
			return index
	return -1

func _apply_grey_material(mesh_instance: MeshInstance3D, index: int = 0) -> void:
	var material := StandardMaterial3D.new()
	var shade := 0.75 - float(index % 4) * 0.06
	material.albedo_color = Color(shade, shade, shade)
	mesh_instance.material_override = material
