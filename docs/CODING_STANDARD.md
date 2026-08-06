# CODING STANDARD DOCUMENT

Godot 游戏代码开发规范

版本：
v1.2（3D 项目方向同步稿）

状态：
与当前架构、首轮玩法和 3D 目标表现层一致的编码基线

说明：
本规范约束 Godot 项目的新代码、系统扩展、数据接入和 AI 协作修改。现有原型代码不要求立即全部重构，但所有新增功能必须逐步靠拢本规范。

内容来源边界：产品和章节脉络读取 `docs/README.md`、`docs/GAME_DESIGN.md` 和 `docs/FIRST_CHAPTER_DESIGN.md`；角色、种族、职业、专精、副本和地图具体设定读取 `docs/CONTENT_INDEX.md` 指向的单体文档；稳定 ID、状态和运行时来源读取 `docs/GAME_CONTENT_DATABASE.md`。代码、场景和资源不得自行创造未登记的正式内容，也不得把单体设定隐藏在脚本注释或节点名称中。


---


# 一、目标


代码需要同时服务于：


- 当前单机五人队伍调试。
- 一个村庄和独立战斗场景的玩法闭环。
- 中国元素风格化 3D 表现层，以及独立 Exploration/Battle 固定斜俯视 Camera Rig 的逐步迁移。
- 后续多人在线和服务器权威扩展。
- Godot 场景、Resource、JSON 和运行时状态的清晰分工。


核心目标：


- 清晰。
- 稳定。
- 可测试。
- 可扩展。
- 易维护。


代码不是为了让单个场景“现在能运行”，而是为了让系统后续还能继续开发和替换。


---


# 二、核心开发原则


## 2.1 模块化


每个系统拥有明确边界，禁止用一个脚本管理玩家、地图、战斗、背包、任务、存档和 UI 的全部逻辑。


## 2.2 单一职责


一个脚本只负责一个主要职责。复杂对象可以由多个小模块协作，但不为了形式上的拆分制造无法独立理解的碎片脚本。


## 2.3 小步修改


- 优先复用已有数据和流程。
- 一次只完成一个可验证的功能切片。
- 不为小功能重写整个系统。
- 不在没有设计和架构确认时引入新框架或新全局管理器。


## 2.4 可测试优先


核心规则应尽量不依赖场景节点、动画和 UI，这样可以进行无界面加载、数据校验和规则测试。


---


# 三、代码分层与依赖方向


项目代码按以下四层理解：


| 层 | 主要内容 | 可以依赖 |
|---|---|---|
| 表现层 | 场景、节点、动画、UI、输入反馈 | 流程层、数据读取接口 |
| 流程与会话层 | GameFlow、PartySession、BattleCoordinator | 规则层、数据层 |
| 规则与领域层 | BattleRules、BattleResolver、BattleAI、状态计算 | 数据定义和运行时状态 |
| 数据与持久化层 | Resource、JSON、运行时状态、Save | 基础工具，不依赖 UI |


依赖原则：


- UI 不直接修改战斗 HP、MP、状态和胜负。
- 规则层不引用 Control、Node2D、Node3D、Sprite2D、CharacterBody2D、CharacterBody3D、Camera2D、Camera3D、动画播放器或具体场景节点。
- 3D 表现节点只属于表现层；模型、材质、骨骼、动画和摄像机不得直接修改战斗规则或持久化数据。
- 数据定义不调用战斗逻辑。
- GameFlow 负责协调，不把所有系统逻辑写进自身。
- 跨层通信通过明确接口、信号或事件完成。


---


# 四、目录结构规范


当前项目以已有目录为准，不为了套用示例立即搬迁文件。新代码可以逐步采用以下组织方式：


```text
scenes/
  battle/
  map/
  player/
  ui/

scripts/
  data/
  flow/
  map/
  party/
  battle/
  player/
  ui/
  utils/

data/
  actors/
  skills/
  map/
  encounters/          # 后续
  items/               # 后续
  equipment/           # 后续
  quests/              # 后续
  npcs/                # 后续

assets/
  characters/
  props/
  map/
  generated/

docs/
tasks/
```


当前已经存在的 `scripts/battle_controller.gd`、`scripts/battle_ui.gd`、`scripts/data/actor_data.gd` 和 `scripts/data/skill_data.gd` 继续作为原型文件使用；后续新增文件不应继续扩大单个原型脚本的职责。


---


# 五、命名规范


## 5.1 文件名


使用小写 `snake_case`：


```text
player_controller.gd
battle_session.gd
actor_data.gd
misty_valley_village_start.gd
```


## 5.2 类名


使用 `PascalCase`：


```gdscript
class_name BattleSession
class_name ActorData
```


## 5.3 变量、方法和信号


- 变量和方法使用 `snake_case`。
- 信号使用描述状态变化或事件的名称，例如 `health_changed`、`phase_changed`、`battle_ended`。
- 布尔变量使用 `is_`、`has_`、`can_` 等前缀，例如 `is_alive`、`can_act`。
- 私有变量和方法使用单个下划线前缀，例如 `_session_id`、`_validate_bindings`。


## 5.4 常量和枚举


- 常量使用 `UPPER_SNAKE_CASE`。
- 枚举名称使用 `PascalCase`，成员使用能够表达含义的 `UPPER_SNAKE_CASE`。


```gdscript
const DEFAULT_ENEMY_COUNT: int = 3

enum BattlePhase {
    COMMAND,
    RESOLVE,
    BATTLE_END,
}
```


---


# 六、GDScript 脚本规范


推荐顺序：


```gdscript
extends Node
class_name ExampleSystem

signal example_changed(value: int)

enum ExampleState {
    IDLE,
}

const DEFAULT_VALUE: int = 0

@export var config: Resource
@onready var label: Label = $Label

var current_value: int = DEFAULT_VALUE
var _internal_state: int = 0

func _ready() -> void:
    pass

func public_method() -> void:
    pass

func _private_method() -> void:
    pass
```


要求：


- 公共方法和信号参数尽量写明类型。
- 重要变量、返回值和集合尽量使用静态类型。
- `Variant` 主要用于 JSON、外部配置和不确定数据的边界处。
- 读取外部数据后尽快完成类型校验，不让未校验的字典扩散到整个系统。
- 不在函数中隐藏修改全局状态的副作用。
- 单个脚本过长或同时承担多个层级职责时，应先拆分职责再继续添加功能。


---


# 七、场景与节点规范


## 7.1 场景职责


场景负责节点组合、资源绑定和表现层结构；脚本负责节点行为；规则和数据状态不应只存在于场景树中。


## 7.2 节点引用


- 优先使用稳定的节点路径、`@onready` 和明确类型。
- 不在多个脚本中重复寻找同一节点并修改其核心状态。
- 节点不存在时必须给出上下文明确的错误或警告。
- 场景脚本应通过接口或信号向流程层提出请求，不直接跨场景修改其他系统。


## 7.3 组件化边界


只有在以下情况之一成立时才拆成独立组件：


- 该功能在多个场景中复用。
- 该功能拥有独立生命周期。
- 该功能可以单独测试。
- 拆分后能够明显降低主脚本复杂度。


不要求为了形式上的组件化把简单的局部逻辑拆成大量无法独立使用的节点。


---


# 八、数据驱动规范


## 8.1 静态数据


角色、敌人和技能等程序直接引用的内容优先使用 Godot `Resource`：


- `ActorData`。
- `SkillData`。
- 后续的 `ItemData`、`EquipmentData` 和其他内容 Resource。


地图尺寸、道具、碰撞、区域、出口和场景钩子等批量配置使用 JSON。


## 8.2 运行时状态


运行时状态与静态定义分离，例如：


- `ActorState`：当前 HP、MP、状态和战斗位置。
- `PartyState`：五个队伍位置和控制来源。
- `BattleState`：回合、阶段、指令和结果。
- `BattleCommand`：行动角色、技能和目标。


运行时状态可以引用静态内容 ID，但不得把当前 HP、MP、临时状态和行动指令写回静态 Resource。


## 8.3 禁止硬编码


禁止在核心逻辑中直接写入角色、技能、装备和敌人的正式数值：


```gdscript
# 不允许在核心规则中散落正式数值
damage = 100
```


应从数据定义、数值配置或明确的测试配置中读取。调试常量也必须说明用途和来源，不能悄悄变成正式内容。


---


# 九、系统通信规范


## 9.1 直接调用


同一模块内部、调用方明确拥有被调用对象时，可以使用直接方法调用。


## 9.2 信号和事件


跨模块的状态变化优先通过信号、明确事件或会话接口通知：


```text
战斗结束
  ↓
BattleResult
  ↓
GameFlow 处理返回和奖励入口
```


## 9.3 禁止事项


- UI 直接修改战斗状态。
- BattleResolver 直接修改背包或任务内部数据。
- MapSystem 直接计算技能伤害。
- 多个系统互相持有深层节点引用。
- 为了少写几个参数而引入没有明确职责的全局单例。


首轮不引入通用全局事件总线；如果未来确实需要，必须先说明事件命名、所有权、生命周期和测试方式。


---


# 十、Manager、Session 与 Resolver 规范


## 10.1 Manager 或 Coordinator


负责协调流程、生命周期和模块调用，不负责所有具体玩法计算。


例如 `BattleCoordinator` 可以：


- 接收本地或未来网络输入。
- 把指令提交给 `BattleSession`。
- 驱动阶段变化。
- 将结果通知 UI 或流程层。


但它不应同时计算所有伤害、管理所有动画和修改背包。


## 10.2 Session


`PartySession`、`BattleSession` 等对象保存当前会话状态：


- 可以被 UI 读取。
- 由规则层或明确的会话接口修改。
- 不负责绘制节点。
- 会话结束后生成结果并释放临时状态。


## 10.3 Resolver


`BattleResolver` 等规则执行器负责对输入进行可重复的结算，不依赖具体 UI 和动画时间。


---


# 十一、战斗专项规范


初始战斗代码必须遵守 `BATTLE_DESIGN.md` 和 `NUMERICAL_DESIGN.md`，当前核心边界为：


- 五名玩家角色和三名普通敌人。
- 玩家先为所有存活角色提交行动。
- 敌方 AI 再提交行动。
- 指令锁定后按有效 SPD 从高到低结算。
- SPD 相同按固定队伍或敌方列表位置排序。
- 初始版本不使用随机行动顺序。
- 初始版本不使用技能冷却。
- 初始状态只包括护卫保护和破甲减防。


实现边界：


- UI 产生 `BattleCommand`，不能直接扣除 HP。
- `BattleRules` 验证目标、MP、角色状态和阶段。
- `BattleResolver` 执行伤害、治疗、护卫、破甲和倒地处理。
- `BattleAI` 只选择敌方指令，不直接执行结算。
- 角色动画、伤害数字和战斗日志通过结果事件播放。


未来联网时，战斗核心可以由服务器复用；当前不得把本地 UI 时间、按钮顺序或动画完成时间作为战斗规则依据。


---


# 十二、错误处理与数据校验


## 12.1 不能静默失败


禁止：


```gdscript
if item == null:
    return
```


推荐：


```gdscript
if item == null:
    push_error("InventorySystem: missing item data: %s" % item_id)
    return
```


错误信息应包含系统名、内容 ID 或场景上下文。


## 12.2 错误等级


- `push_error`：缺少必要数据、违反状态机或无法继续当前流程。
- `push_warning`：允许继续，但存在需要修复的配置或兼容问题。
- 普通日志：只记录有助于调试的阶段和结果，不刷屏。


## 12.3 外部数据加载


读取 Resource 或 JSON 后必须检查：


- 文件是否存在。
- 解析是否成功。
- ID 是否为空或重复。
- 必需字段是否存在。
- 数值范围和引用对象是否有效。


无效数据不能悄悄回退成看似正常的默认值，除非该回退规则已经明确记录。


---


# 十三、存档与持久化规范


新增系统必须明确：是否需要存档、保存哪些字段、如何兼容旧版本。


可以保存：


- 玩家创建信息。
- 角色成长和队伍编排。
- 任务和世界状态。
- 当前地图和返回位置。
- 设置和本地配置。


不要直接保存：


- UI 节点。
- 2D Sprite、3D 模型、骨骼、动画播放对象和临时表现节点。
- 临时战斗表现节点。
- 可以由静态数据重新生成的显示状态。


存档格式发生变化时，必须提供版本号或迁移策略。首轮原型可以暂不实现完整存档，但不能把场景节点当作未来存档格式。


---


# 十四、性能规范


当前地图和战斗规模较小，优先保证正确性和可测试性，不提前实现复杂优化。


仍需遵守：


- 避免每帧执行大量文件读取、JSON 解析或节点创建。
- 资源加载后尽量复用，避免反复加载相同内容。
- 避免在循环中创建无必要的大量临时对象。
- 大量对象出现前先确认是否真的需要实例化。
- 地图扩展到更大范围后再评估 3D 分区加载、网格合批、遮挡剔除、实例复用和对象池；2D 原型的 TileMap 优化不作为正式 3D 方案前置条件。
- 不用性能优化绕过规则校验和数据完整性检查。


---


# 十五、测试与验收规范


新增或修改系统至少根据影响范围执行以下检查：


## 15.1 基础检查


- Godot 编辑器可以加载相关场景。
- Godot 无界面启动检查通过。
- Resource 和 JSON 可以正确读取。
- 缺失数据会输出明确错误。


## 15.2 战斗检查


- 五人队伍可以分别提交指令。
- 3 名普通敌人可以生成并选择目标。
- 指令锁定后按 SPD 和固定位置排序。
- 伤害、治疗、护卫、破甲和倒地结果可重复。
- UI 不直接修改战斗结果。


## 15.3 变更验收记录


开发或审核说明至少包含：


- 修改文件。
- 修改原因。
- 实现或调整内容。
- 测试方式。
- 验收标准。
- 已知问题和后续影响。


---


# 十六、修改已有代码规范


修改前必须确认：


- 当前文件的职责。
- 调用关系和信号关系。
- 使用的数据来源。
- 是否影响场景、存档、战斗或地图。
- 是否存在同一功能的已有实现。
- 是否有用户未提交的本地修改。


修改原则：


- 优先最小修改。
- 保留已有可用功能。
- 不用重写替代定位问题。
- 不删除旧系统，除非需求明确且已确认影响。
- 大型架构调整先更新设计和任务文档。


---


# 十七、新系统开发流程


新增系统必须经过：


1. 需求分析：明确玩家价值和当前范围。
2. 设计确认：明确规则、内容和验收边界。
3. 架构确认：明确模块、数据和文件位置。
4. 创建任务：在 `tasks/` 登记目标、范围、技术要求和验收标准。
5. 小步实现：只修改任务范围内的文件。
6. 测试审核：执行对应的场景、数据和逻辑检查。
7. 状态更新：更新 `PROJECT_STATUS.md` 和任务状态。


纯设计文档的讨论和修订可以直接更新文档；进入代码实现后，必须遵守任务登记流程。


---


# 十八、AI 开发限制


AI 开发工程师禁止：


1. 未经确认创建新架构或改变模块边界。
2. 未读取 `AGENTS.md`、`PROJECT_STATUS.md` 和相关设计文档就修改代码。
3. 未经确认删除已有系统或大规模重构。
4. 在核心逻辑中复制大量硬编码数值。
5. 把未登记的内容直接加入正式运行流程。
6. 静默忽略资源、场景或数据错误。
7. 为了未来联网提前实现无需求的网络代码。
8. 把调试数据误标为正式内容。


AI 修改代码时必须说明修改文件、原因、实现内容、测试方式和验收标准。


---


# 十九、代码审核标准


Codex 或 QA 审核至少检查：


1. 架构：是否符合 SYSTEM_ARCHITECTURE 的层级和模块边界。
2. 玩法：是否符合 GAME_DESIGN、BATTLE_DESIGN 和 NUMERICAL_DESIGN。
3. 内容：是否使用正确的内容 ID 和数据来源。
4. 数据：是否区分静态定义、运行时状态和存档数据。
5. 可维护性：是否存在巨型脚本、重复逻辑和隐式依赖。
6. 错误处理：是否存在静默失败或缺少上下文的日志。
7. 测试：是否能够复现并验证修改目标。
8. 性能：是否引入明显的每帧计算、重复加载或无效实例化。
9. 扩展性：是否为未来队伍、网络和内容扩展保留清晰边界。


---


# 二十、例外和版本管理


原型阶段可以存在临时实现，但必须满足：


- 明确标记为原型或调试用途。
- 不把临时代码扩展成新的公共依赖。
- 在 `PROJECT_STATUS.md` 中记录已知限制。
- 后续迁移时保留兼容策略和测试范围。


规范发生重大变化时，更新版本号并记录日期、原因、影响和迁移要求。


---


# 二十一、最终原则


所有 AI 开发必须优先考虑：


- 游戏可玩性。
- 项目稳定性。
- 架构边界。
- 数据一致性。
- 可测试性。
- 长期扩展性。
- 开发效率。


代码应服务于清晰的玩家体验和可持续的项目开发，而不是单次演示效果。


END

## 十、输入动作规范（2026-08-06 新增，对照 input-systems）

输入统一通过 `project.godot` 的 InputMap 动作（`Input.get_vector`/`Input.is_action_pressed`），禁止在表现脚本中直接读 `InputEventKey`/`InputEventMouseButton` 原始键值：

| 动作 | 默认键位 | 用途 | 读取方式 |
|---|---|---|---|
| `move_forward/back/left/right` | W/S/A/D + 方向键 | 探索移动（镜头相对） | `Input.get_vector` |
| `jump` | 空格 | 跳跃 | `is_action_pressed`（沿边检测） |
| `toggle_run` | Z | 走/跑切换 | 沿边检测（按下沿） |
| `mouse_left` | 左键 | 点地移动/交互 | `_unhandled_input` 过滤 |
| `mouse_right` | 右键 | NPC 对话/交互 | `_unhandled_input` 过滤 |
| `ui_*`（内置） | 标准 | 面板开合（C 人物/B 背包/J 任务） | 内置动作 |

- 输入处理只存在于表现层（控制器/UI），不得进入规则层或数据层（对照 SYSTEM_ARCHITECTURE 分层）。
- 键位重绑定：首轮固定默认键位，不做重绑定 UI；后续若做，登记独立任务，不改变动作语义。
- 相机相对移动：W/S/A/D 映射到当前 Camera3D 水平 forward/right（对照 player_controller `_get_move_direction`），禁止用世界轴硬编码。
- 新增动作必须先登记 `project.godot` InputMap 再在代码引用；禁止在脚本中 `Input.is_key_pressed` 硬编码键位。

## 十一、Autoload 边界（2026-08-06 新增）

- 当前单机阶段不注册 Autoload 单例；角色/任务/背包等系统挂载在所属场景根下（Player/CharacterSystem、VillageQuestSystem 等），由场景组合。
- 若后续需要全局会话（如 GameFlow、PartySystem 跨场景存活），登记独立任务并明确 Autoload 清单与生命周期；禁止未登记即注册 Autoload。
- 场景切换时跨场景状态（任务/背包/角色成长）通过持久化数据层传递，不通过 Autoload 全局变量（对照 SYSTEM_ARCHITECTURE 数据分层）。
