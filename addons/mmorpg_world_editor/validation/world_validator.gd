@tool
extends RefCounted

## Data-level world validation. It intentionally reports what can be proven
## from WorldData and registries; physics, navigation bake and visual QA are
## separate runtime/editor checks.

const ASSET_REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd")
const PREFAB_REGISTRY_SCRIPT := preload("res://addons/mmorpg_world_editor/prefab/prefab_registry.gd")
const GAMEPLAY_SCRIPT := preload("res://addons/mmorpg_world_editor/gameplay/gameplay_layer.gd")

func validate_world(world_data: Dictionary, context: Dictionary = {}) -> Dictionary:
	var errors: Array[Dictionary] = []
	var warnings: Array[Dictionary] = []
	var records: Array[Dictionary] = []
	var chunks: Dictionary = {}
	var asset_registry: Dictionary = _registry_from_context(context, "asset_registry")
	var prefab_registry: Dictionary = _registry_from_context(context, "prefab_registry")
	var object_ids: Array = []
	var duplicate_ids: Dictionary = {}
	for entry in _world_objects(world_data):
		var object: Dictionary = entry["object"]
		var object_id := str(object.get("object_id", "")).strip_edges()
		var chunk_key := str(entry.get("chunk_key", object.get("chunk_key", ""))).strip_edges()
		if object_id == "":
			_add(records, errors, "WORLD_OBJECT_ID_MISSING", "error", "", chunk_key, "对象缺少 object_id。", "为对象生成稳定 object_id。", "objects")
		else:
			if duplicate_ids.has(object_id):
				_add(records, errors, "WORLD_OBJECT_ID_DUPLICATE", "error", object_id, chunk_key, "object_id 重复。", "确保每个对象使用唯一稳定 ID。", "object_id")
			duplicate_ids[object_id] = true
			object_ids.append(object_id)
		if not chunks.has(chunk_key):
			chunks[chunk_key] = {"object_count": 0, "triangles": 0, "draw_calls": 0, "collisions": 0, "vegetation_instances": 0}
		var chunk_cost: Dictionary = chunks[chunk_key]
		chunk_cost["object_count"] = int(chunk_cost.get("object_count", 0)) + 1
		chunks[chunk_key] = chunk_cost
		_validate_object(object, chunk_key, asset_registry, prefab_registry, context, records, errors, warnings)
		_validate_chunk_boundary(object, chunk_key, world_data, records, errors)
		_accumulate_object_cost(object, chunk_cost, asset_registry, prefab_registry)
		chunks[chunk_key] = chunk_cost
	_validate_overlaps(_world_objects(world_data), records, errors, asset_registry)
	_validate_chunk_budgets(chunks, context.get("budgets", {}) if context.get("budgets", {}) is Dictionary else {}, records, errors)
	var gameplay_records := _gameplay_records(world_data, context)
	var gameplay_result := GAMEPLAY_SCRIPT.new().build_layer(gameplay_records, _registry_ids(prefab_registry), object_ids)
	for issue in gameplay_result.get("errors", []):
		if issue is Dictionary:
			_add(records, errors, str(issue.get("code", "GAMEPLAY_INVALID")), "error", "", "", str(issue.get("message", "Gameplay 无效。")), _fix_hint(str(issue.get("code", ""))), str(issue.get("path", "gameplay")))
	for issue in gameplay_result.get("warnings", []):
		if issue is Dictionary:
			_add(records, warnings, str(issue.get("code", "GAMEPLAY_WARNING")), "warning", "", "", str(issue.get("message", "Gameplay 警告。")), _fix_hint(str(issue.get("code", ""))), str(issue.get("path", "gameplay")))
	_validate_navigation_connectivity(gameplay_result.get("records", []), world_data, records, errors)
	_validate_road_graph(_world_objects(world_data), records, errors)
	var report := {
		"format_version": 1,
		"map_id": str(world_data.get("map_id", world_data.get("map_name", ""))),
		"ok": errors.is_empty(),
		"errors": errors,
		"warnings": warnings,
		"records": records,
		"counts": {"errors": errors.size(), "warnings": warnings.size(), "chunks": chunks.size(), "objects": object_ids.size()},
		"chunk_summary": chunks
	}
	return report

func validate_and_save_report(world_data: Dictionary, report_path: String, context: Dictionary = {}) -> Dictionary:
	var report := validate_world(world_data, context)
	var path := report_path.strip_edges()
	if path == "":
		return {"ok": false, "report": report, "errors": [_issue("VALIDATION_REPORT_PATH_MISSING", "report_path", "验证报告路径不能为空。")]}
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "report": report, "errors": [_issue("VALIDATION_REPORT_WRITE_FAILED", "report_path", "无法写入验证报告：%s。" % path)]}
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	return {"ok": true, "report": report, "report_path": path}

func _validate_object(object: Dictionary, chunk_key: String, asset_registry: Dictionary, prefab_registry: Dictionary, context: Dictionary, records: Array[Dictionary], errors: Array[Dictionary], warnings: Array[Dictionary]) -> void:
	var object_id := str(object.get("object_id", ""))
	var kind := str(object.get("kind", "asset"))
	var asset_id := str(object.get("asset_id", "")).strip_edges()
	if kind == "primitive":
		return
	var by_asset: Dictionary = asset_registry.get("by_id", {}) if asset_registry.get("by_id", {}) is Dictionary else {}
	var by_prefab: Dictionary = prefab_registry.get("by_id", {}) if prefab_registry.get("by_id", {}) is Dictionary else {}
	if kind == "prefab":
		var prefab_id := str(object.get("prefab_id", "")).strip_edges()
		if prefab_id == "" or not by_prefab.has(prefab_id):
			_add(records, errors, "PREFAB_INVALID", "error", object_id, chunk_key, "Prefab 引用不存在：%s。" % prefab_id, "注册 Blueprint 或修正 prefab_id。", "prefab_id")
		else:
			var blueprint: Dictionary = by_prefab[prefab_id]
			var components: Dictionary = blueprint.get("components", {}) if blueprint.get("components", {}) is Dictionary else {}
			if str(blueprint.get("kind", "")) in ["building", "structure", "bridge", "facility"] and (not components.has("collision") or (components["collision"] as Array).is_empty()):
				_add(records, errors, "COLLISION_MISSING", "error", object_id, chunk_key, "建筑 Prefab 缺少 collision。", "为 Blueprint 添加可审计 collision 组件。", "prefab_id")
			_validate_required_connectors(blueprint, object, object_id, chunk_key, records, errors)
	else:
		var asset_path := str(object.get("asset_path", "")).strip_edges()
		if asset_id == "" and asset_path == "":
			_add(records, errors, "ASSET_MISSING", "error", object_id, chunk_key, "对象缺少资产 ID 或路径。", "补充 asset_id 或可解析的 asset_path。", "asset_id")
		elif asset_id != "" and not by_asset.is_empty() and not by_asset.has(asset_id):
			_add(records, errors, "ASSET_MISSING", "error", object_id, chunk_key, "资产未注册：%s。" % asset_id, "扫描资源或修正 asset_id。", "asset_id")
		elif asset_path != "" and asset_path.begins_with("res://") and not ResourceLoader.exists(asset_path) and by_asset.is_empty():
			_add(records, warnings, "ASSET_PATH_UNRESOLVED", "warning", object_id, chunk_key, "资产路径当前无法解析：%s。" % asset_path, "确认资源已导入并重新扫描。", "asset_path")
	if by_asset.has(asset_id):
		var registered_asset: Dictionary = by_asset[asset_id]
		if bool(context.get("enforce_asset_gate", false)):
			_validate_asset_gate(registered_asset, object, object_id, chunk_key, records, errors)
		_validate_asset_connector(registered_asset, object, object_id, chunk_key, records, errors)
	var surface_heights: Dictionary = context.get("surface_heights", {}) if context.get("surface_heights", {}) is Dictionary else {}
	if surface_heights.has(object_id):
		var position := _object_position(object)
		var ground_y := float(surface_heights[object_id])
		var tolerance := maxf(float(context.get("ground_tolerance_m", 0.2)), 0.0)
		var offset := float(object.get("ground_offset_m", 0.0))
		var delta := position.y - ground_y - offset
		if delta > tolerance:
			_add(records, errors, "OBJECT_FLOATING", "error", object_id, chunk_key, "对象底部高于地面 %.3fm。" % delta, "执行 ground snap 或修正对象高度。", "transform.position.y")
		elif delta < -tolerance:
			_add(records, errors, "OBJECT_BURIED", "error", object_id, chunk_key, "对象埋入地面 %.3fm。" % absf(delta), "抬高对象或修正地形/地面偏移。", "transform.position.y")

func _validate_asset_gate(asset: Dictionary, object: Dictionary, object_id: String, chunk_key: String, records: Array[Dictionary], errors: Array[Dictionary]) -> void:
	var status := str(asset.get("status", "unregistered"))
	if status not in ["validation", "confirmed"]:
		_add(records, errors, "ASSET_STATUS_BLOCKED", "error", object_id, chunk_key, "Asset status is not usable: %s." % status, "Complete the asset processor/import/visual gate or choose a confirmed asset.", "asset_id")
	var runtime_scene_path := str(asset.get("runtime_scene_path", "")).strip_edges()
	if runtime_scene_path == "":
		_add(records, errors, "RUNTIME_SCENE_MISSING", "error", object_id, chunk_key, "Asset has no runtime_scene_path.", "Register the Game Asset wrapper scene.", "runtime_scene_path")
	var bounds := _vector3(asset.get("runtime_bounds_m", asset.get("bounds_m", [0.0, 0.0, 0.0])))
	if bounds.x <= 0.0 or bounds.y <= 0.0 or bounds.z <= 0.0:
		_add(records, errors, "ASSET_SIZE_INVALID", "error", object_id, chunk_key, "Asset runtime bounds must be positive.", "Re-measure the imported runtime scene.", "runtime_bounds_m")
	var footprint_value = asset.get("footprint", [])
	if not footprint_value is Array or footprint_value.size() < 2 or float(footprint_value[0]) <= 0.0 or float(footprint_value[1]) <= 0.0:
		_add(records, errors, "ASSET_FOOTPRINT_INVALID", "error", object_id, chunk_key, "Asset footprint must contain positive width and depth.", "Set footprint from the measured runtime bounds.", "footprint")
	var collision_value = asset.get("collision", {})
	var collision: Dictionary = collision_value if collision_value is Dictionary else {}
	if not bool(collision.get("enabled", false)) or str(collision.get("scene_path", "")) == "":
		_add(records, errors, "COLLISION_MISSING", "error", object_id, chunk_key, "Asset collision wrapper is missing.", "Run the Asset Processor collision step.", "collision")
	var lod_value = asset.get("lod", {})
	var lod: Dictionary = lod_value if lod_value is Dictionary else {}
	var lod_paths_value = lod.get("paths", {})
	var lod_paths: Dictionary = lod_paths_value if lod_paths_value is Dictionary else {}
	if not bool(lod.get("enabled", false)) or str(lod_paths.get("lod0", "")) == "":
		_add(records, errors, "LOD_MISSING", "error", object_id, chunk_key, "Asset LOD0/LOD metadata is incomplete.", "Run the Asset Processor LOD step.", "lod")
	var material_value = asset.get("material_status", {})
	var material: Dictionary = material_value if material_value is Dictionary else {}
	if not material.is_empty() and not bool(material.get("ok", material.get("resolved", false))):
		_add(records, errors, "MATERIAL_IMPORT_FAILED", "error", object_id, chunk_key, "Asset material import status is not valid.", "Verify Base Color, Normal and Roughness bindings.", "material_status")
	var import_value = asset.get("import_status", {})
	var import_status: Dictionary = import_value if import_value is Dictionary else {}
	if not import_status.is_empty() and not bool(import_status.get("ok", import_status.get("resolved", false))):
		_add(records, errors, "ASSET_IMPORT_FAILED", "error", object_id, chunk_key, "Godot import status is not valid.", "Reimport the Game Asset and verify the PackedScene.", "import_status")

func _validate_asset_connector(asset: Dictionary, object: Dictionary, object_id: String, chunk_key: String, records: Array[Dictionary], errors: Array[Dictionary]) -> void:
	var connectors_value = asset.get("connectors", [])
	if not connectors_value is Array:
		return
	var required_ids: Array = []
	for connector in connectors_value:
		if connector is Dictionary and bool(connector.get("required", false)):
			required_ids.append(str(connector.get("id", "")))
	if required_ids.is_empty():
		return
	var overrides: Dictionary = object.get("overrides", {}) if object.get("overrides", {}) is Dictionary else {}
	var connections_value = overrides.get("connections", [])
	var connections: Array = connections_value if connections_value is Array else []
	for required_id in required_ids:
		var connected := false
		for value in connections:
			if value is Dictionary and str(value.get("connector_id", "")) == required_id:
				connected = true
				break
		if not connected:
			_add(records, errors, "CONNECTOR_UNMATCHED", "error", object_id, chunk_key, "Required asset connector is not matched: %s." % required_id, "Connect the building entrance to a road graph edge.", "overrides.connections")

func _validate_required_connectors(blueprint: Dictionary, object: Dictionary, object_id: String, chunk_key: String, records: Array[Dictionary], errors: Array[Dictionary]) -> void:
	var connectors_value = blueprint.get("connectors", [])
	if not connectors_value is Array:
		return
	var overrides: Dictionary = object.get("overrides", {}) if object.get("overrides", {}) is Dictionary else {}
	var connections_value = overrides.get("connections", [])
	var connections: Array = connections_value if connections_value is Array else []
	for connector in connectors_value:
		if not connector is Dictionary or not bool(connector.get("required", false)):
			continue
		var connector_id := str(connector.get("id", ""))
		var connected := false
		for value in connections:
			if value is Dictionary and str(value.get("connector_id", "")) == connector_id:
				connected = true
				break
		if not connected:
			_add(records, errors, "CONNECTOR_UNMATCHED", "error", object_id, chunk_key, "必需连接点未匹配：%s。" % connector_id, "连接道路/桥梁/入口，或将该连接点标为 optional。", "overrides.connections")

func _validate_chunk_boundary(object: Dictionary, chunk_key: String, world_data: Dictionary, records: Array[Dictionary], errors: Array[Dictionary]) -> void:
	var position := _object_position(object)
	var world_value = world_data.get("world", {})
	var world: Dictionary = world_value if world_value is Dictionary else {}
	var chunk_size := maxf(float(world.get("chunk_size_m", 256.0)), 1.0)
	var expected := "Chunk_%d_%d" % [floori((position.x + chunk_size * 0.5) / chunk_size), floori((position.z + chunk_size * 0.5) / chunk_size)]
	if chunk_key != "" and expected != chunk_key:
		_add(records, errors, "CHUNK_BOUNDARY", "error", str(object.get("object_id", "")), chunk_key, "对象位置属于 %s，但记录在 %s。" % [expected, chunk_key], "重新划分对象到正确 Chunk。", "chunk_key")

func _validate_overlaps(entries: Array, records: Array[Dictionary], errors: Array[Dictionary], asset_registry: Dictionary) -> void:
	var candidates: Array = []
	var by_asset: Dictionary = asset_registry.get("by_id", {}) if asset_registry.get("by_id", {}) is Dictionary else {}
	for entry in entries:
		var object: Dictionary = entry["object"]
		var placement: Dictionary = {}
		var asset_id := str(object.get("asset_id", ""))
		if by_asset.has(asset_id):
			var asset: Dictionary = by_asset[asset_id]
			placement = asset.get("placement", {}) if asset.get("placement", {}) is Dictionary else {}
		var allow_overlap := bool(placement.get("allow_overlap", object.get("allow_overlap", false)))
		if allow_overlap:
			continue
		var dimensions := _vector3(object.get("runtime_bounds_m", object.get("bounds_m", object.get("dimensions", [1.0, 1.0, 1.0]))))
		if by_asset.has(asset_id):
			dimensions = _vector3(by_asset[asset_id].get("runtime_bounds_m", by_asset[asset_id].get("bounds_m", dimensions)), dimensions)
		var position := _object_position(object)
		var footprint = object.get("footprint", by_asset[asset_id].get("footprint", []) if by_asset.has(asset_id) else [])
		var clearance := float(placement.get("clearance_m", by_asset[asset_id].get("clearance_m", 0.0) if by_asset.has(asset_id) else 0.0))
		candidates.append({"object": object, "position": position, "dimensions": dimensions, "footprint": footprint, "clearance": clearance})
	for first_index in candidates.size():
		var first: Dictionary = candidates[first_index]
		var first_rect := _footprint(first["position"], first["dimensions"], float(first["clearance"]), first.get("footprint", []))
		for second_index in range(first_index + 1, candidates.size()):
			var second: Dictionary = candidates[second_index]
			if first["object"] == second["object"]:
				continue
			if first_rect.intersects(_footprint(second["position"], second["dimensions"], float(second["clearance"]), second.get("footprint", []))):
				_add(records, errors, "PLACEMENT_OVERLAP", "error", str(second["object"].get("object_id", "")), str(second["object"].get("chunk_key", "")), "对象占地与 %s 重叠。" % str(first["object"].get("object_id", "")), "移动对象、缩小占地或启用明确的 allow_overlap 规则。", "transform.position")

func _validate_chunk_budgets(chunks: Dictionary, budgets: Dictionary, records: Array[Dictionary], errors: Array[Dictionary]) -> void:
	var max_objects := int(budgets.get("max_objects", 0))
	var max_triangles := int(budgets.get("max_triangles", 0))
	var max_draw_calls := int(budgets.get("max_draw_calls", 0))
	for key in chunks.keys():
		var summary: Dictionary = chunks[key]
		if max_objects > 0 and int(summary.get("object_count", 0)) > max_objects:
			_add(records, errors, "PERFORMANCE_BUDGET", "error", "", str(key), "Chunk 对象数 %d 超过预算 %d。" % [int(summary["object_count"]), max_objects], "拆分 Chunk、使用 MultiMesh 或减少散布数量。", "chunks")
		if max_triangles > 0 and int(summary.get("triangles", 0)) > max_triangles:
			_add(records, errors, "PERFORMANCE_BUDGET", "error", "", str(key), "Chunk 三角形数超过预算。", "切换 LOD 或降低资产复杂度。", "chunks")
		if max_draw_calls > 0 and int(summary.get("draw_calls", 0)) > max_draw_calls:
			_add(records, errors, "PERFORMANCE_BUDGET", "error", "", str(key), "Chunk draw call 超过预算。", "合批、使用 MultiMesh 或切换 LOD。", "chunks")

func _accumulate_object_cost(object: Dictionary, summary: Dictionary, asset_registry: Dictionary, prefab_registry: Dictionary) -> void:
	var cost: Dictionary = {}
	var asset_id := str(object.get("asset_id", ""))
	if asset_registry.get("by_id", {}) is Dictionary and (asset_registry["by_id"] as Dictionary).has(asset_id):
		var asset: Dictionary = asset_registry["by_id"][asset_id]
		cost = asset.get("cost", {}) if asset.get("cost", {}) is Dictionary else {}
	if str(object.get("kind", "")) == "prefab" and prefab_registry.get("by_id", {}) is Dictionary:
		var prefab_id := str(object.get("prefab_id", ""))
		if (prefab_registry["by_id"] as Dictionary).has(prefab_id):
			var blueprint: Dictionary = prefab_registry["by_id"][prefab_id]
			cost = blueprint.get("cost", {}) if blueprint.get("cost", {}) is Dictionary else cost
	summary["triangles"] = int(summary.get("triangles", 0)) + int(cost.get("triangle_estimate", object.get("triangle_estimate", 0)))
	summary["draw_calls"] = int(summary.get("draw_calls", 0)) + int(cost.get("draw_call_estimate", object.get("draw_call_estimate", 0)))
	summary["collisions"] = int(summary.get("collisions", 0)) + int(cost.get("collision_shape_count", object.get("collision_shape_count", 0)))
	summary["vegetation_instances"] = int(summary.get("vegetation_instances", 0)) + int(object.get("instance_count", 0))

func _validate_navigation_connectivity(gameplay_records: Array, world_data: Dictionary, records: Array[Dictionary], errors: Array[Dictionary]) -> void:
	var navigation_ids: Array = []
	for record in gameplay_records:
		if record is Dictionary and str(record.get("kind", "")) == "navigation_area":
			navigation_ids.append(str(record.get("gameplay_id", "")))
	if navigation_ids.size() <= 1:
		return
	var links_value = world_data.get("gameplay", {})
	var gameplay_section: Dictionary = links_value if links_value is Dictionary else {}
	var links = gameplay_section.get("links", []) if gameplay_section.get("links", []) is Array else []
	var adjacency: Dictionary = {}
	for id_value in navigation_ids:
		adjacency[id_value] = []
	for link in links:
		if not link is Dictionary:
			continue
		var from_id := str(link.get("from_gameplay_id", ""))
		var to_id := str(link.get("to_gameplay_id", ""))
		if adjacency.has(from_id) and adjacency.has(to_id):
			(adjacency[from_id] as Array).append(to_id)
			if bool(link.get("bidirectional", true)):
				(adjacency[to_id] as Array).append(from_id)
	var visited: Dictionary = {}
	var pending: Array = [navigation_ids[0]]
	while not pending.is_empty():
		var current := str(pending.pop_back())
		if visited.has(current):
			continue
		visited[current] = true
		for next_id in adjacency.get(current, []):
			if not visited.has(next_id):
				pending.append(next_id)
	if visited.size() != navigation_ids.size():
		_add(records, errors, "PATH_DISCONNECTED", "error", "", "", "导航区域图不连通（%d/%d 可达）。" % [visited.size(), navigation_ids.size()], "补充 navigation link 或修正区域边界。", "gameplay.links")

func _validate_road_graph(entries: Array, records: Array[Dictionary], errors: Array[Dictionary]) -> void:
	var road_node_ids: Dictionary = {}
	for entry in entries:
		if not entry is Dictionary:
			continue
		var object: Dictionary = entry.get("object", {})
		var graph_value = object.get("road_graph", {})
		if not graph_value is Dictionary or (graph_value as Dictionary).is_empty():
			continue
		var graph: Dictionary = graph_value
		var nodes_value = graph.get("nodes", [])
		var edges_value = graph.get("edges", [])
		if not nodes_value is Array or not edges_value is Array or nodes_value.size() < 2 or edges_value.is_empty():
			_add(records, errors, "ROAD_GRAPH_INVALID", "error", str(object.get("object_id", "")), str(entry.get("chunk_key", "")), "Road graph must contain nodes and edges.", "Generate a connected node-edge road graph.", "road_graph")
			continue
		var adjacency: Dictionary = {}
		for node in nodes_value:
			if node is Dictionary:
				var node_id := str(node.get("id", ""))
				adjacency[node_id] = []
				road_node_ids[node_id] = true
		for edge in edges_value:
			if not edge is Dictionary:
				continue
			var from_id := str(edge.get("from", ""))
			var to_id := str(edge.get("to", ""))
			if adjacency.has(from_id) and adjacency.has(to_id):
				(adjacency[from_id] as Array).append(to_id)
				(adjacency[to_id] as Array).append(from_id)
		var start_id := str(nodes_value[0].get("id", "")) if nodes_value[0] is Dictionary else ""
		var visited: Dictionary = {}
		var pending: Array = [start_id]
		while not pending.is_empty():
			var current := str(pending.pop_back())
			if visited.has(current):
				continue
			visited[current] = true
			for next_id in adjacency.get(current, []):
				if not visited.has(next_id):
					pending.append(next_id)
		if visited.size() != adjacency.size():
			_add(records, errors, "ROAD_GRAPH_DISCONNECTED", "error", str(object.get("object_id", "")), str(entry.get("chunk_key", "")), "Road graph is disconnected.", "Connect entry, building entrance and exit nodes.", "road_graph.edges")
	for entry in entries:
		if not entry is Dictionary:
			continue
		var object: Dictionary = entry.get("object", {})
		var overrides_value = object.get("overrides", {})
		var overrides: Dictionary = overrides_value if overrides_value is Dictionary else {}
		var connections_value = overrides.get("connections", [])
		if not connections_value is Array:
			continue
		for connection in connections_value:
			if not connection is Dictionary:
				continue
			var target_id := str(connection.get("target_id", ""))
			if target_id != "" and not road_node_ids.has(target_id):
				_add(records, errors, "CONNECTOR_TARGET_MISSING", "error", str(object.get("object_id", "")), str(entry.get("chunk_key", "")), "Connector target is not present in a road graph: %s." % target_id, "Connect the asset entrance to a road graph node.", "overrides.connections")

func _gameplay_records(world_data: Dictionary, context: Dictionary) -> Array:
	var context_records = context.get("gameplay_records", [])
	if context_records is Array and not context_records.is_empty():
		return context_records.duplicate(true)
	var section_value = world_data.get("gameplay", {})
	if not section_value is Dictionary:
		return []
	var section: Dictionary = section_value
	var output: Array = []
	for key in ["points", "regions"]:
		var values = section.get(key, [])
		if values is Array:
			output.append_array(values)
	return output

func _world_objects(world_data: Dictionary) -> Array:
	var output: Array = []
	var chunks_value = world_data.get("chunks", [])
	if chunks_value is Array:
		for chunk_value in chunks_value:
			if not chunk_value is Dictionary:
				continue
			var chunk: Dictionary = chunk_value
			var chunk_key := str(chunk.get("key", ""))
			var objects = chunk.get("objects", [])
			if objects is Array:
				for object in objects:
					if object is Dictionary:
						output.append({"object": object, "chunk_key": chunk_key})
	var root_objects = world_data.get("objects", [])
	if root_objects is Array:
		for object in root_objects:
			if object is Dictionary:
				output.append({"object": object, "chunk_key": str(object.get("chunk_key", ""))})
	return output

func _registry_from_context(context: Dictionary, key: String) -> Dictionary:
	var value = context.get(key, {})
	return value if value is Dictionary else {}

func _registry_ids(registry: Dictionary) -> Array:
	var by_id = registry.get("by_id", {})
	return by_id.keys() if by_id is Dictionary else []

func _object_position(object: Dictionary) -> Vector3:
	var transform_value = object.get("transform", {})
	if transform_value is Dictionary:
		return _vector3(transform_value.get("position", object.get("position", [0.0, 0.0, 0.0])))
	return _vector3(object.get("position", [0.0, 0.0, 0.0]))

func _vector3(value, fallback: Vector3 = Vector3.ONE) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _footprint(position: Vector3, dimensions: Vector3, clearance: float, footprint_value = []) -> Rect2:
	var width := absf(dimensions.x)
	var depth := absf(dimensions.z)
	if footprint_value is Array and footprint_value.size() >= 2 and float(footprint_value[0]) > 0.0 and float(footprint_value[1]) > 0.0:
		width = float(footprint_value[0])
		depth = float(footprint_value[1])
	width += clearance * 2.0
	depth += clearance * 2.0
	return Rect2(Vector2(position.x - width * 0.5, position.z - depth * 0.5), Vector2(maxf(width, 0.01), maxf(depth, 0.01)))

func _add(records: Array[Dictionary], target: Array[Dictionary], code: String, severity: String, object_id: String, chunk_key: String, message: String, fix_hint: String, path: String) -> void:
	var issue := {"code": code, "severity": severity, "object_id": object_id, "chunk_key": chunk_key, "message": message, "fix_hint": fix_hint, "path": path}
	target.append(issue)
	records.append(issue)

func _fix_hint(code: String) -> String:
	var hints := {
		"GAMEPLAY_PREFAB_REFERENCE_MISSING": "注册 Prefab 或修正 prefab_id。",
		"GAMEPLAY_OBJECT_REFERENCE_MISSING": "修正 object_id 或删除失效引用。",
		"GAMEPLAY_TELEPORT_TARGET_MISSING": "补充目标 Gameplay ID 或地图。"
	}
	return str(hints.get(code, "检查对应数据字段并重新验证。"))

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
