extends Node3D
class_name Chapter01SpecializationBattleScene

## Logic-only adapter for a future fixed-camera 3D presentation scene.
## The art scene is intentionally injected later instead of hard-coded here.

const VALIDATION_ENCOUNTER := "res://data/encounters/chapter01_specialization_validation_5v3.json"

@export var presentation_scene: PackedScene
var battle_scene: Node3D


func _ready() -> void:
	if presentation_scene == null:
		push_warning("Chapter01SpecializationBattleScene: assign a new presentation scene before use")
		return
	battle_scene = presentation_scene.instantiate() as Node3D
	if battle_scene == null:
		push_error("Chapter01SpecializationBattleScene: failed to instantiate base battle scene")
		return
	battle_scene.name = "Chapter01SpecializationBattlePresentation"
	var coordinator := battle_scene.get_node_or_null("BattleCoordinator") as BattleCoordinator
	if coordinator == null:
		push_error("Chapter01SpecializationBattleScene: base scene has no BattleCoordinator")
		battle_scene.queue_free()
		battle_scene = null
		return
	coordinator.encounter_path = VALIDATION_ENCOUNTER
	add_child(battle_scene)
