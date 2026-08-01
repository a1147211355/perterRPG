@tool
extends RefCounted

## Serializable heightfield and material-weight data for one terrain Chunk.

const TERRAIN_FORMAT_VERSION: int = 1
const DEFAULT_RESOLUTION: int = 257
const DEFAULT_SAMPLE_SPACING_M: float = 1.0
const MAX_MATERIAL_LAYERS: int = 4

func create_chunk(chunk_key: String, resolution: int = DEFAULT_RESOLUTION, sample_spacing_m: float = DEFAULT_SAMPLE_SPACING_M, default_height: float = 0.0, material_layer_ids: Array = ["grass", "soil", "stone", "mud"]) -> Dictionary:
	var safe_resolution := maxi(resolution, 2)
	var safe_spacing := sample_spacing_m if is_finite(sample_spacing_m) and sample_spacing_m > 0.0 else DEFAULT_SAMPLE_SPACING_M
	var normalized_layers: Array[String] = []
	for value in material_layer_ids:
		var layer_id := str(value).strip_edges()
		if layer_id != "" and not normalized_layers.has(layer_id) and normalized_layers.size() < MAX_MATERIAL_LAYERS:
			normalized_layers.append(layer_id)
	if normalized_layers.is_empty():
		normalized_layers.append("grass")
	var sample_count := safe_resolution * safe_resolution
	var heights: Array = []
	heights.resize(sample_count)
	for index in sample_count:
		heights[index] = default_height
	var weights: Array = []
	for layer_index in normalized_layers.size():
		var layer_values: Array = []
		layer_values.resize(sample_count)
		for index in sample_count:
			layer_values[index] = 1.0 if layer_index == 0 else 0.0
		weights.append(layer_values)
	return {
		"format_version": TERRAIN_FORMAT_VERSION,
		"chunk_key": chunk_key.strip_edges(),
		"resolution": safe_resolution,
		"sample_spacing_m": safe_spacing,
		"height_samples": heights,
		"material_layer_ids": normalized_layers,
		"material_weights": weights,
		"water_features": [],
		"landform_features": []
	}

func normalize_chunk(source: Dictionary) -> Dictionary:
	var terrain := source.duplicate(true)
	var resolution := int(terrain.get("resolution", 0))
	var spacing := float(terrain.get("sample_spacing_m", 0.0))
	var errors: Array[Dictionary] = []
	if resolution < 2:
		errors.append(_issue("TERRAIN_RESOLUTION_INVALID", "resolution", "分辨率至少为 2。"))
	if not is_finite(spacing) or spacing <= 0.0:
		errors.append(_issue("TERRAIN_SPACING_INVALID", "sample_spacing_m", "采样间距必须是正数。"))
	var sample_count := maxi(resolution, 0) * maxi(resolution, 0)
	var heights = terrain.get("height_samples", [])
	if not heights is Array or heights.size() != sample_count:
		errors.append(_issue("TERRAIN_HEIGHT_SAMPLES_INVALID", "height_samples", "高度样本数量必须等于 resolution²。"))
	else:
		for index in heights.size():
			if not is_finite(float(heights[index])):
				errors.append(_issue("TERRAIN_HEIGHT_VALUE_INVALID", "height_samples[%d]" % index, "高度样本必须是有限数。"))
				break
	var layer_ids = terrain.get("material_layer_ids", [])
	if not layer_ids is Array or layer_ids.is_empty() or layer_ids.size() > MAX_MATERIAL_LAYERS:
		errors.append(_issue("TERRAIN_LAYER_IDS_INVALID", "material_layer_ids", "材质层数量必须在 1 到 %d 之间。" % MAX_MATERIAL_LAYERS))
	var weights = terrain.get("material_weights", [])
	if not weights is Array or weights.size() != (layer_ids.size() if layer_ids is Array else 0):
		errors.append(_issue("TERRAIN_MATERIAL_WEIGHTS_INVALID", "material_weights", "材质权重层数与材质 ID 不一致。"))
	else:
		for layer_index in weights.size():
			var layer_values = weights[layer_index]
			if not layer_values is Array or layer_values.size() != sample_count:
				errors.append(_issue("TERRAIN_MATERIAL_LAYER_INVALID", "material_weights[%d]" % layer_index, "材质权重数量必须等于 resolution²。"))
				continue
			for sample_index in layer_values.size():
				if not is_finite(float(layer_values[sample_index])):
					errors.append(_issue("TERRAIN_MATERIAL_VALUE_INVALID", "material_weights[%d][%d]" % [layer_index, sample_index], "材质权重必须是有限数。"))
					break
			if not errors.is_empty():
				break
	if not errors.is_empty():
		return {"ok": false, "errors": errors}
	terrain["format_version"] = TERRAIN_FORMAT_VERSION
	terrain["water_features"] = terrain.get("water_features", []) if terrain.get("water_features", []) is Array else []
	terrain["landform_features"] = terrain.get("landform_features", []) if terrain.get("landform_features", []) is Array else []
	return {"ok": true, "terrain": terrain, "errors": []}

func sample_index(terrain: Dictionary, x: int, z: int) -> int:
	var resolution := int(terrain.get("resolution", 0))
	if resolution < 1 or x < 0 or z < 0 or x >= resolution or z >= resolution:
		return -1
	return z * resolution + x

func sample_local_position(terrain: Dictionary, x: int, z: int) -> Vector2:
	return Vector2(float(x) * float(terrain.get("sample_spacing_m", DEFAULT_SAMPLE_SPACING_M)), float(z) * float(terrain.get("sample_spacing_m", DEFAULT_SAMPLE_SPACING_M)))

func get_height(terrain: Dictionary, x: int, z: int, fallback: float = 0.0) -> float:
	var index := sample_index(terrain, x, z)
	var values = terrain.get("height_samples", [])
	if index < 0 or not values is Array or index >= values.size():
		return fallback
	return float(values[index])

func set_height(terrain: Dictionary, x: int, z: int, value: float) -> bool:
	var index := sample_index(terrain, x, z)
	var values = terrain.get("height_samples", [])
	if index < 0 or not values is Array or index >= values.size() or not is_finite(value):
		return false
	values[index] = value
	terrain["height_samples"] = values
	return true

func get_material_weight(terrain: Dictionary, layer_index: int, x: int, z: int, fallback: float = 0.0) -> float:
	var sample := sample_index(terrain, x, z)
	var weights = terrain.get("material_weights", [])
	if sample < 0 or not weights is Array or layer_index < 0 or layer_index >= weights.size():
		return fallback
	var layer_values = weights[layer_index]
	if not layer_values is Array or sample >= layer_values.size():
		return fallback
	return float(layer_values[sample])

func set_material_weight(terrain: Dictionary, layer_index: int, x: int, z: int, value: float) -> bool:
	var sample := sample_index(terrain, x, z)
	var weights = terrain.get("material_weights", [])
	if sample < 0 or not weights is Array or layer_index < 0 or layer_index >= weights.size():
		return false
	var layer_values = weights[layer_index]
	if not layer_values is Array or sample >= layer_values.size() or not is_finite(value):
		return false
	layer_values[sample] = clampf(value, 0.0, 1.0)
	weights[layer_index] = layer_values
	terrain["material_weights"] = weights
	return true

func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
