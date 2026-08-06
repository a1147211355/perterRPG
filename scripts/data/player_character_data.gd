extends Resource
class_name PlayerCharacterData

## Static starting data for the single-player exploration character.
## Runtime changes are kept in PlayerCharacterState instead of this resource.

@export var character_id: String = "character.player_avatar"
@export var display_name: String = "三河行者"
@export var role_name: String = "重甲战士"
@export var portrait_path: String = ""
@export var starting_level: int = 1
@export var starting_experience: int = 0
@export var starting_gold: int = 0
@export var starting_max_hp: int = 130
@export var starting_max_mp: int = 50
@export var starting_attack: int = 24
@export var starting_defense: int = 12
@export var starting_speed: int = 8
@export var first_level_experience: int = 100
@export var experience_growth: float = 1.25
@export var level_hp_growth: int = 20
@export var level_mp_growth: int = 5
@export var level_attack_growth: int = 3
@export var level_defense_growth: int = 2
@export var level_speed_growth: int = 1
