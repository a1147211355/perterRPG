extends SceneTree

## TASK_107 cloth_top derived-binding import gate.
## Read-only validation: this script never edits the source or derived GLBs.

const OUTPUT_ROOT := "res://data/world_editor/asset_processor/TASK_107/cloth_top_binding"
const LOD_PATHS := [
	"res://Assets_Game\character\art.validation.chapter01.shared_armor_set_a/cloth_top/binding_validation/cloth_top_bound_source_game.glb",
	"res://Assets_Game\character\art.validation.chapter01.shared_armor_set_a/cloth_top/binding_validation/cloth_top_bound_source_lod1.glb",
	"res://Assets_Game\character\art.validation.chapter01.shared_armor_set_a/cloth_top/binding_validation/cloth_top_bound_source_lod2.glb",
]

var failed := false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var records: Array[Dictionary] = []
	for path in LOD_PATHS:
		var record := _inspect(path)
		records.append(record)
		if str(record.get("status", "")) != "completed":
			failed = true
	var report := {
		"schema": "task_107_cloth_top_binding_godot_import_check_v1",
		"task_id": "TASK_107",
		"component_id": "cloth_top",
		"status": "failed" if failed else "completed_headless_scene_import",
		"body_mesh_exported": false,
		"physics_collision_generated": false,
		"skin_target_skeleton_id": "rig.humanoid.chapter01.v1",
		"target_body_id": "art.validation.chapter01.human_body_base",
		"lods": records,
		"notes": [
			"This report validates the derived binding GLBs only; the user-provided Raw GLBs remain unchanged.",
			"Godot import and scene structure do not replace fixed-oblique body-fit/action visual acceptance.",
		]
		}
	_write_json(OUTPUT_ROOT.path_join("TASK_107_cloth_top_binding_godot_import_check.json"), report)
	print("TASK107_CLOTH_TOP_BINDING_IMPORT_CHECK status=%s" % report.status)
	quit(1 if failed else 0)

func _inspect(path: String) -> Dictionary:
	var record := {
		"path": path,
		"status": "failed",
		"mesh_count": 0,
		"skeleton_count": 0,
		"bone_count": 0,
		"animation_player_count": 0,
		"animation_names": [],
		"skinned_mesh_count": 0,
		"collision_node_count": 0,
		"bounds": {},
		"errors": [],
	}
	var packed := load(path) as PackedScene
	if packed == null:
		record.errors.append("unable to load PackedScene")
		return record
	var instance := packed.instantiate() as Node3D
	if instance == null:
		record.errors.append("GLB did not instantiate as Node3D")
		return record
	root.add_child(instance)
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	var skeletons := instance.find_children("*", "Skeleton3D", true, false)
	var players := instance.find_children("*", "AnimationPlayer", true, false)
	var collision_nodes := instance.find_children("*", "CollisionObject3D", true, false)
	record.mesh_count = meshes.size()
	record.skeleton_count = skeletons.size()
	record.animation_player_count = players.size()
	record.collision_node_count = collision_nodes.size()
	var names: Array[String] = []
	for value in players:
		var player := value as AnimationPlayer
		if player == null:
			continue
		for library_name in player.get_animation_library_list():
			var library := player.get_animation_library(library_name)
			if library == null:
				continue
			for animation_name in library.get_animation_list():
				if not names.has(str(animation_name)):
					names.append(str(animation_name))
	record.animation_names = names
	var initialized := false
	var combined := AABB()
	for value in meshes:
		var mesh_instance := value as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		if mesh_instance.skin != null:
			record.skinned_mesh_count += 1
		var local_box := mesh_instance.get_aabb()
		var transform := mesh_instance.global_transform
		for corner_value in _corners(local_box):
			var corner: Vector3 = corner_value
			var point := transform * corner
			if not initialized:
				combined = AABB(point, Vector3.ZERO)
				initialized = true
			else:
				combined = combined.expand(point)
	if initialized:
		record.bounds = {"position": [combined.position.x, combined.position.y, combined.position.z], "size": [combined.size.x, combined.size.y, combined.size.z]}
	for value in skeletons:
		var skeleton := value as Skeleton3D
		if skeleton != null:
			record.bone_count = maxi(record.bone_count, skeleton.get_bone_count())
	if record.mesh_count != 1:
		record.errors.append("expected exactly one wearable mesh; body mesh exclusion is not proven")
	if record.skeleton_count != 1 or record.bone_count != 68:
		record.errors.append("expected one 68-bone TASK_106 skeleton")
	if record.skinned_mesh_count != 1:
		record.errors.append("expected the wearable mesh to carry a Godot Skin")
	if record.animation_player_count < 1 or record.animation_names.is_empty():
		record.errors.append("expected imported body action library")
	if record.collision_node_count != 0:
		record.errors.append("wearable binding validation must not add collision nodes")
	record.status = "completed" if record.errors.is_empty() else "failed"
	instance.queue_free()
	return record

func _corners(box: AABB) -> Array[Vector3]:
	return [
		box.position,
		Vector3(box.end.x, box.position.y, box.position.z),
		Vector3(box.position.x, box.end.y, box.position.z),
		Vector3(box.position.x, box.position.y, box.end.z),
		Vector3(box.end.x, box.end.y, box.position.z),
		Vector3(box.end.x, box.position.y, box.end.z),
		Vector3(box.position.x, box.end.y, box.end.z),
		box.end,
	]

func _write_json(path: String, value: Dictionary) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global_path.get_base_dir())
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		push_error("TASK107_CLOTH_TOP_BINDING_IMPORT_CHECK: unable to write report")
		return
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()
