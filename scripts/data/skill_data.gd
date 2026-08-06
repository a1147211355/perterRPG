extends Resource
class_name SkillData

enum EffectType { DAMAGE, DEFEND, HEAL, GUARD, BREAK_ARMOR, AREA_DAMAGE, GROUP_GUARD }
enum TargetType { NONE, SINGLE_ENEMY, ALL_ENEMIES, SINGLE_ALLY, ALL_ALLIES }

@export var skill_id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var effect_type: EffectType = EffectType.DAMAGE

# 第一章内容登记字段。旧 debug 技能默认保持 debug 状态。
@export var content_status: String = "debug"
@export var class_id: String = ""
@export var specialization_id: String = ""

# 旧版原型使用 value；新战斗数据使用下面的字段。
@export var value: int = 0
@export var power: int = 0
@export var mp_cost: int = 0
@export var target_type: TargetType = TargetType.NONE
@export var duration: int = 0
@export var armor_break_amount: int = 0
@export var protection_ratio: float = 0.0
@export var transfer_ratio: float = 0.0
@export var damage_reduction_ratio: float = 0.5
@export var resource_cost: int = 0
@export var resource_gain: int = 0
@export var delay_rounds: int = 0
@export var cooldown_rounds: int = 0
@export var interrupts_player_delayed_actions: bool = false
@export var cast_time_seconds: float = 0.0
@export var can_be_interrupted: bool = false
@export var danger_level: int = 1
@export var response_hint: String = ""
