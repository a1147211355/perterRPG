@tool
extends RefCounted

## Deterministic heightfield generation. The generated feature is recorded so
## a future rule executor can replay it without depending on editor state.

const TERRAIN_DATA_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_data.gd")
const GENERATOR_VERSION := "terrain_noise_0.1.0"

func generate(source: Dictionary, parameters: Dictionary) -> Dictionary:
	var normalized: Dictionary = TERRAIN_DATA_SCRIPT.new().normalize_chunk(source)
	if not bool(normalized.get("ok", false)):
		return {"ok": false, "error_code": "LANDFORM_SOURCE_INVALID", "errors": normalized.get("errors", [])}
	var terrain: Dictionary = normalized["terrain"]
	var seed_value := int(parameters.get("seed", 0))
	var amplitude := float(parameters.get("amplitude_m", 4.0))
	var base_height := float(parameters.get("base_height_m", 0.0))
	var frequency := maxf(float(parameters.get("frequency", 0.02)), 0.00001)
	var octaves := clampi(int(parameters.get("octaves", 3)), 1, 8)
	var landform_type := str(parameters.get("landform_type", "rolling")).to_lower()
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var resolution := int(terrain.get("resolution", 0))
	var spacing := float(terrain.get("sample_spacing_m", 1.0))
	for z in resolution:
		for x in resolution:
			var sample := z * resolution + x
			var value := noise.get_noise_2d(float(x) * spacing, float(z) * spacing)
			if landform_type == "ridge":
				value = 1.0 - absf(value)
			elif landform_type == "valley":
				value = -absf(value)
			terrain["height_samples"][sample] = base_height + value * amplitude
	var feature := {
		"type": "noise_landform",
		"generator": GENERATOR_VERSION,
		"seed": seed_value,
		"landform_type": landform_type,
		"amplitude_m": amplitude,
		"base_height_m": base_height,
		"frequency": frequency,
		"octaves": octaves
	}
	var features: Array = terrain.get("landform_features", [])
	features.append(feature)
	terrain["landform_features"] = features
	return {"ok": true, "terrain": terrain, "feature": feature}
