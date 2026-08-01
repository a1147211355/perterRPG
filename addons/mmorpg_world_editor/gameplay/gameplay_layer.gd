@tool
extends RefCounted

## Shared data contract for map logic points and regions. Runtime systems can
## consume these records without loading the EditorPlugin.

const POINT_KINDS := ["npc_spawn", "interaction_point", "teleport_point"]
const REGION_KINDS := ["monster_spawn_area", "trigger_area", "navigation_area", "water_area"]
const ALL_KINDS := ["npc_spawn", "interaction_point", "teleport_point", "monster_spawn_area", "trigger_area", "navigation_area", "water_area"]
const SHAPES := ["box", "circle", "polygon"]

func build_layer(records: Array, prefab_ids: Array = [], object_ids: Array = []) -> Dictionary:
	var normalized_records: Array = []
	var by_id: Dictionary = {}
	var by_kind: Dictionary = {}
	var by_chunk: Dictionary = {}
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	for index in records.size():
		var result: Dictionary = normalize_record(records[index], "gameplay[%d]" % index)
		if not bool(result.get("ok", false)):
			errors.append_array(result.get("errors", []))
			continue
		var record: Dictionary = result["record"]
		var gameplay_id := str(record.get("gameplay_id", ""))
		if by_id.has(gameplay_id):
			errors.append(_issue("GAMEPLAY_ID_DUPLICATE", "gameplay[%d].gameplay_id" % index, "gameplay_id 重复：%s。" % gameplay_id))
			continue
		by_id[gameplay_id] = record
		normalized_records.append(record)
		warnings.append_array(result.get("warnings", []))
		var kind := str(record.get("kind", ""))
		if not by_kind.has(kind):
			by_kind[kind] = []
		var kind_records: Array = by_kind[kind]
		kind_records.append(record)
		by_kind[kind] = kind_records
		var chunk_key := str(record.get("chunk_key", ""))
		if not by_chunk.has(chunk_key):
			by_chunk[chunk_key] = []
		var chunk_records: Array = by_chunk[chunk_key]
		chunk_records.append(record)
		by_chunk[chunk_key] = chunk_records
	var reference_result := validate_references(normalized_records, by_id, prefab_ids, object_ids)
	errors.append_array(reference_result.get("errors", []))
	warnings.append_array(reference_result.get("warnings", []))
	return {
		"ok": errors.is_empty(),
		"records": normalized_records,
		"by_id": by_id,
		"by_kind": by_kind,
		"by_chunk": by_chunk,
		"errors": errors,
		"warnings": warnings
	}

func normalize_record(source, source_path: String = "gameplay") -> Dictionary:
	if not source is Dictionary:
		return _failure("GAMEPLAY_INVALID", source_path, "Gameplay 记录必须是字典。")
	var input: Dictionary = source
	var gameplay_id := str(input.get("gameplay_id", input.get("id", ""))).strip_edges()
	if gameplay_id == "":
		return _failure("GAMEPLAY_ID_MISSING", source_path + ".gameplay_id", "gameplay_id 不能为空。")
	var kind := str(input.get("kind", input.get("type", ""))).strip_edges().to_lower()
	if not ALL_KINDS.has(kind):
		return _failure("GAMEPLAY_KIND_INVALID", source_path + ".kind", "不支持的 Gameplay 类型：%s。" % kind)
	var chunk_key := str(input.get("chunk_key", "")).strip_edges()
	if chunk_key == "":
		return _failure("GAMEPLAY_CHUNK_MISSING", source_path + ".chunk_key", "Gameplay 记录必须包含 chunk_key。")
	var warnings: Array[Dictionary] = []
	var record := {
		"gameplay_id": gameplay_id,
		"kind": kind,
		"chunk_key": chunk_key,
		"tags": _string_array(input.get("tags", [])),
		"properties": input.get("properties", {}) if input.get("properties", {}) is Dictionary else {},
		"prefab_id": str(input.get("prefab_id", "")).strip_edges(),
		"object_id": str(input.get("object_id", "")).strip_edges()
	}
	if POINT_KINDS.has(kind):
		var position := _vector3_array(input.get("position", null))
		if position.is_empty():
			return _failure("GAMEPLAY_POSITION_INVALID", source_path + ".position", "点位 Gameplay 必须包含有限 position。")
		record["shape"] = "point"
		record["position"] = position
		var point_result := _validate_point_kind(kind, input, source_path)
		if not bool(point_result.get("ok", false)):
			return point_result
		record["properties"] = _merge_dictionary(record["properties"], point_result.get("properties", {}))
	else:
		var region_result := _normalize_region(input, source_path)
		if not bool(region_result.get("ok", false)):
			return region_result
		record["shape"] = region_result["shape"]
		record["geometry"] = region_result["geometry"]
		record["properties"] = _merge_dictionary(record["properties"], region_result.get("properties", {}))
		if kind == "navigation_area" and not bool(record["properties"].get("walkable", true)):
			warnings.append(_issue("GAMEPLAY_NAV_NOT_WALKABLE", source_path + ".properties.walkable", "导航区域被标记为不可通行。", "warning"))
	return {"ok": true, "record": record, "warnings": warnings}

func validate_references(records: Array, by_id: Dictionary, prefab_ids: Array = [], object_ids: Array = []) -> Dictionary:
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	for index in records.size():
		var record: Dictionary = records[index]
		var path := "gameplay[%d]" % index
		var prefab_id := str(record.get("prefab_id", ""))
		if prefab_id != "" and not prefab_ids.is_empty() and not prefab_ids.has(prefab_id):
			errors.append(_issue("GAMEPLAY_PREFAB_REFERENCE_MISSING", path + ".prefab_id", "未注册的 prefab_id：%s。" % prefab_id))
		var object_id := str(record.get("object_id", ""))
		if object_id != "" and not object_ids.is_empty() and not object_ids.has(object_id):
			errors.append(_issue("GAMEPLAY_OBJECT_REFERENCE_MISSING", path + ".object_id", "未找到对象：%s。" % object_id))
		var properties: Dictionary = record.get("properties", {}) if record.get("properties", {}) is Dictionary else {}
		if str(record.get("kind", "")) == "teleport_point":
			var target_id := str(properties.get("target_gameplay_id", ""))
			if target_id != "" and not by_id.has(target_id):
				errors.append(_issue("GAMEPLAY_TELEPORT_TARGET_MISSING", path + ".properties.target_gameplay_id", "传送目标不存在：%s。" % target_id))
	return {"ok": errors.is_empty(), "errors": errors, "warnings": warnings}

func make_navigation_link(link_id: String, from_id: String, to_id: String, bidirectional: bool = true) -> Dictionary:
	return {
		"link_id": link_id.strip_edges(),
		"from_gameplay_id": from_id.strip_edges(),
		"to_gameplay_id": to_id.strip_edges(),
		"bidirectional": bidirectional
	}

func _validate_point_kind(kind: String, input: Dictionary, source_path: String) -> Dictionary:
	var properties: Dictionary = {}
	var source_properties = input.get("properties", {})
	if source_properties is Dictionary:
		properties = source_properties.duplicate(true)
	if kind == "npc_spawn" and str(properties.get("npc_id", properties.get("spawn_table_id", ""))).strip_edges() == "":
		return _failure("GAMEPLAY_SPAWN_REFERENCE_MISSING", source_path + ".properties", "NPC 出生点必须包含 npc_id 或 spawn_table_id。")
	if kind == "teleport_point":
		var target_id := str(properties.get("target_gameplay_id", "")).strip_edges()
		var target_map := str(properties.get("target_map_id", "")).strip_edges()
		if target_id == "" and target_map == "":
			return _failure("GAMEPLAY_TELEPORT_TARGET_MISSING", source_path + ".properties", "传送点必须包含目标 Gameplay ID 或目标地图。")
	if kind == "interaction_point" and str(properties.get("interaction_type", "")).strip_edges() == "":
		return _failure("GAMEPLAY_INTERACTION_TYPE_MISSING", source_path + ".properties.interaction_type", "交互点必须包含 interaction_type。")
	return {"ok": true, "properties": properties}

func _normalize_region(input: Dictionary, source_path: String) -> Dictionary:
	var shape := str(input.get("shape", "box")).strip_edges().to_lower()
	if not SHAPES.has(shape):
		return _failure("GAMEPLAY_SHAPE_INVALID", source_path + ".shape", "不支持的区域形状：%s。" % shape)
	var geometry: Dictionary = {}
	if shape == "box":
		var size := _vector3_array(input.get("size", input.get("extents", null)))
		if size.is_empty() or size[0] <= 0.0 or size[1] <= 0.0 or size[2] <= 0.0:
			return _failure("GAMEPLAY_BOX_INVALID", source_path + ".size", "box 区域尺寸必须是三个正数。")
		geometry["size"] = size
		geometry["position"] = _vector3_array(input.get("position", [0.0, 0.0, 0.0]))
	elif shape == "circle":
		var radius := float(input.get("radius", 0.0))
		if not is_finite(radius) or radius <= 0.0:
			return _failure("GAMEPLAY_CIRCLE_INVALID", source_path + ".radius", "circle 区域半径必须为正数。")
		geometry["radius"] = radius
		geometry["position"] = _vector3_array(input.get("position", [0.0, 0.0, 0.0]))
	else:
		var points_value = input.get("points", [])
		if not points_value is Array or points_value.size() < 3:
			return _failure("GAMEPLAY_POLYGON_INVALID", source_path + ".points", "polygon 至少需要三个点。")
		var points: Array = []
		for point in points_value:
			var vector := _vector3_array(point)
			if vector.is_empty():
				return _failure("GAMEPLAY_POLYGON_POINT_INVALID", source_path + ".points", "polygon 点必须是有限三维坐标。")
			points.append(vector)
		geometry["points"] = points
	return {"ok": true, "shape": shape, "geometry": geometry, "properties": {}}

func _merge_dictionary(left, right) -> Dictionary:
	var output: Dictionary = left.duplicate(true) if left is Dictionary else {}
	if right is Dictionary:
		for key in right.keys():
			output[key] = right[key]
	return output

func _vector3_array(value) -> Array:
	if value is Vector3:
		return [value.x, value.y, value.z] if is_finite(value.x) and is_finite(value.y) and is_finite(value.z) else []
	if value is Array and value.size() >= 3:
		var output := [float(value[0]), float(value[1]), float(value[2])]
		return output if is_finite(output[0]) and is_finite(output[1]) and is_finite(output[2]) else []
	return []

func _string_array(value) -> Array:
	var output: Array = []
	if not value is Array:
		return output
	for item in value:
		var text := str(item).strip_edges()
		if text != "" and not output.has(text):
			output.append(text)
	return output

func _failure(code: String, path: String, message: String) -> Dictionary:
	return {"ok": false, "errors": [_issue(code, path, message)], "warnings": []}

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
