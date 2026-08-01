@tool
extends RefCounted

## Classification boundary for Asset Import Pipeline.
## The default provider is deterministic and local so editor imports remain
## reproducible. A future visual-model adapter can pass its JSON through
## normalize_suggestion() without changing Metadata or the Dock.

const TYPE_VALUES := ["building", "tree", "rock", "npc", "decoration", "terrain", "water", "effect"]
const STYLE_VALUES := ["chinese_fantasy", "western_fantasy", "modern", "fantasy", "realistic", "unknown"]

func classify(record: Dictionary) -> Dictionary:
	var fallback := _local_suggestion(record)
	return {
		"ok": true,
		"provider": "local_heuristic",
		"suggestion": fallback,
		"prompt": build_prompt(record)
	}

func build_prompt(record: Dictionary) -> Dictionary:
	var analysis: Dictionary = record.get("analysis", {}) if record.get("analysis", {}) is Dictionary else {}
	var bounds: Dictionary = analysis.get("bounds", {}) if analysis.get("bounds", {}) is Dictionary else {}
	return {
		"task": "classify_game_asset_for_world_generation",
		"instructions": [
			"Return JSON only.",
			"Use one type from building/tree/rock/npc/decoration/terrain/water/effect.",
			"Suggest style, category, tags, allowed_zone and conservative placement rules.",
			"Do not invent file paths, scripts or runtime commands.",
			"The result is a suggestion and requires human confirmation."
		],
		"asset": {
			"asset_id": str(record.get("asset_id", "")),
			"name": str(record.get("name", "")),
			"path": str(record.get("path", "")),
			"dimensions_m": bounds.get("size", record.get("dimensions_m", [0.0, 0.0, 0.0])),
			"mesh_count": int(analysis.get("mesh_count", 0)),
			"triangle_count": int(analysis.get("triangle_count", 0)),
			"material_count": int(analysis.get("material_count", 0)),
			"materials": analysis.get("materials", []),
			"textures": analysis.get("textures", []),
			"bone_count": int(analysis.get("bone_count", 0)),
			"animations": analysis.get("animations", []),
			"lod": analysis.get("lod", {})
		}
	}

func normalize_suggestion(value, fallback: Dictionary = {}) -> Dictionary:
	var base := fallback.duplicate(true)
	if base.is_empty():
		base = _empty_suggestion()
	if not value is Dictionary:
		return base
	var input: Dictionary = value
	var type_value := str(input.get("type", base.get("type", "decoration"))).to_lower().strip_edges()
	if not TYPE_VALUES.has(type_value):
		type_value = str(base.get("type", "decoration"))
	var style_value := str(input.get("style", base.get("style", "unknown"))).to_lower().strip_edges()
	if not STYLE_VALUES.has(style_value):
		style_value = str(base.get("style", "unknown"))
	var output := {
		"type": type_value,
		"category": str(input.get("category", base.get("category", "decoration"))).strip_edges(),
		"style": style_value,
		"tags": _string_array(input.get("tags", base.get("tags", []))),
		"allowed_zone": _string_array(input.get("allowed_zone", base.get("allowed_zone", []))),
		"placement": _string_array(input.get("placement", base.get("placement", []))),
		"placement_rules": _sanitize_rules(input.get("placement_rules", base.get("placement_rules", {}))),
		"confidence": clampf(float(input.get("confidence", base.get("confidence", 0.35))), 0.0, 1.0),
		"provider": str(input.get("provider", base.get("provider", "external"))),
		"needs_review": true,
		"explanation": str(input.get("explanation", base.get("explanation", "")))
	}
	return output

func _local_suggestion(record: Dictionary) -> Dictionary:
	var path_text := (str(record.get("path", "")) + " " + str(record.get("name", ""))).to_lower()
	var analysis: Dictionary = record.get("analysis", {}) if record.get("analysis", {}) is Dictionary else {}
	var type_value := "decoration"
	var category := "prop"
	var allowed_zone: Array[String] = ["village", "town"]
	var placement: Array[String] = ["flat_ground"]
	var placement_rules := {"near_road": false, "flat_ground": true, "avoid_overlap": true}
	var tags: Array[String] = ["chinese"]
	if _contains_any(path_text, ["building", "house", "shrine", "teahouse", "tea_house", "warehouse", "inn", "residence", "pagoda", "palace"]):
		type_value = "building"
		allowed_zone = ["village", "town"]
		placement = ["near_road", "flat_ground"]
		placement_rules = {"near_road": true, "flat_ground": true, "avoid_overlap": true}
		tags.append("architecture")
		if _contains_any(path_text, ["inn", "teahouse", "tea_house", "tavern"]):
			category = "inn"
			tags.append("commercial")
		elif _contains_any(path_text, ["shrine", "temple", "pagoda"]):
			category = "shrine"
			tags.append("religious")
		elif _contains_any(path_text, ["warehouse", "store"]):
			category = "warehouse"
		else:
			category = "residence"
	elif _contains_any(path_text, ["tree", "bamboo", "reed", "nature", "vegetation", "grass"]):
		type_value = "tree"
		category = "bamboo" if path_text.contains("bamboo") else ("reed" if path_text.contains("reed") else "tree")
		allowed_zone = ["village", "forest", "riverbank"]
		placement = ["soft_ground", "avoid_road"]
		placement_rules = {"near_road": false, "flat_ground": false, "avoid_overlap": true, "avoid_road": true}
		tags.append("nature")
	elif _contains_any(path_text, ["rock", "stone", "boulder", "cliff"]):
		type_value = "rock"
		category = "rock"
		allowed_zone = ["village_edge", "forest", "mountain", "dungeon"]
		placement = ["rough_ground", "avoid_road"]
		placement_rules = {"near_road": false, "flat_ground": false, "avoid_overlap": true, "avoid_road": true}
		tags.append("natural")
	elif _contains_any(path_text, ["npc", "character", "player", "enemy", "humanoid", "warrior", "mage"]):
		type_value = "npc"
		category = "npc"
		allowed_zone = ["village", "town", "dungeon"]
		placement = ["flat_ground", "walkable"]
		placement_rules = {"near_road": true, "flat_ground": true, "avoid_overlap": true, "walkable": true}
		tags.append("character")
	elif _contains_any(path_text, ["terrain", "ground", "tile", "road"]):
		type_value = "terrain"
		category = "terrain"
		allowed_zone = ["village", "town", "forest", "mountain"]
		placement = ["terrain_layer"]
		placement_rules = {"near_road": false, "flat_ground": false, "avoid_overlap": false}
		tags.append("environment")
	elif _contains_any(path_text, ["water", "pond", "river", "stream", "lake"]):
		type_value = "water"
		category = "water"
		allowed_zone = ["village", "forest", "riverbank"]
		placement = ["near_water_source"]
		placement_rules = {"near_road": false, "flat_ground": true, "avoid_overlap": false, "near_water": true}
		tags.append("water")
	elif _contains_any(path_text, ["effect", "vfx", "particle", "spell"]):
		type_value = "effect"
		category = "effect"
		allowed_zone = ["village", "town", "forest", "dungeon"]
		placement = ["gameplay_anchor"]
		placement_rules = {"near_road": false, "flat_ground": false, "avoid_overlap": true}
		tags.append("vfx")
	else:
		tags.append("decorative")
	if _contains_any(path_text, ["village", "qingxi", "cn_", "chinese", "zh"]):
		tags.append("village")
	if _contains_any(path_text, ["commercial", "shop", "store", "market", "teahouse", "inn"]):
		tags.append("commercial")
	var animation_count := int(analysis.get("animation_count", 0))
	var bone_count := int(analysis.get("bone_count", 0))
	if type_value == "decoration" and (animation_count > 0 or bone_count > 0):
		type_value = "npc"
		category = "animated_character"
		allowed_zone = ["village", "town", "dungeon"]
		placement = ["flat_ground", "walkable"]
		placement_rules = {"near_road": true, "flat_ground": true, "avoid_overlap": true, "walkable": true}
		if not tags.has("character"):
			tags.append("character")
	var style := "chinese_fantasy"
	if _contains_any(path_text, ["western", "castle", "medieval"]):
		style = "western_fantasy"
	elif _contains_any(path_text, ["modern", "city", "car", "office"]):
		style = "modern"
	var confidence := 0.48
	if _contains_any(path_text, ["building", "tree", "npc", "character", "rock", "stone", "water"]):
		confidence = 0.78
	return {
		"type": type_value,
		"category": category,
		"style": style,
		"tags": _unique_strings(tags),
		"allowed_zone": _unique_strings(allowed_zone),
		"placement": _unique_strings(placement),
		"placement_rules": placement_rules,
		"confidence": confidence,
		"provider": "local_heuristic",
		"needs_review": true,
		"explanation": "基于资源路径、名称和导入结构的可重复初筛；请在编辑器中确认。"
	}

func _empty_suggestion() -> Dictionary:
	return {
		"type": "decoration",
		"category": "prop",
		"style": "unknown",
		"tags": [],
		"allowed_zone": [],
		"placement": [],
		"placement_rules": {},
		"confidence": 0.0,
		"provider": "unknown",
		"needs_review": true,
		"explanation": ""
	}

func _sanitize_rules(value) -> Dictionary:
	var output: Dictionary = {}
	if not value is Dictionary:
		return output
	for key in value.keys():
		var name := str(key)
		if name in ["near_road", "flat_ground", "avoid_overlap", "avoid_road", "walkable", "near_water", "terrain_layer", "gameplay_anchor"]:
			output[name] = bool(value[key])
	return output

func _contains_any(text: String, terms: Array) -> bool:
	for term in terms:
		if text.contains(str(term)):
			return true
	return false

func _string_array(value) -> Array[String]:
	var output: Array[String] = []
	if not value is Array:
		return output
	for child in value:
		var text := str(child).strip_edges()
		if text != "" and not output.has(text):
			output.append(text)
	return output

func _unique_strings(values: Array[String]) -> Array[String]:
	var output: Array[String] = []
	for value in values:
		if value != "" and not output.has(value):
			output.append(value)
	return output
