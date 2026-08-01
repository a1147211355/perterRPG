@tool
extends RefCounted

## Normalizes PackedScene-based prefab blueprints without expanding meshes.
## A blueprint is a data contract; runtime/editor adapters decide how to build
## the corresponding Node3D hierarchy.

const MAX_COMPONENT_RECORDS: int = 128
const STRUCTURAL_KINDS := ["building", "structure", "bridge", "facility"]

func build_registry(blueprints: Array) -> Dictionary:
	var records: Array = []
	var by_id: Dictionary = {}
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	for index in blueprints.size():
		var result: Dictionary = normalize_blueprint(blueprints[index], "blueprints[%d]" % index)
		if not bool(result.get("ok", false)):
			errors.append_array(result.get("errors", []))
			continue
		var blueprint: Dictionary = result["blueprint"]
		var prefab_id := str(blueprint.get("prefab_id", ""))
		if by_id.has(prefab_id):
			errors.append(_issue("PREFAB_ID_DUPLICATE", "blueprints[%d].prefab_id" % index, "prefab_id 重复：%s。" % prefab_id))
			continue
		by_id[prefab_id] = blueprint
		records.append(blueprint)
		warnings.append_array(result.get("warnings", []))
	return {
		"ok": errors.is_empty(),
		"records": records,
		"by_id": by_id,
		"errors": errors,
		"warnings": warnings
	}

func normalize_blueprint(source, source_path: String = "blueprint") -> Dictionary:
	if not source is Dictionary:
		return _failure("PREFAB_INVALID", source_path, "Prefab Blueprint 必须是字典。")
	var input: Dictionary = source
	var prefab_id := str(input.get("prefab_id", input.get("id", ""))).strip_edges()
	if prefab_id == "":
		return _failure("PREFAB_ID_MISSING", source_path + ".prefab_id", "prefab_id 不能为空。")
	var scene_path := str(input.get("scene_path", input.get("packed_scene", input.get("path", "")))).strip_edges()
	if scene_path == "":
		return _failure("PREFAB_SCENE_MISSING", source_path + ".scene_path", "Prefab 必须引用根 PackedScene。")
	var kind := str(input.get("kind", "building")).strip_edges().to_lower()
	if kind == "":
		kind = "building"
	var dimensions := _vector3_array(input.get("bounds_m", input.get("dimensions_m", [1.0, 1.0, 1.0])), [1.0, 1.0, 1.0])
	if not _positive_vector(dimensions):
		return _failure("PREFAB_BOUNDS_INVALID", source_path + ".bounds_m", "Prefab bounds 必须是三个正数。")
	var components_value = input.get("components", {})
	var components: Dictionary = components_value if components_value is Dictionary else {}
	var normalized_components_result := _normalize_components(components, source_path + ".components")
	if not bool(normalized_components_result.get("ok", false)):
		return {"ok": false, "errors": normalized_components_result.get("errors", []), "warnings": []}
	var warnings: Array[Dictionary] = []
	if STRUCTURAL_KINDS.has(kind) and normalized_components_result["collision"].is_empty():
		return _failure("PREFAB_COLLISION_MISSING", source_path + ".components.collision", "建筑/结构类 Prefab 必须包含可审计 collision。")
	if normalized_components_result["collision"].is_empty():
		warnings.append(_issue("PREFAB_COLLISION_OPTIONAL", source_path + ".components.collision", "该类型未提供 collision，运行时通行性需要额外验证。", "warning"))
	var connectors := _normalize_id_records(input.get("connectors", []), source_path + ".connectors", "connector")
	if not bool(connectors.get("ok", false)):
		return {"ok": false, "errors": connectors.get("errors", []), "warnings": warnings}
	var required_assets := _string_array(input.get("required_assets", []))
	var blueprint := {
		"prefab_id": prefab_id,
		"version": int(input.get("version", 1)),
		"name": str(input.get("name", prefab_id)),
		"kind": kind,
		"scene_path": scene_path,
		"bounds_m": dimensions,
		"pivot": _vector3_array(input.get("pivot", [0.0, 0.0, 0.0]), [0.0, 0.0, 0.0]),
		"tags": _string_array(input.get("tags", [])),
		"components": normalized_components_result["components"],
		"connectors": connectors.get("records", []),
		"required_assets": required_assets,
		"lod": _normalize_lod(input.get("lod", {})),
		"metadata": input.get("metadata", {}) if input.get("metadata", {}) is Dictionary else {}
	}
	return {"ok": true, "blueprint": blueprint, "warnings": warnings}

func create_instance(prefab_id: String, object_id: String, transform: Dictionary, chunk_key: String, overrides: Dictionary = {}) -> Dictionary:
	var normalized_id := prefab_id.strip_edges()
	var normalized_object_id := object_id.strip_edges()
	if normalized_id == "":
		return _failure("PREFAB_ID_MISSING", "prefab_id", "Prefab 实例必须包含 prefab_id。")
	if normalized_object_id == "":
		return _failure("PREFAB_OBJECT_ID_MISSING", "object_id", "Prefab 实例必须包含 object_id。")
	if chunk_key.strip_edges() == "":
		return _failure("PREFAB_CHUNK_MISSING", "chunk_key", "Prefab 实例必须包含 chunk_key。")
	var normalized_transform := _normalize_transform(transform)
	if not bool(normalized_transform.get("ok", false)):
		return normalized_transform
	return {
		"ok": true,
		"instance": {
			"object_id": normalized_object_id,
			"kind": "prefab",
			"prefab_id": normalized_id,
			"chunk_key": chunk_key.strip_edges(),
			"transform": normalized_transform["transform"],
			"overrides": overrides.duplicate(true),
			"expanded": false
		}
	}

func validate_instance(instance: Dictionary, registry: Dictionary) -> Dictionary:
	var errors: Array[Dictionary] = []
	var prefab_id := str(instance.get("prefab_id", "")).strip_edges()
	if str(instance.get("kind", "")) != "prefab":
		errors.append(_issue("PREFAB_INSTANCE_KIND_INVALID", "kind", "Prefab 实例 kind 必须为 prefab。"))
	if str(instance.get("object_id", "")).strip_edges() == "":
		errors.append(_issue("PREFAB_OBJECT_ID_MISSING", "object_id", "Prefab 实例 object_id 不能为空。"))
	var by_id = registry.get("by_id", {}) if registry.get("by_id", {}) is Dictionary else {}
	if prefab_id == "" or not by_id.has(prefab_id):
		errors.append(_issue("PREFAB_REFERENCE_MISSING", "prefab_id", "未注册的 prefab_id：%s。" % prefab_id))
	var transform_value = instance.get("transform", {})
	if not transform_value is Dictionary:
		errors.append(_issue("PREFAB_TRANSFORM_INVALID", "transform", "Prefab 实例 transform 必须是字典。"))
	else:
		var transform_result := _normalize_transform(transform_value)
		if not bool(transform_result.get("ok", false)):
			errors.append_array(transform_result.get("errors", []))
	return {"ok": errors.is_empty(), "errors": errors}

## Returns component descriptors for preview/runtime adapters. It never loads
## or duplicates a Mesh; scene_path and asset references remain authoritative.
func expand_blueprint(blueprint: Dictionary, overrides: Dictionary = {}) -> Dictionary:
	var components_value = blueprint.get("components", {})
	var components: Dictionary = components_value if components_value is Dictionary else {}
	return {
		"ok": not components.is_empty(),
		"prefab_id": str(blueprint.get("prefab_id", "")),
		"scene_path": str(blueprint.get("scene_path", "")),
		"components": components.duplicate(true),
		"overrides": overrides.duplicate(true),
		"mesh_copy_count": 0
	}

func _normalize_components(source: Dictionary, source_path: String) -> Dictionary:
	var errors: Array[Dictionary] = []
	var normalized: Dictionary = {}
	var model_value = source.get("model", {})
	var model: Dictionary = _normalize_reference(model_value)
	if model.is_empty():
		errors.append(_issue("PREFAB_MODEL_MISSING", source_path + ".model", "Prefab 必须包含模型资产引用。"))
	else:
		normalized["model"] = model
	var collision_value = source.get("collision", [])
	var collision_records := _normalize_component_array(collision_value, source_path + ".collision", "collision")
	if not bool(collision_records.get("ok", false)):
		errors.append_array(collision_records.get("errors", []))
	normalized["collision"] = collision_records.get("records", [])
	var navigation_value = source.get("navigation", {})
	var navigation: Dictionary = navigation_value if navigation_value is Dictionary else {}
	normalized["navigation"] = {
		"enabled": bool(navigation.get("enabled", false)),
		"region_id": str(navigation.get("region_id", "")),
		"cost": float(navigation.get("cost", 1.0))
	}
	for component_name in ["npc_spawn_points", "interaction_points", "decoration_slots", "logic_templates"]:
		var records := _normalize_component_array(source.get(component_name, []), source_path + "." + component_name, component_name)
		if not bool(records.get("ok", false)):
			errors.append_array(records.get("errors", []))
		normalized[component_name] = records.get("records", [])
		if normalized[component_name].size() > MAX_COMPONENT_RECORDS:
			errors.append(_issue("PREFAB_COMPONENTS_TOO_MANY", source_path + "." + component_name, "组件数量超过上限 %d。" % MAX_COMPONENT_RECORDS))
	return {"ok": errors.is_empty(), "components": normalized, "collision": normalized.get("collision", []), "errors": errors}

func _normalize_component_array(value, source_path: String, component_name: String) -> Dictionary:
	if value == null:
		return {"ok": true, "records": [], "errors": []}
	if not value is Array:
		return {"ok": false, "records": [], "errors": [_issue("PREFAB_COMPONENT_INVALID", source_path, "%s 必须是数组。" % component_name)]}
	var records: Array = []
	var ids: Dictionary = {}
	var errors: Array[Dictionary] = []
	for index in value.size():
		var item = value[index]
		if item is String:
			records.append({"id": "%s_%d" % [component_name, index], "path": str(item)})
			continue
		if not item is Dictionary:
			errors.append(_issue("PREFAB_COMPONENT_INVALID", "%s[%d]" % [source_path, index], "组件必须是字典或资源路径。"))
			continue
		var record: Dictionary = item.duplicate(true)
		var record_id := str(record.get("id", "%s_%d" % [component_name, index])).strip_edges()
		if record_id == "" or ids.has(record_id):
			errors.append(_issue("PREFAB_COMPONENT_ID_INVALID", "%s[%d].id" % [source_path, index], "组件 ID 不能为空且不能重复。"))
			continue
		record["id"] = record_id
		ids[record_id] = true
		records.append(record)
	return {"ok": errors.is_empty(), "records": records, "errors": errors}

func _normalize_id_records(value, source_path: String, prefix: String) -> Dictionary:
	return _normalize_component_array(value, source_path, prefix)

func _normalize_reference(value) -> Dictionary:
	if value is String:
		var path := str(value).strip_edges()
		return {"path": path} if path != "" else {}
	if not value is Dictionary:
		return {}
	var reference: Dictionary = value
	var asset_id := str(reference.get("asset_id", "")).strip_edges()
	var path := str(reference.get("path", reference.get("scene_path", ""))).strip_edges()
	if asset_id == "" and path == "":
		return {}
	return {"asset_id": asset_id, "path": path, "material_overrides": reference.get("material_overrides", {}) if reference.get("material_overrides", {}) is Dictionary else {}}

func _normalize_lod(value) -> Dictionary:
	var lod: Dictionary = value if value is Dictionary else {}
	return {
		"lod_assets": _string_array(lod.get("lod_assets", ["", "", ""])),
		"distances_m": _number_array(lod.get("distances_m", [0.0, 80.0, 220.0]))
	}

func _normalize_transform(value: Dictionary) -> Dictionary:
	var output := {
		"position": _vector3_array(value.get("position", [0.0, 0.0, 0.0]), [0.0, 0.0, 0.0]),
		"rotation": _vector3_array(value.get("rotation", [0.0, 0.0, 0.0]), [0.0, 0.0, 0.0]),
		"scale": _vector3_array(value.get("scale", [1.0, 1.0, 1.0]), [1.0, 1.0, 1.0])
	}
	for axis_name in ["position", "rotation", "scale"]:
		var vector: Array = output[axis_name]
		for value_item in vector:
			if not is_finite(float(value_item)):
				return _failure("PREFAB_TRANSFORM_INVALID", "transform." + axis_name, "变换必须是有限数值。")
	if output["scale"][0] == 0.0 or output["scale"][1] == 0.0 or output["scale"][2] == 0.0:
		return _failure("PREFAB_SCALE_INVALID", "transform.scale", "Prefab 实例缩放不能为零。")
	return {"ok": true, "transform": output}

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
