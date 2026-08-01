@tool
extends RefCounted

## Water is stored as editable features first; surface meshes, collision and
## gameplay behavior are built by later editor/runtime integration tasks.

func add_river(source: Dictionary, feature_id: String, points, width_m: float, water_level_m: float, flow_speed: float = 1.0) -> Dictionary:
	var normalized_points := _normalize_points(points)
	if feature_id.strip_edges() == "" or normalized_points.size() < 2 or width_m <= 0.0:
		return _failure("RIVER_FEATURE_INVALID", "河流需要稳定 ID、至少两个点和正宽度。")
	var terrain := source.duplicate(true)
	var features: Array = terrain.get("water_features", []) if terrain.get("water_features", []) is Array else []
	if _contains_feature_id(features, feature_id):
		return _failure("WATER_FEATURE_DUPLICATE", "水体 feature_id 已存在：%s。" % feature_id)
	var feature := {
		"feature_id": feature_id.strip_edges(),
		"type": "river",
		"points": normalized_points,
		"width_m": width_m,
		"water_level_m": water_level_m,
		"flow_speed": flow_speed
	}
	features.append(feature)
	terrain["water_features"] = features
	return {"ok": true, "terrain": terrain, "feature": feature}

func add_water_body(source: Dictionary, feature_id: String, polygon, water_level_m: float, body_type: String = "pond") -> Dictionary:
	var normalized_polygon := _normalize_points(polygon)
	if feature_id.strip_edges() == "" or normalized_polygon.size() < 3:
		return _failure("WATER_BODY_INVALID", "水体需要稳定 ID 和至少三个多边形点。")
	var terrain := source.duplicate(true)
	var features: Array = terrain.get("water_features", []) if terrain.get("water_features", []) is Array else []
	if _contains_feature_id(features, feature_id):
		return _failure("WATER_FEATURE_DUPLICATE", "水体 feature_id 已存在：%s。" % feature_id)
	var feature := {
		"feature_id": feature_id.strip_edges(),
		"type": body_type.strip_edges() if body_type.strip_edges() != "" else "pond",
		"polygon": normalized_polygon,
		"water_level_m": water_level_m
	}
	features.append(feature)
	terrain["water_features"] = features
	return {"ok": true, "terrain": terrain, "feature": feature}

func remove_feature(source: Dictionary, feature_id: String) -> Dictionary:
	var terrain := source.duplicate(true)
	var features: Array = terrain.get("water_features", []) if terrain.get("water_features", []) is Array else []
	var filtered: Array = []
	var removed := false
	for value in features:
		if value is Dictionary and str(value.get("feature_id", "")) == feature_id:
			removed = true
			continue
		filtered.append(value)
	if not removed:
		return _failure("WATER_FEATURE_NOT_FOUND", "找不到水体 feature_id：%s。" % feature_id)
	terrain["water_features"] = filtered
	return {"ok": true, "terrain": terrain}

func _normalize_points(value) -> Array:
	var output: Array = []
	if not value is Array:
		return output
	for point in value:
		if point is Vector2:
			output.append([point.x, point.y])
		elif point is Array and point.size() >= 2 and is_finite(float(point[0])) and is_finite(float(point[1])):
			output.append([float(point[0]), float(point[1])])
	return output

func _contains_feature_id(features: Array, feature_id: String) -> bool:
	for value in features:
		if value is Dictionary and str(value.get("feature_id", "")) == feature_id:
			return true
	return false

func _failure(code: String, message: String) -> Dictionary:
	return {"ok": false, "error_code": code, "errors": [{"code": code, "message": message, "severity": "error"}]}
