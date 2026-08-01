@tool
extends RefCounted

## Deterministic rule-based map generator.
##
## This module only decides placements and emits serializable object records.
## The Dock turns those records into ordinary Node3D/PackedScene instances.

const GENERATOR_VERSION := "0.5.0"
const DEFAULT_SEED := 20260730
const MAP_TYPES := ["Chinese Village", "Forest", "Mountain", "City"]

func generate(parameters: Dictionary, asset_records: Array) -> Dictionary:
	var map_type: String = _normalize_map_type(str(parameters.get("map_type", "Chinese Village")))
	var map_size_m: float = maxf(float(parameters.get("map_size_m", 256.0)), 16.0)
	var building_count: int = clampi(int(parameters.get("building_count", 20)), 0, 2000)
	var tree_density: float = clampf(float(parameters.get("tree_density", 0.5)), 0.0, 1.0)
	var seed_value: int = int(parameters.get("seed", DEFAULT_SEED))
	if seed_value == 0:
		seed_value = DEFAULT_SEED
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var roads: Array[Dictionary] = _build_road_layout(map_type, map_size_m)
	var road_objects: Array[Dictionary] = []
	for index in range(roads.size()):
		road_objects.append(_road_object(roads[index], index))

	var normalized_assets: Array = asset_records
	var building_assets: Array = _filter_assets(normalized_assets, "Buildings")
	if building_assets.is_empty():
		building_assets = _filter_assets(normalized_assets, "Props")
	var tree_assets: Array = _filter_assets(normalized_assets, "Trees")
	var prop_assets: Array = _filter_assets(normalized_assets, "Props")
	var npc_assets: Array = _filter_assets(normalized_assets, "NPC")
	var warnings: Array[String] = []
	if building_assets.is_empty():
		warnings.append("未找到 Buildings 或 Props 资产，未生成建筑。")
	if tree_assets.is_empty() and tree_density > 0.0:
		warnings.append("未找到 Trees 资产，未生成树木。")
	if npc_assets.is_empty():
		warnings.append("未找到 NPC 资产，未生成 NPC 出生点。")

	var building_result: Dictionary = _place_buildings(
		building_assets,
		building_count,
		roads,
		map_size_m,
		rng
	)
	var building_objects: Array = building_result.get("objects", [])
	var building_positions: Array = building_result.get("positions", [])

	var tree_target: int = int(round((map_size_m * map_size_m) / 64.0 * tree_density))
	var tree_result: Dictionary = _place_trees(tree_assets, tree_target, roads, building_positions, map_size_m, rng)
	var tree_objects: Array = tree_result.get("objects", [])
	if tree_objects.size() < tree_target and tree_target > 0:
		warnings.append("树木可用位置不足，实际生成 %d/%d。" % [tree_objects.size(), tree_target])

	var prop_objects: Array = _place_props(prop_assets, building_positions, map_size_m, rng)
	var npc_objects: Array = _place_npcs(npc_assets, building_positions, map_size_m, rng)

	var objects: Array[Dictionary] = []
	objects.append_array(road_objects)
	objects.append_array(building_objects)
	objects.append_array(tree_objects)
	objects.append_array(prop_objects)
	objects.append_array(npc_objects)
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
			"npcs": npc_objects.size()
		},
		"warnings": warnings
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
	if assets.is_empty() or roads.is_empty() or count <= 0:
		return {"objects": objects, "positions": positions}
	var half_size := map_size_m * 0.5
	for index in range(count):
		var placed := false
		var chosen_position := Vector2.ZERO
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
			var offset: float = road_width * 0.5 + rng.randf_range(3.0, 7.0)
			var candidate := road_position + Vector2(along, side * offset).rotated(deg_to_rad(road_rotation))
			if not _inside_map(candidate, half_size, 5.0):
				continue
			if _distance_to_points(candidate, positions) < 6.0:
				continue
			chosen_position = candidate
			chosen_rotation = road_rotation + (180.0 if side < 0.0 else 0.0) + rng.randf_range(-8.0, 8.0)
			placed = true
			break
		if not placed:
			continue
		var asset: Dictionary = _pick_asset(assets, index)
		var object_record := _asset_object(
			asset,
			Vector3(chosen_position.x, 0.0, chosen_position.y),
			Vector3(0.0, chosen_rotation, 0.0),
			Vector3.ONE * rng.randf_range(0.9, 1.1),
			"building",
			index
		)
		objects.append(object_record)
		positions.append(chosen_position)
	return {"objects": objects, "positions": positions}

func _place_trees(assets: Array, target_count: int, roads: Array[Dictionary], building_positions: Array, map_size_m: float, rng: RandomNumberGenerator) -> Dictionary:
	var objects: Array[Dictionary] = []
	if assets.is_empty() or target_count <= 0:
		return {"objects": objects}
	var half_size := map_size_m * 0.5
	var max_attempts: int = max(64, target_count * 10)
	for attempt in range(max_attempts):
		if objects.size() >= target_count:
			break
		var candidate := Vector2(rng.randf_range(-half_size + 3.0, half_size - 3.0), rng.randf_range(-half_size + 3.0, half_size - 3.0))
		if _distance_to_roads(candidate, roads) < 6.0:
			continue
		if _distance_to_points(candidate, building_positions) < 4.0:
			continue
		var asset: Dictionary = _pick_asset(assets, attempt)
		var object_record := _asset_object(
			asset,
			Vector3(candidate.x, 0.0, candidate.y),
			Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0),
			Vector3.ONE * rng.randf_range(0.8, 1.25),
			"tree",
			objects.size()
		)
		objects.append(object_record)
	return {"objects": objects}

func _place_props(assets: Array, building_positions: Array, map_size_m: float, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var objects: Array[Dictionary] = []
	if assets.is_empty():
		return objects
	for index in range(building_positions.size()):
		if index % 2 != 0:
			continue
		var building_position: Vector2 = _vector2_value(building_positions[index], Vector2.ZERO)
		var offset := Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0))
		var candidate := building_position + offset
		var half_size := map_size_m * 0.5
		if not _inside_map(candidate, half_size, 2.0):
			continue
		objects.append(_asset_object(
			_pick_asset(assets, index),
			Vector3(candidate.x, 0.0, candidate.y),
			Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0),
			Vector3.ONE * rng.randf_range(0.85, 1.15),
			"prop",
			index
		))
	return objects

func _place_npcs(assets: Array, building_positions: Array, map_size_m: float, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var objects: Array[Dictionary] = []
	if assets.is_empty():
		return objects
	var half_size := map_size_m * 0.5
	for index in range(building_positions.size()):
		var building_position: Vector2 = _vector2_value(building_positions[index], Vector2.ZERO)
		var offset := Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5))
		var candidate := building_position + offset
		if not _inside_map(candidate, half_size, 1.0):
			continue
		objects.append(_asset_object(
			_pick_asset(assets, index),
			Vector3(candidate.x, 0.0, candidate.y),
			Vector3(0.0, rng.randf_range(0.0, 360.0), 0.0),
			Vector3.ONE,
			"npc_spawn",
			index
		))
	return objects

func _asset_object(asset: Dictionary, position: Vector3, rotation: Vector3, scale: Vector3, role: String, index: int) -> Dictionary:
	var asset_path: String = str(asset.get("path", ""))
	return {
		"kind": "asset",
		"asset": _asset_key_from_path(asset_path),
		"asset_path": asset_path,
		"asset_id": str(asset.get("asset_id", "")),
		"asset_name": str(asset.get("name", "Asset")),
		"category": _normalize_category(asset),
		"position": _vector3_array(position),
		"rotation": _vector3_array(rotation),
		"scale": _vector3_array(scale),
		"generator_role": role,
		"generator_index": index,
		"generator_version": GENERATOR_VERSION
	}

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

func _normalize_category(record: Dictionary) -> String:
	var category: String = str(record.get("category", "")).to_lower()
	var path: String = str(record.get("path", "")).to_lower()
	if category in ["character", "npc", "player", "enemy"] or path.contains("npc") or path.contains("character") or path.contains("enemy"):
		return "NPC"
	if category in ["building", "house", "structure"] or path.contains("building") or path.contains("house") or path.contains("shrine"):
		return "Buildings"
	if category in ["nature", "tree"] or path.contains("tree") or path.contains("bamboo") or path.contains("reed"):
		return "Trees"
	if category in ["rock", "stone"] or path.contains("rock") or path.contains("stone") or path.contains("boulder"):
		return "Rocks"
	if category in ["effect", "vfx"] or path.contains("effect") or path.contains("particle"):
		return "Effects"
	return "Props"

func _asset_key_from_path(asset_path: String) -> String:
	for root_path in ["res://Assets", "res://assets/3d"]:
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
