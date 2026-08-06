extends SceneTree

## Builds a deterministic validation map shell for the chapter-one starting hub.
## The output references validation GameReady GLBs and never writes to final maps.

const GENERATOR_SCRIPT := preload("res://addons/mmorpg_world_editor/generator/world_generator.gd")
const INPUT_PATH := "res://data/world_editor/maps/map.chapter01.sanhe_market.validation.input.json"
const OUTPUT_JSON := "res://data/world_editor/maps/map.chapter01.sanhe_market.validation.generated.json"
const OUTPUT_SCENE := "res://scenes/generated/validation/maps/map.chapter01.sanhe_market.tscn"

const BUILDING_SCALE := 7.0
const TREE_SCALE := 5.0
const PROP_SCALE := 2.0

func _init() -> void:
	_run()

func _run() -> void:
	var config_result := _load_json(INPUT_PATH)
	if not bool(config_result.get("ok", false)):
		_fail("无法读取三河集生成输入：%s" % str(config_result.get("error", "unknown")))
		return
	var config: Dictionary = config_result["data"]
	var generator = GENERATOR_SCRIPT.new()
	var generator_parameters: Dictionary = config.get("generator", {})
	var generated := generator.generate(generator_parameters, _build_asset_records(config))
	if not bool(generated.get("ok", false)):
		_fail("WorldGenerator 生成失败。")
		return

	var objects: Array = []
	for value in generated.get("objects", []):
		if not value is Dictionary:
			continue
		var object_data: Dictionary = value.duplicate(true)
		_apply_validation_scale(object_data)
		objects.append(object_data)
	for module in _module_records(config.get("water_modules", []), "water"):
		objects.append(module)
	for module in _module_records(config.get("bridge_modules", []), "bridge"):
		objects.append(module)

	var layout := config.duplicate(true)
	layout["generated"] = {
		"generator_version": str(generated.get("generator_version", "")),
		"seed": int(generator_parameters.get("seed", 0)),
		"counts": generated.get("counts", {}),
		"total_object_count": objects.size(),
		"source_policy": "validation_game_ready_glb_only"
	}
	layout["objects"] = objects
	_save_json(OUTPUT_JSON, layout)

	var root := Node3D.new()
	root.name = "SanheMarketValidation"
	root.set_meta("map_id", str(config.get("map_id", "map.chapter01.sanhe_market")))
	root.set_meta("display_name", str(config.get("display_name", "三河集")))
	root.set_meta("status", "validation")
	root.set_meta("generator_seed", int(generator_parameters.get("seed", 0)))
	root.set_meta("scene_mode", "layered_runtime_validation")
	_build_environment(root)
	_build_foundation(root, config)
	var generated_root := Node3D.new()
	generated_root.name = "GeneratedObjects"
	root.add_child(generated_root)
	for object_data in objects:
		_add_object(generated_root, object_data)
	_build_zones(root, config.get("zones", []))
	_build_exits(root, config.get("exits", []))
	_build_camera(root)
	_assign_owner(root, root)

	var packed := PackedScene.new()
	var pack_result := packed.pack(root)
	if pack_result != OK:
		_fail("无法打包三河集验证场景：%s" % str(pack_result))
		return
	var save_result := ResourceSaver.save(packed, OUTPUT_SCENE)
	if save_result != OK:
		_fail("无法保存三河集验证场景：%s" % str(save_result))
		return
	root.free()
	print("SANHE_MARKET_VALIDATION_SCENE_PASS objects=%d scene=%s json=%s" % [objects.size(), OUTPUT_SCENE, OUTPUT_JSON])
	quit(0)

func _build_asset_records(config: Dictionary) -> Array:
	var records: Array = []
	var root_path := str(config.get("asset_root", ""))
	for filename in config.get("asset_groups", {}).get("buildings", []):
		records.append(_asset_record(root_path, str(filename), "Buildings", "art.validation.environment.building"))
	for filename in config.get("asset_groups", {}).get("trees", []):
		records.append(_asset_record(root_path, str(filename), "Trees", "art.validation.environment.vegetation"))
	for filename in config.get("asset_groups", {}).get("props", []):
		records.append(_asset_record(root_path, str(filename), "Props", "art.validation.environment.prop"))
	return records

func _asset_record(root_path: String, filename: String, category: String, id_prefix: String) -> Dictionary:
	var stem := filename.trim_suffix(".glb")
	var normalized := stem.trim_suffix("_game_ready_lod0")
	return {
		"path": root_path + filename,
		"name": normalized,
		"asset_id": id_prefix + "." + normalized,
		"category": category
	}

func _module_records(values, role: String) -> Array:
	var records: Array = []
	if not values is Array:
		return records
	for value in values:
		if not value is Dictionary:
			continue
		var spec: Dictionary = value
		var filename := str(spec.get("filename", ""))
		var position: Array = _array3(spec.get("position", [0.0, 0.0, 0.0]))
		var rotation: Array = _array3(spec.get("rotation", [0.0, 0.0, 0.0]))
		var scale: Array = _array3(spec.get("scale", [1.0, 1.0, 1.0]))
		records.append({
			"kind": "asset",
			"asset_path": "res://assets/source/environment/validation/task_076/game_ready_glb/" + filename,
			"asset_id": str(spec.get("asset_id", "")),
			"asset_name": filename.trim_suffix(".glb"),
			"category": "Props",
			"position": position,
			"rotation": rotation,
			"scale": scale,
			"generator_role": role,
			"generator_version": "scene_generator.map.chapter01.sanhe_market@1"
		})
	return records

func _apply_validation_scale(object_data: Dictionary) -> void:
	if str(object_data.get("kind", "")) != "asset":
		return
	var role := str(object_data.get("generator_role", ""))
	var multiplier := PROP_SCALE
	if role == "building":
		multiplier = BUILDING_SCALE
	elif role == "tree":
		multiplier = TREE_SCALE
	var source_scale := _array3(object_data.get("scale", [1.0, 1.0, 1.0]))
	object_data["scale"] = [source_scale[0] * multiplier, source_scale[1] * multiplier, source_scale[2] * multiplier]
	object_data["validation_scale_multiplier"] = multiplier

func _add_object(parent: Node3D, object_data: Dictionary) -> void:
	var kind := str(object_data.get("kind", ""))
	if kind == "primitive" and str(object_data.get("primitive_type", "")) == "road":
		var road := MeshInstance3D.new()
		road.name = str(object_data.get("asset_name", "GeneratedRoad"))
		var box := BoxMesh.new()
		var dimensions: Array = object_data.get("dimensions", [1.0, 0.08, 1.0])
		box.size = Vector3(float(dimensions[0]), float(dimensions[1]), float(dimensions[2]))
		road.mesh = box
		road.material_override = _material(Color("6b4e36"))
		_apply_transform(road, object_data)
		parent.add_child(road)
		return
	if kind != "asset":
		return
	var asset_path := str(object_data.get("asset_path", ""))
	var role := str(object_data.get("generator_role", ""))
	var instance: Node3D
	if role in ["building", "prop", "bridge"]:
		instance = _external_static_asset(object_data)
	elif role in ["tree", "water"]:
		instance = _external_structured_asset(object_data, role)
	else:
		instance = _placeholder_asset(object_data)
	var base_name := str(object_data.get("asset_name", "GeneratedAsset"))
	var instance_index := int(object_data.get("generator_index", parent.get_child_count()))
	instance.name = "%s_%02d" % [base_name, instance_index]
	_apply_transform(instance, object_data)
	instance.set_meta("asset_id", str(object_data.get("asset_id", "")))
	instance.set_meta("generator_role", role)
	instance.set_meta("source_asset_path", asset_path)
	parent.add_child(instance)

func _external_static_asset(object_data: Dictionary) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.set_meta("representation", "validation_external_glb_instance")
	var asset_path := str(object_data.get("asset_path", ""))
	var packed := ResourceLoader.load(asset_path, "PackedScene", ResourceLoader.CACHE_MODE_REUSE) as PackedScene
	if packed == null:
		wrapper.set_meta("asset_load_status", "failed_fallback_placeholder")
		wrapper.add_child(_placeholder_asset(object_data))
		return wrapper
	var imported_instance := packed.instantiate()
	if imported_instance == null:
		wrapper.set_meta("asset_load_status", "failed_fallback_placeholder")
		wrapper.add_child(_placeholder_asset(object_data))
		return wrapper
	wrapper.set_meta("asset_load_status", "external_packed_scene")
	imported_instance.set_meta("preserve_external_instance", true)
	wrapper.add_child(imported_instance)
	_add_validation_collision(wrapper, str(object_data.get("generator_role", "prop")))
	return wrapper

func _external_structured_asset(object_data: Dictionary, role: String) -> Node3D:
	var wrapper := Node3D.new()
	wrapper.set_meta("representation", "validation_external_glb_instance")
	wrapper.set_meta("validation_structure", "structured_tree_lod0" if role == "tree" else "structured_water_lod0")
	wrapper.set_meta("runtime_asset_class", "tree_modular" if role == "tree" else "water_modular")
	wrapper.set_meta("lod_policy", "lod0_runtime_validation;lod1_mid;lod2_far")
	var asset_path := str(object_data.get("asset_path", ""))
	var packed := ResourceLoader.load(asset_path, "PackedScene", ResourceLoader.CACHE_MODE_REUSE) as PackedScene
	if packed == null:
		wrapper.set_meta("asset_load_status", "failed_fallback_structured_placeholder")
		wrapper.add_child(_structured_tree_asset(object_data) if role == "tree" else _structured_water_module(object_data))
		return wrapper
	var imported_instance := packed.instantiate()
	if imported_instance == null:
		wrapper.set_meta("asset_load_status", "failed_fallback_structured_placeholder")
		wrapper.add_child(_structured_tree_asset(object_data) if role == "tree" else _structured_water_module(object_data))
		return wrapper
	wrapper.set_meta("asset_load_status", "external_structured_packed_scene")
	wrapper.set_meta("source_game_ready_asset", asset_path)
	imported_instance.set_meta("preserve_external_instance", true)
	wrapper.add_child(imported_instance)
	if role == "tree":
		_add_tree_validation_collision(wrapper)
	else:
		_apply_water_runtime_materials(wrapper)
		_add_water_validation_area(wrapper)
	return wrapper

func _add_validation_collision(parent: Node3D, role: String) -> void:
	var body := StaticBody3D.new()
	body.name = "ValidationApproxCollision"
	body.set_meta("collision_policy", "approx_box_validation")
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	if role == "building":
		box.size = Vector3(2.2, 1.6, 2.2)
	elif role == "bridge":
		box.size = Vector3(4.0, 0.35, 2.0)
	else:
		box.size = Vector3(1.1, 0.9, 1.1)
	collision.shape = box
	collision.position.y = box.size.y * 0.5
	body.add_child(collision)
	parent.add_child(body)

func _add_tree_validation_collision(parent: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "TreeTrunkCollision"
	body.set_meta("collision_policy", "trunk_only_validation")
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.24
	capsule.height = 2.8
	collision.shape = capsule
	collision.position.y = 1.4
	body.add_child(collision)
	parent.add_child(body)

func _apply_water_runtime_materials(parent: Node3D) -> void:
	var water_material := _water_surface_material()
	var foam_material := _foam_material()
	for value in parent.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := value as MeshInstance3D
		if mesh_instance == null:
			continue
		var mesh_name := str(mesh_instance.name).to_lower()
		if mesh_name.contains("watersurface") or mesh_name.contains("waterfallsheet"):
			mesh_instance.material_override = water_material
			mesh_instance.set_meta("runtime_material", "water.flow_shader.validation")
		elif mesh_name.contains("foam"):
			mesh_instance.material_override = foam_material
			mesh_instance.set_meta("runtime_material", "water.foam_validation")

func _add_water_validation_area(parent: Node3D) -> void:
	var water_area := Area3D.new()
	water_area.name = "WaterNonWalkableArea"
	water_area.set_meta("walkable", false)
	water_area.set_meta("collision_policy", "area_query_pending_movement_integration")
	water_area.set_meta("module_bounds_local", Vector3(8.0, 0.6, 3.2))
	var area_shape := CollisionShape3D.new()
	var area_box := BoxShape3D.new()
	area_box.size = Vector3(8.0, 0.6, 3.2)
	area_shape.shape = area_box
	area_shape.position.y = 0.18
	water_area.add_child(area_shape)
	parent.add_child(water_area)

func _structured_tree_asset(object_data: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.set_meta("representation", "validation_placeholder_external_glb")
	root.set_meta("validation_structure", "tree_trunk_branch_foliage_lod")
	root.set_meta("asset_load_status", "structured_validation_placeholder")
	root.set_meta("lod_policy", "near_trunk_foliage;mid_foliage_cluster;far_billboard_pending")
	var asset_name := str(object_data.get("asset_name", ""))
	var foliage_color := Color("4f704b")
	if asset_name.contains("withered"):
		foliage_color = Color("756b4b")
	elif asset_name.contains("bamboo"):
		foliage_color = Color("597b46")
	elif asset_name.contains("willow"):
		foliage_color = Color("638752")

	var trunk := MeshInstance3D.new()
	trunk.name = "TreeTrunk"
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 2.2
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.1
	trunk.material_override = _material(Color("5c3f2c"))
	trunk.visibility_range_end = 95.0
	root.add_child(trunk)

	for branch_data in [
		{"position": Vector3(0.22, 1.75, 0.0), "rotation": Vector3(0.0, 0.0, -34.0)},
		{"position": Vector3(-0.18, 1.95, 0.16), "rotation": Vector3(28.0, 0.0, 28.0)}
	]:
		var branch := MeshInstance3D.new()
		branch.name = "MainBranch"
		var branch_mesh := CylinderMesh.new()
		branch_mesh.top_radius = 0.06
		branch_mesh.bottom_radius = 0.13
		branch_mesh.height = 0.95
		branch.mesh = branch_mesh
		branch.position = branch_data["position"]
		branch.rotation_degrees = branch_data["rotation"]
		branch.material_override = _material(Color("5c3f2c"))
		branch.visibility_range_end = 95.0
		root.add_child(branch)

	var foliage_positions := [
		Vector3(0.0, 2.45, 0.0),
		Vector3(0.72, 2.65, 0.05),
		Vector3(-0.62, 2.78, 0.18)
	]
	for index in foliage_positions.size():
		var foliage := MeshInstance3D.new()
		foliage.name = "FoliageCluster_%02d" % index
		var foliage_mesh := SphereMesh.new()
		foliage_mesh.radius = 0.72 if index == 0 else 0.58
		foliage_mesh.height = foliage_mesh.radius * 2.0
		foliage.mesh = foliage_mesh
		foliage.position = foliage_positions[index]
		foliage.material_override = _material(foliage_color)
		foliage.visibility_range_begin = 0.0
		foliage.visibility_range_end = 75.0
		root.add_child(foliage)

	var body := StaticBody3D.new()
	body.name = "TreeTrunkCollision"
	body.set_meta("collision_policy", "trunk_only_validation")
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 2.1
	collision.shape = capsule
	collision.position.y = 1.05
	body.add_child(collision)
	root.add_child(body)
	return root

func _structured_water_module(object_data: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.set_meta("representation", "validation_placeholder_external_glb")
	root.set_meta("validation_structure", "riverbed_bank_surface_foam_collision")
	root.set_meta("asset_load_status", "structured_validation_placeholder")
	root.set_meta("water_policy", "non_walkable_area_surface_shader_pending_final_art")
	var local_length := 5.142857

	var riverbed := MeshInstance3D.new()
	riverbed.name = "Riverbed"
	var riverbed_mesh := BoxMesh.new()
	riverbed_mesh.size = Vector3(local_length, 0.12, 2.12)
	riverbed.mesh = riverbed_mesh
	riverbed.position.y = -0.05
	riverbed.material_override = _material(Color("6f6753"))
	root.add_child(riverbed)

	var water_surface := MeshInstance3D.new()
	water_surface.name = "WaterSurfaceFlowShader"
	var water_plane := PlaneMesh.new()
	water_plane.size = Vector2(local_length, 1.95)
	water_surface.mesh = water_plane
	water_surface.position.y = 0.08
	water_surface.material_override = _water_surface_material()
	water_surface.visibility_range_end = 180.0
	root.add_child(water_surface)

	for side in [-1.0, 1.0]:
		var bank := MeshInstance3D.new()
		bank.name = "RiverBank_%s" % ("L" if side < 0.0 else "R")
		var bank_mesh := BoxMesh.new()
		bank_mesh.size = Vector3(local_length, 0.32, 0.42)
		bank.mesh = bank_mesh
		bank.position = Vector3(0.0, 0.12, side * 1.22)
		bank.material_override = _material(Color("8b7657"))
		root.add_child(bank)

		var foam := MeshInstance3D.new()
		foam.name = "FoamEdge_%s" % ("L" if side < 0.0 else "R")
		var foam_mesh := PlaneMesh.new()
		foam_mesh.size = Vector2(local_length, 0.16)
		foam.mesh = foam_mesh
		foam.position = Vector3(0.0, 0.3, side * 0.98)
		foam.material_override = _foam_material()
		root.add_child(foam)

	var water_area := Area3D.new()
	water_area.name = "WaterNonWalkableArea"
	water_area.set_meta("walkable", false)
	water_area.set_meta("collision_policy", "area_query_pending_movement_integration")
	var area_shape := CollisionShape3D.new()
	var area_box := BoxShape3D.new()
	area_box.size = Vector3(local_length, 0.6, 1.95)
	area_shape.shape = area_box
	area_shape.position.y = 0.18
	water_area.add_child(area_shape)
	root.add_child(water_area)
	return root

func _water_surface_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode blend_mix, depth_prepass_alpha, cull_disabled;\nuniform vec4 water_tint : source_color = vec4(0.12, 0.38, 0.44, 0.78);\nuniform float flow_speed = 0.06;\nvoid fragment() {\n    vec2 flow_uv = UV;\n    flow_uv.x += TIME * flow_speed;\n    float ripple = 0.5 + 0.5 * sin((flow_uv.x + flow_uv.y) * 18.0);\n    ALBEDO = water_tint.rgb + vec3(ripple * 0.035);\n    ROUGHNESS = 0.22;\n    METALLIC = 0.08;\n    SPECULAR = 0.7;\n    ALPHA = water_tint.a;\n}"
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _foam_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.78, 0.91, 0.86, 0.62)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _placeholder_asset(object_data: Dictionary) -> Node3D:
	var root := Node3D.new()
	var role := str(object_data.get("generator_role", "prop"))
	root.set_meta("representation", "validation_placeholder_external_glb")
	if role == "tree":
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.18
		trunk_mesh.bottom_radius = 0.28
		trunk_mesh.height = 2.2
		trunk.mesh = trunk_mesh
		trunk.position.y = 1.1
		trunk.material_override = _material(Color("5c3f2c"))
		root.add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.15
		crown_mesh.height = 2.3
		crown.mesh = crown_mesh
		crown.position.y = 2.35
		crown.material_override = _material(Color("4f704b"))
		root.add_child(crown)
		return root
	var proxy := MeshInstance3D.new()
	var proxy_mesh := BoxMesh.new()
	if role == "building":
		proxy_mesh.size = Vector3(2.0, 1.5, 2.0)
		proxy.material_override = _material(Color("9a7958"))
	elif role == "water":
		proxy_mesh.size = Vector3(4.0, 0.04, 1.0)
		proxy.material_override = _material(Color("2e6670"))
	elif role == "bridge":
		proxy_mesh.size = Vector3(4.0, 0.3, 2.0)
		proxy.material_override = _material(Color("8a8174"))
	else:
		proxy_mesh.size = Vector3(1.0, 1.0, 1.0)
		proxy.material_override = _material(Color("9b7651"))
	proxy.mesh = proxy_mesh
	root.add_child(proxy)
	return root

func _apply_transform(node: Node3D, object_data: Dictionary) -> void:
	var position := _array3(object_data.get("position", [0.0, 0.0, 0.0]))
	var rotation := _array3(object_data.get("rotation", [0.0, 0.0, 0.0]))
	var scale := _array3(object_data.get("scale", [1.0, 1.0, 1.0]))
	node.position = Vector3(position[0], position[1], position[2])
	node.rotation_degrees = Vector3(rotation[0], rotation[1], rotation[2])
	node.scale = Vector3(scale[0], scale[1], scale[2])

func _build_environment(root: Node3D) -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("18222a")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("b9c7bd")
	environment.ambient_light_energy = 0.85
	environment_node.environment = environment
	root.add_child(environment_node)
	var light := DirectionalLight3D.new()
	light.name = "ValidationSun"
	light.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	light.light_energy = 1.2
	root.add_child(light)

func _build_foundation(root: Node3D, config: Dictionary) -> void:
	var foundation := Node3D.new()
	foundation.name = "Foundation"
	root.add_child(foundation)
	var size := float(config.get("foundation", {}).get("ground_size_m", 160.0))
	var ground := MeshInstance3D.new()
	ground.name = "PackedEarthGround"
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(size, 0.2, size)
	ground.mesh = ground_mesh
	ground.position.y = -0.1
	ground.material_override = _material(Color("8a7355"))
	foundation.add_child(ground)
	var ground_body := StaticBody3D.new()
	ground_body.name = "GroundCollision"
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(size, 0.2, size)
	ground_shape.shape = ground_box
	ground_shape.position.y = -0.1
	ground_body.add_child(ground_shape)
	foundation.add_child(ground_body)
	var channel := MeshInstance3D.new()
	channel.name = "RiverChannelFoundation"
	var channel_mesh := BoxMesh.new()
	var foundation_data: Dictionary = config.get("foundation", {})
	var river: Dictionary = foundation_data.get("river_channel", {})
	channel_mesh.size = Vector3(float(river.get("length_m", 144.0)), 0.04, float(river.get("width_m", 8.0)))
	channel.mesh = channel_mesh
	channel.position = _vector3(river.get("center", [0.0, 0.02, 48.0]))
	channel.material_override = _material(Color("2e6670"))
	channel.set_meta("runtime_water_material", str(river.get("runtime_water_material", "pending")))
	foundation.add_child(channel)

func _build_zones(root: Node3D, values) -> void:
	var zones_root := Node3D.new()
	zones_root.name = "GameplayZones"
	root.add_child(zones_root)
	if not values is Array:
		return
	for value in values:
		if not value is Dictionary:
			continue
		var zone: Dictionary = value
		var area := Area3D.new()
		area.name = str(zone.get("zone_id", "Zone"))
		area.position = _vector3(zone.get("center", [0.0, 0.0, 0.0]))
		area.set_meta("zone_id", str(zone.get("zone_id", "")))
		area.set_meta("kind", str(zone.get("kind", "")))
		var shape_node := CollisionShape3D.new()
		if str(zone.get("shape", "circle")) == "rect":
			var box := BoxShape3D.new()
			var size: Array = _array3(zone.get("size", [8.0, 2.0, 8.0]))
			box.size = Vector3(size[0], 2.0, size[2])
			shape_node.shape = box
		else:
			var sphere := SphereShape3D.new()
			sphere.radius = float(zone.get("radius", 8.0))
			shape_node.shape = sphere
		area.add_child(shape_node)
		zones_root.add_child(area)

func _build_exits(root: Node3D, values) -> void:
	var exits_root := Node3D.new()
	exits_root.name = "MapExits"
	root.add_child(exits_root)
	if not values is Array:
		return
	for value in values:
		if not value is Dictionary:
			continue
		var exit_data: Dictionary = value
		var marker := Marker3D.new()
		marker.name = str(exit_data.get("exit_id", "Exit"))
		marker.position = _vector3(exit_data.get("position", [0.0, 0.0, 0.0]))
		marker.set_meta("target_map_id", str(exit_data.get("target_map_id", "")))
		exits_root.add_child(marker)

func _build_camera(root: Node3D) -> void:
	var camera := Camera3D.new()
	camera.name = "Fixed45ValidationCamera"
	camera.look_at_from_position(Vector3(112.0, 118.0, 112.0), Vector3(0.0, 0.0, 0.0), Vector3.UP)
	camera.fov = 35.0
	camera.current = true
	root.add_child(camera)

func _assign_owner(node: Node, owner: Node) -> void:
	for child in node.get_children():
		child.owner = owner
		if bool(child.get_meta("preserve_external_instance", false)):
			continue
		_assign_owner(child, owner)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86
	return material

func _load_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "file_open_failed"}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return {"ok": false, "error": "root_not_object"}
	return {"ok": true, "data": parsed}

func _save_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_fail("无法写入 JSON：" + path)
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func _vector3(value) -> Vector3:
	var values := _array3(value)
	return Vector3(values[0], values[1], values[2])

func _array3(value) -> Array:
	if value is Array and value.size() >= 3:
		return [float(value[0]), float(value[1]), float(value[2])]
	return [0.0, 0.0, 0.0]

func _fail(message: String) -> void:
	push_error("SANHE_MARKET_VALIDATION_SCENE_FAIL: " + message)
	quit(1)
