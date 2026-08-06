@tool
extends RefCounted

## Normalizes per-asset Game Asset metadata into the existing Registry contract.
##
## The registry is intentionally data-only.  Asset Catalog Builder owns index
## generation; this class remains the single normalization and lookup boundary
## used by editor, generator, validator and runtime code.

const MAX_CONNECTORS: int = 64
const DEFAULT_DIMENSIONS := [1.0, 1.0, 1.0]
const DEFAULT_STATUSES := ["unregistered", "validation", "confirmed", "deprecated", "blocked"]

func build_registry(records: Array, options: Dictionary = {}) -> Dictionary:
	var normalized_records: Array[Dictionary] = []
	var by_id: Dictionary = {}
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	var require_stable_id := bool(options.get("require_stable_id", false))
	for index in records.size():
		var result: Dictionary = normalize_record(records[index], "records[%d]" % index)
		if not bool(result.get("ok", false)):
			errors.append_array(result.get("errors", []))
			continue
		var normalized: Dictionary = result["record"]
		warnings.append_array(result.get("warnings", []))
		var asset_id := str(normalized.get("asset_id", ""))
		if require_stable_id and _is_provisional_id(asset_id):
			errors.append(_issue("ASSET_STABLE_ID_REQUIRED", "records[%d].asset_id" % index, "Formal catalog records cannot use a raw path-hash asset ID: %s." % asset_id))
			continue
		if by_id.has(asset_id):
			errors.append(_issue("ASSET_ID_DUPLICATE", "records[%d].asset_id" % index, "Duplicate asset_id: %s." % asset_id))
			continue
		by_id[asset_id] = normalized
		normalized_records.append(normalized)
	normalized_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("asset_id", "")) < str(b.get("asset_id", ""))
	)
	return {
		"ok": errors.is_empty(),
		"records": normalized_records,
		"by_id": by_id,
		"errors": errors,
		"warnings": warnings
	}

func normalize_record(source, source_path: String = "record") -> Dictionary:
	if not source is Dictionary:
		return _failure("ASSET_RECORD_INVALID", source_path, "Asset record must be a dictionary.")
	var input: Dictionary = source
	var world_editor_value = input.get("world_editor", {})
	var world_editor: Dictionary = world_editor_value if world_editor_value is Dictionary else {}
	var asset_id := str(input.get("asset_id", world_editor.get("asset_id", ""))).strip_edges()
	if asset_id == "":
		return _failure("ASSET_ID_MISSING", source_path + ".asset_id", "asset_id cannot be empty.")

	var collision_value = input.get("collision", {})
	var collision: Dictionary = collision_value if collision_value is Dictionary else {}
	var legacy_asset_path := str(input.get("path", input.get("export_file", input.get("runtime_glb", "")))).strip_edges()
	var runtime_scene_path := str(input.get("runtime_scene_path", collision.get("scene_path", ""))).strip_edges()
	if runtime_scene_path == "":
		runtime_scene_path = legacy_asset_path
	var source_path_value := str(input.get("source_path", input.get("source_file", ""))).strip_edges()
	if source_path_value == "":
		source_path_value = str(input.get("source", "")).strip_edges()
	if source_path_value == "" and legacy_asset_path != runtime_scene_path:
		source_path_value = legacy_asset_path
	if runtime_scene_path == "" and source_path_value == "":
		return _failure("ASSET_PATH_MISSING", source_path + ".runtime_scene_path", "A runtime scene or source path is required.")

	var kind := _normalize_kind(str(input.get("kind", world_editor.get("kind", input.get("type", "")))), runtime_scene_path if runtime_scene_path != "" else source_path_value)
	var source_dimensions := _vector3_array(input.get("source_dimensions_m", input.get("dimensions_m", input.get("approximate_dimensions_m", DEFAULT_DIMENSIONS))), DEFAULT_DIMENSIONS)
	if not _positive_vector(source_dimensions):
		return _failure("ASSET_SOURCE_DIMENSIONS_INVALID", source_path + ".source_dimensions_m", "source_dimensions_m must contain three positive finite numbers.")
	var standard_scale := maxf(float(input.get("standard_scale", input.get("scale", 1.0))), 0.0001)
	var runtime_dimensions := _vector3_array(input.get("runtime_bounds_m", input.get("bounds_m", [])), [])
	if runtime_dimensions.size() < 3 or not _positive_vector(runtime_dimensions):
		runtime_dimensions = [source_dimensions[0] * standard_scale, source_dimensions[1] * standard_scale, source_dimensions[2] * standard_scale]
	if not _positive_vector(runtime_dimensions):
		return _failure("ASSET_RUNTIME_BOUNDS_INVALID", source_path + ".runtime_bounds_m", "runtime_bounds_m must contain three positive finite numbers.")

	var placement_value = world_editor.get("placement", {})
	var placement: Dictionary = placement_value if placement_value is Dictionary else {}
	var allowed_surfaces := _string_array(input.get("allowed_surfaces", world_editor.get("allowed_surfaces", [])))
	if allowed_surfaces.is_empty():
		var default_surface := str(placement.get("surface", "terrain")).strip_edges()
		if default_surface != "":
			allowed_surfaces.append(default_surface)
	var suitable_zones := _string_array(input.get("suitable_zones", world_editor.get("suitable_zones", [])))
	var max_slope_default := 12.0 if kind in ["building", "structure"] else 35.0
	var max_slope := float(input.get("max_slope_deg", placement.get("max_slope_deg", max_slope_default)))
	if not is_finite(max_slope) or max_slope < 0.0 or max_slope > 90.0:
		return _failure("ASSET_SLOPE_RULE_INVALID", source_path + ".max_slope_deg", "max_slope_deg must be between 0 and 90 degrees.")
	var ground_offset := float(input.get("ground_offset_m", placement.get("ground_offset_m", 0.0)))
	var clearance := maxf(float(input.get("clearance_m", placement.get("clearance_m", 0.0))), 0.0)
	var footprint := _footprint_array(input.get("footprint", input.get("footprint_m", [])), runtime_dimensions)
	var pivot := _vector3_array(input.get("pivot", world_editor.get("pivot", [0.0, 0.0, 0.0])), [0.0, 0.0, 0.0])

	var connectors_result := _normalize_connectors(input.get("connectors", world_editor.get("connectors", [])), source_path + ".connectors")
	if not bool(connectors_result.get("ok", false)):
		return {"ok": false, "errors": connectors_result.get("errors", []), "warnings": []}
	var lod_value = input.get("lod", {})
	var lod: Dictionary = lod_value if lod_value is Dictionary else {}
	var material_value = input.get("material_status", {})
	var material_status: Dictionary = material_value if material_value is Dictionary else {}
	var import_value = input.get("import_status", {})
	var import_status: Dictionary = import_value if import_value is Dictionary else {}
	var performance_value = input.get("performance_cost", input.get("cost", {}))
	var performance_cost: Dictionary = performance_value if performance_value is Dictionary else {}
	var cost := {
		"triangle_estimate": int(performance_cost.get("triangle_estimate", input.get("triangle_count", 0))),
		"draw_call_estimate": int(performance_cost.get("draw_call_estimate", input.get("draw_call_count", input.get("mesh_count", 0)))),
		"collision_shape_count": int(performance_cost.get("collision_shape_count", input.get("collision_count", 0)))
	}
	var statuses := DEFAULT_STATUSES
	var status := str(input.get("status", "unregistered")).strip_edges().to_lower()
	var warnings: Array[Dictionary] = []
	if not statuses.has(status):
		warnings.append(_issue("ASSET_STATUS_UNKNOWN", source_path + ".status", "Unknown asset status; treating it as unregistered: %s" % status, "warning"))
		status = "unregistered"
	if not input.has("world_editor") and not input.has("runtime_bounds_m") and not input.has("footprint"):
		warnings.append(_issue("ASSET_METADATA_DEFAULTED", source_path, "Placement semantics were not supplied; compatibility defaults were used.", "warning"))
	var aliases := _string_array(input.get("aliases", []))
	var review_required := bool(input.get("review_required", status == "validation"))
	var deprecated := bool(input.get("deprecated", status == "deprecated"))
	var normalized_path := runtime_scene_path if runtime_scene_path != "" else source_path_value
	var normalized := {
		"schema_version": int(input.get("schema_version", input.get("format_version", 2))),
		"asset_id": asset_id,
		"path": normalized_path,
		"asset_path": normalized_path,
		"name": str(input.get("name", input.get("asset_name", asset_id.get_file().get_basename()))),
		"display_name": str(input.get("display_name", input.get("name", asset_id))),
		"size": str(input.get("size", "")),
		"kind": kind,
		"type": str(input.get("type", kind)),
		"category": str(input.get("category", kind)),
		"editor_category": str(input.get("editor_category", _editor_category(kind))),
		"status": status,
		"review_status": str(input.get("review_status", "pending")),
		"review_required": review_required,
		"source_path": source_path_value,
		"runtime_scene_path": runtime_scene_path,
		"source_dimensions_m": source_dimensions,
		"runtime_bounds_m": runtime_dimensions,
		"dimensions_m": runtime_dimensions,
		"bounds_m": runtime_dimensions,
		"standard_scale": standard_scale,
		"scale": standard_scale,
		"pivot": pivot,
		"ground_offset_m": ground_offset,
		"footprint": footprint,
		"footprint_m": footprint,
		"clearance_m": clearance,
		"allowed_surfaces": allowed_surfaces,
		"suitable_zones": suitable_zones,
		"max_slope_deg": max_slope,
		"placement": {
			"surface": str(allowed_surfaces[0]) if not allowed_surfaces.is_empty() else "terrain",
			"allowed_surfaces": allowed_surfaces,
			"snap": str(placement.get("snap", "ground")),
			"max_slope_deg": max_slope,
			"ground_offset_m": ground_offset,
			"clearance_m": clearance,
			"allow_rotation_y": bool(placement.get("allow_rotation_y", true)),
			"allow_mirror": bool(placement.get("allow_mirror", false)),
			"allow_overlap": bool(placement.get("allow_overlap", false))
		},
		"connectors": connectors_result.get("connectors", []),
		"collision": collision.duplicate(true),
		"lod": _normalize_lod(lod),
		"material_status": material_status.duplicate(true),
		"import_status": import_status.duplicate(true),
		"processor_version": str(input.get("processor_version", "")),
		"content_hash": str(input.get("content_hash", input.get("source_sha256", ""))),
		"tags": _string_array(input.get("tags", [])),
		"performance_cost": performance_cost.duplicate(true),
		"cost": cost,
		"aliases": aliases,
		"deprecated": deprecated,
		"replacement_id": str(input.get("replacement_id", "")),
		"source_metadata_path": str(input.get("source_metadata_path", ""))
	}
	return {"ok": true, "record": normalized, "warnings": warnings}

func _normalize_connectors(value, source_path: String) -> Dictionary:
	if value == null:
		return {"ok": true, "connectors": [], "errors": []}
	if not value is Array:
		return _failure("ASSET_CONNECTORS_INVALID", source_path, "connectors must be an array.")
	if value.size() > MAX_CONNECTORS:
		return _failure("ASSET_CONNECTORS_TOO_MANY", source_path, "Too many connectors; maximum is %d." % MAX_CONNECTORS)
	var output: Array[Dictionary] = []
	var ids: Dictionary = {}
	var errors: Array[Dictionary] = []
	for index in value.size():
		var connector_value = value[index]
		if not connector_value is Dictionary:
			errors.append(_issue("ASSET_CONNECTOR_INVALID", "%s[%d]" % [source_path, index], "Connector must be a dictionary."))
			continue
		var connector: Dictionary = connector_value
		var connector_id := str(connector.get("id", "")).strip_edges()
		if connector_id == "" or ids.has(connector_id):
			errors.append(_issue("ASSET_CONNECTOR_ID_INVALID", "%s[%d].id" % [source_path, index], "Connector IDs must be non-empty and unique."))
			continue
		var position := _vector3_array(connector.get("position", [0.0, 0.0, 0.0]), [0.0, 0.0, 0.0])
		var forward := _vector3_array(connector.get("forward", [0.0, 0.0, 1.0]), [0.0, 0.0, 1.0])
		if not _finite_vector(position) or not _finite_vector(forward) or Vector3(forward[0], forward[1], forward[2]).length() <= 0.0001:
			errors.append(_issue("ASSET_CONNECTOR_VECTOR_INVALID", "%s[%d]" % [source_path, index], "Connector position/forward must be finite and forward must be non-zero."))
			continue
		ids[connector_id] = true
		output.append({
			"id": connector_id,
			"type": str(connector.get("type", "generic")),
			"position": position,
			"forward": forward,
			"tags": _string_array(connector.get("tags", [])),
			"required": bool(connector.get("required", false))
		})
	return {"ok": errors.is_empty(), "connectors": output, "errors": errors}

func _normalize_lod(value: Dictionary) -> Dictionary:
	var paths_value = value.get("paths", {})
	var paths: Dictionary = paths_value if paths_value is Dictionary else {}
	var normalized_paths := {
		"lod0": str(paths.get("lod0", value.get("lod0", ""))),
		"lod1": str(paths.get("lod1", value.get("lod1", ""))),
		"lod2": str(paths.get("lod2", value.get("lod2", "")))
	}
	var distances := _number_array(value.get("distances_m", [0.0, 30.0, 80.0]))
	var ratios_value = value.get("ratios", {})
	var ratios: Dictionary = ratios_value.duplicate(true) if ratios_value is Dictionary else {}
	return {
		"enabled": bool(value.get("enabled", not str(normalized_paths["lod1"]).is_empty() or not str(normalized_paths["lod2"]).is_empty())),
		"paths": normalized_paths,
		"distances_m": distances,
		"ratios": ratios
	}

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

func _editor_category(kind: String) -> String:
	match kind:
		"building", "structure":
			return "Buildings"
		"vegetation":
			return "Trees"
		"npc":
			return "NPC"
		_:
			return "Props"

func _footprint_array(value, runtime_dimensions: Array) -> Array:
	if value is Array and value.size() >= 2 and is_finite(float(value[0])) and is_finite(float(value[1])) and float(value[0]) > 0.0 and float(value[1]) > 0.0:
		return [float(value[0]), float(value[1])]
	return [float(runtime_dimensions[0]), float(runtime_dimensions[2])]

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

func _is_provisional_id(asset_id: String) -> bool:
	return asset_id.to_lower().begins_with("raw.") or asset_id.to_lower().begins_with("path.")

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
