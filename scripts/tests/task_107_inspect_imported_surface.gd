extends SceneTree

const BODY_PATH := "res://Assets_Game\character\art.validation.chapter01.human_body_base/human_body_base_source/human_body_base_source_game.glb"
var cloth_path := "res://data/world_editor/asset_processor/TASK_107/cloth_top_binding/cloth_top_bound_root_source.glb"

func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--cloth-path="):
			cloth_path = argument.trim_prefix("--cloth-path=")
	call_deferred("_run")

func _run() -> void:
	for label in ["BODY", "CLOTH"]:
		var path := BODY_PATH if label == "BODY" else cloth_path
		var packed := load(path) as PackedScene
		if packed == null:
			print(label, " LOAD_FAILED ", path)
			continue
		var instance := packed.instantiate() as Node3D
		root.add_child(instance)
		for value in instance.find_children("*", "MeshInstance3D", true, false):
			var mesh_instance := value as MeshInstance3D
			var array_mesh := mesh_instance.mesh as ArrayMesh
			print(label, " NODE=", mesh_instance.get_path(), " MESH=", array_mesh, " SKIN=", mesh_instance.skin, " SKELETON=", mesh_instance.skeleton)
			if array_mesh == null:
				continue
			var arrays := array_mesh.surface_get_arrays(0)
			print(label, " ARRAYS size=", arrays.size(), " vertices=", (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), " bones_type=", typeof(arrays[Mesh.ARRAY_BONES]), " weights_type=", typeof(arrays[Mesh.ARRAY_WEIGHTS]))
			var bones := arrays[Mesh.ARRAY_BONES] as PackedInt32Array
			var weights := arrays[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
			print(label, " BONES len=", bones.size(), " sample=", bones.slice(0, mini(bones.size(), 16)))
			print(label, " WEIGHTS len=", weights.size(), " sample=", weights.slice(0, mini(weights.size(), 16)))
		quit(0)
