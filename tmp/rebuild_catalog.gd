extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var builder_script := load("res://addons/mmorpg_world_editor/asset_metadata/asset_catalog_builder.gd") as Script
	var builder = builder_script.new()
	var result: Dictionary = builder.build_from_root("res://Assets_Game", {"require_stable_id": false})
	print("REBUILD ok=", result.get("ok"), " count=", result.get("record_count", result.get("count", "?")), " errors=", result.get("errors", []))
	if bool(result.get("ok", false)):
		var write: Dictionary = builder.write_catalog(result, "res://data/world_editor/asset_database.json")
		print("WRITE ok=", write.get("ok"), " path=", write.get("path", "?"))
	quit(0)
