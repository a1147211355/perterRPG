@tool
extends RefCounted

## Executes only declarative, whitelisted layout operations. The returned plan
## is not saved automatically; a caller must explicitly confirm it.

const SCHEMA_SCRIPT := preload("res://addons/mmorpg_world_editor/rules/world_design_schema.gd")
const GAMEPLAY_SCRIPT := preload("res://addons/mmorpg_world_editor/gameplay/gameplay_layer.gd")
const DEFAULT_SEED: int = 20260730

func preview(rule_set: Dictionary, context: Dictionary = {}) -> Dictionary:
	var validation: Dictionary = SCHEMA_SCRIPT.new().validate_rule_set(rule_set)
	if not bool(validation.get("ok", false)):
		return {"ok": false, "status": "rejected", "errors": validation.get("errors", []), "warnings": validation.get("warnings", [])}
	var source: Dictionary = validation.get("data", rule_set)
	var reference_result := _validate_references(source, context)
	if not bool(reference_result.get("ok", false)):
		return {"ok": false, "status": "rejected", "errors": reference_result.get("errors", []), "warnings": validation.get("warnings", [])}
	var seed_value := int(source.get("seed", DEFAULT_SEED))
	if seed_value == 0:
		seed_value = DEFAULT_SEED
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var objects: Array = []
	var gameplay_records: Array = []
	var warnings: Array[Dictionary] = []
	var operations: Array = source.get("operations", []) if source.get("operations", []) is Array else []
	for operation_index in operations.size():
		var operation: Dictionary = operations[operation_index]
		var op := str(operation.get("op", ""))
		match op:
			"emit_prefab", "emit_asset":
				_emit_linear_operation(operation, operation_index, op, objects)
			"grid":
				_emit_grid_operation(operation, operation_index, objects)
			"scatter":
				var scatter_result := _emit_scatter_operation(operation, operation_index, rng, objects)
				warnings.append_array(scatter_result.get("warnings", []))
			"emit_gameplay":
				var gameplay_result := _emit_gameplay_operation(operation, operation_index, gameplay_records)
				if not bool(gameplay_result.get("ok", false)):
					return {"ok": false, "status": "rejected", "errors": gameplay_result.get("errors", []), "warnings": warnings}
		var limit := int(source.get("max_generated_records", 10000))
		if objects.size() + gameplay_records.size() > limit:
			return {"ok": false, "status": "rejected", "errors": [_issue("RULE_OUTPUT_TOO_LARGE", "operations", "规则输出超过 max_generated_records。")], "warnings": warnings}
	var gameplay_validation := GAMEPLAY_SCRIPT.new().build_layer(gameplay_records, context.get("available_prefab_ids", []), context.get("available_object_ids", []))
	if not bool(gameplay_validation.get("ok", false)):
		return {"ok": false, "status": "rejected", "errors": gameplay_validation.get("errors", []), "warnings": warnings}
	return {
		"ok": true,
		"status": "preview",
		"rule_set_id": str(source.get("rule_set_id", "")),
		"seed": seed_value,
		"terrain": source.get("terrain", {}) if source.get("terrain", {}) is Dictionary else {},
		"zones": source.get("zones", []) if source.get("zones", []) is Array else [],
		"objects": objects,
		"gameplay": gameplay_validation.get("records", []),
		"constraints": source.get("constraints", {}) if source.get("constraints", {}) is Dictionary else {},
		"warnings": warnings,
		"committed": false
	}

func preview_ai_design(design: Dictionary, context: Dictionary = {}) -> Dictionary:
	var validation: Dictionary = SCHEMA_SCRIPT.new().validate_ai_design(design)
	if not bool(validation.get("ok", false)):
		return {"ok": false, "status": "rejected", "errors": validation.get("errors", []), "warnings": validation.get("warnings", [])}
	var source: Dictionary = validation["data"]
	var errors: Array[Dictionary] = []
	var objects: Array = []
	for index in source["prefab_placements"].size():
		var placement: Dictionary = source["prefab_placements"][index]
		var prefab_id := str(placement.get("prefab_id", "")).strip_edges()
		if not _reference_available(prefab_id, context.get("available_prefab_ids", []), context.has("available_prefab_ids")):
			errors.append(_issue("AI_DESIGN_PREFAB_REFERENCE_MISSING", "prefab_placements[%d].prefab_id" % index, "未注册的 prefab_id：%s。" % prefab_id))
			continue
		objects.append(_prefab_object(placement, "ai.prefab.%04d" % index, index))
	for index in source["asset_placements"].size():
		var placement: Dictionary = source["asset_placements"][index]
		var asset_ref := str(placement.get("asset_id", placement.get("asset_path", ""))).strip_edges()
		if not _reference_available(asset_ref, context.get("available_asset_ids", []), context.has("available_asset_ids")):
			errors.append(_issue("AI_DESIGN_ASSET_REFERENCE_MISSING", "asset_placements[%d]" % index, "未注册的资产引用：%s。" % asset_ref))
			continue
		objects.append(_asset_object(placement, "ai.asset.%04d" % index, index))
	var gameplay_validation := GAMEPLAY_SCRIPT.new().build_layer(source["gameplay"], context.get("available_prefab_ids", []), context.get("available_object_ids", []))
	errors.append_array(gameplay_validation.get("errors", []))
	if not errors.is_empty():
		return {"ok": false, "status": "rejected", "errors": errors, "warnings": validation.get("warnings", [])}
	return {
		"ok": true,
		"status": "preview",
		"design_id": str(source.get("design_id", "")),
		"map_id": str(source.get("map_id", "")),
		"seed": int(source.get("seed", DEFAULT_SEED)),
		"terrain": source.get("terrain", {}),
		"zones": source.get("zones", []),
		"objects": objects,
		"gameplay": gameplay_validation.get("records", []),
		"constraints": source.get("constraints", {}),
		"warnings": validation.get("warnings", []),
		"committed": false
	}

func commit_preview(preview_plan: Dictionary, user_confirmed: bool) -> Dictionary:
	if not bool(preview_plan.get("ok", false)) or str(preview_plan.get("status", "")) != "preview":
		return {"ok": false, "committed": false, "errors": [_issue("WORLD_DESIGN_PREVIEW_INVALID", "preview", "只有有效 preview plan 可以提交。")]}
	if not user_confirmed:
		return {"ok": false, "committed": false, "status": "awaiting_confirmation", "errors": [_issue("WORLD_DESIGN_CONFIRMATION_REQUIRED", "confirmation", "提交正式地图前需要用户确认。", "warning")]}
	return {
		"ok": true,
		"committed": true,
		"status": "confirmed",
		"formal_map_write": false,
		"plan": preview_plan.duplicate(true)
	}

func _emit_linear_operation(operation: Dictionary, operation_index: int, op: String, objects: Array) -> void:
	var count := int(operation.get("count", 1))
	var template_value = operation.get("template", {})
	var template: Dictionary = template_value if template_value is Dictionary else {}
	var base := _array3(operation.get("position", [0.0, 0.0, 0.0]))
	var step := _array3(operation.get("step", [0.0, 0.0, 0.0]))
	for index in count:
		var position := [base[0] + step[0] * index, base[1] + step[1] * index, base[2] + step[2] * index]
		var id_prefix := str(operation.get("id_prefix", op))
		objects.append(_template_object(template, position, "%s.%04d" % [id_prefix, index], op, index))

func _emit_grid_operation(operation: Dictionary, operation_index: int, objects: Array) -> void:
	var rows := int(operation.get("rows", 1))
	var columns := int(operation.get("columns", 1))
	var spacing := _array3(operation.get("spacing", [4.0, 0.0, 4.0]))
	var origin := _array3(operation.get("origin", [0.0, 0.0, 0.0]))
	var template_value = operation.get("template", {})
	var template: Dictionary = template_value if template_value is Dictionary else {}
	var id_prefix := str(operation.get("id_prefix", "grid"))
	for row in rows:
		for column in columns:
			var index := row * columns + column
			var position := [origin[0] + column * spacing[0], origin[1] + row * spacing[1], origin[2] + row * spacing[2]]
			position[2] = origin[2] + row * spacing[2]
			objects.append(_template_object(template, position, "%s.%04d" % [id_prefix, index], "grid", index))

func _emit_scatter_operation(operation: Dictionary, operation_index: int, rng: RandomNumberGenerator, objects: Array) -> Dictionary:
	var warnings: Array[Dictionary] = []
	var bounds: Array = operation.get("bounds", []) if operation.get("bounds", []) is Array else []
	if bounds.size() < 4:
		return {"warnings": [_issue("RULE_SCATTER_BOUNDS_INVALID", "operations[%d].bounds" % operation_index, "scatter bounds 需要 [min_x,min_z,max_x,max_z]。", "warning")]}
	var count := int(operation.get("count", 0))
	var min_distance := maxf(float(operation.get("min_distance_m", 0.0)), 0.0)
	var points: Array[Vector2] = []
	var template_value = operation.get("template", {})
	var template: Dictionary = template_value if template_value is Dictionary else {}
	var id_prefix := str(operation.get("id_prefix", "scatter"))
	var attempts := max(64, count * 12)
	for attempt in attempts:
		if points.size() >= count:
			break
		var candidate := Vector2(rng.randf_range(float(bounds[0]), float(bounds[2])), rng.randf_range(float(bounds[1]), float(bounds[3])))
		if _distance_to_points(candidate, points) < min_distance:
			continue
		points.append(candidate)
		objects.append(_template_object(template, [candidate.x, float(operation.get("height_m", 0.0)), candidate.y], "%s.%04d" % [id_prefix, points.size() - 1], "scatter", points.size() - 1))
	if points.size() < count:
		warnings.append(_issue("RULE_SCATTER_UNDERFILLED", "operations[%d]" % operation_index, "scatter 实际生成 %d/%d。" % [points.size(), count], "warning"))
	return {"warnings": warnings}

func _emit_gameplay_operation(operation: Dictionary, operation_index: int, gameplay_records: Array) -> Dictionary:
	var records_value = operation.get("records", [])
	if records_value is Array and not records_value.is_empty():
		for record in records_value:
			if record is Dictionary:
				gameplay_records.append(record.duplicate(true))
		return {"ok": true, "errors": []}
	var template_value = operation.get("template", {})
	if not template_value is Dictionary:
		return {"ok": false, "errors": [_issue("RULE_GAMEPLAY_TEMPLATE_INVALID", "operations[%d].template" % operation_index, "emit_gameplay 必须包含 template 或 records。")]} 
	var template: Dictionary = template_value
	var count := int(operation.get("count", 1))
	var base := _array3(operation.get("position", [0.0, 0.0, 0.0]))
	var step := _array3(operation.get("step", [0.0, 0.0, 0.0]))
	var id_prefix := str(operation.get("id_prefix", "gameplay"))
	for index in count:
		var record: Dictionary = template.duplicate(true)
		record["gameplay_id"] = "%s.%04d" % [id_prefix, index]
		record["position"] = [base[0] + step[0] * index, base[1] + step[1] * index, base[2] + step[2] * index]
		if str(record.get("chunk_key", "")).strip_edges() == "":
			record["chunk_key"] = _chunk_key_from_position(record["position"])
		gameplay_records.append(record)
	return {"ok": true, "errors": []}

func _template_object(template: Dictionary, position: Array, object_id: String, operation: String, index: int) -> Dictionary:
	var kind := str(template.get("kind", "asset"))
	var transform_value = template.get("transform", {})
	var transform: Dictionary = transform_value if transform_value is Dictionary else {}
	var output := template.duplicate(true)
	output["object_id"] = object_id
	output["kind"] = kind
	output["transform"] = {
		"position": position,
		"rotation": _array3(transform.get("rotation", [0.0, 0.0, 0.0])),
		"scale": _array3(transform.get("scale", [1.0, 1.0, 1.0]))
	}
	output["chunk_key"] = str(output.get("chunk_key", _chunk_key_from_position(position)))
	output["generation"] = {"operation": operation, "index": index}
	if kind == "prefab":
		output["prefab_id"] = str(template.get("prefab_id", ""))
	else:
		output["asset_id"] = str(template.get("asset_id", ""))
		output["asset_path"] = str(template.get("asset_path", ""))
	return output

func _prefab_object(placement: Dictionary, object_id: String, index: int) -> Dictionary:
	return {
		"object_id": object_id,
		"kind": "prefab",
		"prefab_id": str(placement.get("prefab_id", "")),
		"chunk_key": str(placement.get("chunk_key", _chunk_key_from_position(_array3(placement.get("position", [0.0, 0.0, 0.0]))))),
		"transform": {
			"position": _array3(placement.get("position", [0.0, 0.0, 0.0])),
			"rotation": _array3(placement.get("rotation", [0.0, 0.0, 0.0])),
			"scale": _array3(placement.get("scale", [1.0, 1.0, 1.0]))
		},
		"overrides": placement.get("overrides", {}) if placement.get("overrides", {}) is Dictionary else {},
		"generation": {"source": "ai_design", "index": index}
	}

func _asset_object(placement: Dictionary, object_id: String, index: int) -> Dictionary:
	var position := _array3(placement.get("position", [0.0, 0.0, 0.0]))
	return {
		"object_id": object_id,
		"kind": "asset",
		"asset_id": str(placement.get("asset_id", "")),
		"asset_path": str(placement.get("asset_path", "")),
		"chunk_key": str(placement.get("chunk_key", _chunk_key_from_position(position))),
		"transform": {
			"position": position,
			"rotation": _array3(placement.get("rotation", [0.0, 0.0, 0.0])),
			"scale": _array3(placement.get("scale", [1.0, 1.0, 1.0]))
		},
		"generation": {"source": "ai_design", "index": index}
	}

func _validate_references(rule_set: Dictionary, context: Dictionary) -> Dictionary:
	var errors: Array[Dictionary] = []
	var prefab_ids: Array = context.get("available_prefab_ids", []) if context.get("available_prefab_ids", []) is Array else []
	var asset_ids: Array = context.get("available_asset_ids", []) if context.get("available_asset_ids", []) is Array else []
	var enforce_prefab := context.has("available_prefab_ids")
	var enforce_asset := context.has("available_asset_ids")
	var operations: Array = rule_set.get("operations", []) if rule_set.get("operations", []) is Array else []
	for index in operations.size():
		var operation: Dictionary = operations[index]
		var template_value = operation.get("template", {})
		if not template_value is Dictionary:
			continue
		var template: Dictionary = template_value
		var op := str(operation.get("op", ""))
		if op in ["emit_prefab", "grid", "scatter"] and str(template.get("prefab_id", "")).strip_edges() != "":
			var prefab_id := str(template.get("prefab_id", ""))
			if not _reference_available(prefab_id, prefab_ids, enforce_prefab):
				errors.append(_issue("RULE_PREFAB_REFERENCE_MISSING", "operations[%d].template.prefab_id" % index, "未注册的 prefab_id：%s。" % prefab_id))
		if op in ["emit_asset", "grid", "scatter"] and str(template.get("asset_id", template.get("asset_path", ""))).strip_edges() != "":
			var asset_id := str(template.get("asset_id", template.get("asset_path", "")))
			if not _reference_available(asset_id, asset_ids, enforce_asset):
				errors.append(_issue("RULE_ASSET_REFERENCE_MISSING", "operations[%d].template" % index, "未注册的资产引用：%s。" % asset_id))
	return {"ok": errors.is_empty(), "errors": errors}

func _reference_available(value: String, available: Array, enforce: bool = false) -> bool:
	return not enforce or available.has(value)

func _distance_to_points(point: Vector2, points: Array) -> float:
	var closest := INF
	for value in points:
		var other: Vector2 = value if value is Vector2 else Vector2.ZERO
		closest = minf(closest, point.distance_to(other))
	return closest

func _array3(value) -> Array:
	if value is Vector3:
		return [value.x, value.y, value.z]
	if value is Array and value.size() >= 3:
		return [float(value[0]), float(value[1]), float(value[2])]
	return [0.0, 0.0, 0.0]

func _chunk_key_from_position(position: Array) -> String:
	var x := floori((float(position[0]) + 128.0) / 256.0)
	var z := floori((float(position[2]) + 128.0) / 256.0)
	return "Chunk_%d_%d" % [x, z]

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
