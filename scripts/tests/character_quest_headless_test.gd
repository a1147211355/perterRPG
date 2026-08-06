# PAUSED（2026-08-06）：本测试引用的村庄/玩家场景（expanded_starting_village.tscn / player.tscn 等）已被 TASK_074 清理，旧村庄玩法回归待新场景重建后恢复（见 PROJECT_STATUS）；当前不运行不删除，保留恢复路径。
extends SceneTree

## Headless integration test for the first character and quest slice.

func _init() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	if not InputMap.has_action("toggle_character_panel"):
		_fail("character panel input action is missing")
		return

	var village_scene := load("res://scenes/3d/expanded_starting_village.tscn") as PackedScene
	if village_scene == null:
		_fail("expanded village scene could not be loaded")
		return
	var village := village_scene.instantiate()
	root.add_child(village)
	await process_frame
	await physics_frame

	var character_system := village.get_node_or_null("Player/CharacterSystem") as Node
	var character_panel := village.get_node_or_null("CharacterPanel") as CanvasLayer
	var quest_system := village.get_node_or_null("VillageQuestSystem") as Node
	var quest_tracker := village.get_node_or_null("VillageQuestTracker") as CanvasLayer
	var dialogue := village.get_node_or_null("VillageDialogue") as CanvasLayer
	if character_system == null or character_panel == null or quest_system == null \
		or quest_tracker == null or dialogue == null:
		_fail("character, quest or UI nodes are missing")
		return

	var initial_profile: Dictionary = character_system.call("get_profile_snapshot")
	if int(initial_profile.get("level", 0)) != 1 \
		or int(initial_profile.get("experience", -1)) != 0 \
		or int(initial_profile.get("attack", 0)) != 24:
		_fail("initial character profile is incorrect")
		return

	var quest_snapshot: Dictionary = quest_system.call("get_snapshot")
	if int(quest_snapshot.get("state", -1)) != 0:
		_fail("quest did not start in NOT_STARTED state")
		return

	var npcs := village.get_node_or_null("NPCs") as Node3D
	if npcs == null:
		_fail("quest NPC container is missing")
		return
	var elder := npcs.get_node_or_null("VillageElder") as Node
	var field_keeper := npcs.get_node_or_null("FieldKeeper") as Node
	if elder == null or field_keeper == null:
		_fail("quest NPCs are missing")
		return

	var accepted: Dictionary = quest_system.call("interact_with_npc", elder, character_system)
	if int(accepted.get("state", -1)) != 1 or str(accepted.get("dialogue_text", "")).is_empty():
		_fail("elder did not accept the quest")
		return

	var progressed: Dictionary = quest_system.call("interact_with_npc", field_keeper, character_system)
	if int(progressed.get("state", -1)) != 2:
		_fail("field keeper did not advance the quest")
		return

	var completed: Dictionary = quest_system.call("interact_with_npc", elder, character_system)
	var completed_profile: Dictionary = character_system.call("get_profile_snapshot")
	if int(completed.get("state", -1)) != 3 \
		or int(completed_profile.get("level", 0)) != 2 \
		or int(completed_profile.get("gold", 0)) != 20 \
		or int(completed_profile.get("experience", -1)) != 20:
		_fail("quest completion did not grant expected character reward")
		return

	dialogue.call("open_for_npc", elder, str(completed.get("dialogue_text", "")), completed)
	if not bool(dialogue.call("is_open")):
		_fail("quest dialogue did not open")
		return
	dialogue.call("close_dialogue")

	var character_key := InputEventKey.new()
	character_key.keycode = KEY_C
	character_key.physical_keycode = KEY_C
	character_key.pressed = true
	character_panel.call("_unhandled_input", character_key)
	if not bool(character_panel.call("is_open")):
		_fail("C did not open the character panel")
		return
	character_panel.call("_unhandled_input", character_key)
	if bool(character_panel.call("is_open")):
		_fail("C did not close the character panel")
		return

	print("CHARACTER_QUEST_TEST_PASS: profile, C panel, quest dialogue, progression and reward are available")
	village.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("CHARACTER_QUEST_TEST_FAIL: " + message)
	quit(1)
