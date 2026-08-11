@tool
extends RefCounted

## Deterministic rule-based map generator.
##
## This module only decides placements and emits serializable object records.
## The Dock turns those records into ordinary Node3D/PackedScene instances.

const GENERATOR_VERSION := "0.7.0"
const DEFAULT_SEED := 20260730
const MAP_TYPES := ["Chinese Village", "Forest", "Mountain", "City"]
const ASSET_REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd")
const PLACEMENT_SOLVER_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/placement_solver.gd")
const VALIDATOR_SCRIPT := preload("res://addons/mmorpg_world_editor/validation/world_validator.gd")

func generate(parameters: Dictionary, asset_records: Array) -> Dictionary:
	if bool(parameters.get("vertical_slice", false)):
		return generate_single_building(parameters, asset_records)
	# 设计 JSON 驱动模式：parameters.design（内联 Dictionary）或 design_path（res:// 路径）
	var design_value = parameters.get("design")
	var design: Dictionary = design_value if design_value is Dictionary else {}
	var design_path := str(parameters.get("design_path", "")).strip_edges()
	if not design.is_empty() or design_path != "":
		var design_script: GDScript = load("res://addons/mmorpg_world_editor/generator/design_mode_generator.gd")
		return design_script.new().generate_design_mode(design, design_path, asset_records, parameters)
	var map_type: String = _normalize_map_type(str(parameters.get("map_type", "Chinese Village")))
	var map_size_m: float = maxf(float(parameters.get("map_size_m", 256.0)), 16.0)
	var building_count: int = clampi(int(parameters.get("building_count", 20)), 0, 2000)
	var tree_density: float = clampf(float(parameters.get("tree_density", 0.5)), 0.0, 1.0)
	var rock_density: float = clampf(float(parameters.get("rock_density", 0.15)), 0.0, 1.0)
	var effect_density: float = clampf(float(parameters.get("effect_density", 0.1)), 0.0, 1.0)
	var allow_validation_preview := bool(parameters.get("allow_validation_preview", false))
	var seed_value: int = int(parameters.get("seed", DEFAULT_SEED))
	if seed_value == 0:
		seed_value = DEFAULT_SEED
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var roads: Array[Dictionary] = _build_road_layout(map_type, map_size_m)
	var road_objects: Array[Dictionary] = []
	for index in range(roads.size()):
		road_objects.append(_road_object(roads[index], index))

	var warnings: Array[String] = []
	var asset_registry_result: Dictionary = ASSET_REGISTRY_SCRIPT.new().build_registry(asset_records, {"require_stable_id": false})
	var normalized_assets: Array = asset_registry_result.get("records", [])
	# 部分记录损坏时跳过坏记录并警告（容错），全部损坏才失败
	if not bool(asset_registry_result.get("ok", false)):
		var registry_errors: Array = asset_registry_result.get("errors", []) if asset_registry_result.get("errors", []) is Array else []
		if normalized_assets.is_empty():
			return {"ok": false, "errors": registry_errors, "warnings": asset_registry_result.get("warnings", [])}
		warnings.append("%d 个资产记录无效已跳过（如尺寸缺失），使用 %d 个有效资产。" % [registry_errors.size(), normalized_assets.size()])
	# 验收门禁：默认只用 status == "confirmed" 的资产；allow_validation_preview 时放行未验收资产
	var usable_result: Dictionary = _usable_assets(normalized_assets, allow_validation_preview)
	var usable_assets: Array = usable_result.get("confirmed", [])
	var excluded_count := int(usable_result.get("excluded_count", 0))
	if excluded_count > 0 and not allow_validation_preview:
		warnings.append("%d 个资产未验收（status != confirmed），已排除；可用 allow_validation_preview 强制预览。" % excluded_count)
	var building_assets: Array = _filter_assets(usable_assets, "Buildings")
	# 2026-08-06: 建筑资产缺失时显式失败，禁止回退用 Props 充当建筑（语义错误：道具不是建筑）
	if building_assets.is_empty():
		return {"ok": false, "errors": [{"code": "NO_BUILDING_ASSETS", "message": "未找到 Buildings 资产，拒绝生成（禁止用 Props 回退充当建筑）。"}], "warnings": warnings}
	var tree_assets: Array = _filter_assets(usable_assets, "Trees")
	var prop_assets: Array = _filter_assets(usable_assets, "Props")
	var npc_assets: Array = _filter_assets(usable_assets, "NPC")
	var rock_assets: Array = _filter_assets(usable_assets, "Rocks")
	var effect_assets: Array = _filter_assets(usable_assets, "Effects")
	if tree_assets.is_empty() and tree_density > 0.0:
		warnings.append("未找到 Trees 资产，未生成树木。")
	if npc_assets.is_empty():
		warnings.append("未找到 NPC 资产，未生成 NPC 出生点。")
	if rock_assets.is_empty() and rock_density > 0.0:
		warnings.append("未找到 Rocks 资产，未生成岩石。")
	if effect_assets.is_empty() and effect_density > 0.0:
		warnings.append("未找到 Effects 资产，未生成特效。")

	var building_result: Dictionary = _place_buildings(
		building_assets,
		building_count,
		roads,
		map_size_m,
		rng
	)
	var building_objects: Array = building_result.get("objects", [])
	var building_positions: Array = building_result.get("positions", [])
	var building_placements: Array = building_result.get("placements", [])

	var tree_target: int = int(round((map_size_m * map_size_m) / 64.0 * tree_density))
	var tree_result: Dictionary = _place_trees(tree_assets, tree_target, roads, building_placements, map_size_m, rng)
	var tree_objects: Array = tree_result.get("objects", [])
	if tree_objects.size() < tree_target and tree_target > 0:
		warnings.append("树木可用位置不足，实际生成 %d/%d。" % [tree_objects.size(), tree_target])

	var prop_objects: Array = _place_props(prop_assets, building_placements, map_size_m, rng)
	var npc_objects: Array = _place_npcs(npc_assets, building_placements, map_size_m, rng)
	var rock_target: int = max(0, int(round((map_size_m * map_size_m) / 1024.0 * rock_density)))
	var rock_result: Dictionary = _place_rocks(rock_assets, rock_target, roads, building_placements, map_size_m, rng)
	var rock_objects: Array = rock_result.get("objects", [])
	var effect_objects: Array = _place_effects(effect_assets, building_placements, map_size_m, rng, effect_density)

	var objects: Array[Dictionary] = []
	objects.append_array(road_objects)
	objects.append_array(building_objects)
	objects.append_array(tree_objects)
	objects.append_array(prop_objects)
	objects.append_array(npc_objects)
	objects.append_array(rock_objects)
	objects.append_array(effect_objects)
	return {
		"ok": true,
		"generator_version": GENERATOR_VERSION,
		"map_type": map_type,
		"map_size_m": map_size_m,
		"seed": seed_value,
		"objects": objects,
		"counts": {
			"roads": road_objects.size(),
			"buildings": building_objects.size(),
			"trees": tree_objects.size(),
			"props": prop_objects.size(),
			"npcs": npc_objects.size(),
			"rocks": rock_objects.size(),
			"effects": effect_objects.size()
		},
		"warnings": warnings
	}

## Minimal formal-asset generation mode used by TASK_086.  It keeps the
## existing generator API while making the asset registry and placement solver
## the source of dimensions, status, terrain and connector decisions.
func generate_single_building(parameters: Dictionary, asset_records: Array, placement_context: Dictionary = {}) -> Dictionary:
	var map_id := str(parameters.get("map_id", "sanhe_market_vertical_slice")).strip_edges()
	var map_size_m := maxf(float(parameters.get("map_size_m", 64.0)), 16.0)
	var chunk_size_m := maxf(float(parameters.get("chunk_size_m", map_size_m)), 1.0)
	var seed_value := int(parameters.get("seed", DEFAULT_SEED))
	if seed_value == 0:
		seed_value = DEFAULT_SEED
	var registry_result: Dictionary = ASSET_REGISTRY_SCRIPT.new().build_registry(asset_records)
	if not bool(registry_result.get("ok", false)):
		return {"ok": false, "errors": registry_result.get("errors", []), "warnings": registry_result.get("warnings", []), "seed": seed_value}
	var building_assets := _filter_assets(registry_result.get("records", []), "Buildings")
	if building_assets.is_empty():
		return {"ok": false, "errors": [_issue("GENERATOR_BUILDING_ASSET_MISSING", "asset_records", "No registered building asset is available.")], "warnings": [], "seed": seed_value}
	var asset: Dictionary = _pick_asset(building_assets, 0)
	var asset_status := str(asset.get("status", "unregistered"))
	var allow_validation_preview := bool(parameters.get("allow_validation_preview", false))
	if asset_status != "confirmed" and not (allow_validation_preview and asset_status == "validation"):
		return {"ok": false, "errors": [_issue("GENERATOR_ASSET_STATUS_BLOCKED", "asset_id", "Building asset %s is not confirmed: %s" % [str(asset.get("asset_id", "")), asset_status])], "warnings": [], "seed": seed_value}
	var runtime_path := str(asset.get("runtime_scene_path", asset.get("path", ""))).strip_edges()
	if runtime_path == "":
		return {"ok": false, "errors": [_issue("GENERATOR_RUNTIME_SCENE_MISSING", "runtime_scene_path", "Building asset has no runtime scene path.")], "warnings": [], "seed": seed_value}
	var connectors: Array = asset.get("connectors", []) if asset.get("connectors", []) is Array else []
	var door_connector := _first_connector(connectors)
	if door_connector.is_empty():
		return {"ok": false, "errors": [_issue("GENERATOR_BUILDING_CONNECTOR_MISSING", "connectors", "A formal building needs a door/road connector for the vertical slice.")], "warnings": [], "seed": seed_value}

	var context := placement_context.duplicate(true)
	var surface_height := float(context.get("surface_height_m", 0.0))
	var slope_deg := float(context.get("slope_deg", 0.0))
	var surface_type := str(context.get("surface_type", "terrain"))
	var zone_tags: Array = context.get("zone_tags", ["village_center"]) if context.get("zone_tags", ["village_center"]) is Array else ["village_center"]
	var road_position := _vector3_from_value(context.get("road_connector_position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	var source_connector_position := _vector3_from_value(door_connector.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	var candidate_position := road_position - source_connector_position
	var candidate := {
		"position": _vector3_array(candidate_position),
		"rotation": [0.0, 0.0, 0.0],
		"scale": [1.0, 1.0, 1.0]
	}
	var solver = PLACEMENT_SOLVER_SCRIPT.new()
	var snapped: Dictionary = solver.snap_to_ground(asset, candidate, surface_height)
	if not bool(snapped.get("ok", false)):
		return {"ok": false, "errors": snapped.get("errors", [_issue("GENERATOR_GROUND_SNAP_FAILED", "placement", "Ground snap failed.")]), "warnings": [], "seed": seed_value}
	candidate = snapped.get("transform", candidate)
	var placement_result: Dictionary = solver.validate_candidate(asset, candidate, {
		"surface_height_m": surface_height,
		"ground_tolerance_m": float(context.get("ground_tolerance_m", 0.05)),
		"slope_deg": slope_deg,
		"surface_type": surface_type,
		"zone_tags": zone_tags,
		"occupied": context.get("occupied", []) if context.get("occupied", []) is Array else []
	})
	if not bool(placement_result.get("ok", false)):
		return {"ok": false, "errors": placement_result.get("errors", []), "warnings": placement_result.get("warnings", []), "seed": seed_value}
	var road_connector := {
		"id": "road.node.building_door",
		"type": str(door_connector.get("type", "door")),
		"position": _vector3_array(road_position),
		"forward": door_connector.get("forward", [0.0, 0.0, 1.0]),
		"tags": door_connector.get("tags", [])
	}
	var connector_position := _vector3_array(_vector3_from_value(candidate.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO))
	var connector_match: Dictionary = solver.find_connector_match(door_connector, [road_connector], connector_position, float(context.get("connector_tolerance_m", 0.15)))
	if not bool(connector_match.get("ok", false)):
		return {"ok": false, "errors": connector_match.get("errors", [_issue("GENERATOR_CONNECTOR_UNMATCHED", "connectors", "Building entrance could not connect to road.")]), "warnings": placement_result.get("warnings", []), "seed": seed_value}
	var connector_alignment: Dictionary = solver.validate_connector_alignment(door_connector, candidate, road_connector, float(context.get("connector_tolerance_m", 0.15)), float(context.get("connector_max_angle_deg", 25.0)))
	if not bool(connector_alignment.get("ok", false)):
		return {"ok": false, "errors": connector_alignment.get("errors", [_issue("GENERATOR_CONNECTOR_ALIGNMENT_INVALID", "connectors", "Building entrance is not aligned with the road.")]), "warnings": placement_result.get("warnings", []), "seed": seed_value}
	var connector_match_value = connector_match.get("match", {})
	var connector_match_record: Dictionary = connector_match_value if connector_match_value is Dictionary else {}

	var building_object_id := "%s.building.%s" % [map_id, str(asset.get("asset_id", "building"))]
	var building_object := {
		"object_id": building_object_id,
		"kind": "asset",
		"asset_id": str(asset.get("asset_id", "")),
		"asset_path": runtime_path,
		"asset_name": str(asset.get("name", "Building")),
		"category": "Buildings",
		"runtime_scene_path": runtime_path,
		"runtime_bounds_m": asset.get("runtime_bounds_m", asset.get("bounds_m", [1.0, 1.0, 1.0])),
		"footprint": asset.get("footprint", []),
		"clearance_m": float(asset.get("clearance_m", 0.0)),
		"transform": candidate,
		"placement": {
			"surface": surface_type,
			"zone_tags": zone_tags,
			"ground_snapped": true,
			"slope_deg": slope_deg
		},
		"overrides": {"connections": [{"connector_id": str(door_connector.get("id", "")), "target_id": str(road_connector.get("id", "")), "distance_m": float(connector_match_record.get("distance_m", 0.0))}]},
		"source": "generated",
		"locked": false,
		"generator_role": "building",
		"generator_version": GENERATOR_VERSION,
		"seed": seed_value
	}
	var road_width_m := maxf(float(parameters.get("road_width_m", 4.0)), 1.0)
	var road_object := _road_object({
		"position": Vector2(road_position.x, road_position.z),
		"length": map_size_m * 0.8,
		"width": road_width_m,
		"rotation_degrees": 0.0
	}, 0)
	road_object["object_id"] = "%s.road.main" % map_id
	road_object["allow_overlap"] = true
	road_object["road_graph"] = {
		"nodes": [
			{"id": "road.node.entry", "position": [0.0, 0.0, -map_size_m * 0.4]},
			{"id": str(road_connector.get("id", "road.node.building_door")), "position": road_connector["position"]},
			{"id": "road.node.exit", "position": [0.0, 0.0, map_size_m * 0.4]}
		],
		"edges": [
			{"id": "road.edge.entry_to_door", "from": "road.node.entry", "to": str(road_connector.get("id", "road.node.building_door"))},
			{"id": "road.edge.door_to_exit", "from": str(road_connector.get("id", "road.node.building_door")), "to": "road.node.exit"}
		]
	}
	var chunk_key := _chunk_key_for_position(candidate.get("position", [0.0, 0.0, 0.0]), chunk_size_m)
	building_object["chunk_key"] = chunk_key
	road_object["chunk_key"] = _chunk_key_for_position(road_object.get("position", [0.0, 0.0, 0.0]), chunk_size_m)
	var objects: Array[Dictionary] = [road_object, building_object]
	var world := _slice_world(map_id, map_size_m, chunk_size_m, objects, seed_value, chunk_key)
	var validation_context := {
		"asset_registry": registry_result,
		"surface_heights": {building_object_id: surface_height},
		"budgets": context.get("budgets", {"max_objects": 8, "max_triangles": 100000, "max_draw_calls": 32}),
		"ground_tolerance_m": float(context.get("ground_tolerance_m", 0.2))
	}
	var validation: Dictionary = VALIDATOR_SCRIPT.new().validate_world(world, validation_context)
	if not bool(validation.get("ok", false)):
		return {"ok": false, "errors": validation.get("errors", []), "warnings": validation.get("warnings", []), "seed": seed_value, "validation": validation}
	var warnings: Array = placement_result.get("warnings", []).duplicate(true)
	if allow_validation_preview and asset_status == "validation":
		warnings.append({"code": "GENERATOR_VALIDATION_PREVIEW", "message": "Generated as validation preview; asset is not confirmed for the formal pool.", "severity": "warning"})
	return {
		"ok": true,
		"generator_version": GENERATOR_VERSION,
		"map_id": map_id,
		"map_size_m": map_size_m,
		"chunk_size_m": chunk_size_m,
		"seed": seed_value,
		"preview_only": asset_status != "confirmed",
		"objects": objects,
		"road_graph": road_object["road_graph"],
		"counts": {"roads": 1, "buildings": 1, "trees": 0, "props": 0, "npcs": 0},
		"warnings": warnings,
		"validation": validation
	}

func _build_road_layout(map_type: String, map_size_m: float) -> Array[Dictionary]:
	var half_size := map_size_m * 0.5
	var roads: Array[Dictionary] = []
	match map_type:
		"Chinese Village":
			roads.append(_make_road(Vector2.ZERO, map_size_m * 0.9, 5.5, 0.0))
			roads.append(_make_road(Vector2(-map_size_m * 0.12, 0.0), map_size_m * 0.65, 4.0, 90.0))
			roads.append(_make_road(Vector2(map_size_m * 0.2, map_size_m * 0.18), map_size_m * 0.42, 3.5, -28.0))
		"Forest":
			roads.append(_make_road(Vector2.ZERO, map_size_m * 1.15, 4.0, 26.0))
			roads.append(_make_road(Vector2(-map_size_m * 0.18, map_size_m * 0.08), map_size_m * 0.55, 3.2, -42.0))
		"Mountain":
			roads.append(_make_road(Vector2(-half_size * 0.45, -half_size * 0.28), map_size_m * 0.58, 4.5, 18.0))
			roads.append(_make_road(Vector2(0.0, -half_size * 0.04), map_size_m * 0.6, 4.0, -24.0))
			roads.append(_make_road(Vector2(half_size * 0.4, half_size * 0.25), map_size_m * 0.52, 3.5, 20.0))
		"City":
			for offset in [-0.35, 0.0, 0.35]:
				roads.append(_make_road(Vector2(0.0, map_size_m * offset), map_size_m * 1.05, 4.5, 0.0))
				roads.append(_make_road(Vector2(map_size_m * offset, 0.0), map_size_m * 1.05, 4.5, 90.0))
	return roads

func _make_road(position: Vector2, length_m: float, width_m: float, rotation_degrees: float) -> Dictionary:
	return {
		"position": position,
		"length": length_m,
		"width": width_m,
		"rotation_degrees": rotation_degrees
	}

func _road_object(road: Dictionary, index: int) -> Dictionary:
	var position: Vector2 = _vector2_value(road.get("position", Vector2.ZERO), Vector2.ZERO)
	var length_m: float = float(road.get("length", 1.0))
	var width_m: float = float(road.get("width", 4.0))
	var rotation_degrees: float = float(road.get("rotation_degrees", 0.0))
	return {
		"kind": "primitive",
		"primitive_type": "road",
		"asset": "__generated__/road",
		"asset_path": "",
		"asset_id": "generator.road",
		"asset_name": "Road_%02d" % index,
		"category": "Props",
		"position": _vector3_array(Vector3(position.x, 0.04, position.y)),
		"rotation": [0.0, rotation_degrees, 0.0],
		"scale": [1.0, 1.0, 1.0],
		"dimensions": [length_m, 0.08, width_m],
		"color": [0.25, 0.19, 0.13, 1.0],
		"generator_role": "road",
		"generator_version": GENERATOR_VERSION
	}

func _place_buildings(assets: Array, count: int, roads: Array[Dictionary], map_size_m: float, rng: RandomNumberGenerator) -> Dictionary:
	var objects: Array[Dictionary] = []
	var positions: Array[Vector2] = []
	var placements: Array = []
	if assets.is_empty() or roads.is_empty() or count <= 0:
		return {"objects": objects, "positions": positions, "placements": placements}
	var half_size := map_size_m * 0.5
	for index in range(count):
		var asset: Dictionary = _pick_asset(assets, index)
		var asset_scale := Vector3.ONE * rng.randf_range(0.9, 1.1) * _standard_scale_of(asset)
		var placed := false
		var chosen_position := Vector2.ZERO
		var chosen_y := 0.0
		var chosen_rotation := 0.0
		for _attempt in range(48):
			var road_index: int = rng.randi_range(0, roads.size() - 1)
			var road: Dictionary = roads[road_index]
			var road_position: Vector2 = _vector2_value(road.get("position", Vector2.ZERO), Vector2.ZERO)
			var road_length: float = float(road.get("length", map_size_m))
			var road_width: float = float(road.get("width", 4.0))
			var road_rotation: float = float(road.get("rotation_degrees", 0.0))
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var along: float = rng.randf_range(-road_length * 0.38, road_length * 0.38)
			var footprint := _asset_footprint(asset, asset_scale)
			var offset: float = road_width * 0.5 + footprint.y * 0.5 + _asset_clearance(asset) + rng.randf_range(1.0, 3.0)
			var candidate := road_position + Vector2(along, side * offset).rotated(deg_to_rad(road_rotation))
			if not _inside_map(candidate, half_size, _asset_map_margin(asset, asset_scale)):
				continue
			var chosen_rotation_candidate := road_rotation + (180.0 if side < 0.0 else 0.0) + rng.randf_range(-8.0, 8.0)
			var placement_result := _validate_asset_candidate(asset, Vector3(candidate.x, 0.0, candidate.y), Vector3(0.0, chosen_rotation_candidate, 0.0), asset_scale, placements)
			if not bool(placement_result.get("ok", false)):
				continue
			chosen_position = candidate
			chosen_y = _snapped_y(placement_result)
			chosen_rotation = chosen_rotation_candidate
			placed = true
			break
		if not placed:
			continue
		var object_record := _asset_object(
			asset,
			Vector3(chosen_position.x, chosen_y, chosen_position.y),
			Vector3(0.0, chosen_rotation, 0.0),
			asset_scale,
			"building",
			index
		)
		objects.append(object_record)
		positions.append(chosen_position)
		placements.append(_occupancy_record(object_record, asset))
	return {"objects": objects, "positions": positions, "placements": placements}

func _place_trees(assets: Array, target_count: int, roads: Array[Dictionary], building_placements: Array, map_size_m: float, rng: RandomNumberGenerator) -> Dictionary:
	var objects: Array[Dictionary] = []
	if assets.is_empty() or target_count <= 0:
		return {"objects": objects}
	var half_size := map_size_m * 0.5
	var max_attempts: int = max(64, target_count * 10)
	var occupied: Array = building_placements.duplicate(true)
	for attempt in range(max_attempts):
		if objects.size() >= target_count:
			break
		var asset: Dictionary = _pick_asset(assets, attempt)
		var asset_scale := Vector3.ONE * rng.randf_range(0.8, 1.25) * _standard_scale_of(asset)
		var footprint := _asset_footprint(asset, asset_scale)
		var margin := _asset_map_margin(asset, asset_scale)
		var candidate := Vector2(rng.randf_range(-half_size + margin, half_size - margin), rng.randf_range(-half_size + margin, half_size - margin))
		if _distance_to_roads(candidate, roads) < footprint.y * 0.5 + _asset_clearance(asset) + 1.0:
			continue
		var rotation := Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)
		var placement_result := _validate_asset_candidate(asset, Vector3(candidate.x, 0.0, candidate.y), rotation, asset_scale, occupied)
		if not bool(placement_result.get("ok", false)):
			continue
		var object_record := _asset_object(
			asset,
			Vector3(candidate.x, _snapped_y(placement_result), candidate.y),
			rotation,
			asset_scale,
			"tree",
			objects.size()
		)
		objects.append(object_record)
		occupied.append(_occupancy_record(object_record, asset))
	return {"objects": objects}

func _place_props(assets: Array, building_placements: Array, map_size_m: float, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var objects: Array[Dictionary] = []
	if assets.is_empty():
		return objects
	for index in range(building_placements.size()):
		if index % 2 != 0:
			continue
		var building: Dictionary = building_placements[index] if building_placements[index] is Dictionary else {}
		var building_position := _vector2_from_occupancy(building)
		var asset: Dictionary = _pick_asset(assets, index)
		var asset_scale := Vector3.ONE * rng.randf_range(0.85, 1.15) * _standard_scale_of(asset)
		var building_footprint := _occupancy_footprint(building)
		var prop_footprint := _asset_footprint(asset, asset_scale)
		# 偏移必须同时清开锚点占地的 clearance（建筑可能因间距规则膨胀过）
		var anchor_clearance := _occupancy_clearance(building)
		var offset_range := Vector2(building_footprint.x * 0.5 + prop_footprint.x * 0.5 + _asset_clearance(asset) + anchor_clearance + 0.5, building_footprint.y * 0.5 + prop_footprint.y * 0.5 + _asset_clearance(asset) + anchor_clearance + 0.5)
		var candidate := building_position + Vector2(rng.randf_range(-offset_range.x, offset_range.x), rng.randf_range(-offset_range.y, offset_range.y))
		var half_size := map_size_m * 0.5
		if not _inside_map(candidate, half_size, _asset_map_margin(asset, asset_scale)):
			continue
		var rotation := Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)
		var placement_result := _validate_asset_candidate(asset, Vector3(candidate.x, 0.0, candidate.y), rotation, asset_scale, [building])
		if not bool(placement_result.get("ok", false)):
			continue
		objects.append(_asset_object(asset, Vector3(candidate.x, _snapped_y(placement_result), candidate.y), rotation, asset_scale, "prop", index))
	return objects

func _place_npcs(assets: Array, building_placements: Array, map_size_m: float, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var objects: Array[Dictionary] = []
	if assets.is_empty():
		return objects
	var half_size := map_size_m * 0.5
	for index in range(building_placements.size()):
		var building: Dictionary = building_placements[index] if building_placements[index] is Dictionary else {}
		var building_position := _vector2_from_occupancy(building)
		var asset: Dictionary = _pick_asset(assets, index)
		var asset_scale := Vector3.ONE * _standard_scale_of(asset)
		var building_footprint := _occupancy_footprint(building)
		var npc_footprint := _asset_footprint(asset, asset_scale)
		# 偏移必须同时清开锚点占地的 clearance（建筑可能因间距规则膨胀过）
		var anchor_clearance := _occupancy_clearance(building)
		var offset_range := Vector2(building_footprint.x * 0.5 + npc_footprint.x * 0.5 + _asset_clearance(asset) + anchor_clearance + 0.75, building_footprint.y * 0.5 + npc_footprint.y * 0.5 + _asset_clearance(asset) + anchor_clearance + 0.75)
		var candidate := building_position + Vector2(rng.randf_range(-offset_range.x, offset_range.x), rng.randf_range(-offset_range.y, offset_range.y))
		if not _inside_map(candidate, half_size, _asset_map_margin(asset, asset_scale)):
			continue
		var rotation := Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)
		var placement_result := _validate_asset_candidate(asset, Vector3(candidate.x, 0.0, candidate.y), rotation, asset_scale, [building])
		if not bool(placement_result.get("ok", false)):
			continue
		objects.append(_asset_object(asset, Vector3(candidate.x, _snapped_y(placement_result), candidate.y), rotation, asset_scale, "npc_spawn", index))
	return objects

func _place_rocks(assets: Array, target_count: int, roads: Array[Dictionary], building_placements: Array, map_size_m: float, rng: RandomNumberGenerator) -> Dictionary:
	var objects: Array[Dictionary] = []
	if assets.is_empty() or target_count <= 0:
		return {"objects": objects}
	var half_size := map_size_m * 0.5
	var max_attempts: int = max(64, target_count * 10)
	var occupied: Array = building_placements.duplicate(true)
	for attempt in range(max_attempts):
		if objects.size() >= target_count:
			break
		var asset: Dictionary = _pick_asset(assets, attempt)
		var asset_scale := Vector3.ONE * rng.randf_range(0.8, 1.4) * _standard_scale_of(asset)
		var footprint := _asset_footprint(asset, asset_scale)
		var margin := _asset_map_margin(asset, asset_scale)
		var candidate := Vector2(rng.randf_range(-half_size + margin, half_size - margin), rng.randf_range(-half_size + margin, half_size - margin))
		# 岩石比树木更远离道路
		if _distance_to_roads(candidate, roads) < footprint.y * 0.5 + _asset_clearance(asset) + 2.5:
			continue
		var rotation := Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)
		var placement_result := _validate_asset_candidate(asset, Vector3(candidate.x, 0.0, candidate.y), rotation, asset_scale, occupied)
		if not bool(placement_result.get("ok", false)):
			continue
		var object_record := _asset_object(
			asset,
			Vector3(candidate.x, _snapped_y(placement_result), candidate.y),
			rotation,
			asset_scale,
			"rock",
			objects.size()
		)
		objects.append(object_record)
		occupied.append(_occupancy_record(object_record, asset))
	return {"objects": objects}

func _place_effects(assets: Array, building_placements: Array, map_size_m: float, rng: RandomNumberGenerator, density: float = 0.1) -> Array[Dictionary]:
	var objects: Array[Dictionary] = []
	if assets.is_empty() or density <= 0.0:
		return objects
	var half_size := map_size_m * 0.5
	for index in range(building_placements.size()):
		if rng.randf() >= density:
			continue
		var building: Dictionary = building_placements[index] if building_placements[index] is Dictionary else {}
		var building_position := _vector2_from_occupancy(building)
		var asset: Dictionary = _pick_asset(assets, index)
		var asset_scale := Vector3.ONE * _standard_scale_of(asset)
		var building_footprint := _occupancy_footprint(building)
		var effect_footprint := _asset_footprint(asset, asset_scale)
		# 偏移必须同时清开锚点占地的 clearance（建筑可能因间距规则膨胀过）；特效仍贴近建筑（比道具更近）
		var anchor_clearance := _occupancy_clearance(building)
		var offset_range := Vector2(building_footprint.x * 0.5 + effect_footprint.x * 0.5 + _asset_clearance(asset) + anchor_clearance + 0.35, building_footprint.y * 0.5 + effect_footprint.y * 0.5 + _asset_clearance(asset) + anchor_clearance + 0.35)
		var candidate := building_position + Vector2(rng.randf_range(-offset_range.x, offset_range.x), rng.randf_range(-offset_range.y, offset_range.y))
		if not _inside_map(candidate, half_size, _asset_map_margin(asset, asset_scale)):
			continue
		var rotation := Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0)
		var placement_result := _validate_asset_candidate(asset, Vector3(candidate.x, 0.0, candidate.y), rotation, asset_scale, [building])
		if not bool(placement_result.get("ok", false)):
			continue
		objects.append(_asset_object(asset, Vector3(candidate.x, _snapped_y(placement_result), candidate.y), rotation, asset_scale, "effect", index))
	return objects

## 从放置校验结果中读取 ground-snap 后的 y（= surface_height + ground_offset_m），
## 防止资产登记的 ground_offset_m 被丢弃导致对象陷地/悬空。
func _snapped_y(placement_result: Dictionary, fallback: float = 0.0) -> float:
	var transform_value = placement_result.get("transform", {})
	if transform_value is Dictionary:
		var position_value = transform_value.get("position", [])
		if position_value is Array and position_value.size() >= 3 and is_finite(float(position_value[1])):
			return float(position_value[1])
	return fallback

func _asset_object(asset: Dictionary, position: Vector3, rotation: Vector3, scale: Vector3, role: String, index: int) -> Dictionary:
	var asset_path: String = str(asset.get("path", ""))
	var asset_id := str(asset.get("asset_id", ""))
	return {
		"object_id": "generated.%s.%d.%s" % [role, index, asset_id.replace(".", "_")],
		"kind": "asset",
		"asset": _asset_key_from_path(asset_path),
		"asset_path": asset_path,
		"asset_id": asset_id,
		"asset_name": str(asset.get("name", "Asset")),
		"category": _normalize_category(asset),
		"runtime_scene_path": str(asset.get("runtime_scene_path", asset_path)),
		"runtime_bounds_m": asset.get("runtime_bounds_m", asset.get("bounds_m", asset.get("dimensions_m", [1.0, 1.0, 1.0]))),
		"footprint": asset.get("footprint", []),
		"clearance_m": float(asset.get("clearance_m", 0.0)),
		"position": _vector3_array(position),
		"rotation": _vector3_array(rotation),
		"scale": _vector3_array(scale),
		"generator_role": role,
		"generator_index": index,
		"generator_version": GENERATOR_VERSION
	}

## 资产验收门禁：status == "confirmed" 才可用于生成；allow_non_confirmed 时全部放行
## （预览场景）。返回可用资产与排除数量。
func _usable_assets(records: Array, allow_non_confirmed: bool) -> Dictionary:
	if allow_non_confirmed:
		return {"confirmed": records.duplicate(true), "excluded_count": 0}
	var usable: Array = []
	var excluded := 0
	for value in records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		if str(record.get("status", "")).to_lower() == "confirmed":
			usable.append(record)
		else:
			excluded += 1
	return {"confirmed": usable, "excluded_count": excluded}

func _filter_assets(records: Array, category: String) -> Array:
	var output: Array = []
	for value in records:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		if str(record.get("path", "")) == "":
			continue
		if _normalize_category(record) == category:
			output.append(record)
	return output

func _pick_asset(assets: Array, index: int) -> Dictionary:
	if assets.is_empty():
		return {}
	var selected = assets[index % assets.size()]
	if selected is Dictionary:
		return selected
	return {}

static func _normalize_category(record: Dictionary) -> String:
	var category: String = str(record.get("category", "")).to_lower()
	var path: String = str(record.get("path", "")).to_lower()
	# 显式 category 优先于路径推断（避免路径关键词抢先命中错误类别）
	if category in ["character", "npc", "player", "enemy"]:
		return "NPC"
	if category in ["building", "house", "structure", "buildings", "houses"]:
		return "Buildings"
	if category in ["prop", "props"]:
		return "Props"
	if category in ["nature", "tree", "trees", "vegetation"]:
		return "Trees"
	if category in ["rock", "stone", "rocks", "stones"]:
		return "Rocks"
	if category in ["effect", "vfx", "effects"]:
		return "Effects"
	# category 缺失/未知 → registry 的 editor_category（粗粒度推断，Rocks/Effects 会落到
	# Props，所以仅作 category 之后的兜底）
	var editor_category := str(record.get("editor_category", ""))
	if editor_category in ["Buildings", "Trees", "Rocks", "Props", "NPC", "Effects"]:
		return editor_category
	# 仍未知 → 按路径推断
	if path.contains("npc") or path.contains("character") or path.contains("enemy"):
		return "NPC"
	if path.contains("building") or path.contains("house") or path.contains("shrine"):
		return "Buildings"
	if path.contains("fence") or path.contains("stall") or path.contains("lantern") or path.contains("well"):
		return "Props"
	if path.contains("tree") or path.contains("bamboo") or path.contains("reed"):
		return "Trees"
	if path.contains("rock") or path.contains("stone") or path.contains("boulder"):
		return "Rocks"
	if path.contains("effect") or path.contains("particle"):
		return "Effects"
	return "Props"

func _asset_key_from_path(asset_path: String) -> String:
	for root_path in ["res://Assets_Game", "res://Assets", "res://Assets_RAW/Source_GLB"]:
		var prefix: String = str(root_path) + "/"
		if asset_path.begins_with(prefix):
			return asset_path.trim_prefix(prefix).get_basename()
	return asset_path.trim_prefix("res://").get_basename()

func _normalize_map_type(value: String) -> String:
	return value if MAP_TYPES.has(value) else "Chinese Village"

func _inside_map(point: Vector2, half_size: float, margin: float) -> bool:
	return absf(point.x) <= half_size - margin and absf(point.y) <= half_size - margin

func _distance_to_points(point: Vector2, points: Array) -> float:
	var closest := INF
	for value in points:
		var other := _vector2_value(value, Vector2.ZERO)
		closest = minf(closest, point.distance_to(other))
	return closest

func _distance_to_roads(point: Vector2, roads: Array[Dictionary]) -> float:
	var closest := INF
	for road in roads:
		closest = minf(closest, _distance_to_road(point, road))
	return closest

func _validate_asset_candidate(asset: Dictionary, position: Vector3, rotation: Vector3, scale: Vector3, occupied: Array, zone_tags: Array = []) -> Dictionary:
	var solver = PLACEMENT_SOLVER_SCRIPT.new()
	var candidate := {
		"position": _vector3_array(position),
		"rotation": _vector3_array(rotation),
		"scale": _vector3_array(scale)
	}
	var snapped: Dictionary = solver.snap_to_ground(asset, candidate, 0.0)
	if not bool(snapped.get("ok", false)):
		return snapped
	# zone_tags 非空时由调用方显式指定（设计模式按分区 id 分配），为空维持资产自带 suitable_zones 语义
	if zone_tags.is_empty():
		zone_tags = asset.get("suitable_zones", []) if asset.get("suitable_zones", []) is Array else []
	if zone_tags.is_empty():
		zone_tags = ["village_center"]
	return solver.validate_candidate(asset, snapped.get("transform", candidate), {
		"surface_height_m": 0.0,
		"ground_tolerance_m": 0.05,
		"surface_type": "terrain",
		"zone_tags": zone_tags,
		"occupied": occupied
	})

func _occupancy_record(object_record: Dictionary, asset: Dictionary) -> Dictionary:
	var occupancy := object_record.duplicate(true)
	occupancy["runtime_bounds_m"] = asset.get("runtime_bounds_m", asset.get("bounds_m", asset.get("dimensions_m", [1.0, 1.0, 1.0])))
	occupancy["footprint"] = asset.get("footprint", [])
	occupancy["clearance_m"] = float(asset.get("clearance_m", 0.0))
	return occupancy

func _asset_footprint(asset: Dictionary, scale: Vector3 = Vector3.ONE) -> Vector2:
	var value = asset.get("footprint", [])
	var footprint := Vector2.ZERO
	if value is Array and value.size() >= 2 and float(value[0]) > 0.0 and float(value[1]) > 0.0:
		footprint = Vector2(float(value[0]), float(value[1]))
	else:
		var dimensions = asset.get("runtime_bounds_m", asset.get("bounds_m", asset.get("dimensions_m", [1.0, 1.0, 1.0])))
		if dimensions is Array and dimensions.size() >= 3:
			footprint = Vector2(absf(float(dimensions[0])), absf(float(dimensions[2])))
	if footprint.length_squared() <= 0.0:
		footprint = Vector2.ONE
	return Vector2(absf(footprint.x * scale.x), absf(footprint.y * scale.z))

func _asset_clearance(asset: Dictionary) -> float:
	return maxf(float(asset.get("clearance_m", 0.0)), 0.0)

## 资产标准缩放（源米 → 真实米）。三层回退：
## 1) 记录显式 standard_scale（processor/task139 标定表）
## 2) 分析建议 scale_suggestion.recommended_scale（processor 产物）
## 3) 类别语义推断：按类别目标高度 / 源高度（import 的 1m validation 资产）
func _standard_scale_of(asset: Dictionary) -> float:
	if asset.has("standard_scale"):
		var explicit := float(asset.get("standard_scale", 1.0))
		if explicit > 0.0:
			return explicit
	var analysis_value = asset.get("analysis", {})
	if analysis_value is Dictionary:
		var suggestion_value = (analysis_value as Dictionary).get("scale_suggestion", {})
		if suggestion_value is Dictionary and not (suggestion_value as Dictionary).is_empty():
			var recommended := float((suggestion_value as Dictionary).get("recommended_scale", 0.0))
			if recommended > 0.0:
				return recommended
	var target_height := _category_target_height(_normalize_category(asset))
	if target_height <= 0.0:
		return 1.0
	var bounds = asset.get("runtime_bounds_m", asset.get("bounds_m", asset.get("dimensions_m", [])))
	var source_height := 0.0
	if bounds is Array and (bounds as Array).size() >= 3:
		source_height = float(bounds[1])
	if source_height <= 0.0001:
		return 1.0
	return target_height / source_height

func _category_target_height(category: String) -> float:
	match category:
		"Buildings":
			return 5.0
		"Trees":
			return 8.0
		"NPC":
			return 1.8
		"Props":
			return 2.0
	return 0.0

func _asset_map_margin(asset: Dictionary, scale: Vector3) -> float:
	var footprint := _asset_footprint(asset, scale)
	return maxf(1.0, maxf(footprint.x, footprint.y) * 0.5 + _asset_clearance(asset))

func _occupancy_footprint(occupancy: Dictionary) -> Vector2:
	var value = occupancy.get("footprint", [])
	var scale := _vector3_from_value(occupancy.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
	if value is Array and value.size() >= 2 and float(value[0]) > 0.0 and float(value[1]) > 0.0:
		return Vector2(absf(float(value[0]) * scale.x), absf(float(value[1]) * scale.z))
	var dimensions = occupancy.get("runtime_bounds_m", [1.0, 1.0, 1.0])
	if dimensions is Array and dimensions.size() >= 3:
		return Vector2(absf(float(dimensions[0]) * scale.x), absf(float(dimensions[2]) * scale.z))
	return Vector2.ONE

func _occupancy_clearance(occupancy: Dictionary) -> float:
	return maxf(float(occupancy.get("clearance_m", 0.0)), 0.0)

func _vector2_from_occupancy(occupancy: Dictionary) -> Vector2:
	var position := _vector3_from_value(occupancy.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
	return Vector2(position.x, position.z)

func _distance_to_road(point: Vector2, road: Dictionary) -> float:
	var center: Vector2 = _vector2_value(road.get("position", Vector2.ZERO), Vector2.ZERO)
	var rotation_radians: float = deg_to_rad(float(road.get("rotation_degrees", 0.0)))
	var local_point := (point - center).rotated(-rotation_radians)
	var half_length: float = float(road.get("length", 1.0)) * 0.5
	var half_width: float = float(road.get("width", 4.0)) * 0.5
	var outside_x: float = maxf(absf(local_point.x) - half_length, 0.0)
	var outside_y: float = maxf(absf(local_point.y) - half_width, 0.0)
	return Vector2(outside_x, outside_y).length()

func _vector2_value(value, fallback: Vector2) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return fallback

func _vector3_array(value: Vector3) -> Array:
	return [value.x, value.y, value.z]

func _vector3_from_value(value, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _first_connector(connectors: Array) -> Dictionary:
	var fallback: Dictionary = {}
	for value in connectors:
		if not value is Dictionary:
			continue
		var connector: Dictionary = value
		if fallback.is_empty():
			fallback = connector
		var connector_type := str(connector.get("type", "")).to_lower()
		if connector_type in ["door", "road", "entrance", "player_access"] or _has_connector_tag(connector, "player_access"):
			return connector
	return fallback

func _has_connector_tag(connector: Dictionary, tag: String) -> bool:
	var tags = connector.get("tags", []) if connector.get("tags", []) is Array else []
	return tags.has(tag)

func _chunk_key_for_position(position_value, chunk_size_m: float) -> String:
	var position := _vector3_from_value(position_value, Vector3.ZERO)
	var half_size := chunk_size_m * 0.5
	return "Chunk_%d_%d" % [floori((position.x + half_size) / chunk_size_m), floori((position.z + half_size) / chunk_size_m)]

func _slice_world(map_id: String, map_size_m: float, chunk_size_m: float, objects: Array, seed_value: int, required_chunk_key: String, source_design_id: String = "TASK_086") -> Dictionary:
	var buckets: Dictionary = {}
	for value in objects:
		if not value is Dictionary:
			continue
		var object: Dictionary = value
		var key := str(object.get("chunk_key", required_chunk_key))
		if not buckets.has(key):
			buckets[key] = []
		var bucket: Array = buckets[key]
		var normalized_object: Dictionary = object.duplicate(true)
		var transform_value = normalized_object.get("transform", {})
		if not transform_value is Dictionary or (transform_value as Dictionary).is_empty():
			normalized_object["transform"] = {
				"position": normalized_object.get("position", [0.0, 0.0, 0.0]),
				"rotation": normalized_object.get("rotation", [0.0, 0.0, 0.0]),
				"scale": normalized_object.get("scale", [1.0, 1.0, 1.0])
			}
		normalized_object["chunk_key"] = key
		normalized_object["source"] = str(normalized_object.get("source", "generated"))
		normalized_object["locked"] = bool(normalized_object.get("locked", normalized_object["source"] == "authored"))
		bucket.append(normalized_object)
		buckets[key] = bucket
	var chunks: Array = []
	var keys: Array = buckets.keys()
	keys.sort()
	for key_value in keys:
		var key := str(key_value)
		var parts := key.trim_prefix("Chunk_").split("_")
		var coordinate := [int(parts[0]), int(parts[1])] if parts.size() == 2 else [0, 0]
		chunks.append({
			"key": key,
			"coordinate": coordinate,
			"center": [float(coordinate[0]) * chunk_size_m, 0.0, float(coordinate[1]) * chunk_size_m],
			"file": "",
			"terrain_file": "",
			"objects": buckets[key],
			"object_count": buckets[key].size(),
			"gameplay_ids": [],
			"gameplay_count": 0
		})
	return {
		"format_version": 2,
		"schema_version": 2,
		"schema": "mmorpg_world",
		"map_id": map_id,
		"world": {
			"size_m": [map_size_m, map_size_m],
			"origin": [0.0, 0.0, 0.0],
			"chunk_size_m": chunk_size_m,
			"streaming": {"load_radius_chunks": 0, "preload_radius_chunks": 0, "unload_radius_chunks": 1, "lod_distances_m": [32.0, 80.0, 160.0]}
		},
		"terrain": {"chunk_resolution": 2, "sample_spacing_m": 1.0, "material_layer_limit": 1, "material_layers": []},
		"chunks": chunks,
		"objects": [],
		"gameplay": {"points": [], "regions": [], "navigation": [], "links": []},
		"generation": {"rule_set_id": "", "seed": seed_value, "source_design_id": source_design_id, "generator_version": GENERATOR_VERSION}
	}

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
