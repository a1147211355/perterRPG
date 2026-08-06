@tool
extends RefCounted

## Data-only placement constraints. Physics raycasts and editor gizmos are
## intentionally left to the editor/runtime integration layer.

func snap_to_ground(asset_record: Dictionary, candidate: Dictionary, surface_height_m: float) -> Dictionary:
	var transform: Dictionary = _transform_from_candidate(candidate)
	var placement: Dictionary = asset_record.get("placement", {}) if asset_record.get("placement", {}) is Dictionary else {}
	var position: Array = transform["position"]
	position[1] = surface_height_m + float(placement.get("ground_offset_m", asset_record.get("ground_offset_m", 0.0)))
	transform["position"] = position
	return {"ok": true, "transform": transform, "snapped": true, "asset_id": str(asset_record.get("asset_id", ""))}

func validate_candidate(asset_record: Dictionary, candidate: Dictionary, context: Dictionary = {}) -> Dictionary:
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	var placement: Dictionary = asset_record.get("placement", {}) if asset_record.get("placement", {}) is Dictionary else {}
	var dimensions := _vector3(asset_record.get("runtime_bounds_m", asset_record.get("bounds_m", asset_record.get("dimensions_m", [1.0, 1.0, 1.0]))), Vector3.ONE)
	var transform := _transform_from_candidate(candidate)
	var scale := _vector3(transform.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
	var position: Array = transform["position"]
	var slope := float(context.get("slope_deg", 0.0))
	var max_slope := float(asset_record.get("max_slope_deg", placement.get("max_slope_deg", 90.0)))
	if not is_finite(slope) or slope > max_slope:
		errors.append(_issue("PLACEMENT_SLOPE_EXCEEDED", "candidate.slope_deg", "Candidate slope %.2f exceeds asset limit %.2f." % [slope, max_slope]))
	var allowed_surfaces: Array = asset_record.get("allowed_surfaces", placement.get("allowed_surfaces", [])) if asset_record.get("allowed_surfaces", placement.get("allowed_surfaces", [])) is Array else []
	var candidate_surface := str(context.get("surface_type", context.get("surface", ""))).strip_edges()
	if not allowed_surfaces.is_empty() and candidate_surface != "" and not allowed_surfaces.has(candidate_surface):
		errors.append(_issue("PLACEMENT_SURFACE_MISMATCH", "candidate.surface_type", "Candidate surface %s is not allowed for this asset." % candidate_surface))
	var required_zones := asset_record.get("suitable_zones", []) if asset_record.get("suitable_zones", []) is Array else []
	var current_zones := context.get("zone_tags", []) if context.get("zone_tags", []) is Array else []
	if not required_zones.is_empty() and not _has_common_tag(required_zones, current_zones):
		errors.append(_issue("PLACEMENT_ZONE_MISMATCH", "candidate.zone_tags", "Candidate zone is not suitable for this asset."))
	var surface_height := float(context.get("surface_height_m", position[1]))
	var expected_y := surface_height + float(placement.get("ground_offset_m", asset_record.get("ground_offset_m", 0.0)))
	var tolerance := maxf(float(context.get("ground_tolerance_m", 0.05)), 0.0)
	if absf(float(position[1]) - expected_y) > tolerance:
		warnings.append(_issue("PLACEMENT_GROUND_OFFSET", "candidate.position.y", "Object differs from ground by %.3fm; ground snap is recommended." % absf(float(position[1]) - expected_y), "warning"))
	if not bool(placement.get("allow_overlap", false)):
		var candidate_rect := _footprint_rect(position, dimensions, scale, float(placement.get("clearance_m", asset_record.get("clearance_m", 0.0))), asset_record.get("footprint", []))
		var occupied = context.get("occupied", [])
		if occupied is Array:
			for index in occupied.size():
				var other = occupied[index]
				if not other is Dictionary:
					continue
				var other_position := _array3(other.get("position", [0.0, 0.0, 0.0]))
				var other_dimensions := _vector3(other.get("runtime_bounds_m", other.get("bounds_m", other.get("dimensions_m", [1.0, 1.0, 1.0]))), Vector3.ONE)
				var other_scale := _vector3(other.get("scale", [1.0, 1.0, 1.0]), Vector3.ONE)
				var other_rect := _footprint_rect(other_position, other_dimensions, other_scale, float(other.get("clearance_m", 0.0)), other.get("footprint", []))
				if candidate_rect.intersects(other_rect):
					errors.append(_issue("PLACEMENT_OVERLAP", "candidate", "Candidate footprint overlaps object %s." % str(other.get("object_id", index))))
					break
	var result := {"ok": errors.is_empty(), "errors": errors, "warnings": warnings, "transform": transform}
	return result

func find_connector_match(source_connector: Dictionary, target_connectors: Array, candidate_position: Array = [0.0, 0.0, 0.0], max_distance_m: float = 1.0) -> Dictionary:
	var source_position := _array3(source_connector.get("position", [0.0, 0.0, 0.0]))
	var source_type := str(source_connector.get("type", "generic"))
	var source_tags = source_connector.get("tags", []) if source_connector.get("tags", []) is Array else []
	var best: Dictionary = {}
	var best_distance := INF
	for value in target_connectors:
		if not value is Dictionary:
			continue
		var target: Dictionary = value
		if str(target.get("type", "generic")) != source_type:
			continue
		var target_tags = target.get("tags", []) if target.get("tags", []) is Array else []
		if not source_tags.is_empty() and not _has_common_tag(source_tags, target_tags):
			continue
		var target_position := _array3(target.get("position", [0.0, 0.0, 0.0]))
		var world_source := Vector3(candidate_position[0] + source_position[0], candidate_position[1] + source_position[1], candidate_position[2] + source_position[2])
		var distance := world_source.distance_to(Vector3(target_position[0], target_position[1], target_position[2]))
		if distance <= max_distance_m and distance < best_distance:
			best_distance = distance
			best = {"source_id": str(source_connector.get("id", "")), "target_id": str(target.get("id", "")), "distance_m": distance}
	if best.is_empty():
		return {"ok": false, "error_code": "CONNECTOR_NOT_MATCHED", "errors": [{"code": "CONNECTOR_NOT_MATCHED", "message": "No compatible connector was found.", "severity": "error"}]}
	return {"ok": true, "match": best}

func validate_connector_alignment(source_connector: Dictionary, candidate: Dictionary, target: Dictionary, max_distance_m: float = 1.0, max_angle_deg: float = 25.0) -> Dictionary:
	var transform := _transform_from_candidate(candidate)
	var candidate_position := _array3(transform.get("position", [0.0, 0.0, 0.0]))
	var source_position := _array3(source_connector.get("position", [0.0, 0.0, 0.0]))
	var target_position := _array3(target.get("position", [0.0, 0.0, 0.0]))
	var world_source := Vector3(candidate_position[0] + source_position[0], candidate_position[1] + source_position[1], candidate_position[2] + source_position[2])
	var target_vector := Vector3(target_position[0], target_position[1], target_position[2])
	var errors: Array[Dictionary] = []
	if world_source.distance_to(target_vector) > max_distance_m:
		errors.append(_issue("CONNECTOR_DISTANCE_EXCEEDED", "candidate.connectors", "Connector is not close enough to its target."))
	var source_forward_values := _array3(source_connector.get("forward", [0.0, 0.0, 1.0]))
	var source_forward := Vector3(source_forward_values[0], 0.0, source_forward_values[2]).normalized()
	var target_forward_values := _array3(target.get("forward", [0.0, 0.0, 1.0]))
	var target_forward := Vector3(target_forward_values[0], 0.0, target_forward_values[2]).normalized()
	if source_forward.length() > 0.0 and target_forward.length() > 0.0 and rad_to_deg(source_forward.angle_to(target_forward)) > max_angle_deg:
		errors.append(_issue("CONNECTOR_ORIENTATION_INVALID", "candidate.connectors", "Connector orientation does not face its target."))
	return {"ok": errors.is_empty(), "errors": errors}

func _transform_from_candidate(candidate: Dictionary) -> Dictionary:
	var transform_value = candidate.get("transform", candidate)
	var transform: Dictionary = transform_value if transform_value is Dictionary else {}
	return {
		"position": _array3(transform.get("position", [0.0, 0.0, 0.0])),
		"rotation": _array3(transform.get("rotation", [0.0, 0.0, 0.0])),
		"scale": _array3(transform.get("scale", [1.0, 1.0, 1.0]))
	}

func _footprint_rect(position: Array, dimensions: Vector3, scale: Vector3, clearance_m: float, footprint_value = []) -> Rect2:
	var footprint := _footprint_from_value(footprint_value, dimensions)
	var width := absf(footprint.x * scale.x) + clearance_m * 2.0
	var depth := absf(footprint.y * scale.z) + clearance_m * 2.0
	return Rect2(Vector2(float(position[0]) - width * 0.5, float(position[2]) - depth * 0.5), Vector2(width, depth))

func _footprint_from_value(value, dimensions: Vector3) -> Vector2:
	if value is Array and value.size() >= 2 and float(value[0]) > 0.0 and float(value[1]) > 0.0:
		return Vector2(float(value[0]), float(value[1]))
	return Vector2(absf(dimensions.x), absf(dimensions.z))

func _has_common_tag(required: Array, available: Array) -> bool:
	for value in required:
		if available.has(value):
			return true
	return false

func _vector3(value, fallback: Vector3) -> Vector3:
	var values := _array3(value)
	return Vector3(values[0], values[1], values[2]) if values.size() >= 3 else fallback

func _array3(value) -> Array:
	if value is Vector3:
		return [value.x, value.y, value.z]
	if value is Array and value.size() >= 3:
		return [float(value[0]), float(value[1]), float(value[2])]
	return [0.0, 0.0, 0.0]

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
