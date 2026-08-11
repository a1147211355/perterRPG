@tool
extends RefCounted

## Deterministic vegetation scatter data generator.
##
## The painter emits one vegetation_multimesh object record for a Chunk. The
## editor/runtime layer turns that record into a MultiMeshInstance3D, keeping
## the source tree asset as a PackedScene reference instead of copying Meshes.

const PAINTER_VERSION := "0.7.0"
const DEFAULT_CHUNK_SIZE_M := 256.0
const DEFAULT_MAX_INSTANCES := 10000

func paint(parameters: Dictionary, tree_asset: Dictionary, obstacle_objects: Array) -> Dictionary:
	var asset_path := str(tree_asset.get("path", "")).strip_edges()
	if asset_path == "":
		return _failure("未选择可用的树木资源。")
	var density: float = clampf(float(parameters.get("density", 0.5)), 0.0, 1.0)
	var max_instances: int = clampi(int(parameters.get("max_instances", DEFAULT_MAX_INSTANCES)), 0, DEFAULT_MAX_INSTANCES)
	var target_count: int = clampi(roundi(float(max_instances) * density), 0, max_instances)
	var chunk_size: float = maxf(float(parameters.get("chunk_size_m", DEFAULT_CHUNK_SIZE_M)), 1.0)
	var chunk_coordinate := _coordinate_from_value(parameters.get("chunk_coordinate", [0, 0]))
	var chunk_center := Vector3(chunk_coordinate.x * chunk_size, 0.0, chunk_coordinate.y * chunk_size)
	var seed_value: int = int(parameters.get("seed", 20260730))
	var random_rotation: bool = bool(parameters.get("random_rotation", true))
	var random_scale: bool = bool(parameters.get("random_scale", true))
	var scale_variation: float = clampf(float(parameters.get("scale_variation", 0.2)), 0.0, 1.0)
	var road_clearance: float = maxf(float(parameters.get("road_clearance_m", 12.0)), 0.0)
	var road_reduction: float = clampf(float(parameters.get("road_reduction_factor", 0.15)), 0.0, 1.0)
	var river_influence: float = maxf(float(parameters.get("river_influence_m", 24.0)), 0.0)
	var river_multiplier: float = maxf(float(parameters.get("river_multiplier", 1.75)), 0.0)
	var roads: Array = []
	var rivers: Array = []
	for value in obstacle_objects:
		if not value is Dictionary:
			continue
		var object_data: Dictionary = value
		if _is_river(object_data):
			rivers.append(object_data)
		elif str(object_data.get("kind", "asset")) == "primitive" and str(object_data.get("primitive_type", "")) == "road":
			roads.append(object_data)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var instances: Array = []
	var attempts := 0
	var max_attempts := maxi(target_count * 16, 64)
	var half_size := chunk_size * 0.5
	while instances.size() < target_count and attempts < max_attempts:
		attempts += 1
		var local_position := Vector3(
			rng.randf_range(-half_size, half_size),
			0.0,
			rng.randf_range(-half_size, half_size)
		)
		var world_position := chunk_center + local_position
		var acceptance := _acceptance_probability(world_position, roads, rivers, road_clearance, road_reduction, river_influence, river_multiplier)
		if rng.randf() > acceptance:
			continue
		var rotation_y := rng.randf_range(0.0, 360.0) if random_rotation else 0.0
		var uniform_scale := rng.randf_range(1.0 - scale_variation, 1.0 + scale_variation) if random_scale else 1.0
		instances.append([
			local_position.x,
			local_position.y,
			local_position.z,
			0.0,
			rotation_y,
			0.0,
			uniform_scale,
			uniform_scale,
			uniform_scale
		])

	var chunk_key := "Chunk_%d_%d" % [chunk_coordinate.x, chunk_coordinate.y]
	var object_record := {
		"kind": "vegetation_multimesh",
		"primitive_type": "vegetation",
		"asset": _asset_key_from_path(asset_path),
		"asset_path": asset_path,
		"asset_id": str(tree_asset.get("asset_id", "")),
		"asset_name": str(tree_asset.get("name", asset_path.get_file().get_basename())),
		"category": "Trees",
		"position": [chunk_center.x, chunk_center.y, chunk_center.z],
		"rotation": [0.0, 0.0, 0.0],
		"scale": [1.0, 1.0, 1.0],
		"chunk_key": chunk_key,
		"chunk_coordinate": [chunk_coordinate.x, chunk_coordinate.y],
		"chunk_size_m": chunk_size,
		"instance_count": instances.size(),
		"instance_transforms": instances,
		"density": density,
		"max_instances": max_instances,
		"random_rotation": random_rotation,
		"random_scale": random_scale,
		"scale_variation": scale_variation,
		"road_clearance_m": road_clearance,
		"road_reduction_factor": road_reduction,
		"river_influence_m": river_influence,
		"river_multiplier": river_multiplier,
		"seed": seed_value,
		"generator_role": "vegetation",
		"vegetation_version": PAINTER_VERSION
	}
	var warnings: Array[String] = []
	if instances.size() < target_count:
		warnings.append("道路影响或随机采样使实际树木数量低于目标：%d/%d。" % [instances.size(), target_count])
	return {
		"ok": true,
		"object": object_record,
		"instance_count": instances.size(),
		"target_count": target_count,
		"warnings": warnings,
		"painter_version": PAINTER_VERSION
	}

func _acceptance_probability(world_position: Vector3, roads: Array, rivers: Array, road_clearance: float, road_reduction: float, river_influence: float, river_multiplier: float) -> float:
	var probability := 1.0
	if road_clearance > 0.0 and not roads.is_empty():
		var road_distance := _distance_to_rectangles(world_position, roads)
		if road_distance <= road_clearance:
			var road_factor := lerpf(road_reduction, 1.0, road_distance / road_clearance)
			probability *= clampf(road_factor, road_reduction, 1.0)
	if river_influence > 0.0 and not rivers.is_empty():
		var river_distance := _distance_to_rectangles(world_position, rivers)
		if river_distance <= river_influence:
			var river_factor := lerpf(river_multiplier, 1.0, river_distance / river_influence)
			probability *= maxf(river_factor, 0.0)
	return clampf(probability, 0.0, 1.0)

func _distance_to_rectangles(point: Vector3, objects: Array) -> float:
	var closest := INF
	for value in objects:
		if not value is Dictionary:
			continue
		var object_data: Dictionary = value
		var position := _vector3_from_value(object_data.get("position", [0.0, 0.0, 0.0]), Vector3.ZERO)
		var dimensions := _vector3_from_value(object_data.get("dimensions", [1.0, 0.08, 1.0]), Vector3(1.0, 0.08, 1.0))
		var rotation_values = object_data.get("rotation", [0.0, 0.0, 0.0])
		var rotation_y := float(rotation_values[1]) if rotation_values is Array and rotation_values.size() >= 2 else 0.0
		var local_point := Vector2(point.x - position.x, point.z - position.z).rotated(-deg_to_rad(rotation_y))
		var half_length := absf(dimensions.x) * 0.5
		var half_width := absf(dimensions.z) * 0.5
		var outside_x := maxf(absf(local_point.x) - half_length, 0.0)
		var outside_z := maxf(absf(local_point.y) - half_width, 0.0)
		closest = minf(closest, Vector2(outside_x, outside_z).length())
	return closest

func _is_river(object_data: Dictionary) -> bool:
	var primitive_type := str(object_data.get("primitive_type", "")).to_lower()
	var role := str(object_data.get("generator_role", "")).to_lower()
	var category := str(object_data.get("category", "")).to_lower()
	return primitive_type == "river" or role == "river" or category == "rivers"

func _coordinate_from_value(value) -> Vector2i:
	if value is Vector2i:
		return value
	if value is Array and value.size() >= 2:
		return Vector2i(int(value[0]), int(value[1]))
	return Vector2i.ZERO

func _vector3_from_value(value, fallback: Vector3) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _asset_key_from_path(asset_path: String) -> String:
	for root_path in ["res://Assets", "res://Assets_RAW/Source_GLB"]:
		var prefix: String = str(root_path) + "/"
		if asset_path.begins_with(prefix):
			return asset_path.trim_prefix(prefix).get_basename()
	return asset_path.trim_prefix("res://").get_basename()

func _failure(message: String) -> Dictionary:
	return {"ok": false, "message": message}
