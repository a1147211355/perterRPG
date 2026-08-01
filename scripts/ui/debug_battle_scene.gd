extends Node

@onready var coordinator: BattleCoordinator = $BattleCoordinator
@onready var battle_screen: BattleScreen = $BattleScreen


func _ready() -> void:
	battle_screen.setup(coordinator)
	coordinator.start_battle()
