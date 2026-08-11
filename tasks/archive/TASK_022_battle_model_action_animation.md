# TASK 022

任务编号：

TASK_022


任务名称：

战斗真人模型攻击、防御与逃跑动作表现切片


状态：

[ ] 未开始

[ ] 开发中

[x] 待审核

[ ] 已完成


阶段：

Pre-Alpha（战斗表现层动作验证）


负责人：

Codex 技术负责人 / OpenCode Godot 表现层实现 / QA 验收


创建时间：

2026-07-29


---

# 一、需求分析

## 背景

独立 3D 战斗场景已经生成 5 名我方和 3 名敌方真人 GLB 模型，并完成敌左我右、我方宽幅并排战列和战斗 UI。当前角色主要播放 `idle`，战斗事件缺少攻击、防御和撤退反馈。


## 用户需求

- 所有战斗真人模型都具备攻击动作表现。
- 所有战斗真人模型都具备防御姿态表现。
- 所有战斗真人模型都具备逃跑/撤退动作表现。
- 动作应由战斗事件触发，不由表现层直接修改 HP、MP 或胜负结果。


## 实现边界

- 复用现有 GLB 的 `idle`/`walk` 基础片段。
- 首轮使用表现层 Tween 编排前冲、回位、下沉防守和后撤，作为 validation 动作切片。
- “逃跑演示”按钮只播放动作，不新增逃跑规则、不改变战斗结果。
- 不修改战斗公式、AI、技能资源、行动顺序或 `BattleSession` 数据结构。
- 正式骨骼攻击、防御、逃跑动画资源后置，待 Blender 动画资产管线可用后替换。


---

# 二、参与角色

- 游戏设计师：确认动作反馈和战斗可读性。
- 系统架构师：确认动作属于 3D 表现层，不污染规则层。
- 程序开发工程师：实现战斗事件到真人模型动作的映射。
- 技术美术：确认动作锚点、脚底接地和回位。
- QA：验证攻击、防御、逃跑动作触发和规则回归。


---

# 三、方案

## 3.1 事件到动作映射

| 战斗事件 | 表现动作 |
|---|---|
| `action` | 行动者向目标短距离前冲、前倾后回位，并临时播放 `walk` |
| `break_armor` | 行动者播放攻击前冲表现 |
| `defend` | 行动者下沉、缩身并保持防御姿态至本回合结束 |
| `damage` | 受击者短暂放大闪动 |
| `down` | 受击者进入倒地姿态 |
| `逃跑演示` | 所有存活模型沿各自阵营外侧后撤，再回到站位 |


## 3.2 数据边界

- `BattleCoordinator`、`BattleResolver` 和 `ActorState` 仍是规则唯一来源。
- `Battle3DScene` 只读取事件和运行时状态，并驱动模型根节点/表现节点。
- 逃跑演示不提交 `BattleCommand`，不产生战斗规则事件。
- 动作完成后模型回到对应 `FormationAnchors` 槽位。


---

# 四、修改文件

- `scripts/3d/battle_3d_scene.gd`
- `scripts/ui/battle_3d_screen.gd`
- `scripts/tests/battle_3d_action_headless_test.gd`
- `tasks/TASK_022_battle_model_action_animation.md`
- `PROJECT_STATUS.md`
- `.learnings/FEATURE_REQUESTS.md`


---

# 五、验收标准

- 普通攻击和技能攻击事件能触发行动者的攻击前冲动作。
- 防御事件能触发防御姿态，并在状态更新后保持到回合结束。
- 3D 战斗界面可通过“逃跑演示”验证所有存活真人模型的后撤动作。
- 动作完成后模型回到原阵型槽位，脚底不漂移。
- 动作播放不改变 HP、MP、状态、指令、行动顺序或胜负结果。
- 旧 2D 规则/UI 场景与现有战斗回归测试不受影响。


---

# 六、测试记录

2026-07-29：Godot 4.7.1 无界面运行 `battle_3d_action_headless_test.gd` 通过；确认攻击/防御事件触发、动作标签显示、逃跑演示为 8 个模型触发。`battle_3d_scene_headless_test.gd`、`battle_headless_test.gd`、`battle_edge_cases_test.gd` 继续通过。


发现问题：

- 尚未执行用户批准的 Godot 前台动作观感、动作速度、遮挡和脚底接地确认。
- 当前动作是 validation 表现编排，不是正式骨骼攻击/防御/逃跑动画资源。


---

# 七、完成记录

完成时间：

2026-07-29（首轮动作表现实现，待用户前台审核）


最终结果：

已为独立 3D 战斗场景接入攻击、防御、受击、倒地和逃跑演示动作；动作只由表现层读取战斗事件并驱动模型，不改变战斗规则。正式骨骼动作资源和正式逃跑规则属于后续任务。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
