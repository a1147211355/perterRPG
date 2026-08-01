@tool
extends RefCounted

## Schema boundary for external map rules and AI-authored world designs.
## Unknown executable content is rejected before any generator operation runs.

const SCHEMA_VERSION: int = 1
const ALLOWED_OPERATIONS := ["emit_prefab", "emit_asset", "grid", "scatter", "emit_gameplay"]
const FORBIDDEN_KEYS := ["script", "gdscript", "expression", "eval", "execute", "command", "shell", "code", "callback"]
const MAX_OPERATIONS: int = 256
const MAX_GENERATED_RECORDS: int = 10000

func validate_rule_set(source) -> Dictionary:
	var base := _validate_root(source, "rule_set")
	if not bool(base.get("ok", false)):
		return base
	var input: Dictionary = source
	var rule_set_id := str(input.get("rule_set_id", input.get("id", ""))).strip_edges()
	if rule_set_id == "":
		return _failure("RULE_SET_ID_MISSING", "rule_set_id", "rule_set_id 不能为空。")
	var operations_value = input.get("operations", [])
	if not operations_value is Array:
		return _failure("RULE_OPERATIONS_INVALID", "operations", "operations 必须是数组。")
	if operations_value.size() > MAX_OPERATIONS:
		return _failure("RULE_OPERATIONS_TOO_MANY", "operations", "规则操作超过上限 %d。" % MAX_OPERATIONS)
	var errors: Array[Dictionary] = []
	for index in operations_value.size():
		var operation = operations_value[index]
		var path := "operations[%d]" % index
		if not operation is Dictionary:
			errors.append(_issue("RULE_OPERATION_INVALID", path, "规则操作必须是对象。"))
			continue
		var operation_data: Dictionary = operation
		var op := str(operation_data.get("op", "")).strip_edges().to_lower()
		if not ALLOWED_OPERATIONS.has(op):
			errors.append(_issue("RULE_OPERATION_NOT_ALLOWED", path + ".op", "不允许的规则操作：%s。" % op))
		var count := int(operation_data.get("count", 1))
		if count < 0 or count > MAX_GENERATED_RECORDS:
			errors.append(_issue("RULE_COUNT_INVALID", path + ".count", "生成数量必须在 0 到 %d 之间。" % MAX_GENERATED_RECORDS))
		if op == "grid":
			var rows := int(operation_data.get("rows", 0))
			var columns := int(operation_data.get("columns", 0))
			if rows <= 0 or columns <= 0 or rows * columns > MAX_GENERATED_RECORDS:
				errors.append(_issue("RULE_GRID_INVALID", path, "grid 行列必须为正数且总量不能超过上限。"))
		if op == "scatter" and not operation_data.get("bounds", []) is Array:
			errors.append(_issue("RULE_SCATTER_BOUNDS_INVALID", path + ".bounds", "scatter 必须包含 bounds 数组。"))
	return _result(errors, [], input.duplicate(true))

func validate_ai_design(source) -> Dictionary:
	var base := _validate_root(source, "ai_design")
	if not bool(base.get("ok", false)):
		return base
	var input: Dictionary = source
	var design_id := str(input.get("design_id", input.get("id", ""))).strip_edges()
	var map_id := str(input.get("map_id", "")).strip_edges()
	if design_id == "":
		return _failure("AI_DESIGN_ID_MISSING", "design_id", "AI 设计必须包含 design_id。")
	if map_id == "":
		return _failure("AI_DESIGN_MAP_ID_MISSING", "map_id", "AI 设计必须包含 map_id。")
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	var seed_value := int(input.get("seed", 0))
	if seed_value == 0:
		warnings.append(_issue("AI_DESIGN_SEED_DEFAULTED", "seed", "未提供非零 seed，执行器会使用稳定默认值。", "warning"))
	_validate_array_of_ids(input.get("zones", []), "zones", errors)
	_validate_prefab_placements(input.get("prefab_placements", []), "prefab_placements", errors)
	_validate_asset_placements(input.get("asset_placements", []), "asset_placements", errors)
	var gameplay_value = input.get("gameplay", [])
	if not gameplay_value is Array:
		errors.append(_issue("AI_DESIGN_GAMEPLAY_INVALID", "gameplay", "gameplay 必须是数组。"))
	else:
		if gameplay_value.size() > MAX_GENERATED_RECORDS:
			errors.append(_issue("AI_DESIGN_GAMEPLAY_TOO_MANY", "gameplay", "gameplay 记录超过上限。"))
		for index in gameplay_value.size():
			if not gameplay_value[index] is Dictionary:
				errors.append(_issue("AI_DESIGN_GAMEPLAY_RECORD_INVALID", "gameplay[%d]" % index, "gameplay 记录必须是对象。"))
	var terrain_value = input.get("terrain", {})
	if not terrain_value is Dictionary:
		errors.append(_issue("AI_DESIGN_TERRAIN_INVALID", "terrain", "terrain 必须是对象。"))
	var constraints_value = input.get("constraints", {})
	if not constraints_value is Dictionary:
		errors.append(_issue("AI_DESIGN_CONSTRAINTS_INVALID", "constraints", "constraints 必须是对象。"))
	return _result(errors, warnings, {
		"design_id": design_id,
		"map_id": map_id,
		"version": int(input.get("version", SCHEMA_VERSION)),
		"seed": seed_value if seed_value != 0 else 20260730,
		"terrain": terrain_value if terrain_value is Dictionary else {},
		"zones": input.get("zones", []) if input.get("zones", []) is Array else [],
		"prefab_placements": input.get("prefab_placements", []) if input.get("prefab_placements", []) is Array else [],
		"asset_placements": input.get("asset_placements", []) if input.get("asset_placements", []) is Array else [],
		"gameplay": gameplay_value if gameplay_value is Array else [],
		"constraints": constraints_value if constraints_value is Dictionary else {},
		"metadata": input.get("metadata", {}) if input.get("metadata", {}) is Dictionary else {}
	})

func load_json_file(path: String) -> Dictionary:
	var normalized_path := path.strip_edges()
	if normalized_path == "":
		return _failure("JSON_PATH_MISSING", "path", "JSON 路径不能为空。")
	var file := FileAccess.open(normalized_path, FileAccess.READ)
	if file == null:
		return _failure("JSON_READ_FAILED", "path", "无法读取 JSON：%s。" % normalized_path)
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return _failure("JSON_ROOT_INVALID", "root", "JSON 根节点必须是对象。")
	return validate_rule_set(parsed)

func load_ai_design_file(path: String) -> Dictionary:
	var normalized_path := path.strip_edges()
	if normalized_path == "":
		return _failure("JSON_PATH_MISSING", "path", "JSON 路径不能为空。")
	var file := FileAccess.open(normalized_path, FileAccess.READ)
	if file == null:
		return _failure("JSON_READ_FAILED", "path", "无法读取 JSON：%s。" % normalized_path)
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return _failure("JSON_ROOT_INVALID", "root", "JSON 根节点必须是对象。")
	return validate_ai_design(parsed)

func _validate_root(source, source_path: String) -> Dictionary:
	if not source is Dictionary:
		return _failure("WORLD_DESIGN_ROOT_INVALID", source_path, "设计数据根节点必须是对象。")
	var errors: Array[Dictionary] = []
	_scan_forbidden(source, source_path, errors)
	return _result(errors, [], source)

func _scan_forbidden(value, path: String, errors: Array[Dictionary]) -> void:
	if value is Dictionary:
		var dictionary: Dictionary = value
		for key in dictionary.keys():
			var key_text := str(key).to_lower()
			if FORBIDDEN_KEYS.has(key_text):
				errors.append(_issue("WORLD_DESIGN_EXECUTABLE_FIELD", path + "." + str(key), "设计数据不能包含可执行字段。"))
			_scan_forbidden(dictionary[key], path + "." + str(key), errors)
	elif value is Array:
		var values: Array = value
		for index in values.size():
			_scan_forbidden(values[index], "%s[%d]" % [path, index], errors)
	elif value is String:
		var text := str(value).to_lower()
		if text.ends_with(".gd") or text.contains("javascript:") or text.contains("powershell"):
			errors.append(_issue("WORLD_DESIGN_EXECUTABLE_VALUE", path, "设计数据不能引用脚本或命令。"))

func _validate_array_of_ids(value, path: String, errors: Array[Dictionary]) -> void:
	if not value is Array:
		errors.append(_issue("AI_DESIGN_ARRAY_INVALID", path, "必须是数组。"))
		return
	var ids: Dictionary = {}
	for index in value.size():
		var item = value[index]
		if not item is Dictionary:
			errors.append(_issue("AI_DESIGN_RECORD_INVALID", "%s[%d]" % [path, index], "记录必须是对象。"))
			continue
		var record: Dictionary = item
		var record_id := str(record.get("zone_id", record.get("id", ""))).strip_edges()
		if record_id == "" or ids.has(record_id):
			errors.append(_issue("AI_DESIGN_ID_INVALID", "%s[%d].id" % [path, index], "区域 ID 不能为空且不能重复。"))
		else:
			ids[record_id] = true

func _validate_prefab_placements(value, path: String, errors: Array[Dictionary]) -> void:
	if not value is Array:
		errors.append(_issue("AI_DESIGN_ARRAY_INVALID", path, "必须是数组。"))
		return
	for index in value.size():
		if not value[index] is Dictionary:
			errors.append(_issue("AI_DESIGN_RECORD_INVALID", "%s[%d]" % [path, index], "Prefab placement 必须是对象。"))
			continue
		var record: Dictionary = value[index]
		if str(record.get("prefab_id", "")).strip_edges() == "":
			errors.append(_issue("AI_DESIGN_PREFAB_ID_MISSING", "%s[%d].prefab_id" % [path, index], "Prefab placement 必须包含 prefab_id。"))
		if not _is_vector(record.get("position", null)):
			errors.append(_issue("AI_DESIGN_POSITION_INVALID", "%s[%d].position" % [path, index], "Prefab placement position 必须是三维坐标。"))

func _validate_asset_placements(value, path: String, errors: Array[Dictionary]) -> void:
	if not value is Array:
		errors.append(_issue("AI_DESIGN_ARRAY_INVALID", path, "必须是数组。"))
		return
	for index in value.size():
		if not value[index] is Dictionary:
			errors.append(_issue("AI_DESIGN_RECORD_INVALID", "%s[%d]" % [path, index], "Asset placement 必须是对象。"))
			continue
		var record: Dictionary = value[index]
		if str(record.get("asset_id", record.get("asset_path", ""))).strip_edges() == "":
			errors.append(_issue("AI_DESIGN_ASSET_ID_MISSING", "%s[%d]" % [path, index], "Asset placement 必须包含 asset_id 或 asset_path。"))
		if not _is_vector(record.get("position", null)):
			errors.append(_issue("AI_DESIGN_POSITION_INVALID", "%s[%d].position" % [path, index], "Asset placement position 必须是三维坐标。"))

func _is_vector(value) -> bool:
	if value is Vector3:
		return is_finite(value.x) and is_finite(value.y) and is_finite(value.z)
	return value is Array and value.size() >= 3 and is_finite(float(value[0])) and is_finite(float(value[1])) and is_finite(float(value[2]))

func _result(errors: Array[Dictionary], warnings: Array[Dictionary], normalized) -> Dictionary:
	return {"ok": errors.is_empty(), "errors": errors, "warnings": warnings, "data": normalized}

func _failure(code: String, path: String, message: String) -> Dictionary:
	return _result([_issue(code, path, message)], [], {})

func _issue(code: String, path: String, message: String, severity: String = "error") -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": severity}
