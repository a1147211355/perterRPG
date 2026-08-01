# GAME CONTENT DATABASE DOCUMENT

游戏内容数据库规范

版本：
v1.4

状态：
内容登记与首轮有效内容及运行时来源同步稿

说明：
本文件负责游戏内容的唯一 ID、状态、引用关系、来源和登记流程。它不是所有数值和剧情的重复存储位置，也不把尚未确认的示例内容视为正式设定。


---


# 一、文件目的


本文件用于管理和索引游戏中的可识别内容，包括：


- 角色和敌人。
- 队伍预设和战斗配置。
- 技能和效果。
- NPC、道具、装备、任务和剧情。
- 地图、区域和场景入口。
- 外观预设和美术资源引用。


目标：


- 每项内容都有稳定、唯一、可追踪的 ID。
- 调试内容、原型内容、正式内容和计划内容明确分开。
- 程序、美术、数值和设计使用同一份内容索引。
- 不让临时示例、旧名称或重复数据进入正式运行流程。


---


# 二、内容数据的权威来源


不同文档和文件承担不同职责，不互相重复覆盖。


| 内容类型 | 权威来源 | 本文职责 |
|---|---|---|
| 游戏定位、玩家体验、范围 | `docs/GAME_DESIGN.md` | 登记相关内容 ID 和状态 |
| 战斗规则、职业定位、技能结构 | `docs/BATTLE_DESIGN.md` | 登记技能和战斗配置的引用关系 |
| 属性、公式、测试数值 | `docs/NUMERICAL_DESIGN.md` | 标记数值来源，不重复维护完整数值表 |
| 视角、比例、资源要求 | `docs/ART_GUIDE.md` | 登记外观和美术资源引用 |
| 模块职责、状态和数据边界 | `docs/SYSTEM_ARCHITECTURE.md` | 约束内容如何被系统使用 |
| 可执行角色、技能配置 | `data/actors/*.tres`、`data/skills/*.tres` | 运行时加载的静态数据 |
| 地图、碰撞、道具、出口配置 | `data/map/*.json` | 运行时加载的地图内容 |
| 当前完成状态 | `PROJECT_STATUS.md` | 记录内容是否已落地和当前风险 |


同一项内容发生冲突时，先确认其所属权威来源，再修改其他引用，禁止在多个文件中各自修正一份不同版本。


---


# 三、内容状态


所有内容必须标记状态：


| 状态 | 含义 | 是否允许进入当前首轮流程 |
|---|---|---|
| `debug` | 只用于首轮玩法调试的固定内容 | 可以 |
| `prototype` | 已有技术原型，但设计或数据尚未最终确认 | 仅限原型场景 |
| `confirmed` | 设计已经确认，可以作为正式基线 | 可以 |
| `planned` | 未来计划，只有设计记录，没有运行时引用 | 不可以 |
| `deprecated` | 已废弃，仅保留历史记录 | 不可以 |


状态变化必须记录日期、原因、影响和涉及文件。


---


# 四、ID 规则


## 4.1 命名格式


正式 ID 使用小写英文、数字、下划线和点号：


```text
<类别>.<子类别>.<稳定名称>[_变体]
```


示例：


```text
actor.player.debug_tank_01
actor.enemy.normal_01
skill.tank_guard
encounter.debug_5v3.initial
map.misty_valley_village_v2
```


## 4.2 稳定性规则


- ID 创建后不得因为显示名称变化而修改。
- 废弃 ID 不得分配给新的内容。
- 同一内容只能有一个正式 ID。
- 同一角色的运行时实例可以出现多次，但引用同一个角色定义 ID。
- 调试内容必须在 ID 中体现 `debug`，避免误认为正式世界内容。
- 显示名称可以本地化或调整，不等于修改 ID。
- 不使用 `test1`、`new`、`final2` 等无法表达用途的名称。


当前原型中的 `player`、`enemy`、`attack`、`defend`、`heal` 是旧版单人战斗原型 ID。它们暂时保留以保证原型可运行，不作为五人正式内容注册的命名范例；后续迁移必须单独登记任务和兼容策略。


---


# 五、首轮有效内容索引


以下是当前已经确认、允许进入首轮玩法验证的内容。具体数值和效果以 `BATTLE_DESIGN.md`、`NUMERICAL_DESIGN.md` 及对应 Resource 为准。

本表是设计登记基线。旧版 `player.tres`、`enemy.tres` 和基础技能 Resource 仍属于单人战斗原型；五人调试数据已在 `TASK_001` 第一切片中生成独立 Resource 和 encounter JSON，并由新的战斗加载器读取，旧资源不迁移、不覆盖。


## 5.1 地图


| ID | 状态 | 用途 | 运行时来源 |
|---|---|---|---|
| `map.misty_valley_village_v2` | `confirmed` | 当前正式探索村庄原型 | `scenes/misty_valley_village_v2_start.tscn` 及 `data/map/misty_valley_village_v2_*.json` |


该地图是当前单村庄玩法验证范围。旧版村庄场景可以保留为参考，但不能与当前正式入口并行承担开发职责。


## 5.2 调试队伍


| ID | 状态 | 定义 | 使用方式 |
|---|---|---|---|
| `party.debug_5v3.initial` | `debug` | 1 坦克、1 战士、2 法师、1 辅助 | 首轮单机整队调试 |
| `actor.player.debug_tank_01` | `debug` | 坦克测试角色定义 | 队伍位置 1 |
| `actor.player.debug_warrior_01` | `debug` | 战士测试角色定义 | 队伍位置 2 |
| `actor.player.debug_mage_01` | `debug` | 法师测试角色定义 | 队伍位置 3、4 可复用 |
| `actor.player.debug_support_01` | `debug` | 辅助测试角色定义 | 队伍位置 5 |
| `actor.enemy.normal_01` | `debug` | 普通敌人测试定义 | 敌方实例数量 3 |


两个法师位置可以引用同一个角色定义并创建两个独立运行时实例，不需要为同一套基础数据复制两个正式角色 ID。

首轮调试角色的当前静态来源：

| 内容 ID | 当前 Resource |
|---|---|
| `actor.player.debug_tank_01` | `data/actors/debug_tank.tres` |
| `actor.player.debug_warrior_01` | `data/actors/debug_warrior.tres` |
| `actor.player.debug_mage_01` | `data/actors/debug_mage.tres` |
| `actor.player.debug_support_01` | `data/actors/debug_support.tres` |
| `actor.enemy.normal_01` | `data/actors/debug_enemy_normal.tres` |


## 5.3 战斗配置


| ID | 状态 | 内容 | 运行时来源 |
|---|---|---|---|
| `encounter.debug_5v3.initial` | `debug` | 玩家五人对三名普通敌人的首轮测试战斗 | `data/encounters/debug_5v3_initial.json` |


该配置负责引用双方角色、队伍位置和测试规则，不负责重复保存伤害公式。首轮敌人使用基础攻击和最低 HP 目标 AI，具体规则以 `BATTLE_DESIGN.md` 为准。


## 5.4 技能


| ID | 状态 | 职业/来源 | 初始用途 |
|---|---|---|---|
| `skill.basic_attack` | `confirmed` | 通用 | 普通攻击 |
| `skill.defend` | `confirmed` | 通用 | 防御 |
| `skill.tank_guard` | `debug` | 坦克 | 护卫一名队友 |
| `skill.warrior_break_armor` | `debug` | 战士 | 破甲一名敌人 |
| `skill.mage_area_spell` | `debug` | 法师 | 攻击全部敌人 |
| `skill.support_heal` | `debug` | 辅助 | 治疗一名队友 |


护卫保护比例和伤害转移比例尚未完全确定，因此护卫目前保持 `debug` 状态；其余技能的首轮 Power、MP、目标和持续时间以数值文档为准。

首轮调试技能的当前静态来源位于 `data/skills/debug_*.tres`；这些资源只服务于可重复原型验证，不改变旧版单人战斗 Resource 的兼容含义。


## 5.5 美术参考资源（非运行时）

| ID | 状态 | 用途 | 来源 |
|---|---|---|---|
| `art.concept.misty_valley_village_start_01` | `confirmed` | 青溪村 3D 正式方向初始场景概念参考图（**风格与材质方向基准**，非运行时资源；构图视角不作布局依据） | `assets/generated/concept/misty_valley_village_start_concept_01.png`，生成记录见同目录 `.prompt.md`；任务来源 `TASK_009`；2026-07-29 用户确认风格方向 |
| `art.concept.misty_valley_village_start_02` | `prototype` | 青溪村概念图 45° 等距构图变体（验证镜头构图与元素覆盖，非运行时资源） | `assets/generated/concept/misty_valley_village_start_concept_02.png`，生成记录见同目录 `.prompt.md`；任务来源 `TASK_009` |

该类资源只用于美术方向验证与后续 3D 素材拆分参考，不进入运行时场景，不作为碰撞或布局来源；用户确认后状态由 `prototype` 提升为 `confirmed`。`start_01` 的 `confirmed` 仅覆盖建筑语言、材质氛围与文化元素方向，其构图偏差已记录，布局构图仍以 Godot 实机 3D 验证为准。


## 5.6 验证物品

| ID | 状态 | 名称 | 分类 | 运行时来源 |
|---|---|---|---|---|
| `item.consumable.small_tonic` | `prototype` | 小还丹 | 消耗品 | `data/items/small_tonic.tres` |
| `item.material.rice_seed` | `prototype` | 稻种 | 任务物品 | `data/items/rice_seed.tres` |

当前物品只用于验证背包数量、堆叠和任务奖励入包，不代表正式消耗、装备、商店或掉落设计。


---


# 六、角色与敌人记录模板


## 6.1 ActorDefinition


角色或敌人定义至少登记：


```text
ID：
显示名称：
状态：
阵营：
职业或战斗定位：
基础属性来源：
技能 ID：
外观 ID：
可用地图或战斗配置：
数据文件：
来源和备注：
```


角色定义描述“这是什么角色”，不保存当前战斗中的 HP、MP、临时状态或行动指令。


## 6.2 玩家创建角色


玩家创建数据至少包含：


- 姓名。
- 职业。
- 外观预设。


首轮调试中，玩家创建角色数据与五人调试队伍预设分离：


- 调试队伍用于验证五人战斗结构。
- 玩家创建数据用于验证姓名、职业和外观入口。
- 是否让玩家创建角色固定占用某个战斗位置，后续再根据队伍和成长设计确定。


这样不会把五人战斗验证绑定到伙伴获取、剧情身份或复杂角色成长系统。

本次新增的单人探索人物验证资料与首轮战斗调试角色仍然分离：

| ID | 状态 | 显示名称 | 运行时来源 |
|---|---|---|---|
| `character.player.qingxi_warrior` | `prototype` | 青溪行者 / 重甲战士 | `data/characters/player_character.tres` |

该资料用于验证探索人物面板、经验、等级、铜钱和基础属性成长，不代表最终玩家创建流程，也尚未自动同步到 `ActorState`。


---


# 七、技能记录模板


## 7.1 SkillDefinition


技能至少登记：


```text
ID：
显示名称：
状态：
职业或使用条件：
目标规则：
Power：
MP 消耗：
效果类型：
持续时间：
规则来源：
数据文件：
备注：
```


技能记录只描述可执行效果和引用关系，不在此处另写一套与战斗文档不同的公式。


## 7.2 初始技能范围


初始只登记：


- 普通攻击。
- 防御。
- 护卫。
- 破甲。
- 范围法术。
- 治疗。


召唤、宠物、逃跑、复杂元素、冷却和高级状态不进入首轮有效技能索引。


---


# 八、队伍预设与战斗配置模板


## 8.1 PartyPreset


```text
ID：
状态：
队伍位置：
角色定义 ID：
控制方式：
用途：
规则来源：
```


队伍预设保存“使用哪些角色和位置”，不复制角色基础属性。


## 8.2 EncounterDefinition


```text
ID：
状态：
玩家队伍预设：
敌方角色定义和数量：
战斗规则版本：
地图入口：
奖励状态：
用途：
备注：
```


首轮 `encounter.debug_5v3.initial` 只用于玩法调试，不代表正式剧情战斗、正式掉落或最终难度。


---


# 九、地图、NPC、任务和扩展内容


## 9.1 地图记录


```text
ID：
显示名称：
状态：
场景文件：
地图配置文件：
出生点：
出口和目标地图：
可用战斗配置：
NPC 和交互数据：
美术资源清单：
备注：
```


## 9.2 NPC、任务和剧情


正式 NPC、任务和剧情仍属于后续内容；本节允许登记当前村庄的 `prototype` 验证内容，避免把验证切片误认为正式剧情。


```text
ID：
显示名称：
状态：prototype（验证内容）
所属地图：
功能：
对话或任务引用：
美术资源：
备注：
```


首轮村庄只需要为后续交互保留位置、钩子和数据边界，不要求现在创建完整剧情 NPC 或复杂任务链。

当前已落地的验证内容：

| ID | 状态 | 显示名称 | 功能 | 运行时来源 |
|---|---|---|---|---|
| `npc.qingxi.village_elder` | `prototype` | 村长 | 简单任务接取/回报 | `scenes/3d/expanded_starting_village.tscn` |
| `npc.qingxi.field_keeper` | `prototype` | 田地管事 | 简单任务推进 | `scenes/3d/expanded_starting_village.tscn` |
| `npc.qingxi.tea_house_host` | `prototype` | 茶馆掌柜 | 静态对话验证 | `scenes/3d/expanded_starting_village.tscn` |
| `quest.qingxi.field_request_01` | `prototype` | 田边的求助 | 村长 → 田地管事 → 村长 | `scripts/3d/quest_manager.gd` + `scripts/3d/village_quest_system.gd` |

任务奖励当前只写入 `PlayerCharacterSystem` 的运行时状态，不进入存档、背包或战斗结算。


## 9.3 道具、装备和掉落


正式装备、经济、掉落和商店尚未进入首轮玩法闭环；当前仅有上方两个 `prototype` 物品用于背包和任务奖励验证。没有经过设计确认的装备名称、属性、掉落物和商店内容不得登记为 `confirmed`。


---


# 十、目录和文件对应关系


当前和后续内容建议按以下方式组织：


```text
docs/
  GAME_CONTENT_DATABASE.md

data/
  actors/*.tres
  skills/*.tres
  items/*.tres
  equipment/*.tres          # 后续
  quests/*.json             # 后续
  npcs/*.json               # 后续
  encounters/*.json         # 后续
  map/*.json
  art/*.json

assets/
  characters/
  props/
  map/
  generated/
```


文件目录是组织约定，不代表所有目录都必须立即创建。当前已有的 `.tres` 和地图 JSON 继续作为原型数据来源。


---


# 十一、内容创建流程


新增内容必须经过：


1. 需求提出：说明它服务哪个玩家体验或系统目标。
2. 内容设计：确定定位、关系、资源范围和验收条件。
3. ID 登记：分配唯一 ID，检查是否已有重复内容。
4. 数据创建：创建对应的 Resource、JSON 或资源清单。
5. 交叉检查：确认符合 GAME_DESIGN、BATTLE_DESIGN、NUMERICAL_DESIGN、ART_GUIDE 和 SYSTEM_ARCHITECTURE。
6. 运行验证：确认内容可以被正确加载、引用和显示。
7. 状态更新：记录完成内容、影响、问题和后续事项。


没有登记 ID 和状态的内容，不得被其他系统作为正式依赖引用。


---


# 十二、AI 创建内容规则


AI 创建或修改内容前必须检查：


## 世界一致性


是否符合 `GAME_DESIGN.md` 的游戏定位、当前范围和剧情后置原则。


## 战斗一致性


是否符合 `BATTLE_DESIGN.md` 的队伍结构、职业定位、技能目标和初始状态范围。


## 数值一致性


是否引用 `NUMERICAL_DESIGN.md` 的当前测试基线，而不是自行产生另一套数值。


## 美术一致性


是否符合 `ART_GUIDE.md` 的视角、比例、资源格式和风格限制。


## 架构一致性


是否符合 `SYSTEM_ARCHITECTURE.md` 的数据层、运行时状态和模块边界。


## 唯一性


是否已经存在相同功能、相同定位或只改了名称的内容。


---


# 十三、版本与变更记录


重大内容变化必须记录：


```text
日期：
内容 ID：
修改：
原因：
影响：
涉及文件：
兼容处理：
```

2026-07-29：登记 `item.consumable.small_tonic`、`item.material.rice_seed`，并将 `quest.qingxi.field_request_01` 的运行时来源更新为通用 `QuestManager` 加村庄注册适配层；内容状态均为 `prototype`，任务奖励暂不持久化。


变更规则：


- 修改显示名称不自动修改 ID。
- 修改职业定位、技能关系或数据结构时必须说明影响。
- 废弃内容标记为 `deprecated`，不直接删除历史记录。
- 调试内容转为正式内容时，必须重新审核 ID、来源和依赖关系。
- 旧版原型数据迁移前，保留兼容说明，不直接覆盖用户已有内容。


---


# 十四、当前禁止行为


禁止：


1. 随意创建没有 ID 的角色、技能、装备或任务。
2. 把文档示例直接当成已确认内容。
3. 为同一个功能创建多个不同名称的重复定义。
4. 在技能、角色和战斗配置中复制另一份不同的数值。
5. 在首轮范围内提前加入未讨论的剧情、掉落、装备或复杂状态。
6. 修改已有 ID 的含义而不记录兼容影响。
7. 生成无法被当前架构、资源格式或 Godot 场景使用的内容。


---


# 十五、内容优先级


## 当前首轮优先内容


- 一个村庄地图及其出口、碰撞、道具和场景钩子。
- 五人调试队伍和三名普通敌人。
- 普通攻击、防御、护卫、破甲、范围法术和治疗。
- 角色姓名、职业和外观预设入口。
- 一场可重复运行的 `5 对 3` 调试战斗。

当前验证扩展：

- 单人探索人物的等级、经验、铜钱和基础属性面板。
- 一个可重复运行的村庄对话任务验证链。


## 后续扩展内容


- 正式 NPC、对话和剧情任务链。
- 持久化的经验、等级、金钱、装备、背包和掉落。
- 更多职业、敌人、地图和战斗配置。
- 宠物、召唤、Boss、副本和在线社交系统。


---


# 十六、最终原则


所有游戏内容必须：


- 有唯一 ID。
- 有明确状态。
- 有权威来源。
- 有系统用途。
- 有资源或数据依赖记录。
- 能够说明它服务哪一段玩家体验。


内容丰富不是目标。首轮内容应优先支持“一个村庄、一个五人队伍、一场可重复的独立回合制战斗”的完整验证。


END
