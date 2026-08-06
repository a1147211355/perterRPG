@tool
extends RefCounted

## Shared contract for the Asset Processor. Keep policy here so a future
## Blender/gltf-transform/KTX2 adapter can consume the same profiles.

const RAW_ROOT := "res://Assets_RAW"
const GAME_ROOT := "res://Assets_Game"
const REPORT_ROOT := "res://data/world_editor/asset_processor"
const SCAN_DATABASE_PATH := REPORT_ROOT + "/asset_scan_database.json"
const PIPELINE_VERSION := "1.4.0"

const MODEL_EXTENSIONS := ["glb", "gltf", "fbx"]
const TEXTURE_EXTENSIONS := ["png", "jpg", "jpeg", "tga", "webp"]

## Texture output is selected by semantic role, not by a blanket extension
## conversion.  Data maps stay lossless; Base Color/Emission may opt into
## high-quality WebP only when the caller explicitly requests it and the
## Godot visual gate can review the result.
const TEXTURE_SEMANTIC_POLICIES := {
	"base_color": {
		"color_space": "srgb",
		"default_format": "png",
		"allowed_lossy_formats": ["webp"],
		"default_lossy": false,
		"webp_quality": 0.95,
		"godot_import": "srgb",
		"mipmap": true,
		"requires_lossless": false,
	},
	"emission": {
		"color_space": "srgb",
		"default_format": "png",
		"allowed_lossy_formats": ["webp"],
		"default_lossy": false,
		"webp_quality": 0.95,
		"godot_import": "srgb",
		"mipmap": true,
		"requires_lossless": false,
	},
	"normal": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "normal_map",
		"normal_convention": "tangent_space_open_gl",
		"mipmap": true,
		"requires_lossless": true,
	},
	"roughness": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
	},
	"metallic": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
	},
	"metallic_roughness": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
		"channel_packing": {"roughness": "G", "metallic": "B"},
	},
	"ao": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
	},
	"orm": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
		"channel_packing": {"ao": "R", "roughness": "G", "metallic": "B"},
	},
	"rma": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
		"channel_packing": {"roughness": "R", "metallic": "G", "ao": "B"},
	},
	"mask": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
	},
	"height": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
	},
	"opacity": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
	},
	"transparent_cutout": {
		"color_space": "linear",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "data",
		"mipmap": true,
		"requires_lossless": true,
	},
	"ui": {
		"color_space": "srgb",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "srgb",
		"mipmap": false,
		"requires_lossless": true,
	},
	"unknown": {
		"color_space": "unknown",
		"default_format": "png",
		"allowed_lossy_formats": [],
		"default_lossy": false,
		"webp_quality": 1.0,
		"godot_import": "review_required",
		"mipmap": true,
		"requires_lossless": true,
		"review_required": true,
	},
}

const CATEGORY_PROFILES := {
	"terrain_cliff": {
		"label": "Terrain / Cliff",
		"max_triangles": 50000,
		"texture_max": 2048,
		"height_min": 0.0,
		"height_max": 0.0,
		"collision": "mesh",
		"lod": true,
		"lod0_strategy": "preserve_source_budget",
		"lod_simplification_method": "blender_decimate_collapse_qem",
		"material_semantic": "nonmetal_natural_stone",
	},
	"building": {
		"label": "Building",
		"max_triangles": 50000,
		"texture_max": 2048,
		"height_min": 2.0,
		"height_max": 10.0,
		"collision": "mesh",
		"lod": true,
	},
	"character": {
		"label": "Character",
		"max_triangles": 50000,
		"texture_max": 2048,
		"height_min": 1.2,
		"height_max": 1.8,
		"collision": "capsule",
		"lod": true,
	},
	"character_humanoid": {
		"label": "Character / Humanoid Master",
		"max_triangles": 35000,
		"texture_max": 2048,
		"height_min": 1.65,
		"height_max": 1.75,
		"collision": "capsule",
		"lod": true,
		"lod0_strategy": "contract_target",
		"lod_simplification_method": "rig_safe_character_preserve",
		"rig_safe": true,
		"skinning_required": true,
		"animation_aliases_required": true,
		"material_semantic": "character_pbr",
	},
	"character_cloth": {
		"label": "Character / Cloth Armor Master",
		"max_triangles": 35000,
		"texture_max": 2048,
		"height_min": 1.65,
		"height_max": 1.75,
		"collision": "box",
		"lod": true,
		"lod0_strategy": "contract_target",
		"lod_simplification_method": "cloth_deformation_safe_preserve",
		"skinning_optional": true,
		"animation_aliases_required": true,
		"material_semantic": "character_cloth_pbr",
	},
	"equipment_hard_surface": {
		"label": "Equipment / Hard Surface Attachment",
		"max_triangles": 20000,
		"texture_max": 2048,
		"height_min": 0.0,
		"height_max": 0.0,
		"collision": "box",
		"lod": true,
		"lod0_strategy": "contract_target",
		"lod_simplification_method": "topology_preserving_qem",
		"material_semantic": "equipment_pbr",
	},
	"npc": {
		"label": "NPC",
		"max_triangles": 40000,
		"texture_max": 1024,
		"height_min": 1.2,
		"height_max": 1.8,
		"collision": "capsule",
		"lod": true,
	},
	"tree": {
		"label": "Tree",
		"max_triangles": 20000,
		"texture_max": 1024,
		"height_min": 3.0,
		"height_max": 8.0,
		"collision": "capsule",
		"lod": true,
	},
	"prop": {
		"label": "Prop",
		"max_triangles": 10000,
		"texture_max": 1024,
		"height_min": 0.0,
		"height_max": 0.0,
		"collision": "box",
		"lod": true,
	},
	"small_prop": {
		"label": "Small Prop",
		"max_triangles": 5000,
		"texture_max": 1024,
		"height_min": 0.0,
		"height_max": 0.0,
		"collision": "box",
		"lod": false,
	},
}

const QUALITY_PROFILES := {
	"high": {"label": "High Quality", "source_ratio": 0.70, "reduction": 0.30},
	"medium": {"label": "Medium", "source_ratio": 0.40, "reduction": 0.60},
	"low": {"label": "Low", "source_ratio": 0.20, "reduction": 0.80},
}

const LOD_RATIOS := {"lod0": 1.0, "lod1": 0.5, "lod2": 0.2}
const LOD_DISTANCES_M := [0.0, 30.0, 80.0]

static func profile_for(category: String) -> Dictionary:
	var exact := category.to_lower().strip_edges()
	if CATEGORY_PROFILES.has(exact):
		return CATEGORY_PROFILES[exact].duplicate(true)
	var normalized := normalize_category(category)
	var value: Dictionary = CATEGORY_PROFILES.get(normalized, CATEGORY_PROFILES["prop"])
	return value.duplicate(true)

static func quality_for(quality: String) -> Dictionary:
	var normalized := quality.to_lower().strip_edges()
	var value: Dictionary = QUALITY_PROFILES.get(normalized, QUALITY_PROFILES["medium"])
	return value.duplicate(true)

static func normalize_category(value: String) -> String:
	var text := value.to_lower().strip_edges().replace("-", "_").replace(" ", "_").replace("/", "_")
	if text == "character_humanoid":
		return "character_humanoid"
	if text == "character_cloth":
		return "character_cloth"
	if text == "equipment_hard_surface":
		return "equipment_hard_surface"
	if text in ["terrain", "terrain_cliff", "environment_terrain_cliff", "cliff", "rock", "rocks", "soil", "stone"]:
		return "terrain_cliff"
	if text in ["house", "building", "structure", "architecture"]:
		return "building"
	if text in ["player", "character", "hero"]:
		return "character"
	if text in ["npc", "enemy", "humanoid"]:
		return "npc"
	if text in ["tree", "vegetation", "foliage"]:
		return "tree"
	if text in ["smallprop", "small_prop"]:
		return "small_prop"
	return "prop"

static func normalize_texture_role(value: String) -> String:
	var text := value.to_lower().strip_edges().replace("-", "_").replace(" ", "_").replace("/", "_")
	var aliases := {
		"basecolor": "base_color",
		"albedo": "base_color",
		"diffuse": "base_color",
		"color": "base_color",
		"emissive": "emission",
		"glow": "emission",
		"nrm": "normal",
		"bump": "normal",
		"gloss": "roughness",
		"metal": "metallic",
		"occlusion": "ao",
		"ambient_occlusion": "ao",
		"mr": "metallic_roughness",
		"metallicroughness": "metallic_roughness",
		"roughness_metallic": "metallic_roughness",
		"occlusion_roughness_metallic": "orm",
		"alpha": "opacity",
		"cutout": "transparent_cutout",
		"displacement": "height",
		"heightmap": "height",
	}
	var normalized := str(aliases.get(text, text))
	return normalized if TEXTURE_SEMANTIC_POLICIES.has(normalized) else "unknown"

static func texture_policy(role: String) -> Dictionary:
	var normalized := normalize_texture_role(role)
	var value: Dictionary = TEXTURE_SEMANTIC_POLICIES.get(normalized, TEXTURE_SEMANTIC_POLICIES["unknown"])
	var result := value.duplicate(true)
	result["role"] = normalized
	return result

static func texture_role_from_path(path: String) -> Dictionary:
	## Filename inference is only a low-confidence suggestion. A contract or
	## material binding must override it before a texture is registered.
	var text := path.get_file().get_basename().to_lower().replace("-", "_").replace(" ", "_")
	var role := "unknown"
	if _contains_any(text, ["metallic_roughness", "metallicroughness", "roughness_metallic", "occlusion_roughness_metallic", "_orm", "_rma"]):
		role = "orm" if _contains_any(text, ["orm", "occlusion_roughness_metallic"]) else ("rma" if text.contains("_rma") else "metallic_roughness")
	elif _contains_any(text, ["emission", "emissive", "glow"]):
		role = "emission"
	elif _contains_any(text, ["normal", "nrm", "bump"]):
		role = "normal"
	elif _contains_any(text, ["height", "heightmap", "displacement"]):
		role = "height"
	elif _contains_any(text, ["opacity", "alpha", "cutout", "transparent"]):
		role = "transparent_cutout" if _contains_any(text, ["cutout", "transparent"]) else "opacity"
	elif _contains_any(text, ["mask", "idmask", "material_mask"]):
		role = "mask"
	elif _contains_any(text, ["rough", "gloss"]):
		role = "roughness"
	elif _contains_any(text, ["metallic", "metal"]):
		role = "metallic"
	elif _contains_any(text, ["ao", "occlusion", "ambient_occlusion"]):
		role = "ao"
	elif _contains_any(text, ["ui", "icon", "font", "button"]):
		role = "ui"
	elif _contains_any(text, ["basecolor", "base_color", "albedo", "diffuse", "color"]):
		role = "base_color"
	return {
		"role": normalize_texture_role(role),
		"source": "filename_suggestion" if role != "unknown" else "unknown",
		"confidence": "low" if role != "unknown" else "none",
	}

static func category_from_path(path: String, manifest: Dictionary = {}) -> String:
	var manifest_category := str(manifest.get("type", manifest.get("category", "")))
	if manifest_category != "":
		return normalize_category(manifest_category)
	var text := path.to_lower()
	if _contains_any(text, ["terrain", "cliff", "rock", "boulder", "rubble", "cave", "soil"]):
		return "terrain_cliff"
	if _contains_any(text, ["building", "house", "shrine", "warehouse", "residence", "bridge"]):
		return "building"
	if _contains_any(text, ["character", "player", "hero"]):
		return "character"
	if _contains_any(text, ["npc", "enemy", "humanoid"]):
		return "npc"
	if _contains_any(text, ["tree", "bamboo", "willow", "vegetation", "foliage"]):
		return "tree"
	if _contains_any(text, ["small_prop", "smallprop"]):
		return "small_prop"
	return "prop"

static func has_profile(category: String) -> bool:
	return CATEGORY_PROFILES.has(normalize_category(category))

static func has_exact_profile(profile_name: String) -> bool:
	## Contract validation must not normalize an unknown value to `prop`.
	return CATEGORY_PROFILES.has(profile_name.strip_edges().to_lower())

static func material_semantic_for(category: String, material_class: String = "") -> String:
	var normalized_material := material_class.to_lower().strip_edges().replace("-", "_").replace("/", "_")
	if normalized_material in ["natural_stone", "stone", "rock", "soil", "wood", "natural_wood"]:
		return "nonmetal"
	var profile := profile_for(category)
	return "nonmetal" if str(profile.get("material_semantic", "")).begins_with("nonmetal") else "unspecified"

static func relative_to(root_path: String, path: String) -> String:
	var root := root_path.trim_suffix("/")
	var normalized := path.replace("\\", "/")
	if normalized.begins_with(root + "/"):
		return normalized.substr(root.length() + 1)
	if normalized == root:
		return ""
	return normalized.get_file()

static func output_directory_for(root_path: String, source_path: String, output_root: String = GAME_ROOT) -> String:
	var relative := relative_to(root_path, source_path)
	var relative_dir := relative.get_base_dir()
	if relative_dir == "." or relative_dir == "":
		relative_dir = ""
	var stem := source_path.get_file().get_basename()
	return output_root.path_join(relative_dir).path_join(stem)

static func safe_component(value: String) -> String:
	var output := value.strip_edges().to_lower()
	for character in [" ", "\\", "/", ":", "*", "?", "\"", "<", ">", "|"]:
		output = output.replace(character, "_")
	return output

static func file_size(path: String) -> int:
	var global_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(global_path):
		return 0
	var file := FileAccess.open(global_path, FileAccess.READ)
	if file == null:
		return 0
	var length := int(file.get_length())
	file.close()
	return length

static func format_bytes(value: int) -> String:
	if value >= 1024 * 1024 * 1024:
		return "%.2f GB" % (float(value) / float(1024 * 1024 * 1024))
	if value >= 1024 * 1024:
		return "%.2f MB" % (float(value) / float(1024 * 1024))
	if value >= 1024:
		return "%.1f KB" % (float(value) / 1024.0)
	return "%d B" % value

static func scale_suggestion(category: String, dimensions: Array, name: String = "") -> Dictionary:
	var profile := profile_for(category)
	var height := float(dimensions[1]) if dimensions.size() >= 2 else 0.0
	var normalized_category := normalize_category(category)
	var target := 0.0
	if normalized_category in ["character", "character_humanoid", "npc"]:
		target = 1.2 if _contains_any(name.to_lower(), ["chibi", "q版", "mini", "small"]) else 1.8
	elif normalized_category == "building":
		target = 10.0 if _contains_any(name.to_lower(), ["large", "big", "palace", "warehouse", "hall"]) else 5.0
	elif normalized_category == "tree":
		if height > 0.0:
			if height < float(profile["height_min"]):
				target = float(profile["height_min"])
			elif height > float(profile["height_max"]):
				target = float(profile["height_max"])
	if target <= 0.0 or height <= 0.0001:
		return {"needed": false, "recommended_scale": 1.0, "target_height_m": target, "reason": "该类别没有固定高度目标。"}
	var scale := target / height
	return {
		"needed": scale < 0.85 or scale > 1.15,
		"recommended_scale": snappedf(scale, 0.01),
		"target_height_m": target,
		"source_height_m": height,
		"reason": "按 Godot 1 unit = 1 meter 的类别尺寸合同给出建议；不会自动覆盖源模型。",
	}

static func _contains_any(text: String, terms: Array) -> bool:
	for term in terms:
		if text.contains(str(term)):
			return true
	return false
