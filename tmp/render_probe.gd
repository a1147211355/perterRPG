extends SceneTree
## Probe: can SubViewport render and return an image in this driver mode?
func _init() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = World3D.new()
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#334455")
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	await process_frame
	await process_frame
	var img := vp.get_texture().get_image()
	print("RENDER_PROBE image=%s" % ("non-null" if img != null else "NULL"))
	if img != null:
		var path := ProjectSettings.globalize_path("res://tmp/render_probe.png")
		img.save_png(path)
		print("RENDER_PROBE saved")
	quit(0)
