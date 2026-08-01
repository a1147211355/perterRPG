extends Node
class_name PlayerCharacterSystem

## Scene-facing adapter for the runtime player profile.

signal profile_changed(snapshot: Dictionary)

@export var character_data: PlayerCharacterData

var _profile: PlayerCharacterState


func _ready() -> void:
	if character_data == null:
		character_data = PlayerCharacterData.new()
	_profile = PlayerCharacterState.new(character_data)
	_profile.changed.connect(_on_profile_changed)
	profile_changed.emit(_profile.get_snapshot())


func get_profile() -> PlayerCharacterState:
	return _profile


func get_profile_snapshot() -> Dictionary:
	return _profile.get_snapshot() if _profile != null else {}


func add_experience(amount: int) -> Dictionary:
	if _profile == null:
		return {"amount": 0, "level_ups": 0, "level": 0}
	return _profile.add_experience(amount)


func add_gold(amount: int) -> int:
	if _profile == null:
		return 0
	return _profile.add_gold(amount)


func _on_profile_changed() -> void:
	if _profile != null:
		profile_changed.emit(_profile.get_snapshot())
