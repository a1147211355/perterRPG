extends Node3D

## Static validation NPC. It owns presentation and stable identity metadata;
## quest progression remains in VillageQuestSystem.

@export var npc_id: String = "npc.sanhe_market.villager"
@export var display_name: String = "村民"
@export var idle_yaw_degrees: float = 0.0
@export_multiline var dialogue_text: String = "欢迎来到三河集。"

func _ready() -> void:
	add_to_group("village_npc")
	rotation.y = deg_to_rad(idle_yaw_degrees)
	var animation_player := find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		push_warning("VILLAGE_NPC: AnimationPlayer was not found for " + display_name)
	elif animation_player.has_animation("idle"):
		animation_player.play("idle")

	var nameplate := get_node_or_null("Nameplate") as Label3D
	if nameplate != null:
		nameplate.text = display_name
