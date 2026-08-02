extends Resource
class_name ActorData

@export var actor_id: String = ""
@export var display_name: String = ""
@export var max_hp: int = 1
@export var basic_attack_power: int = 0

# 首轮五人战斗字段。旧版原型字段保留，避免旧 Resource 无法加载。
@export var max_mp: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var speed: int = 0
@export var role_id: String = ""
@export var faction: String = ""
@export var skill_ids: Array[String] = []
@export var interrupt_cooldown_rounds: int = 2
@export var protection_resource_name: String = ""
@export var protection_resource_max: int = 0
@export var protection_resource_start: int = 0
