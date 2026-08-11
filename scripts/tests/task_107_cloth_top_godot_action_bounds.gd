extends SceneTree

const PATH := "res://Assets_Game\character\art.validation.chapter01.shared_armor_set_a/cloth_top/binding_validation/cloth_top_bound_source_game.glb"
const BODY_PATH := "res://Assets_Game\character\art.validation.chapter01.human_body_base/human_body_base_source/human_body_base_source_game.glb"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load(PATH) as PackedScene
	var instance := packed.instantiate() as Node3D
	var body_packed := load(BODY_PATH) as PackedScene
	var body_instance := body_packed.instantiate() as Node3D
	root.add_child(instance)
	root.add_child(body_instance)
	var player := instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var body_player := body_instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	print("PLAYERS", player)
	print("CLOTH TREE", instance.get_children())
	for value in instance.find_children("*", "", true, false):
		print("CLOTH NODE ", value.get_path(), " class=", value.get_class())
	for value in instance.find_children("*", "MeshInstance3D", true, false):
		var cloth_mesh := value as MeshInstance3D
		var resolved := cloth_mesh.get_node_or_null(cloth_mesh.skeleton)
		print("CLOTH MESH PATH=", cloth_mesh.get_path(), " LOCAL=", cloth_mesh.transform, " GLOBAL=", cloth_mesh.global_transform, " SKELETON=", cloth_mesh.skeleton, " RESOLVED=", resolved, " RESOLVED_CLASS=", resolved.get_class() if resolved != null else "null", " SKIN=", cloth_mesh.skin)
		if cloth_mesh.skin != null:
			var cloth_skeleton := resolved as Skeleton3D
			print("CLOTH SKELETON FLAGS show_rest_only=", cloth_skeleton.show_rest_only if cloth_skeleton != null else "null", " animate=", cloth_skeleton.animate_physical_bones if cloth_skeleton != null else "null")
			print("CLOTH ALL BINDS count=", cloth_mesh.skin.get_bind_count())
			for bind_index in cloth_mesh.skin.get_bind_count():
				print("CLOTH BIND ", bind_index, " bone=", cloth_mesh.skin.get_bind_bone(bind_index), " pose=", cloth_mesh.skin.get_bind_pose(bind_index))
	for value in body_instance.find_children("*", "MeshInstance3D", true, false):
		var body_mesh := value as MeshInstance3D
		var body_resolved := body_mesh.get_node_or_null(body_mesh.skeleton)
		print("BODY MESH PATH=", body_mesh.get_path(), " LOCAL=", body_mesh.transform, " GLOBAL=", body_mesh.global_transform, " SKELETON=", body_mesh.skeleton, " RESOLVED=", body_resolved, " RESOLVED_CLASS=", body_resolved.get_class() if body_resolved != null else "null", " SKIN=", body_mesh.skin)
		if body_mesh.skin != null:
			var body_skeleton := body_resolved as Skeleton3D
			print("BODY SKELETON FLAGS show_rest_only=", body_skeleton.show_rest_only if body_skeleton != null else "null", " animate=", body_skeleton.animate_physical_bones if body_skeleton != null else "null")
			print("BODY SKIN BINDS=", body_mesh.skin.get_bind_count(), "FIRST=", body_mesh.skin.get_bind_bone(0), " ", body_mesh.skin.get_bind_pose(0))
	for value in instance.find_children("*", "MeshInstance3D", true, false):
		var cloth_mesh_for_skin := value as MeshInstance3D
		if cloth_mesh_for_skin.skin != null:
			print("CLOTH SKIN BINDS=", cloth_mesh_for_skin.skin.get_bind_count(), "FIRST=", cloth_mesh_for_skin.skin.get_bind_bone(0), " ", cloth_mesh_for_skin.skin.get_bind_pose(0))
	if player != null:
		var debug_animation := player.get_animation("idle_Slot")
		if debug_animation != null:
			for track_index in mini(debug_animation.get_track_count(), 12):
				print("CLOTH TRACK ", track_index, " ", debug_animation.track_get_path(track_index))
	if body_player != null:
		var body_animation := body_player.get_animation("idle_Slot")
		if body_animation != null:
			for track_index in mini(body_animation.get_track_count(), 12):
				print("BODY TRACK ", track_index, " ", body_animation.track_get_path(track_index))
	for requested in ["idle_Slot", "walk_Slot", "attack_Slot", "cast_Slot", "death_Slot"]:
		if player == null or not _has_animation(player, requested):
			print(requested, " missing")
			continue
		player.play(requested)
		player.seek(0.35, true)
		body_player.play(requested)
		body_player.seek(0.35, true)
		await process_frame
		print(requested, " cloth=", _bounds(instance), " body=", _bounds(body_instance), " cloth_pose=", _pose(instance), " body_pose=", _pose(body_instance))
	quit(0)

func _has_animation(player: AnimationPlayer, name: String) -> bool:
	for library_name in player.get_animation_library_list():
		var library := player.get_animation_library(library_name)
		if library != null and library.has_animation(name):
			return true
	return false

func _bounds(instance: Node3D) -> Dictionary:
	var initialized := false
	var result := AABB()
	for value in instance.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := value as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var box := mesh_instance.get_aabb()
		var transform := mesh_instance.global_transform
		for corner_value in [box.position, Vector3(box.end.x, box.position.y, box.position.z), Vector3(box.position.x, box.end.y, box.position.z), Vector3(box.position.x, box.position.y, box.end.z), Vector3(box.end.x, box.end.y, box.position.z), Vector3(box.end.x, box.position.y, box.end.z), Vector3(box.position.x, box.end.y, box.end.z), box.end]:
			var point: Vector3 = transform * corner_value
			if not initialized:
				result = AABB(point, Vector3.ZERO)
				initialized = true
			else:
				result = result.expand(point)
	return {"position": result.position, "size": result.size}

func _pose(instance: Node3D) -> Dictionary:
	var skeleton := instance.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return {}
	var result := {}
	for bone_name in ["root.x", "spine_02.x", "shoulder.l", "arm_stretch.l"]:
		var index := skeleton.find_bone(bone_name)
		if index >= 0:
			result[bone_name] = skeleton.get_bone_pose(index)
	return result
