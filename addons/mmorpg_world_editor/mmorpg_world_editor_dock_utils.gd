extends RefCounted
class_name WorldEditorDockUtils
## TASK_134: 从 mmorpg_world_editor_dock.gd 抽取的纯工具函数（无状态依赖）。
## 2026-08-06 拆分第一阶段：仅移动代码，不改语义。

static func is_valid_vector3(value: Vector3) -> bool:
	return not is_nan(value.x) and not is_inf(value.x) \
		and not is_nan(value.y) and not is_inf(value.y) \
		and not is_nan(value.z) and not is_inf(value.z)


static func is_supported_asset(file_name: String) -> bool:
	var extension := file_name.get_extension().to_lower()
	return extension == "glb" or extension == "gltf" or extension == "tscn"


static func infer_category(path: String) -> String:
	var normalized := path.to_lower()
	if normalized.contains("effect") or normalized.contains("vfx") or normalized.contains("particle"):
		return "Effects"
	if normalized.contains("npc") or normalized.contains("character") or normalized.contains("player") or normalized.contains("enemy"):
		return "NPC"
	if normalized.contains("tree") or normalized.contains("bamboo") or normalized.contains("reed") or normalized.contains("nature"):
		return "Trees"
	if normalized.contains("rock") or normalized.contains("stone") or normalized.contains("boulder"):
		return "Rocks"
	if normalized.contains("building") or normalized.contains("house") or normalized.contains("shrine") or normalized.contains("teahouse"):
		return "Buildings"
	return "Props"


static func normalize_category(record: Dictionary) -> String:
	var editor_category := str(record.get("editor_category", ""))
	if editor_category in ["Buildings", "Trees", "Rocks", "Props", "NPC", "Effects"]:
		return editor_category
	var category := str(record.get("category", ""))
	var path := str(record.get("path", "")).to_lower()
	if category.to_lower() in ["character", "npc", "player", "enemy"]:
		return "NPC"
	if category.to_lower() in ["building", "house"]:
		return "Buildings"
	if category.to_lower() == "nature":
		return "Trees" if path.contains("tree") or path.contains("bamboo") or path.contains("reed") else "Props"
	if category.to_lower() in ["rock", "stone"]:
		return "Rocks"
	if category.to_lower() in ["effect", "vfx"]:
		return "Effects"
	if category.to_lower() in ["structure", "prop", "water", "terrain", "unknown", ""]:
		return infer_category(path)
	return category


static func first_issue_message(issues) -> String:
	if issues is Array and not issues.is_empty() and issues[0] is Dictionary:
		return str(issues[0].get("message", "未知问题"))
	return "未知问题"


static func safe_map_name(value: String) -> String:
	var output := value.strip_edges()
	for invalid_character in ["/", "\\", ":", "*", "?", '"', "<", ">", "|"]:
		output = output.replace(invalid_character, "_")
	return output


static func vector3_from_value(value, fallback: Vector3) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback


static func vector_to_array(value: Vector3) -> Array:
	return [value.x, value.y, value.z]


static func color_from_value(value, fallback: Color) -> Color:
	if value is Color:
		return value
	if value is Array and value.size() >= 3:
		var alpha: float = float(value[3]) if value.size() >= 4 else 1.0
		return Color(float(value[0]), float(value[1]), float(value[2]), alpha)
	return fallback


static func ray_sphere_distance(origin: Vector3, direction: Vector3, center: Vector3, radius: float) -> float:
	var offset := origin - center
	var b := 2.0 * offset.dot(direction)
	var c := offset.dot(offset) - radius * radius
	var discriminant := b * b - 4.0 * c
	if discriminant < 0.0:
		return -1.0
	return (-b - sqrt(discriminant)) * 0.5
