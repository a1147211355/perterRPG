@tool
extends "res://addons/mmorpg_world_editor/generator/world_generator.gd"

## Design-JSON-driven map generator (TASK_135+ level designs).
##
## Consumes a level design JSON (schema `sanhe_market_level_design_v1`):
## zones / landmarks / spawn_exits / geometry_rules / roads_m / critical_path.
## Unlike the generic rule mode, structure (roads, zones, spawn, exits,
## landmark placeholders) is generated even when registered assets are
## missing — missing assets only produce warnings, never hard failures.
##
## Coordinate convention: the design JSON uses a bottom-left origin
## ([0, map_size] like the TASK_136 greybox); world records use a
## center origin ([-half, half]). Translation happens in
## _resolve_zone_positions and _spawn_world_position.

const DESIGN_SCHEMA_ID := "sanhe_market_level_design_v1"
const DEFAULT_BUILDING_COUNT := 40
const ROAD_EXTENSION_M := 8.0
const ZONE_PLACEHOLDER_INSET_M := 2.0
const LANDMARK_CLEARANCE_EXPAND_M := 4.0

func generate_design_mode(design: Dictionary, design_path: String, asset_records: Array, parameters: Dictionary) -> Dictionary:
	var loaded: Dictionary = _load_design(design, design_path)
	if not bool(loaded.get("ok", false)):
		return {"ok": false, "errors": loaded.get("errors", []), "warnings": loaded.get("warnings", [])}
	var data: Dictionary = loaded.get("data", {})
	var structure: Dictionary = _validate_design_structure(data)
	if not bool(structure.get("ok", false)):
		return {"ok": false, "errors": structure.get("errors", []), "warnings": structure.get("warnings", [])}
	var warnings: Array[String] = structure.get("warnings", [])

	var map_id := str(data.get("map_id", "design_map"))
	var map_size_m := maxf(float(data.get("map_size_m", 160.0)), 16.0)
	var seed_value := int(parameters.get("seed", DEFAULT_SEED))
	if seed_value == 0:
		seed_value = DEFAULT_SEED
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var building_count: int = clampi(int(parameters.get("building_count", DEFAULT_BUILDING_COUNT)), 0, 2000)
	var tree_density: float = clampf(float(parameters.get("tree_density", 0.08)), 0.0, 1.0)
	var rock_density: float = clampf(float(parameters.get("rock_density", 0.15)), 0.0, 1.0)
	var effect_density: float = clampf(float(parameters.get("effect_density", 0.1)), 0.0, 1.0)
	var chunk_size_m := maxf(float(parameters.get("chunk_size_m", map_size_m)), 1.0)
	var allow_validation_preview := bool(parameters.get("allow_validation_preview", false))

	# 注册：部分记录损坏时跳过坏记录并警告（容错），全部损坏才失败
	var registry_result: Dictionary = ASSET_REGISTRY_SCRIPT.new().build_registry(asset_records, {"require_stable_id": false})
	var normalized_assets: Array = registry_result.get("records", [])
	var registry_errors: Array = registry_result.get("errors", []) if registry_result.get("errors", []) is Array else []
	if not bool(registry_result.get("ok", false)):
		if normalized_assets.is_empty():
			return {"ok": false, "errors": registry_errors, "warnings": warnings}
		warnings.append("%d 个资产记录无效已跳过（如尺寸缺失），使用 %d 个有效资产。" % [registry_errors.size(), normalized_assets.size()])
	# 验收门禁：默认只用 confirmed 资产；allow_validation_preview 放行未验收资产
	var usable_result: Dictionary = _usable_assets(normalized_assets, allow_validation_preview)
	var usable_assets: Array = usable_result.get("confirmed", [])
	var excluded_count := int(usable_result.get("excluded_count", 0))
	if excluded_count > 0 and not allow_validation_preview:
		warnings.append("%d 个资产未验收（status != confirmed），已排除；可用 allow_validation_preview 强制预览。" % excluded_count)
	var building_assets: Array = _filter_assets(usable_assets, "Buildings")
	var tree_assets: Array = _filter_assets(usable_assets, "Trees")
	var prop_assets: Array = _filter_assets(usable_assets, "Props")
	var npc_assets: Array = _filter_assets(usable_assets, "NPC")
	var rock_assets: Array = _filter_assets(usable_assets, "Rocks")
	var effect_assets: Array = _filter_assets(usable_assets, "Effects")
	if building_assets.is_empty():
		warnings.append("未找到 Buildings 资产，未生成建筑（设计模式容错，地图结构照常生成）。")
	if tree_assets.is_empty() and tree_density > 0.0:
		warnings.append("未找到 Trees 资产，未生成树木。")
	if prop_assets.is_empty():
		warnings.append("未找到 Props 资产，未生成道具。")
	if npc_assets.is_empty():
		warnings.append("未找到 NPC 资产，未生成 NPC 出生点。")
	if rock_assets.is_empty() and rock_density > 0.0:
		warnings.append("未找到 Rocks 资产，未生成岩石。")
	if effect_assets.is_empty() and effect_density > 0.0:
		warnings.append("未找到 Effects 资产，未生成特效。")

	var zones_value = data.get("zones", [])
	var zones: Array = zones_value if zones_value is Array else []
	var zone_positions: Dictionary = _resolve_zone_positions(zones, map_size_m)
	var cell_size := map_size_m / 3.0
	var spawn_position := _spawn_world_position(data, map_size_m)

	var roads_result: Dictionary = _build_golden_roads(data, zone_positions, spawn_position, map_id)
	if not bool(roads_result.get("ok", false)):
		return {"ok": false, "errors": roads_result.get("errors", []), "warnings": warnings}
	warnings.append_array(roads_result.get("warnings", []))
	var roads: Array = roads_result.get("roads", [])
	var road_objects: Array = roads_result.get("road_objects", [])

	var landmark_result: Dictionary = _place_landmarks(data, zone_positions, usable_assets, cell_size, map_id)
	var landmark_objects: Array = landmark_result.get("objects", [])
	var landmark_placements: Array = landmark_result.get("placements", [])
	var placeholder_count := int(landmark_result.get("placeholder_count", 0))
	warnings.append_array(landmark_result.get("warnings", []))

	var geometry_value = data.get("geometry_rules", {})
	var geometry: Dictionary = geometry_value if geometry_value is Dictionary else {}
	var min_gap_m := maxf(float(geometry.get("building_min_gap_m", 3.0)), 0.5)
	var roads_m_value = data.get("roads_m", {})
	var roads_m: Dictionary = roads_m_value if roads_m_value is Dictionary else {}
	var lane_clearance := maxf(float(roads_m.get("lane_clearance", 0.5)), 0.0)

	var zone_plan: Array = _build_zone_plan(zones, zone_positions, cell_size, building_count)
	var building_result: Dictionary = _place_buildings_in_zones(building_assets, zone_plan, roads, min_gap_m, lane_clearance, map_size_m, rng, landmark_placements)
	var building_objects: Array = building_result.get("objects", [])
	var building_placements: Array = building_result.get("placements", [])
	warnings.append_array(building_result.get("warnings", []))

	var tree_target := max(0, int(round((map_size_m * map_size_m) / 64.0 * tree_density)))
	var tree_result: Dictionary = _place_trees(tree_assets, tree_target, roads, building_placements, map_size_m, rng)
	var tree_objects: Array = tree_result.get("objects", [])
	var rock_target := max(0, int(round((map_size_m * map_size_m) / 1024.0 * rock_density)))
	var rock_result: Dictionary = _place_rocks(rock_assets, rock_target, roads, building_placements, map_size_m, rng)
	var rock_objects: Array = rock_result.get("objects", [])
	var prop_objects: Array = _place_props(prop_assets, building_placements, map_size_m, rng)
	var effect_objects: Array = _place_effects(effect_assets, building_placements, map_size_m, rng, effect_density)
	var npc_objects: Array = _place_npcs(npc_assets, building_placements, map_size_m, rng)

	var spawn_exits_data := data.get("spawn_exits", {}) if data.get("spawn_exits", {}) is Dictionary else {}
	var spawn_exit_result: Dictionary = _place_spawn_and_exits(spawn_exits_data, zone_positions, map_size_m, map_id)
	if not bool(spawn_exit_result.get("ok", false)):
		return {"ok": false, "errors": spawn_exit_result.get("errors", []), "warnings": warnings}
	var spawn_objects: Array = spawn_exit_result.get("objects", [])

	var zone_placeholder_objects: Array = _zone_placeholder_objects(zones, zone_positions, cell_size, map_id)

	var objects: Array[Dictionary] = []
	objects.append_array(road_objects)
	objects.append_array(zone_placeholder_objects)
	objects.append_array(landmark_objects)
	objects.append_array(building_objects)
	objects.append_array(tree_objects)
	objects.append_array(rock_objects)
	objects.append_array(prop_objects)
	objects.append_array(effect_objects)
	objects.append_array(npc_objects)
	objects.append_array(spawn_objects)
	_assign_chunk_keys(objects, chunk_size_m)

	var required_chunk_key := _chunk_key_for_position(spawn_position, chunk_size_m)
	var world := _slice_world(map_id, map_size_m, chunk_size_m, objects, seed_value, required_chunk_key, map_id)
	world["zones"] = _zone_data_records(zones, zone_positions, cell_size)
	world["environment"] = "spring"
	world["asset_catalog_path"] = "res://data/world_editor/asset_database.json"

	var validation: Dictionary = VALIDATOR_SCRIPT.new().validate_world(world, {
		"asset_registry": _relaxed_scatter_registry(registry_result),
		"budgets": {"max_objects": 0, "max_triangles": 0, "max_draw_calls": 0}
	})
	if not bool(validation.get("ok", false)):
		return {"ok": false, "errors": validation.get("errors", []), "warnings": validation.get("warnings", []), "seed": seed_value, "validation": validation}

	var counts := {
		"roads": road_objects.size(),
		"buildings": building_objects.size(),
		"trees": tree_objects.size(),
		"props": prop_objects.size(),
		"npcs": npc_objects.size(),
		"rocks": rock_objects.size(),
		"effects": effect_objects.size(),
		"landmarks": landmark_objects.size(),
		"placeholders": placeholder_count,
		"zones": zones.size(),
		"spawns": int(spawn_exit_result.get("spawn_count", 0)),
		"exits": int(spawn_exit_result.get("exit_count", 0))
	}
	return {
		"ok": true,
		"generator_version": GENERATOR_VERSION,
		"map_id": map_id,
		"design_schema": str(data.get("schema", "")),
		"map_size_m": map_size_m,
		"seed": seed_value,
		"chunk_size_m": chunk_size_m,
		"objects": objects,
		"world": world,
		"road_graph": roads_result.get("graph", {}),
		"counts": counts,
		"zones": world.get("zones", []),
		"warnings": warnings,
		"validation": validation,
		"design": {
			"schema": str(data.get("schema", "")),
			"pacing_beats": data.get("pacing_beats", []),
			"validation_gates": data.get("validation_gates", []),
			"spawn_exits": data.get("spawn_exits", {})
		}
	}

## 返回注册表副本：散布类资产（Trees/Rocks/Props/NPC/Effects）的
## placement.allow_overlap 置 true，供 validator 跳过散布对象之间的重叠检查。
## solver 仍按资产元数据让散布对象避开建筑/地标，建筑与地标保持严格。
func _relaxed_scatter_registry(registry_result: Dictionary) -> Dictionary:
	var relaxed: Dictionary = registry_result.duplicate(true)
	var by_id_value = relaxed.get("by_id", {})
	if not by_id_value is Dictionary:
		return relaxed
	var by_id: Dictionary = by_id_value
	for asset_id in by_id.keys():
		var asset_value = by_id[asset_id]
		if not asset_value is Dictionary:
			continue
		var asset: Dictionary = asset_value
		if _normalize_category(asset) in ["Trees", "Rocks", "Props", "NPC", "Effects"]:
			var placement_value = asset.get("placement", {})
			var placement: Dictionary = placement_value if placement_value is Dictionary else {}
			placement["allow_overlap"] = true
			asset["placement"] = placement
	return relaxed

func _load_design(design: Dictionary, design_path: String) -> Dictionary:
	if not design.is_empty():
		return {"ok": true, "data": design, "errors": [], "warnings": []}
	if design_path == "":
		return {"ok": false, "errors": [_issue("DESIGN_SOURCE_MISSING", "design_path", "No design dictionary or design_path provided.")], "warnings": []}
	if not FileAccess.file_exists(design_path):
		return {"ok": false, "errors": [_issue("DESIGN_FILE_READ_FAILED", "design_path", "Design JSON not found: %s" % design_path)], "warnings": []}
	var file := FileAccess.open(design_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "errors": [_issue("DESIGN_FILE_READ_FAILED", "design_path", "Design JSON could not be opened: %s" % design_path)], "warnings": []}
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return {"ok": false, "errors": [_issue("DESIGN_JSON_INVALID", "design_path", "Design JSON root must be a dictionary.")], "warnings": []}
	return {"ok": true, "data": parsed, "errors": [], "warnings": []}

func _validate_design_structure(data: Dictionary) -> Dictionary:
	var errors: Array[Dictionary] = []
	var warnings: Array[String] = []
	var schema := str(data.get("schema", ""))
	if schema != DESIGN_SCHEMA_ID:
		warnings.append("DESIGN_SCHEMA_UNEXPECTED: 设计 schema %s 与 %s 不同，按字段结构继续。" % [schema, DESIGN_SCHEMA_ID])
	if str(data.get("map_id", "")).strip_edges() == "":
		errors.append(_issue("DESIGN_MAP_ID_MISSING", "map_id", "Design has no map_id."))
	if not is_finite(float(data.get("map_size_m", 0.0))) or float(data.get("map_size_m", 0.0)) <= 16.0:
		errors.append(_issue("DESIGN_MAP_SIZE_INVALID", "map_size_m", "Design map_size_m must be a finite value > 16."))
	var zones_value = data.get("zones", [])
	if not zones_value is Array or zones_value.is_empty():
		errors.append(_issue("DESIGN_ZONES_EMPTY", "zones", "Design must declare at least one zone."))
	var landmarks_value = data.get("landmarks", [])
	if not landmarks_value is Array or landmarks_value.is_empty():
		errors.append(_issue("DESIGN_LANDMARKS_EMPTY", "landmarks", "Design must declare at least one landmark."))
	var zone_ids: Dictionary = {}
	var zones: Array = zones_value if zones_value is Array else []
	for value in zones:
		if not value is Dictionary:
			continue
		var zone_id := str(value.get("zone_id", ""))
		if zone_id == "":
			continue
		if zone_ids.has(zone_id):
			errors.append(_issue("DESIGN_ZONE_ID_DUPLICATE", "zones", "Duplicate zone_id: %s." % zone_id))
		zone_ids[zone_id] = true
	var landmark_ids: Dictionary = {}
	for value in landmarks_value if landmarks_value is Array else []:
		if not value is Dictionary:
			continue
		var landmark_id := str(value.get("landmark_id", ""))
		if landmark_id == "":
			continue
		if landmark_ids.has(landmark_id):
			errors.append(_issue("DESIGN_LANDMARK_ID_DUPLICATE", "landmarks", "Duplicate landmark_id: %s." % landmark_id))
		landmark_ids[landmark_id] = true
		var location_zone := str(value.get("location_zone", ""))
		if location_zone != "" and not zone_ids.has(location_zone):
			errors.append(_issue("DESIGN_REFERENCE_UNKNOWN", "landmarks[].location_zone", "Landmark %s references unknown zone %s." % [landmark_id, location_zone]))
	var critical_path_value = data.get("critical_path", {})
	var critical_path: Dictionary = critical_path_value if critical_path_value is Dictionary else {}
	var golden_value = critical_path.get("golden", [])
	var golden: Array = golden_value if golden_value is Array else []
	for member in golden:
		if str(member) != "" and not zone_ids.has(str(member)):
			errors.append(_issue("DESIGN_REFERENCE_UNKNOWN", "critical_path.golden", "Golden path references unknown zone %s." % str(member)))
	if golden.is_empty():
		errors.append(_issue("DESIGN_GOLDEN_EMPTY", "critical_path.golden", "Critical path golden list is empty."))
	var spawn_value = data.get("spawn_exits", {}).get("spawn", {}) if data.get("spawn_exits", {}) is Dictionary else {}
	var spawn_pos_value = spawn_value.get("position_m", []) if spawn_value is Dictionary else []
	if not spawn_pos_value is Array or spawn_pos_value.size() < 3 or not is_finite(float(spawn_pos_value[0])) or not is_finite(float(spawn_pos_value[2])):
		errors.append(_issue("DESIGN_SPAWN_POSITION_INVALID", "spawn_exits.spawn.position_m", "Spawn position_m must be a finite [x, y, z] array."))
	return {"ok": errors.is_empty(), "errors": errors, "warnings": warnings}

func _resolve_zone_positions(zones: Array, map_size_m: float) -> Dictionary:
	var positions: Dictionary = {}
	var spacing := map_size_m / 3.0
	for index in range(zones.size()):
		var zone: Dictionary = zones[index] if zones[index] is Dictionary else {}
		var zone_id := str(zone.get("zone_id", ""))
		var position_value = zone.get("position_m", [])
		if position_value is Array and position_value.size() >= 3 and is_finite(float(position_value[0])) and is_finite(float(position_value[2])):
			# 设计 JSON：左下角原点 → 世界记录：中心原点
			positions[zone_id] = Vector2(float(position_value[0]) - map_size_m * 0.5, float(position_value[2]) - map_size_m * 0.5)
		else:
			# 回退：与 TASK_136 灰盒一致的 3x2 网格（左下角原点公式）
			var col := index % 3
			var row := index / 3
			positions[zone_id] = Vector2((col + 0.5) * spacing - map_size_m * 0.5, (row + 0.5) * spacing - map_size_m * 0.5)
	return positions

func _spawn_world_position(design: Dictionary, map_size_m: float) -> Vector3:
	var spawn_exits_value = design.get("spawn_exits", {})
	var spawn_exits: Dictionary = spawn_exits_value if spawn_exits_value is Dictionary else {}
	var spawn_value = spawn_exits.get("spawn", {})
	var spawn: Dictionary = spawn_value if spawn_value is Dictionary else {}
	var pos_value = spawn.get("position_m", [])
	if pos_value is Array and pos_value.size() >= 3:
		return Vector3(float(pos_value[0]) - map_size_m * 0.5, 0.0, float(pos_value[2]) - map_size_m * 0.5)
	return Vector3.ZERO

func _build_golden_roads(design: Dictionary, zone_positions: Dictionary, spawn_position: Vector3, map_id: String) -> Dictionary:
	var critical_path_value = design.get("critical_path", {})
	var critical_path: Dictionary = critical_path_value if critical_path_value is Dictionary else {}
	var golden_value = critical_path.get("golden", [])
	var golden: Array = golden_value if golden_value is Array else []
	var roads: Array[Dictionary] = []
	var road_objects: Array[Dictionary] = []
	var graph: Dictionary = {}
	var warnings: Array[String] = []
	if golden.size() < 2:
		if golden.is_empty():
			return {"ok": false, "errors": [_issue("DESIGN_GOLDEN_EMPTY", "critical_path.golden", "Critical path has no zones.")], "warnings": warnings, "roads": roads, "road_objects": road_objects, "graph": graph}
		warnings.append("DESIGN_GOLDEN_PATH_SHORT: critical path has fewer than 2 zones; no roads generated.")
		return {"ok": true, "errors": [], "warnings": warnings, "roads": roads, "road_objects": road_objects, "graph": graph}
	var roads_m_value = design.get("roads_m", {})
	var roads_m: Dictionary = roads_m_value if roads_m_value is Dictionary else {}
	var main_width := maxf(float(roads_m.get("main_road_width", 6.0)), 1.0)
	for index in range(golden.size() - 1):
		var a_id := str(golden[index])
		var b_id := str(golden[index + 1])
		var a: Vector2 = zone_positions.get(a_id, Vector2.ZERO)
		var b: Vector2 = zone_positions.get(b_id, Vector2.ZERO)
		var mid := (a + b) * 0.5
		var distance := a.distance_to(b)
		var rotation_degrees := rad_to_deg(atan2(b.y - a.y, b.x - a.x))
		roads.append(_make_road(mid, distance + ROAD_EXTENSION_M * 2.0, main_width, rotation_degrees))
	# 路网图：golden 链 + spawn 节点
	var graph_nodes: Array = []
	var graph_edges: Array = []
	for index in range(golden.size()):
		var zone_id := str(golden[index])
		var pos: Vector2 = zone_positions.get(zone_id, Vector2.ZERO)
		graph_nodes.append({"id": "road.node.%s" % zone_id, "position": [pos.x, 0.0, pos.y]})
	graph_nodes.append({"id": "road.node.spawn", "position": [spawn_position.x, 0.0, spawn_position.z]})
	var edge_keys: Dictionary = {}
	for index in range(golden.size() - 1):
		_edge_if_new(graph_edges, edge_keys, "road.node.%s" % str(golden[index]), "road.node.%s" % str(golden[index + 1]))
	_edge_if_new(graph_edges, edge_keys, "road.node.spawn", "road.node.%s" % str(golden[0]))
	graph = {"nodes": graph_nodes, "edges": graph_edges}
	for index in range(roads.size()):
		var road_object := _road_object(roads[index], index)
		road_object["object_id"] = "%s.road.%02d" % [map_id, index]
		road_object["allow_overlap"] = true
		road_object["road_graph"] = graph.duplicate(true)
		road_objects.append(road_object)
	return {"ok": true, "errors": [], "warnings": warnings, "roads": roads, "road_objects": road_objects, "graph": graph}

func _edge_if_new(edges: Array, keys: Dictionary, from_id: String, to_id: String) -> void:
	var key := from_id + ">" + to_id
	var reverse := to_id + ">" + from_id
	if keys.has(key) or keys.has(reverse):
		return
	keys[key] = true
	edges.append({"id": "road.edge.%03d" % edges.size(), "from": from_id, "to": to_id})

func _place_landmarks(design: Dictionary, zone_positions: Dictionary, normalized_assets: Array, cell_size: float, map_id: String) -> Dictionary:
	var objects: Array[Dictionary] = []
	var placements: Array = []
	var warnings: Array[String] = []
	var landmarks_value = design.get("landmarks", [])
	var landmarks: Array = landmarks_value if landmarks_value is Array else []
	var radius := cell_size * 0.22
	# 同 zone 地标分组，组内按角度均分（确定性，不依赖 rng）
	var zone_groups: Dictionary = {}
	var zone_order: Array = []
	for value in landmarks:
		if not value is Dictionary:
			continue
		var landmark: Dictionary = value
		var lzone := str(landmark.get("location_zone", ""))
		if not zone_groups.has(lzone):
			zone_groups[lzone] = []
			zone_order.append(lzone)
		(zone_groups[lzone] as Array).append(landmark)
	var global_index := 0
	var placeholder_count := 0
	for zone_id in zone_order:
		var group: Array = zone_groups[zone_id]
		var center: Vector2 = zone_positions.get(zone_id, Vector2.ZERO)
		var zone_index := zone_order.find(zone_id)
		for i in range(group.size()):
			var landmark: Dictionary = group[i]
			var angle := (i + 0.5) * TAU / float(group.size()) + float(zone_index) * 1.1
			var offset := Vector2(cos(angle), sin(angle)) * radius
			var position := Vector3(center.x + offset.x, 0.0, center.y + offset.y)
			var hints_value = landmark.get("asset_key_hints", [])
			var hints: Array = hints_value if hints_value is Array else []
			var match: Dictionary = _match_asset_by_hints(hints, normalized_assets)
			var matched_asset: Dictionary = match.get("asset", {}) if match.get("asset", {}) is Dictionary else {}
			if bool(match.get("ok", false)) and not matched_asset.is_empty():
				if int(match.get("match_count", 1)) > 1:
					warnings.append("LANDMARK_HINT_MULTIPLE_MATCH: 地标 %s 命中 %d 个资产，取 %s。" % [str(landmark.get("landmark_id", "")), int(match.get("match_count", 0)), str(matched_asset.get("asset_id", ""))])
				# 朝向分区中心（地标面朝广场/街区内部）
				var yaw := rad_to_deg(atan2(-offset.x, -offset.y))
				# 地标同样走 ground snap，保持 ground_offset_m 语义
				var snapped: Dictionary = PLACEMENT_SOLVER_SCRIPT.new().snap_to_ground(matched_asset, {
					"position": _vector3_array(position),
					"rotation": [0.0, yaw, 0.0],
					"scale": [1.0, 1.0, 1.0]
				}, 0.0)
				var landmark_position := Vector3(position.x, _snapped_y(snapped, position.y), position.z)
				var object_record := _asset_object(matched_asset, landmark_position, Vector3(0.0, yaw, 0.0), Vector3.ONE * _standard_scale_of(matched_asset), "landmark", global_index)
				object_record["object_id"] = "%s.landmark.%s" % [map_id, str(landmark.get("landmark_id", "landmark_%02d" % global_index))]
				object_record["landmark_id"] = str(landmark.get("landmark_id", ""))
				object_record["location_zone"] = zone_id
				objects.append(object_record)
				var occupancy := _occupancy_record(object_record, matched_asset)
				occupancy["clearance_m"] = maxf(float(occupancy.get("clearance_m", 0.0)), LANDMARK_CLEARANCE_EXPAND_M)
				placements.append(occupancy)
			else:
				objects.append(_landmark_placeholder_object(landmark, position, global_index, map_id))
				placeholder_count += 1
				if hints.is_empty():
					warnings.append("LANDMARK_HINTS_MISSING: 地标 %s 无 asset_key_hints，无法匹配资产，已生成占位。" % str(landmark.get("landmark_id", "")))
				else:
					warnings.append("LANDMARK_ASSET_MISSING: 地标 %s（%s）未匹配到已注册资产，已生成占位。" % [str(landmark.get("landmark_id", "")), str(landmark.get("asset_required", ""))])
			global_index += 1
	return {"objects": objects, "placements": placements, "placeholder_count": placeholder_count, "warnings": warnings}

func _match_asset_by_hints(hints: Array, assets: Array) -> Dictionary:
	if hints.is_empty():
		return {"ok": false, "asset": {}, "match_count": 0}
	var matches: Array = []
	for value in assets:
		if not value is Dictionary:
			continue
		if _asset_matches_hints(value, hints):
			matches.append(value)
	if matches.is_empty():
		return {"ok": false, "asset": {}, "match_count": 0}
	# 确定性：asset_id 字典序取第一
	matches.sort_custom(func(a, b): return str(a.get("asset_id", "")) < str(b.get("asset_id", "")))
	return {"ok": true, "asset": matches[0], "match_count": matches.size()}

func _asset_matches_hints(asset: Dictionary, hints: Array) -> bool:
	var haystacks: Array = [str(asset.get("name", "")), str(asset.get("asset_id", "")), str(asset.get("path", "")), str(asset.get("display_name", "")), str(asset.get("category", ""))]
	var aliases = asset.get("aliases", [])
	if aliases is Array:
		for alias in aliases:
			haystacks.append(str(alias))
	var tags = asset.get("tags", [])
	if tags is Array:
		for tag in tags:
			haystacks.append(str(tag))
	for hint in hints:
		var keyword := str(hint).strip_edges().to_lower()
		if keyword == "":
			continue
		for hay in haystacks:
			if str(hay).to_lower().contains(keyword):
				return true
	return false

func _landmark_placeholder_object(landmark: Dictionary, position: Vector3, index: int, map_id: String) -> Dictionary:
	return {
		"object_id": "%s.placeholder.landmark.%02d" % [map_id, index],
		"kind": "primitive",
		"primitive_type": "landmark",
		"asset": "__generated__/landmark",
		"asset_id": "generator.landmark_placeholder",
		"asset_name": str(landmark.get("landmark_id", "Landmark")),
		"category": "Props",
		"position": _vector3_array(position),
		"rotation": [0.0, 0.0, 0.0],
		"scale": [1.0, 1.0, 1.0],
		"dimensions": [8.0, 0.4, 8.0],
		"color": [0.95, 0.55, 0.15, 1.0],
		"allow_overlap": true,
		"landmark_id": str(landmark.get("landmark_id", "")),
		"location_zone": str(landmark.get("location_zone", "")),
		"asset_required": str(landmark.get("asset_required", "")),
		"critical": bool(landmark.get("critical", false)),
		"generator_role": "landmark_placeholder",
		"generator_version": GENERATOR_VERSION
	}

func _build_zone_plan(zones: Array, zone_positions: Dictionary, cell_size: float, building_count: int) -> Array:
	var intensities: Array = []
	for value in zones:
		var intensity := 0.0
		if value is Dictionary:
			intensity = maxf(float(value.get("intensity", 0.0)), 0.0)
		intensities.append(intensity)
	var counts := _intensity_counts(building_count, intensities)
	var plan: Array = []
	for index in range(zones.size()):
		var zone: Dictionary = zones[index] if zones[index] is Dictionary else {}
		var zone_id := str(zone.get("zone_id", ""))
		plan.append({
			"zone_id": zone_id,
			"center": zone_positions.get(zone_id, Vector2.ZERO),
			"cell": cell_size,
			"intensity": float(zone.get("intensity", 0.0)),
			"count": int(counts[index])
		})
	return plan

## 道路中心线在 rect 内的参数区间（t ∈ [-1, 1]，0=道路中心，Liang-Barsky 裁剪）。
## 无交集时返回 y < x 的区间。
func _road_clip_range_in_rect(road: Dictionary, rect: Rect2) -> Vector2:
	var center: Vector2 = _vector2_value(road.get("position", Vector2.ZERO), Vector2.ZERO)
	var length_m: float = float(road.get("length", 1.0))
	var rotation_radians: float = deg_to_rad(float(road.get("rotation_degrees", 0.0)))
	var direction := Vector2(cos(rotation_radians), sin(rotation_radians)) * (length_m * 0.5)
	var t0 := -1.0
	var t1 := 1.0
	var boundaries: Array = [
		{"normal": Vector2(1.0, 0.0), "constant": -rect.position.x},
		{"normal": Vector2(-1.0, 0.0), "constant": rect.position.x + rect.size.x},
		{"normal": Vector2(0.0, 1.0), "constant": -rect.position.y},
		{"normal": Vector2(0.0, -1.0), "constant": rect.position.y + rect.size.y}
	]
	for boundary in boundaries:
		var normal: Vector2 = boundary["normal"]
		var p := center.dot(normal) + float(boundary["constant"])
		var q := direction.dot(normal)
		if absf(q) < 1e-6:
			if p < 0.0:
				return Vector2(1.0, -1.0)
			continue
		var t_bound := -p / q
		if q < 0.0:
			t1 = minf(t1, t_bound)
		else:
			t0 = maxf(t0, t_bound)
	return Vector2(t0, t1) if t0 <= t1 else Vector2(1.0, -1.0)

func _intensity_counts(total: int, intensities: Array) -> Array:
	var counts: Array = []
	if total <= 0 or intensities.is_empty():
		for _i in range(intensities.size()):
			counts.append(0)
		return counts
	var sum := 0.0
	for value in intensities:
		sum += maxf(float(value), 0.0)
	var denom := sum if sum > 0.0 else float(intensities.size())
	var base: Array = []
	var remainders: Array = []
	var assigned := 0
	for i in range(intensities.size()):
		var weight := maxf(float(intensities[i]), 0.0) if sum > 0.0 else 1.0
		var exact := float(total) * weight / denom
		var floor_v := floori(exact)
		base.append(floor_v)
		remainders.append(exact - floor_v)
		assigned += floor_v
	var order := range(intensities.size())
	order.sort_custom(func(a, b): return remainders[a] > remainders[b])
	for i in order:
		if assigned >= total:
			break
		base[i] += 1
		assigned += 1
	return base

func _place_buildings_in_zones(assets: Array, zone_plan: Array, roads: Array[Dictionary], min_gap_m: float, lane_clearance_m: float, map_size_m: float, rng: RandomNumberGenerator, occupied_seed: Array) -> Dictionary:
	var objects: Array[Dictionary] = []
	var placements: Array = occupied_seed.duplicate(true)
	var warnings: Array[String] = []
	if assets.is_empty() or roads.is_empty() or zone_plan.is_empty():
		return {"objects": objects, "placements": placements, "warnings": warnings}
	var half_size := map_size_m * 0.5
	var global_index := 0
	for plan_value in zone_plan:
		if not plan_value is Dictionary:
			continue
		var plan: Dictionary = plan_value
		var zone_id := str(plan.get("zone_id", ""))
		var center: Vector2 = _vector2_value(plan.get("center", Vector2.ZERO), Vector2.ZERO)
		var cell: float = float(plan.get("cell", map_size_m / 3.0))
		var target := int(plan.get("count", 0))
		var rect := Rect2(center - Vector2(cell, cell) * 0.5, Vector2(cell, cell))
		var placed_in_zone := 0
		for _attempt in range(48):
			if placed_in_zone >= target:
				break
			var asset: Dictionary = _pick_asset(assets, global_index + placed_in_zone)
			if asset.is_empty():
				break
			var asset_scale := Vector3.ONE * rng.randf_range(0.9, 1.1) * _standard_scale_of(asset)
			var road_index: int = rng.randi_range(0, roads.size() - 1)
			var road: Dictionary = roads[road_index]
			var road_position: Vector2 = _vector2_value(road.get("position", Vector2.ZERO), Vector2.ZERO)
			var road_length: float = float(road.get("length", map_size_m))
			var road_width: float = float(road.get("width", 4.0))
			var road_rotation: float = float(road.get("rotation_degrees", 0.0))
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			# 沿路取样限定在道路与分区矩形的交集段内，避免对角线道路大量候选落在分区外
			var clip := _road_clip_range_in_rect(road, rect)
			if clip.y < clip.x:
				continue
			var along: float = lerpf(clip.x, clip.y, rng.randf()) * road_length * 0.5
			var footprint := _asset_footprint(asset, asset_scale)
			var offset: float = road_width * 0.5 + footprint.y * 0.5 + _asset_clearance(asset) + lane_clearance_m + rng.randf_range(1.0, 3.0)
			var candidate := road_position + Vector2(along, side * offset).rotated(deg_to_rad(road_rotation))
			if not rect.has_point(candidate):
				continue
			if not _inside_map(candidate, half_size, _asset_map_margin(asset, asset_scale)):
				continue
			var chosen_rotation := road_rotation + (180.0 if side < 0.0 else 0.0) + rng.randf_range(-8.0, 8.0)
			var placement_result := _validate_asset_candidate(asset, Vector3(candidate.x, 0.0, candidate.y), Vector3(0.0, chosen_rotation, 0.0), asset_scale, placements, [zone_id])
			if not bool(placement_result.get("ok", false)):
				continue
			var object_record := _asset_object(asset, Vector3(candidate.x, _snapped_y(placement_result), candidate.y), Vector3(0.0, chosen_rotation, 0.0), asset_scale, "building", global_index)
			objects.append(object_record)
			var occupancy := _occupancy_record(object_record, asset)
			# geometry_rules.building_min_gap_m：膨胀 clearance 保证建筑间距
			occupancy["clearance_m"] = maxf(float(occupancy.get("clearance_m", 0.0)), min_gap_m * 0.5)
			placements.append(occupancy)
			placed_in_zone += 1
			global_index += 1
		if placed_in_zone < target:
			warnings.append("DESIGN_BUILDING_SLOT_SHORTFALL: 分区 %s 实际放置 %d/%d 栋建筑。" % [zone_id, placed_in_zone, target])
	return {"objects": objects, "placements": placements, "warnings": warnings}

func _place_spawn_and_exits(spawn_exits_value: Dictionary, zone_positions: Dictionary, map_size_m: float, map_id: String) -> Dictionary:
	var objects: Array[Dictionary] = []
	var half_size := map_size_m * 0.5
	var spawn_value = spawn_exits_value.get("spawn", {})
	var spawn: Dictionary = spawn_value if spawn_value is Dictionary else {}
	var pos_value = spawn.get("position_m", [])
	if not pos_value is Array or pos_value.size() < 3:
		return {"ok": false, "errors": [_issue("DESIGN_SPAWN_POSITION_INVALID", "spawn_exits.spawn.position_m", "Spawn position_m must be a finite [x, y, z] array.")], "objects": objects, "spawn_count": 0, "exit_count": 0}
	var spawn_position := Vector3(float(pos_value[0]) - map_size_m * 0.5, 0.0, float(pos_value[2]) - map_size_m * 0.5)
	if absf(spawn_position.x) > half_size or absf(spawn_position.z) > half_size:
		return {"ok": false, "errors": [_issue("DESIGN_SPAWN_OUT_OF_BOUNDS", "spawn_exits.spawn.position_m", "Spawn position is outside the map.")], "objects": objects, "spawn_count": 0, "exit_count": 0}
	objects.append({
		"object_id": "%s.spawn.player" % map_id,
		"kind": "primitive",
		"primitive_type": "spawn",
		"asset": "__generated__/spawn",
		"asset_id": "generator.spawn",
		"asset_name": "PlayerSpawn",
		"category": "Props",
		"position": _vector3_array(spawn_position),
		"rotation": [0.0, 0.0, 0.0],
		"scale": [1.0, 1.0, 1.0],
		"dimensions": [1.5, 0.6, 1.5],
		"color": [0.25, 0.85, 0.35, 1.0],
		"allow_overlap": true,
		"zone_id": str(spawn.get("zone", "")),
		"generator_role": "spawn",
		"generator_version": GENERATOR_VERSION
	})
	var exit_count := 0
	var exits_value = spawn_exits_value.get("exits", [])
	var exits: Array = exits_value if exits_value is Array else []
	for value in exits:
		if not value is Dictionary:
			continue
		var exit_data: Dictionary = value
		var exit_id := str(exit_data.get("exit_id", "exit_%02d" % exit_count))
		var zone_id := str(exit_data.get("zone", ""))
		var zone_center: Vector2 = zone_positions.get(zone_id, Vector2.ZERO)
		objects.append({
			"object_id": "%s.exit.%s" % [map_id, exit_id],
			"kind": "primitive",
			"primitive_type": "exit",
			"asset": "__generated__/exit",
			"asset_id": "generator.exit",
			"asset_name": "Exit_%s" % exit_id,
			"category": "Props",
			"position": _vector3_array(Vector3(zone_center.x, 0.0, zone_center.y)),
			"rotation": [0.0, 0.0, 0.0],
			"scale": [1.0, 1.0, 1.0],
			"dimensions": [1.2, 1.8, 1.2],
			"color": [0.3, 0.5, 0.95, 1.0],
			"allow_overlap": true,
			"exit_id": exit_id,
			"to": str(exit_data.get("to", "")),
			"zone_id": zone_id,
			"generator_role": "exit",
			"generator_version": GENERATOR_VERSION
		})
		exit_count += 1
	return {"ok": true, "errors": [], "objects": objects, "spawn_count": 1, "exit_count": exit_count}

func _zone_placeholder_objects(zones: Array, zone_positions: Dictionary, cell_size: float, map_id: String) -> Array[Dictionary]:
	var objects: Array[Dictionary] = []
	var inset := ZONE_PLACEHOLDER_INSET_M
	for value in zones:
		if not value is Dictionary:
			continue
		var zone: Dictionary = value
		var zone_id := str(zone.get("zone_id", ""))
		var center: Vector2 = zone_positions.get(zone_id, Vector2.ZERO)
		objects.append({
			"object_id": "%s.zone.%s" % [map_id, zone_id],
			"kind": "primitive",
			"primitive_type": "zone",
			"asset": "__generated__/zone",
			"asset_id": "generator.zone",
			"asset_name": str(zone.get("display", zone_id)),
			"category": "Props",
			"position": _vector3_array(Vector3(center.x, 0.08, center.y)),
			"rotation": [0.0, 0.0, 0.0],
			"scale": [1.0, 1.0, 1.0],
			"dimensions": [maxf(cell_size - inset, 1.0), 0.2, maxf(cell_size - inset, 1.0)],
			"color": [0.45, 0.55, 0.7, 0.45],
			"allow_overlap": true,
			"zone_id": zone_id,
			"intensity": float(zone.get("intensity", 0.0)),
			"generator_role": "zone",
			"generator_version": GENERATOR_VERSION
		})
	return objects

func _zone_data_records(zones: Array, zone_positions: Dictionary, cell_size: float) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	for value in zones:
		if not value is Dictionary:
			continue
		var zone: Dictionary = value
		var zone_id := str(zone.get("zone_id", ""))
		var center: Vector2 = zone_positions.get(zone_id, Vector2.ZERO)
		records.append({
			"zone_id": zone_id,
			"display": str(zone.get("display", zone_id)),
			"purpose": str(zone.get("purpose", "")),
			"intensity": float(zone.get("intensity", 0.0)),
			"shape": "rect",
			"center": [center.x, 0.0, center.y],
			"size": [cell_size, 0.0, cell_size],
			"landmarks": zone.get("landmarks", []) if zone.get("landmarks", []) is Array else []
		})
	return records

func _assign_chunk_keys(objects: Array, chunk_size_m: float) -> void:
	for value in objects:
		if not value is Dictionary:
			continue
		var object: Dictionary = value
		object["chunk_key"] = _chunk_key_for_position(object.get("position", [0.0, 0.0, 0.0]), chunk_size_m)
