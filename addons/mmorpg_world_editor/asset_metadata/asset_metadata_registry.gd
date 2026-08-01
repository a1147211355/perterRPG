@tool
extends RefCounted

## Normalizes existing asset manifests into placement and streaming rules.
## The world_editor block is optional so current project manifests remain valid.

const MAX_CONNECTORS: int = 64
const DEFAULT_DIMENSIONS := [1.0, 1.0, 1.0]

func build_registry(records: Array) -> Dictionary:
	var normalized_records: Array = []
	var by_id: Dictionary = {}
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	for index in records.size():
		var result: Dictionary = normalize_record(records[index], "records[%d]" % index)
		if not bool(result.get("ok", false)):
			errors.append_array(result.get("errors", []))
			continue
		var normalized: Dictionary = result["record"]
		warnings.append_array(result.get("warnings", []))
		var asset_id := str(normalized.get("asset_id", ""))
		if by_id.has(asset_id):
			errors.append(_issue("ASSET_ID_DUPLICATE", "records[%d].asset_id" % index, "asset_id 重复：%s。" % asset_id))
			continue
		by_id[asset_id] = normalized
		normalized_records.append(normalized)
	return {
		"ok": errors.is_empty(),
		"records": normalized_records,
		"by_id": by_id,
		"errors": errors,
		"warnings": warnings
	}

func normalize_record(source, source_path: String = "record") -> Dictionary:
	if not source is Dictionary:
		return _failure("ASSET_RECORD_INVALID", source_path, "资产记录必须是字典。")
	var input: Dictionary = source
	var world_editor_value = input.get("world_editor", {})
	var world_editor: Dictionary = world_editor_value if world_editor_value is Dictionary else {}
	var asset_id := str(input.get("asset_id", world_editor.get("asset_id", ""))).strip_edges()
	if asset_id == "":
		return _failure("ASSET_ID_MISSING", source_path + ".asset_id", "asset_id 不能为空。")
	var asset_path := str(input.get("path", input.get("export_file", input.get("runtime_glb", "")))).strip_edges()
	if asset_path == "":
		return _failure("ASSET_PATH_MISSING", source_path + ".path", "资产路径不能为空。")
	var kind := _normalize_kind(str(world_editor.get("kind", input.get("category", ""))), asset_path)
	var dimensions := _vector3_array(input.get("dimensions_m", input.get("approximate_dimensions_m", world_editor.get("bounds_m", DEFAULT_DIMENSIONS))), DEFAULT_DIMENSIONS)
	if not _positive_vector(dimensions):
		return _failure("ASSET_DIMENSIONS_INVALID", source_path + ".dimensions_m", "资产尺寸必须是三个正数。")
	var placement_value = world_editor.get("placement", {})
	var placement: Dictionary = placement_value if placement_value is Dictionary else {}
	var max_slope_default := 12.0 if kind in ["building", "structure"] else 35.0
	var connectors_result := _normalize_connectors(world_editor.get("connectors", []), source_path + ".world_editor.connectors")
	if not bool(connectors_result.get("ok", false)):
		return {"ok": false, "errors": connectors_result.get("errors", []), "warnings": []}
	var suitable_zones := _string_array(world_editor.get("suitable_zones", []))
	var lod_value = world_editor.get("lod", {})
	var lod: Dictionary = lod_value if lod_value is Dictionary else {}
	var cost_value = world_editor.get("cost", {})
	var cost: Dictionary = cost_value if cost_value is Dictionary else {}
	var warnings: Array[Dictionary] = []
	if not input.has("world_editor"):
		warnings.append(_issue("ASSET_METADATA_DEFAULTED", source_path, "未提供 world_editor 规则，使用兼容默认值。", "warning"))
	var normalized := {
		"asset_id": asset_id,
		"path": asset_path,
		"name": str(input.get("name", input.get("asset_name", asset_id.get_file().get_basename()))),
		"kind": kind,
		"category": str(input.get("category", kind)),
		"status": str(input.get("status", "unregistered")),
		"dimensions_m": dimensions,
		"bounds_m": _vector3_array(world_editor.get("bounds_m", dimensions), dimensions),
		"pivot": _vector3_array(world_editor.get("pivot", [0.0, 0.0, 0.0]), [0.0, 0.0, 0.0]),
		"suitable_zones": suitable_zones,
		"placement": {
			"surface": str(placement.get("surface", "terrain")),
			"snap": str(placement.get("snap", "ground")),
			"max_slope_deg": float(placement.get("max_slope_deg", max_slope_default)),
			"ground_offset_m": float(placement.get("ground_offset_m", 0.0)),
			"clearance_m": maxf(float(placement.get("clearance_m", 0.0)), 0.0),
			"allow_rotation_y": bool(placement.get("allow_rotation_y", true)),
			"allow_mirror": bool(placement.get("allow_mirror", false)),
			"allow_overlap": bool(placement.get("allow_overlap", false))
		},
		"connectors": connectors_result.get("connectors", []),
		"lod": {
			"lod_assets": _string_array(lod.get("lod_assets", ["", "", ""])),
			"distances_m": _number_array(lod.get("distances_m", [0.0, 80.0, 220.0]))
		},
		"cost": {
			"triangle_estimate": int(cost.get("triangle_estimate", input.get("triangle_count", 0))),
			"draw_call_estimate": int(cost.get("draw_call_estimate", input.get("mesh_count", 0))),
			"collision_shape_count": int(cost.get("collision_shape_count", input.get("collision_count", 0)))
		}
	}
	if float(normalized["placement"]["max_slope_deg"]) < 0.0 or float(normalized["placement"]["max_slope_deg"]) > 90.0:
		return _failure("ASSET_SLOPE_RULE_INVALID", source_path + ".world_editor.placement.max_slope_deg", "最大坡度必须在 0 到 90 度之间。")
	return {"ok": true, "record": normalized, "warnings": warnings}

func _normalize_connectors(value, source_path: String) -> Dictionary:
	if value == null:
		return {"ok": true, "connectors": [], "errors": []}
	if not value is Array:
		return _failure("ASSET_CONNECTORS_INVALID", source_path, "connectors 必须是数组。")
	if value.size() > MAX_CONNECTORS:
		return _failure("ASSET_CONNECTORS_TOO_MANY", source_path, "连接点超过上限 %d。" % MAX_CONNECTORS)
	var output: Array = []
	var ids: Dictionary = {}
	var errors: Array[Dictionary] = []
	for index in value.size():
		var connector_value = value[index]
		if not connector_value is Dictionary:
			errors.append(_issue("ASSET_CONNECTOR_INVALID", "%s[%d]" % [source_path, index], "连接点必须是字典。"))
			continue
		var connector: Dictionary = connector_value
		var connector_id := str(connector.get("id", "")).strip_edges()
		if connector_id == "" or ids.has(connector_id):
			errors.append(_issue("ASSET_CONNECTOR_ID_INVALID", "%s[%d].id" % [source_path, index], "连接点 ID 不能为空且不能重复。"))
			continue
		var position := _vector3_array(connector.get("position", [0.0, 0.0, 0.0]), [0.0, 0.0, 0.0])
		var forward := _vector3_array(connector.get("forward", [0.0, 0.0, 1.0]), [0.0, 0.0, 1.0])
		if not _finite_vector(position) or not _finite_vector(forward) or Vector3(forward[0], forward[1], forward[2]).length() <= 0.0001:
			errors.append(_issue("ASSET_CONNECTOR_VECTOR_INVALID", "%s[%d]" % [source_path, index], "连接点位置/方向必须为有限非零向量。"))
			continue
		ids[connector_id] = true
		output.append({
			"id": connector_id,
			"type": str(connector.get("type", "generic")),
			"position": position,
			"forward": forward,
			"tags": _string_array(connector.get("tags", []))
		})
	return {"ok": errors.is_empty(), "connectors": output, "errors": errors}

func _normalize_kind(value: String, asset_path: String) -> String:
	var kind := value.to_lower()
	if kind in ["building", "house"] or asset_path.to_lower().contains("house") or asset_path.to_lower().contains("building"):
		return "building"
	if kind in ["structure", "bridge", "wall"] or asset_path.to_lower().contains("structure") or asset_path.to_lower().contains("bridge"):
		return "structure"
	if kind in ["terrain", "ground"] or asset_path.to_lower().contains("terrain"):
		return "terrain"
	if kind in ["water", "river", "pond"] or asset_path.to_lower().contains("water") or asset_path.to_lower().contains("river"):
		return "water"
	if kind in ["tree", "nature", "vegetation", "bamboo", "reed"] or asset_path.to_lower().contains("tree") or asset_path.to_lower().contains("bamboo") or asset_path.to_lower().contains("reed"):
		return "vegetation"
	if kind in ["npc", "character", "player", "enemy"]:
		return "npc"
	return "prop"

func _vector3_array(value, fallback: Array) -> Array:
	if value is Vector3:
		return [value.x, value.y, value.z]
	if value is Array and value.size() >= 3:
		return [float(value[0]), float(value[1]), float(value[2])]
	return fallback.duplicate()

func _positive_vector(value: Array) -> bool:
	return value.size() >= 3 and value[0] > 0.0 and value[1] > 0.0 and value[2] > 0.0 and _finite_vector(value)

func _finite_vector(value: Array) -> bool:
	return value.size() >= 3 and is_finite(float(value[0])) and is_finite(float(value[1])) and is_finite(float(value[2]))

func _string_array(value) -> Array:
	var output: Array = []
	if not value is Array:
		return output
	for item in value:
		var text := str(item).strip_edges()
		if text != "" and not output.has(text):
			output.append(text)
	return output

func _number_array(value) -> Array:
	var output: Array = []
	if not value is Array:
		return output
	for item in value:
		if is_finite(float(item)):
			output.append(float(item))
	return output

func _failure(code: String, path: String, message: String) -> Dictionary:
	return {"ok": false, "errors": [_issue(code, path, message)], "warnings": []}

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
