@tool
extends RefCounted

## JSON sidecar persistence for terrain Chunk data.

const TERRAIN_DATA_SCRIPT := preload("res://addons/mmorpg_world_editor/terrain/terrain_data.gd")

func save_chunk(path: String, terrain: Dictionary) -> Dictionary:
	var normalized: Dictionary = TERRAIN_DATA_SCRIPT.new().normalize_chunk(terrain)
	if not bool(normalized.get("ok", false)):
		return {"ok": false, "error_code": "TERRAIN_SAVE_INVALID", "errors": normalized.get("errors", [])}
	var output_path := path.strip_edges()
	if output_path == "":
		return {"ok": false, "error_code": "TERRAIN_SAVE_PATH_EMPTY", "errors": [{"message": "Terrain 路径不能为空。"}]}
	var parent_path := output_path.get_base_dir()
	if parent_path != "" and parent_path != "." and DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(parent_path)) != OK:
		return {"ok": false, "error_code": "TERRAIN_SAVE_DIRECTORY_FAILED", "errors": [{"message": "无法创建 Terrain 目录：%s" % parent_path}]}
	var file := FileAccess.open(output_path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error_code": "TERRAIN_SAVE_OPEN_FAILED", "errors": [{"message": "无法写入 Terrain：%s" % output_path}]}
	file.store_string(JSON.stringify(normalized["terrain"], "\t"))
	file.close()
	return {"ok": true, "path": output_path, "sample_count": int(normalized["terrain"].get("resolution", 0)) ** 2}

func load_chunk(path: String) -> Dictionary:
	var input_path := path.strip_edges()
	if input_path == "" or not FileAccess.file_exists(input_path):
		return {"ok": false, "error_code": "TERRAIN_LOAD_MISSING", "errors": [{"message": "Terrain 文件不存在：%s" % input_path}]}
	var file := FileAccess.open(input_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error_code": "TERRAIN_LOAD_OPEN_FAILED", "errors": [{"message": "无法读取 Terrain：%s" % input_path}]}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return {"ok": false, "error_code": "TERRAIN_LOAD_JSON_INVALID", "errors": [{"message": "Terrain JSON 根节点必须是对象。"}]}
	var normalized: Dictionary = TERRAIN_DATA_SCRIPT.new().normalize_chunk(parsed)
	if not bool(normalized.get("ok", false)):
		return {"ok": false, "error_code": "TERRAIN_LOAD_DATA_INVALID", "errors": normalized.get("errors", [])}
	return {"ok": true, "path": input_path, "terrain": normalized["terrain"]}
