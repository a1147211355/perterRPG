@tool
extends RefCounted

## Deterministic height and material brush operations. Coordinates are local
## terrain X/Z meters measured from the chunk's minimum corner.

const TERRAIN_DATA_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_data.gd")

func apply_height_brush(source: Dictionary, parameters: Dictionary) -> Dictionary:
	var normalized: Dictionary = TERRAIN_DATA_SCRIPT.new().normalize_chunk(source)
	if not bool(normalized.get("ok", false)):
		return _failure("TERRAIN_BRUSH_SOURCE_INVALID", normalized.get("errors", []))
	var terrain: Dictionary = normalized["terrain"]
	var center := _vector2_value(parameters.get("center", Vector2.ZERO), Vector2.ZERO)
	var radius := maxf(float(parameters.get("radius_m", 0.0)), 0.0)
	var strength := float(parameters.get("strength_m", 0.0))
	var operation := str(parameters.get("operation", "raise")).to_lower()
	if radius <= 0.0:
		return _failure("TERRAIN_BRUSH_RADIUS_INVALID", [{"message": "笔刷半径必须为正数。"}])
	if operation not in ["raise", "lower", "flatten", "smooth", "terrace"]:
		return _failure("TERRAIN_BRUSH_OPERATION_INVALID", [{"message": "未知高度笔刷操作：%s。" % operation}])
	var resolution := int(terrain.get("resolution", 0))
	var spacing := float(terrain.get("sample_spacing_m", 1.0))
	var original: Array = (terrain.get("height_samples", []) as Array).duplicate()
	var target_height := float(parameters.get("target_height_m", 0.0))
	var terrace_step := maxf(float(parameters.get("terrace_step_m", 1.0)), 0.001)
	var changed_count := 0
	var max_delta := 0.0
	for z in resolution:
		for x in resolution:
			var local := Vector2(float(x) * spacing, float(z) * spacing)
			var distance := local.distance_to(center)
			if distance > radius:
				continue
			var falloff := _smooth_falloff(distance / radius)
			var index := z * resolution + x
			var old_value := float(original[index])
			var next_value := old_value
			match operation:
				"raise":
					next_value = old_value + strength * falloff
				"lower":
					next_value = old_value - strength * falloff
				"flatten":
					next_value = lerpf(old_value, target_height, clampf(absf(strength) * falloff, 0.0, 1.0))
				"smooth":
					var average := _neighbor_average(original, resolution, x, z)
					next_value = lerpf(old_value, average, clampf(absf(strength) * falloff, 0.0, 1.0))
				"terrace":
					var terraced := snappedf(old_value, terrace_step)
					next_value = lerpf(old_value, terraced, clampf(absf(strength) * falloff, 0.0, 1.0))
			var delta := next_value - old_value
			if not is_zero_approx(delta):
				terrain["height_samples"][index] = next_value
				changed_count += 1
				max_delta = maxf(max_delta, absf(delta))
	return {
		"ok": true,
		"terrain": terrain,
		"operation": operation,
		"changed_samples": changed_count,
		"max_delta_m": max_delta
	}

func apply_material_brush(source: Dictionary, parameters: Dictionary) -> Dictionary:
	var normalized: Dictionary = TERRAIN_DATA_SCRIPT.new().normalize_chunk(source)
	if not bool(normalized.get("ok", false)):
		return _failure("TERRAIN_MATERIAL_SOURCE_INVALID", normalized.get("errors", []))
	var terrain: Dictionary = normalized["terrain"]
	var center := _vector2_value(parameters.get("center", Vector2.ZERO), Vector2.ZERO)
	var radius := maxf(float(parameters.get("radius_m", 0.0)), 0.0)
	var amount := clampf(float(parameters.get("amount", 0.0)), 0.0, 1.0)
	var layer_index := int(parameters.get("layer_index", 0))
	var mode := str(parameters.get("mode", "paint")).to_lower()
	var weights: Array = terrain.get("material_weights", [])
	if radius <= 0.0 or layer_index < 0 or layer_index >= weights.size():
		return _failure("TERRAIN_MATERIAL_BRUSH_INVALID", [{"message": "材质笔刷半径或层索引无效。"}])
	if mode not in ["paint", "erase", "replace"]:
		return _failure("TERRAIN_MATERIAL_MODE_INVALID", [{"message": "未知材质笔刷模式：%s。" % mode}])
	var resolution := int(terrain.get("resolution", 0))
	var spacing := float(terrain.get("sample_spacing_m", 1.0))
	var changed_count := 0
	for z in resolution:
		for x in resolution:
			var local := Vector2(float(x) * spacing, float(z) * spacing)
			var distance := local.distance_to(center)
			if distance > radius:
				continue
			var falloff := _smooth_falloff(distance / radius)
			var mix_amount := amount * falloff
			var sample := z * resolution + x
			var old_target := float(weights[layer_index][sample])
			var target := old_target
			match mode:
				"paint": target = lerpf(old_target, 1.0, mix_amount)
				"erase": target = lerpf(old_target, 0.0, mix_amount)
				"replace": target = mix_amount
			if not is_equal_approx(target, old_target):
				weights[layer_index][sample] = target
				changed_count += 1
			_normalize_material_sample(weights, sample)
	terrain["material_weights"] = weights
	return {"ok": true, "terrain": terrain, "mode": mode, "changed_samples": changed_count}

func _normalize_material_sample(weights: Array, sample: int) -> void:
	var total := 0.0
	for layer_values in weights:
		if layer_values is Array and sample < layer_values.size():
			layer_values[sample] = clampf(float(layer_values[sample]), 0.0, 1.0)
			total += float(layer_values[sample])
	if total <= 0.000001:
		if not weights.is_empty() and weights[0] is Array and sample < weights[0].size():
			weights[0][sample] = 1.0
		return
	for layer_values in weights:
		if layer_values is Array and sample < layer_values.size():
			layer_values[sample] = float(layer_values[sample]) / total

func _neighbor_average(values: Array, resolution: int, x: int, z: int) -> float:
	var total := 0.0
	var count := 0
	for offset_z in [-1, 0, 1]:
		for offset_x in [-1, 0, 1]:
			var sample_x: int = x + int(offset_x)
			var sample_z: int = z + int(offset_z)
			if sample_x < 0 or sample_z < 0 or sample_x >= resolution or sample_z >= resolution:
				continue
			total += float(values[sample_z * resolution + sample_x])
			count += 1
	return total / float(count) if count > 0 else 0.0

func _smooth_falloff(normalized_distance: float) -> float:
	var value := clampf(normalized_distance, 0.0, 1.0)
	var inverse := 1.0 - value
	return inverse * inverse * (3.0 - 2.0 * inverse)

func _vector2_value(value, fallback: Vector2) -> Vector2:
	if value is Vector2:
		return value
	if value is Array and value.size() >= 2:
		return Vector2(float(value[0]), float(value[1]))
	return fallback

func _failure(code: String, details: Array) -> Dictionary:
	return {"ok": false, "error_code": code, "errors": details}
