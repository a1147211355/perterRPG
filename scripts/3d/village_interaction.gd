extends Node

## Minimal exploration interaction bridge. It translates a right-click ray hit
## into a request for the local dialogue presentation node.

const NPC_COLLISION_MASK := 4
const BATTLE_TRIAL_NPC_ID := "npc.sanhe_market.battle_trial_master"

@onready var _world: Node3D = get_parent() as Node3D
@onready var _camera: Camera3D = _world.get_node_or_null("Camera3D") as Camera3D
@onready var _dialogue: CanvasLayer = _world.get_node_or_null("VillageDialogue") as CanvasLayer
@onready var _quest_system: Node = _world.get_node_or_null("VillageQuestSystem")
@onready var _character_system: Node = _world.get_node_or_null("Player/CharacterSystem")
@onready var _inventory_system: Node = _world.get_node_or_null("Player/InventorySystem")

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_RIGHT or not mouse_event.pressed:
		return
	if _camera == null or _dialogue == null:
		return

	var npc := _pick_npc(mouse_event.position)
	if npc == null:
		return
	var quest_info: Dictionary = {}
	var npc_id := str(npc.get("npc_id"))
	if npc_id != BATTLE_TRIAL_NPC_ID and _quest_system != null and _quest_system.has_method("interact_with_npc"):
		quest_info = _quest_system.call("interact_with_npc", npc, _character_system, _inventory_system)
	_dialogue.call("open_for_npc", npc, str(quest_info.get("dialogue_text", "")), quest_info)
	get_viewport().set_input_as_handled()

func _pick_npc(screen_position: Vector2) -> Node:
	var ray_start := _camera.project_ray_origin(screen_position)
	var ray_end := ray_start + _camera.project_ray_normal(screen_position) * 200.0
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collision_mask = NPC_COLLISION_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := _world.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null

	var current := hit.get("collider") as Node
	while current != null and current != _world:
		if current.is_in_group("village_npc"):
			return current
		current = current.get_parent()
	return null
