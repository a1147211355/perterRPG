extends RefCounted
class_name PlayerCharacterState

## Mutable exploration profile. It is intentionally independent from UI and
## battle rules so it can later be connected to save data and ActorState.

signal changed

var data: PlayerCharacterData
var level: int = 1
var experience: int = 0
var experience_to_next_level: int = 100
var gold: int = 0
var max_hp: int = 1
var current_hp: int = 1
var max_mp: int = 0
var current_mp: int = 0
var attack: int = 0
var defense: int = 0
var speed: int = 0


func _init(character_data: PlayerCharacterData) -> void:
	data = character_data
	if data == null:
		data = PlayerCharacterData.new()
	level = maxi(1, data.starting_level)
	experience = maxi(0, data.starting_experience)
	experience_to_next_level = maxi(1, data.first_level_experience)
	gold = maxi(0, data.starting_gold)
	max_hp = maxi(1, data.starting_max_hp)
	current_hp = max_hp
	max_mp = maxi(0, data.starting_max_mp)
	current_mp = max_mp
	attack = maxi(0, data.starting_attack)
	defense = maxi(0, data.starting_defense)
	speed = maxi(0, data.starting_speed)


func add_experience(amount: int) -> Dictionary:
	var gained := maxi(0, amount)
	if gained == 0:
		return {"amount": 0, "level_ups": 0, "level": level}

	experience += gained
	var level_ups := 0
	while experience >= experience_to_next_level:
		experience -= experience_to_next_level
		level += 1
		level_ups += 1
		_apply_level_growth()
		experience_to_next_level = maxi(1, int(round(float(experience_to_next_level) * data.experience_growth)))
	changed.emit()
	return {"amount": gained, "level_ups": level_ups, "level": level}


func add_gold(amount: int) -> int:
	gold = maxi(0, gold + amount)
	changed.emit()
	return gold


func _apply_level_growth() -> void:
	max_hp += data.level_hp_growth
	current_hp = max_hp
	max_mp += data.level_mp_growth
	current_mp = max_mp
	attack += data.level_attack_growth
	defense += data.level_defense_growth
	speed += data.level_speed_growth


func get_snapshot() -> Dictionary:
	return {
		"character_id": data.character_id,
		"display_name": data.display_name,
		"role_name": data.role_name,
		"portrait_path": data.portrait_path,
		"level": level,
		"experience": experience,
		"experience_to_next_level": experience_to_next_level,
		"gold": gold,
		"max_hp": max_hp,
		"current_hp": current_hp,
		"max_mp": max_mp,
		"current_mp": current_mp,
		"attack": attack,
		"defense": defense,
		"speed": speed,
	}
