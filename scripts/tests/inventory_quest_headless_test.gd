# PAUSED（2026-08-06）：本测试引用的村庄/玩家场景（expanded_starting_village.tscn / player.tscn 等）已被 TASK_074 清理，旧村庄玩法回归待新场景重建后恢复（见 PROJECT_STATUS）；当前不运行不删除，保留恢复路径。
extends SceneTree

## Headless integration test for inventory and quest management.

func _init() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	for action_name in ["toggle_inventory", "toggle_quest_log"]:
		if not InputMap.has_action(action_name):
			_fail("missing input action: " + action_name)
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
	var inventory_system := village.get_node_or_null("Player/InventorySystem") as Node
	var quest_system := village.get_node_or_null("VillageQuestSystem") as Node
	var inventory_panel := village.get_node_or_null("InventoryPanel") as CanvasLayer
	var quest_log_panel := village.get_node_or_null("QuestLogPanel") as CanvasLayer
	if character_system == null or inventory_system == null or quest_system == null \
		or inventory_panel == null or quest_log_panel == null:
		_fail("inventory or quest management nodes are missing")
		return

	var initial_inventory: Dictionary = inventory_system.call("get_inventory_snapshot")
	if int(initial_inventory.get("used_slots", 0)) != 1 \
		or int(inventory_system.call("get_item_count", "item.consumable.small_tonic")) != 1:
		_fail("starter inventory item is missing")
		return

	var quest_log: Array = quest_system.call("get_quest_log_snapshot")
	if quest_log.size() != 1 or int(quest_log[0].get("state", -1)) != 0:
		_fail("quest manager did not register the expected initial quest")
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

	var accepted: Dictionary = quest_system.call("interact_with_npc", elder, character_system, inventory_system)
	var progressed: Dictionary = quest_system.call("interact_with_npc", field_keeper, character_system, inventory_system)
	var completed: Dictionary = quest_system.call("interact_with_npc", elder, character_system, inventory_system)
	if int(accepted.get("state", -1)) != 1 \
		or int(progressed.get("state", -1)) != 2 \
		or int(completed.get("state", -1)) != 3:
		_fail("quest manager did not progress through all states")
		return

	var completed_inventory: Dictionary = inventory_system.call("get_inventory_snapshot")
	if int(completed_inventory.get("used_slots", 0)) != 1 \
		or int(inventory_system.call("get_item_count", "item.consumable.small_tonic")) != 3:
		_fail("quest item reward did not enter the inventory")
		return

	var completed_log: Array = quest_system.call("get_quest_log_snapshot")
	if completed_log.size() != 1 or str(completed_log[0].get("status_text", "")) != "已完成":
		_fail("completed quest is missing from the quest log")
		return

	var inventory_key := InputEventKey.new()
	inventory_key.keycode = KEY_B
	inventory_key.physical_keycode = KEY_B
	inventory_key.pressed = true
	inventory_panel.call("_unhandled_input", inventory_key)
	if not bool(inventory_panel.call("is_open")):
		_fail("B did not open the inventory panel")
		return
	inventory_panel.call("_unhandled_input", inventory_key)
	if bool(inventory_panel.call("is_open")):
		_fail("B did not close the inventory panel")
		return

	var quest_key := InputEventKey.new()
	quest_key.keycode = KEY_J
	quest_key.physical_keycode = KEY_J
	quest_key.pressed = true
	quest_log_panel.call("_unhandled_input", quest_key)
	if not bool(quest_log_panel.call("is_open")):
		_fail("J did not open the quest log panel")
		return
	quest_log_panel.call("_unhandled_input", quest_key)
	if bool(quest_log_panel.call("is_open")):
		_fail("J did not close the quest log panel")
		return

	print("INVENTORY_QUEST_TEST_PASS: item catalog, inventory reward, quest log, B panel and J panel are available")
	village.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("INVENTORY_QUEST_TEST_FAIL: " + message)
	quit(1)
