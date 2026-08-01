extends RefCounted
class_name EncounterLoader


func load_encounter(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("EncounterLoader: missing encounter file: " + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("EncounterLoader: cannot open encounter file: " + path)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("EncounterLoader: invalid encounter JSON: " + path)
		return {}
	return parsed


func load_actor_resource(path: String, actor_id: String) -> ActorData:
	var resource := ResourceLoader.load(path)
	var actor_data := resource as ActorData
	if actor_data == null:
		push_error("EncounterLoader: invalid actor resource %s for %s" % [path, actor_id])
	return actor_data


func load_skill_resource(path: String, skill_id: String) -> SkillData:
	var resource := ResourceLoader.load(path)
	var skill_data := resource as SkillData
	if skill_data == null:
		push_error("EncounterLoader: invalid skill resource %s for %s" % [path, skill_id])
	return skill_data
