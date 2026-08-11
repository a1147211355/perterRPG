# TASK_069：第一章基础战斗升级

状态：进行中（战斗逻辑与六专精 validation 数据保留，旧 3D 表现层已由 TASK_074 清理，正式数值与新表现仍待补齐）

类型：战斗规则 / Godot 基础实现 / 无界面测试 / 战斗表现接口

---

# 一、目标

在现有五人对三人独立战斗原型上，逐步接入第一章的基础战斗规则，形成可以验证“同步指令 + 攻击意图 + 反应窗口 + 坦克保护”的可玩战斗切片。

# 二、背景

当前项目已经拥有 `BattleSession`、`BattleRules`、`BattleResolver`、`BattleAI`、`BattleCoordinator`、五人调试队伍和 3D 表现逻辑脚本；旧独立 3D 战斗场景已由 TASK_074 移出活动项目，当前原型仍使用旧四职业、敌方普通攻击和确定性同速排序。

第一章需要把即时团队副本中的关键操作转换到回合制：玩家读取敌人攻击意图，锁定整队行动，在读条期间主动打断或使用坦克保护，并根据资源、状态和延迟技能做取舍。

# 三、参与角色

- 游戏制作人：控制任务只覆盖第一章基础战斗，不提前实现 PvP、联网和大秘境。
- 战斗设计师：确认回合、意图、反应、保护和职业基础规则。
- 系统架构师：确认运行时状态和表现层边界。
- 程序开发工程师：按本任务实现 Godot 规则、数据、UI 和测试。
- 技术美术：检查读条、目标、特效锚点和 3D 角色表现的可读性。
- QA：执行无界面规则测试和目标场景回归。
- Codex：审核修改范围和测试结果。

# 四、实现范围

## 4.1 第一切片：回合与锁定

- 保留五人队伍和独立 5 对 3 场景作为回归入口。
- 增加玩家整队锁定倒计时。
- 锁定后拒绝修改本回合主要行动。
- 行动按本回合开始时的有效 SPD 降序结算。
- 同速度随机决定顺序并记录随机结果。
- 速度变化默认下回合生效。

## 4.2 第二切片：敌方攻击意图

- 增加敌方攻击意图静态数据和运行时状态。
- 至少支持技能名、目标、危险类型、可打断和可应兆标记。
- PvE 玩家回合开始时显示当前意图。
- 3D 场景、战斗 UI 和规则层使用事件接口连接，不让 UI 直接修改意图或 HP。

## 4.3 第三切片：反应窗口与打断

- 增加敌方读条和明确的剩余时间。
- 全部玩家可以选择任意正在读条的敌人。
- 打断不占主要行动。
- 打断独立按回合数冷却。
- 同一个读条只接受一次成功打断。
- 其他已经提交打断的角色仍消耗技能并进入冷却。
- 不可打断技能显示明确标记，并通过保护/减伤处理。

## 4.4 第四切片：保护与延迟技能

- 增加至少一种镇岳风格的单体主要减伤+少量转移。
- 增加至少一种镇劫风格的群体弱保护。
- 坦克每回合重新选择保护目标，不提供免费基础护卫。
- 增加一个可被敌方特殊技能打断的玩家延迟技能。
- 每个角色同时只能维持一个延迟技能。
- 延迟期间可以使用其他技能，不允许玩家主动取消。
- 被打断时资源全损并进入冷却；施法者死亡时技能失败；目标死亡时自动随机转移到合法敌人。

# 五、允许修改范围

```text
scripts/battle/
scripts/data/
scripts/party/
scripts/ui/
scripts/tests/
scripts/3d/battle_3d_scene.gd
scenes/battle/
data/actors/
data/skills/
data/encounters/
```

必要时可以新增小型 `EnemyIntent`、`ReactionWindow`、`DelayedAction` 和 `ProtectionState` 数据类，但必须遵守 `SYSTEM_ARCHITECTURE.md` 的分层边界。

# 六、明确不做

- 不实现联网、账号、匹配、服务器权威和断线重连。
- 不实现完整 PvP 信息隐藏和竞技场平衡。
- 不实现完整 80 级成长、装等、大秘境词缀和装备掉落。
- 不一次性实现全部六个专精的最终技能表。
- 旧 5 对 3 调试场景已由 TASK_074 移出活动项目；战斗 Resource、规则逻辑和数据仍保留，待新表现层重建后恢复 3D 回归能力。
- 不把旧四职业名称写入第一章正式内容 ID。

# 七、测试方式

- Godot `--headless` 执行战斗规则和边界测试。
- 测试锁定后修改被拒绝、同速随机可记录、速度下回合生效。
- 测试敌方意图显示数据和目标合法性。
- 测试一个读条只能成功一次打断，重复打断仍进入冷却。
- 测试不可打断技能不会被打断。
- 测试保护、转移、资源获得和每回合重选保护。
- 测试延迟技能被打断、施法者死亡、目标死亡转移和冷却/资源处理。
- 回归现有规则测试；`battle_3d_scene_headless_test.gd` 和 `battle_3d_action_headless_test.gd` 的脚本保留，但依赖旧场景的执行需等新表现场景重建后恢复。

# 八、验收标准

1. 五人队伍可以完成指令锁定、行动结算和下一回合循环。
2. 玩家可以在 PvE 回合开始看到至少一个敌方攻击意图。
3. 玩家可以在明确反应窗口内选择打断，且打断规则符合独立冷却和重复消耗要求。
4. 坦克能通过明确保护技能处理多个攻击意图，而不是依赖免费护卫或永久仇恨。
5. 至少一个延迟技能拥有完整的读条、被特殊打断、死亡失败和目标转移流程。
6. 规则状态不写回静态 Resource，UI 和 3D 表现不直接修改核心数值。
7. 旧 5 对 3 规则原型仍可回归；其 3D 场景需在新美术接入后恢复等价测试。
8. 新的 1280×720 固定约 45° 战斗场景重建后，意图、读条、目标、队伍状态和技能结果必须可读。

# 九、风险

- 新规则与旧确定性原型差异较大，必须分切片迁移，不能一次重写所有战斗脚本。
- 反应窗口和同步指令会增加 UI 状态数量，需要先保证数据状态明确再做美术表现。
- 过早锁定职业数值会影响机制测试，第一阶段应使用可配置测试数据。

---

# 十、当前执行记录（2026-08-02）

已完成第一至四切片的首轮基础实现：

- `EnemyIntent` 运行时状态、敌方攻击意图快照和 `skill.enemy_heavy_strike` 调试技能。
- 反应窗口阶段、倒计时、玩家选择打断、独立回合冷却和重复打断消耗规则。
- 3D 验证场景已开启反应窗口，并显示攻击意图、可打断状态和打断角色选择。
- `ProtectionState`、单体主要减伤+少量转移、群体弱保护、5 格资源和回合结束过期处理。
- `DelayedActionState`、投入 MP、下一回合按完成速度结算、延迟期间使用其他技能、敌方特殊技能打断、施法者死亡失败和目标死亡随机转移的规则入口。
- `battle_headless_test.gd`、`battle_edge_cases_test.gd`、`battle_reaction_window_headless_test.gd`、`battle_protection_delayed_headless_test.gd`、`battle_3d_scene_headless_test.gd`、`battle_3d_action_headless_test.gd`、`battle_3d_protection_visual_headless_test.gd` 已通过 Godot 4.7.1 无界面回归。

尚未完成：

- 第一章正式职业数据替换旧调试四职业资源；当前新增的是独立 validation encounter，默认 debug 入口不变。
- 保护技能、延迟技能与第一章六专精正式数据的最终数值和完整技能表；当前 validation 倍率未标记为 confirmed。
- 反应窗口的正式视觉读条、特效和最终战斗反馈。

## 十一、当前执行记录（2026-08-02，六专精 validation 首轮）

已完成：

- `ActorData` 和 `SkillData` 增加内容状态、职业/专精 ID；`ActorState` 将资源接口扩展为通用专精资源，同时保留旧 `protection_resource_*` debug 兼容字段和方法别名。
- 新增镇岳、破军、五雷、玄诏、慈佑、镇劫六个 validation 角色资源，以及 16 个 validation 技能资源。
- 当时新增 `encounter.chapter01.validation.specializations_5v3` 与独立 `chapter01_specialization_validation_5v3_3d.tscn`，复用原有固定约 45° 战斗表现；旧场景现已由 TASK_074 移出活动项目。
- `BattleRules` 校验专精技能归属；通用资源按技能定义进行消耗/积累；战斗结束清空资源。
- 新增六专精数据和独立 3D 场景 headless 测试；该 3D 测试记录属于旧场景历史，战斗数据与规则回归入口继续保留。

验证结果：

- `chapter01_specialization_data_headless_test.gd`：通过，6 个专精角色、16 个技能和一回合五对三演练通过。
- `chapter01_specialization_3d_headless_test.gd`：旧场景清理前通过；当前依赖的场景已移出活动项目，待新场景重建后恢复。
- 既有 `battle_headless_test.gd`、`battle_edge_cases_test.gd`、`battle_reaction_window_headless_test.gd`、`battle_protection_delayed_headless_test.gd`、`battle_3d_scene_headless_test.gd`、`battle_3d_action_headless_test.gd`、`battle_3d_protection_visual_headless_test.gd` 继续通过 Godot 4.7.1 无界面回归。

限制：

- 六专精单体文档已确认定位和循环，但没有锁定最终倍率、完整技能表或正式角色创建入口；本轮资源必须保持 `validation`，不得作为 confirmed 生产数据。

## 十二、TASK_074 资源重置更新（2026-08-02）

- 旧运行时 3D 场景、旧模型、贴图和导入缓存已移出活动项目；六专精 encounter、Actor/Skill Resource、战斗规则与测试脚本继续保留。
- 旧 3D headless 场景测试暂停，待新的固定约 45° 表现场景注入后恢复；规则与数据 headless 回归继续执行。
- 旧玩家 GLB 的 `idle`/`walk`、Mixamo 动作片段、动作库和通用 AnimationLibrary 已恢复到 `tmp/test_assets/animation_sources/`，仅作为新模型绑定参考，不作为当前运行时角色模型。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
