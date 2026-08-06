extends SceneTree

## TASK_089 runtime-entry regression test.
##
## This test instantiates the actual validation scene, then verifies the
## existing WorldData/Asset Catalog/WorldStreamRuntime path and the existing
## player controller without promoting the validation asset.

const ENTRY_SCENE_PATH := "res://scenes/generated/validation/runtime/task_089_single_chunk_runtime.tscn"
const PLAYER_SCRIPT := preload("res://scripts/3d/player_controller.gd")
const EXPECTED_ASSET_ID := "art.validation.environment.building.tea_house_a"
const EXPECTED_CHUNK_KEY := "Chunk_0_0"

var _failed := false

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load(ENTRY_SCENE_PATH) as PackedScene
	_assert_true(packed != null, "TASK_089 validation scene must load as PackedScene")
	if _failed:
		quit(1)
		return

	var entry := packed.instantiate()
	_assert_true(entry != null, "TASK_089 validation scene must instantiate")
	if _failed:
		quit(1)
		return
	root.add_child(entry)
	for _frame in range(8):
		await process_frame

	_assert_true(entry.has_method("get_state"), "runtime entry must expose a testable state")
	_assert_true(str(entry.get_state()) == "READY", "runtime entry must reach READY: %s" % str(entry.get_last_error()))
	_assert_true(str(entry.get_asset_id()) == EXPECTED_ASSET_ID, "runtime entry must select the stable tea-house asset_id")
	var asset_record: Dictionary = entry.get_asset_record()
	_assert_true(str(asset_record.get("status", "")) == "validation", "validation asset must remain validation")
	_assert_true(bool(asset_record.get("review_required", false)), "validation asset must keep review_required")
	_assert_true(bool(asset_record.get("material_status", {}).get("ok", false)), "catalog material gate must be complete")
	_assert_true(bool(asset_record.get("import_status", {}).get("ok", false)), "catalog import gate must be complete")

	var runtime: Node3D = entry.get_runtime()
	_assert_true(runtime != null, "runtime adapter node must exist")
	var chunk: Node3D = runtime.get_chunk_node(EXPECTED_CHUNK_KEY)
	_assert_true(chunk != null, "runtime adapter must instantiate the single Chunk")
	if chunk != null:
		_assert_true(runtime.get_stream_manager().get_chunk_state(EXPECTED_CHUNK_KEY) == "LOADED", "single Chunk must reach LOADED")

	var building: Node3D = entry.find_asset_node(EXPECTED_ASSET_ID)
	_assert_true(building != null, "runtime adapter must instantiate the registered building")
	if building != null:
		_assert_true(str(building.get_meta("asset_id", "")) == EXPECTED_ASSET_ID, "runtime building must retain asset_id metadata")
		_assert_true(absf(float(building.scale.x) - float(asset_record.get("standard_scale", 1.0))) < 0.001, "runtime must apply standard_scale")
		_assert_true(building.find_children("*", "CollisionShape3D", true, false).size() > 0, "runtime building must expose collision")
		_assert_true(_has_textured_material(building), "runtime building must expose imported textured material")

	var lod_value = asset_record.get("lod", {})
	var lod: Dictionary = lod_value if lod_value is Dictionary else {}
	var lod_paths_value = lod.get("paths", {})
	var lod_paths: Dictionary = lod_paths_value if lod_paths_value is Dictionary else {}
	for lod_name in ["lod0", "lod1", "lod2"]:
		var lod_path := str(lod_paths.get(lod_name, ""))
		_assert_true(lod_path != "", "%s path must be present" % lod_name)
		_assert_true((load(lod_path) as PackedScene) != null, "%s PackedScene must load" % lod_name)

	var player: CharacterBody3D = entry.get_player()
	var camera: Camera3D = entry.get_camera()
	_assert_true(player != null, "validation player must exist")
	_assert_true(camera != null and camera.current, "fixed exploration camera must be current")
	if player != null:
		_assert_true(player.get_script() == PLAYER_SCRIPT, "validation player must reuse player_controller.gd")
		_assert_true(player.find_children("*", "CollisionShape3D", true, false).size() > 0, "validation player must have a collision shape")
		var proxy := player.get_node_or_null("ValidationPlayerProxy") as Node3D
		_assert_true(proxy != null, "visual rework must expose the validation player proxy")
		if proxy != null:
			_assert_true(bool(proxy.get_meta("validation_proxy", false)), "player visual must be marked as a validation proxy")
			_assert_true(absf(float(proxy.get_meta("reference_height_m", 0.0)) - 1.55) < 0.001, "validation proxy reference height must be 1.55m")
			_assert_true(absf(float(proxy.get_meta("collision_radius_m", 0.0)) - 0.28) < 0.001, "validation proxy collision radius metadata must be 0.28m")
			var proxy_bounds := _proxy_world_bounds(proxy)
			_assert_true(absf(float(proxy_bounds.get("min_y", 999.0)) - player.global_position.y) < 0.06, "validation proxy feet must remain at the player ground position")
			_assert_true(absf(float(proxy_bounds.get("max_y", -999.0)) - (player.global_position.y + 1.55)) < 0.06, "validation proxy visible height must be 1.55m")
		var collision_node := player.get_node_or_null("PlayerCollision") as CollisionShape3D
		_assert_true(collision_node != null and collision_node.shape is CapsuleShape3D, "validation player must use a capsule collision")
		if collision_node != null and collision_node.shape is CapsuleShape3D:
			var capsule := collision_node.shape as CapsuleShape3D
			_assert_true(absf(capsule.height - 1.55) < 0.001, "validation player capsule height must be 1.55m")
			_assert_true(absf(capsule.radius - 0.28) < 0.001, "validation player capsule radius must be 0.28m")
	if camera != null:
		_assert_true(absf(camera.fov - 35.0) < 0.001, "fixed camera FOV must be 35 degrees")
		_assert_true(absf(float(camera.get_meta("horizontal_azimuth_deg", 0.0)) - 45.0) < 0.001, "fixed camera azimuth must be 45 degrees")
		_assert_true(absf(float(camera.get_meta("downward_pitch_deg", 0.0)) - 35.0) < 0.001, "fixed camera pitch profile must be 35 degrees")

	if player != null:
		entry.set_player_position(Vector3(-8.0, 0.0, 6.0))
		var movement_start := player.global_position
		Input.action_press("move_forward")
		for _frame in range(12):
			await physics_frame
		Input.action_release("move_forward")
		_assert_true(player.global_position.distance_to(movement_start) > 0.05, "existing player controller must move in the runtime entry")

		entry.set_player_position(Vector3(-8.0, 0.0, -1.6957647))
		player.set_click_move_target(Vector3(0.0, 0.0, -1.6957647))
		var wall_hit := false
		for _frame in range(180):
			await physics_frame
			if player.is_on_wall() or player.get_slide_collision_count() > 0:
				wall_hit = true
		print("TASK089_PLAYER_COLLISION_PROBE position=", player.global_position, " wall_hit=", wall_hit)
		_assert_true(wall_hit, "player must collide with the runtime building")
		_assert_true(player.global_position.x < 0.0, "player must not pass through the runtime building collision boundary")

		await process_frame
		var expected_camera_position := player.global_position + Vector3(14.0, 15.0, 14.0)
		_assert_true(camera.global_position.distance_to(expected_camera_position) < 0.1, "fixed camera must follow the player with the TASK_089 offset")

	_assert_true(entry.get_last_error().is_empty(), "runtime entry must not report a load error")

	if _failed:
		entry.queue_free()
		await process_frame
		quit(1)
		return

	print("MMORPG_WORLD_EDITOR_TASK089_RUNTIME_HEADLESS_PASS asset_id=", EXPECTED_ASSET_ID, " chunk=", EXPECTED_CHUNK_KEY, " player_collision=true")
	entry.queue_free()
	await process_frame
	quit(0)

func _has_textured_material(parent: Node) -> bool:
	var mesh_nodes: Array[Node] = parent.find_children("*", "MeshInstance3D", true, false)
	for node in mesh_nodes:
		var mesh_node := node as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		for surface_index in mesh_node.mesh.get_surface_count():
			var material: Material = mesh_node.material_override
			if material == null:
				material = mesh_node.mesh.surface_get_material(surface_index)
			if material is StandardMaterial3D:
				var standard_material := material as StandardMaterial3D
				if standard_material.albedo_texture != null and standard_material.normal_texture != null and standard_material.roughness_texture != null:
					return true
	return false

func _proxy_world_bounds(proxy: Node3D) -> Dictionary:
	var min_y := INF
	var max_y := -INF
	var mesh_nodes: Array[Node] = proxy.find_children("*", "MeshInstance3D", true, false)
	for value in mesh_nodes:
		var mesh_node := value as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			continue
		var local_bounds := mesh_node.get_aabb()
		for x in [local_bounds.position.x, local_bounds.position.x + local_bounds.size.x]:
			for y in [local_bounds.position.y, local_bounds.position.y + local_bounds.size.y]:
				for z in [local_bounds.position.z, local_bounds.position.z + local_bounds.size.z]:
					var world_point := mesh_node.global_transform * Vector3(float(x), float(y), float(z))
					min_y = minf(min_y, world_point.y)
					max_y = maxf(max_y, world_point.y)
	return {"min_y": min_y, "max_y": max_y}

func _assert_true(value: bool, message: String) -> void:
	if value:
		return
	_failed = true
	push_error("TASK089_RUNTIME_TEST_FAIL: " + message)
