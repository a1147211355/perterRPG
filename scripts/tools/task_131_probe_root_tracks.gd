extends SceneTree

## TASK_131 read-only probe: dump per-action root.x translation track data from
## the imported TASK_110 LOD0 scene. No writes except the probe report under
## data/world_editor/asset_processor/TASK_131/. Read-only inputs are never touched.

const LOD0_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/fixed_outfit_player_a_source_game.glb"
const INDEX_PATH := "res://Assets_Game\character\fixed_outfit_player_a_source/action_index.json"
const REPORT_PATH := "res://data/world_editor/asset_processor/TASK_131/probe_root_tracks.json"

const ACTIONS := ["idle", "walk", "run", "attack", "skill", "hit", "down"]

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load(LOD0_PATH) as PackedScene
	if packed == null:
		print("PROBE_ERROR unable to load LOD0 scene")
		quit(1)
		return
	var model := packed.instantiate() as Node3D
	var animation_player := _find_animation_player(model)
	if animation_player == null:
		print("PROBE_ERROR no AnimationPlayer")
		quit(1)
		return
	var library := animation_player.get_animation_library("")
	if library == null:
		print("PROBE_ERROR no default animation library")
		quit(1)
		return
	var index := _read_json(INDEX_PATH)
	var resolution: Dictionary = index.get("actions", {}).get("resolution", {}) if index.get("actions", {}) is Dictionary else {}
	var report := {"actions": {}, "track_path_samples": [], "available_animations": animation_player.get_animation_list()}
	var sample_paths_done := false
	for action in ACTIONS:
		var entry = resolution.get(action, {})
		var source_name := str(entry.get("resolved_animation", "")) if entry is Dictionary else ""
		if source_name.is_empty() or not library.has_animation(source_name):
			report["actions"][action] = {"error": "no resolved animation"}
			continue
		var animation := library.get_animation(source_name)
		var duration := animation.length
		var root_tracks := {}
		var track_paths: Array = []
		var other_track_types := {}
		for track_index in animation.get_track_count():
			var path := str(animation.track_get_path(track_index))
			var type_name := animation.track_get_type(track_index)
			track_paths.append(path)
			if not path.ends_with(":root.x"):
				var key := str(type_name)
				other_track_types[key] = int(other_track_types.get(key, 0)) + 1
				continue
			var key_count := animation.track_get_key_count(track_index)
			if key_count <= 0:
				root_tracks[str(type_name)] = {"key_count": 0}
				continue
			var first_value = animation.track_get_key_value(track_index, 0)
			var last_value = animation.track_get_key_value(track_index, key_count - 1)
			var first_time := animation.track_get_key_time(track_index, 0)
			var last_time := animation.track_get_key_time(track_index, key_count - 1)
			var track_entry := {
				"track_index": track_index,
				"track_type": int(type_name),
				"key_count": key_count,
				"first_time": snappedf(first_time, 0.001),
				"last_time": snappedf(last_time, 0.001),
			}
			if first_value is Vector3:
				var v := first_value as Vector3
				track_entry["first_value"] = _v3(first_value)
				track_entry["last_value"] = _v3(last_value)
				track_entry["min_x"] = snappedf(v.x, 0.0001)
				track_entry["max_x"] = snappedf(v.x, 0.0001)
				track_entry["min_y"] = snappedf(v.y, 0.0001)
				track_entry["max_y"] = snappedf(v.y, 0.0001)
				track_entry["min_z"] = snappedf(v.z, 0.0001)
				track_entry["max_z"] = snappedf(v.z, 0.0001)
				for key_index in key_count:
					var key_value: Vector3 = animation.track_get_key_value(track_index, key_index)
					track_entry["min_x"] = minf(track_entry["min_x"], snappedf(key_value.x, 0.0001))
					track_entry["max_x"] = maxf(track_entry["max_x"], snappedf(key_value.x, 0.0001))
					track_entry["min_y"] = minf(track_entry["min_y"], snappedf(key_value.y, 0.0001))
					track_entry["max_y"] = maxf(track_entry["max_y"], snappedf(key_value.y, 0.0001))
					track_entry["min_z"] = minf(track_entry["min_z"], snappedf(key_value.z, 0.0001))
					track_entry["max_z"] = maxf(track_entry["max_z"], snappedf(key_value.z, 0.0001))
			else:
				track_entry["value_kind"] = "non_vector3"
			root_tracks[str(type_name)] = track_entry
		if not sample_paths_done and track_paths.size() > 0:
			report["track_path_samples"] = track_paths.slice(0, 12)
			report["track_path_count"] = track_paths.size()
			sample_paths_done = true
		report["actions"][action] = {
			"source_animation": source_name,
			"duration_seconds": snappedf(duration, 0.001),
			"track_count": animation.get_track_count(),
			"root_tracks": root_tracks,
			"other_track_type_counts": other_track_types,
		}
	_write_json(REPORT_PATH, report)
	print("TASK_131_PROBE_DONE actions=%d" % report["actions"].size())
	quit(0)

func _v3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _read_json(path: String) -> Dictionary:
	var global_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(global_path):
		return {}
	var file := FileAccess.open(global_path, FileAccess.READ)
	if file == null:
		return {}
	var value = JSON.parse_string(file.get_as_text())
	file.close()
	return value if value is Dictionary else {}

func _write_json(path: String, value: Dictionary) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		print("PROBE_ERROR unable to write %s" % global_path)
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()
