extends SceneTree

## Loads an external Pixal3D GLB through Godot's GLTF importer without copying it
## into the project or changing project metadata. The first user argument is the
## absolute GLB path.

func _init() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or str(args[0]).strip_edges() == "":
		_fail("missing external GLB path")
		return
	var glb_path := str(args[0]).replace("\\", "/")
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_file(glb_path, state)
	if error != OK:
		_fail("GLTF append failed: %s (%s)" % [glb_path, error])
		return
	var root := document.generate_scene(state)
	if root == null:
		_fail("GLTF scene generation returned null")
		return
	var animation_player := root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		root.free()
		_fail("generated GLB has no AnimationPlayer")
		return
	var animations := animation_player.get_animation_list()
	var required := ["idle", "walk", "run", "attack", "defend", "cast", "hit", "death", "flee", "jump"]
	for animation_name in required:
		if not animations.has(animation_name):
			root.free()
			_fail("missing runtime animation: " + animation_name + "; got=" + ",".join(animations))
			return
		var animation := animation_player.get_animation(animation_name)
		if animation == null or animation.get_track_count() <= 0:
			root.free()
			_fail("runtime animation has no tracks: " + animation_name)
			return
	print("PIXAL3D_CHARACTER_GLB_TEST_PASS animations=", ",".join(animations), " tracks_checked=", required.size())
	root.free()
	quit(0)


func _fail(message: String) -> void:
	push_error("PIXAL3D_CHARACTER_GLB_TEST_FAIL: " + message)
	quit(1)
