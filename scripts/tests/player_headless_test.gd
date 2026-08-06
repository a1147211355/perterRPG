# PAUSED（2026-08-06）：本测试引用的村庄/玩家场景（expanded_starting_village.tscn / player.tscn 等）已被 TASK_074 清理，旧村庄玩法回归待新场景重建后恢复（见 PROJECT_STATUS）；当前不运行不删除，保留恢复路径。
extends SceneTree

## Import/runtime smoke test for the first playable 3D player slice.

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var player_scene := load("res://scenes/3d/player.tscn") as PackedScene
	if player_scene == null:
		push_error("PLAYER_TEST_FAIL: player scene could not be loaded")
		quit(1)
		return

	var player := player_scene.instantiate()
	root.add_child(player)
	await process_frame

	var animation_player := player.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		push_error("PLAYER_TEST_FAIL: imported AnimationPlayer was not found")
		quit(1)
		return

	var animations := animation_player.get_animation_list()
	print("PLAYER_TEST_ANIMATIONS=", animations)
	if not animation_player.has_animation("idle") or not animation_player.has_animation("walk") \
		or not animation_player.has_animation("run"):
		push_error("PLAYER_TEST_FAIL: idle/walk/run animations are missing")
		quit(1)
		return

	if not InputMap.has_action("move_forward") or not InputMap.has_action("move_back") \
		or not InputMap.has_action("move_left") or not InputMap.has_action("move_right") \
		or not InputMap.has_action("jump") or not InputMap.has_action("toggle_run"):
		push_error("PLAYER_TEST_FAIL: movement input actions are missing")
		quit(1)
		return

	var start_position: Vector3 = player.global_position
	Input.action_press("move_forward")
	for _frame in  range(8):
		await physics_frame
	Input.action_release("move_forward")
	if player.global_position.z >= start_position.z - 0.01:
		push_error("PLAYER_TEST_FAIL: forward input did not move the player")
		quit(1)
		return
	if absf(wrapf(player.rotation.y, -PI, PI)) > 0.05:
		push_error("PLAYER_TEST_FAIL: player visual facing does not match movement direction")
		quit(1)
		return
	if animation_player.current_animation != "walk":
		push_error("PLAYER_TEST_FAIL: movement did not switch to walk animation")
		quit(1)
		return

	for _frame in range(8):
		await physics_frame
	if animation_player.current_animation != "idle":
		push_error("PLAYER_TEST_FAIL: released input did not return to idle animation")
		quit(1)
		return
	player.queue_free()
	await process_frame

	var village_scene := load("res://scenes/3d/expanded_starting_village.tscn") as PackedScene
	if village_scene == null:
		push_error("PLAYER_TEST_FAIL: expanded village scene could not be loaded")
		quit(1)
		return
	var village := village_scene.instantiate()
	root.add_child(village)
	await process_frame

	var village_player := village.get_node_or_null("Player") as CharacterBody3D
	var village_camera := village.get_node_or_null("Camera3D") as Camera3D
	if village_player == null or village_camera == null:
		push_error("PLAYER_TEST_FAIL: main scene is missing Player or Camera3D")
		quit(1)
		return
	var environment_details := village.get_node_or_null("VillageEnvironmentDetails") as Node3D
	var npcs := village.get_node_or_null("NPCs") as Node3D
	if environment_details == null or environment_details.get_node_or_null("Hills") == null \
		or environment_details.get_node_or_null("Fields") == null \
		or environment_details.get_node_or_null("SmallClutter") == null:
		push_error("PLAYER_TEST_FAIL: village environment detail layers are missing")
		quit(1)
		return
	if npcs == null or npcs.get_child_count() < 4:
		push_error("PLAYER_TEST_FAIL: village NPC validation instances are missing")
		quit(1)
		return
	var battle_trial_npc := npcs.get_node_or_null("BattleTrialMaster") as Node3D
	if battle_trial_npc == null or str(battle_trial_npc.get("npc_id")) != "npc.sanhe_market.battle_trial_master":
		push_error("PLAYER_TEST_FAIL: battle trial NPC is missing or has the wrong id")
		quit(1)
		return
	if not village.has_method("_find_occluding_building"):
		push_error("PLAYER_TEST_FAIL: building occlusion hook is missing")
		quit(1)
		return
	var waterways := village.get_node_or_null("Waterways") as Node3D
	var structures := village.get_node_or_null("Structures") as Node3D
	var boundary := village.get_node_or_null("BoundaryCollision") as StaticBody3D
	if waterways == null or structures == null or boundary == null \
		or waterways.get_node_or_null("StreamWestCollisionLeft") == null \
		or waterways.get_node_or_null("StreamWestCollisionMiddle") == null \
		or waterways.get_node_or_null("StreamEastCollisionRight") == null \
		or structures.get_node_or_null("StoneBridgeWestCollision") == null \
		or structures.get_node_or_null("WoodBridgeCenterCollision") == null \
		or boundary.get_child_count() != 4:
		push_error("PLAYER_TEST_FAIL: bridge collision gaps or map boundary walls are missing")
		quit(1)
		return
	var west_bridge_hit := _raycast_collider(village.get_world_3d(), Vector3(-17.0, 0.1, 10.0), Vector3(-17.0, 0.1, 20.0), 1)
	var center_bridge_hit := _raycast_collider(village.get_world_3d(), Vector3(0.0, 0.1, 10.0), Vector3(0.0, 0.1, 20.0), 1)
	if west_bridge_hit == null or not str(west_bridge_hit.name).contains("StoneBridgeWestCollision") \
		or center_bridge_hit == null or not str(center_bridge_hit.name).contains("WoodBridgeCenterCollision"):
		push_error("PLAYER_TEST_FAIL: bridge lanes are not present in the collision gaps")
		quit(1)
		return
	village_player.global_position = Vector3(-17.0, 0.0, 10.0)
	village_player.velocity = Vector3.ZERO
	village_player.set_click_move_target(Vector3(-17.0, 0.0, 20.0))
	for _frame in range(150):
		await physics_frame
	if village_player.global_position.z < 19.0:
		push_error("PLAYER_TEST_FAIL: player could not traverse the west stone bridge")
		quit(1)
		return
	var village_animation_player := village_player.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if village_animation_player == null:
		push_error("PLAYER_TEST_FAIL: village player animation player is missing")
		quit(1)
		return
	var expected_camera_position: Vector3 = village_player.global_position + Vector3(-18.0, 24.0, -12.0)
	if village_camera.global_position.distance_to(expected_camera_position) > 0.05:
		push_error("PLAYER_TEST_FAIL: fixed-angle camera follow offset is incorrect")
		quit(1)
		return

	var village_start_position: Vector3 = village_player.global_position
	Input.action_press("move_forward")
	for _frame in range(8):
		await physics_frame
	Input.action_release("move_forward")
	var camera_forward := -village_camera.global_transform.basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()
	var village_delta := village_player.global_position - village_start_position
	village_delta.y = 0.0
	if village_delta.dot(camera_forward) <= 0.01:
		push_error("PLAYER_TEST_FAIL: W movement is not aligned with camera forward direction")
		quit(1)
		return
	var expected_yaw := atan2(-camera_forward.x, -camera_forward.z)
	if absf(wrapf(village_player.rotation.y - expected_yaw, -PI, PI)) > 0.05:
		push_error("PLAYER_TEST_FAIL: camera-relative movement facing is incorrect")
		quit(1)
		return

	Input.action_press("toggle_run")
	await process_frame
	await physics_frame
	Input.action_release("toggle_run")
	if not village_player.is_running():
		push_error("PLAYER_TEST_FAIL: Z run toggle did not enter run state")
		quit(1)
		return
	Input.action_press("move_forward")
	for _frame in range(4):
		await physics_frame
	Input.action_release("move_forward")
	if village_animation_player.current_animation != "run":
		push_error("PLAYER_TEST_FAIL: run state did not select run animation")
		quit(1)
		return
	await physics_frame
	Input.action_press("toggle_run")
	await process_frame
	await physics_frame
	Input.action_release("toggle_run")
	if village_player.is_running():
		push_error("PLAYER_TEST_FAIL: Z run toggle did not return to walk state")
		quit(1)
		return

	var click_world_target := village_player.global_position + Vector3(0.0, 0.0, -2.0)
	var click_event := InputEventMouseButton.new()
	click_event.button_index = MOUSE_BUTTON_LEFT
	click_event.pressed = true
	click_event.position = village_camera.unproject_position(click_world_target)
	village_player._unhandled_input(click_event)
	if not village_player.has_click_move_target():
		push_error("PLAYER_TEST_FAIL: left-click ground movement target was not accepted")
		quit(1)
		return

	var interaction := village.get_node_or_null("VillageInteraction") as Node
	var dialogue := village.get_node_or_null("VillageDialogue") as CanvasLayer
	if interaction == null or dialogue == null:
		push_error("PLAYER_TEST_FAIL: village interaction or dialogue node is missing")
		quit(1)
		return
	var npc := npcs.get_child(0) as Node3D
	var npc_screen_position := village_camera.unproject_position(npc.global_position + Vector3(0.0, 1.3, 0.0))
	var picked_npc := interaction.call("_pick_npc", npc_screen_position) as Node
	if picked_npc == null:
		push_error("PLAYER_TEST_FAIL: right-click NPC ray did not find an NPC")
		quit(1)
		return
	var right_click_event := InputEventMouseButton.new()
	right_click_event.button_index = MOUSE_BUTTON_RIGHT
	right_click_event.pressed = true
	right_click_event.position = npc_screen_position
	interaction.call("_unhandled_input", right_click_event)
	if not bool(dialogue.call("is_open")):
		push_error("PLAYER_TEST_FAIL: NPC dialogue did not open")
		quit(1)
		return
	dialogue.call("close_dialogue")
	dialogue.call("open_for_npc", battle_trial_npc)
	var battle_trial_button := dialogue.get("_battle_button") as Button
	if battle_trial_button == null or not battle_trial_button.visible:
		push_error("PLAYER_TEST_FAIL: battle trial dialogue button is missing")
		quit(1)
		return
	if not dialogue.has_signal("battle_trial_requested") or not ResourceLoader.exists("res://scenes/battle/debug_5v3_battle_3d.tscn"):
		push_error("PLAYER_TEST_FAIL: battle trial scene request bridge is missing")
		quit(1)
		return
	dialogue.call("close_dialogue")

	for _frame in range(8):
		await physics_frame
	village_player.velocity = Vector3.ZERO
	var jump_start_position := village_player.global_position
	Input.action_press("jump")
	await process_frame
	await physics_frame
	if village_player.velocity.y <= 0.0 or village_player.global_position.y <= jump_start_position.y + 0.01:
		Input.action_release("jump")
		push_error("PLAYER_TEST_FAIL: space jump did not lift the player")
		quit(1)
		return
	Input.action_release("jump")
	for _frame in range(60):
		await physics_frame
	if not village_player.is_on_floor() or absf(village_player.global_position.y - jump_start_position.y) > 0.15:
		push_error("PLAYER_TEST_FAIL: jump did not settle back on the village floor")
		quit(1)
		return

	print("PLAYER_TEST_PASS: run toggle, click movement, bridge gaps, boundary walls, NPC dialogue, battle trial entry and jump are available")
	village.queue_free()
	quit(0)

func _raycast_collider(world: World3D, ray_start: Vector3, ray_end: Vector3, collision_mask: int) -> Node:
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collision_mask = collision_mask
	var hit := world.direct_space_state.intersect_ray(query)
	return hit.get("collider") as Node if not hit.is_empty() else null
