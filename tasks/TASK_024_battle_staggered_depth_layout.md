# TASK 024

任务编号：

TASK_024


任务名称：

3D 战斗敌我双方纵深错位站位调整


状态：

[ ] 未开始

[ ] 开发中

[x] 待审核

[ ] 已完成


阶段：

Pre-Alpha（战斗表现层构图验证）


负责人：

Codex 技术负责人 / OpenCode Godot 表现层实现 / QA 验收


创建时间：

2026-07-29


---

# 一、需求分析

## 背景

`TASK_023` 解决了模型间距问题，但把双方槽位全部放在同一深度，实机画面仍然是一条水平线。用户反馈这种“排成一行”的构图不符合目标截图，需要在保持分散的同时加入纵深错位。

## 用户需求

- 敌方在画面左侧，我方在画面右侧。
- 双方角色不能处于同一条水平线上。
- 每方角色既要横向展开，也要有前后/纵深错位，形成斜向、错落的 3D 战列。
- 这里的纵深只服务于画面表现，不实现阵法、前后排属性或距离规则。

## 功能目标

1. 将双方从单一水平线调整为分散的视觉错位列阵。
2. 保持模型间距、屏幕边界、敌我左右关系和动作回位稳定。
3. 增加屏幕纵向跨度回归测试，防止以后再次退化为一条直线。


---

# 二、参与角色

- 游戏制作人：确认视觉错位优先于阵法系统。
- 游戏设计师：确认斜向/错落战列的可读性。
- 系统架构师：确认纵深坐标只属于表现层。
- 程序开发工程师：调整摄像机基准下的站位锚点与测试。
- 技术美术：检查纵深错位、脚底接地、遮挡和动作回位。
- QA 测试工程师：验证 5 对 3、左右关系、横向间距和纵向跨度。


---

# 三、设计方案

## 功能描述

采用“横向展开 + 纵深错位”的基础视觉战列：

- 我方 5 个槽位保留宽横向间距，并使用 3+2 的交错深度。
- 敌方 3 个槽位保留宽横向间距，并使用交错深度。
- 敌我双方朝向对方中心。
- `slot_index` 仍只用于绑定表现锚点，纵深不参与目标、伤害、行动顺序或范围判断。

## 玩家体验

进入战斗后，玩家能看到每个真人模型都处于独立的空间位置；队伍不是一条机械水平线，也不是挤成团块，而是具有回合制战斗舞台的纵深层次。

## 系统影响

只修改 `Battle3DScene` 的 validation 锚点、UI 提示文字和 3D 构图测试；不修改规则层、角色数据、动作事件和战斗入口。


---

# 四、技术方案

## 涉及模块

- `scripts/3d/battle_3d_scene.gd`
- `scripts/ui/battle_3d_screen.gd`
- `scripts/tests/battle_3d_scene_headless_test.gd`
- 独立 3D 战斗场景表现层

## 修改范围

```text
scripts/3d/battle_3d_scene.gd
scripts/ui/battle_3d_screen.gd
scripts/tests/battle_3d_scene_headless_test.gd
docs/BATTLE_DESIGN.md
docs/SYSTEM_ARCHITECTURE.md
docs/ART_GUIDE.md
tasks/TASK_024_battle_staggered_depth_layout.md
PROJECT_STATUS.md
```

## 数据变化

- 不新增或修改角色、敌人、技能和 encounter 数据。
- 不向 `ActorState` 写入世界坐标。
- 只修改摄像机水平/纵深基准下的表现层数组。


---

# 五、OpenCode 开发指令

## 开发目标

把独立 3D 五对三战斗场景从“同一水平线”改为“宽间距、纵深错位、斜向可读”的战斗构图。

## 实现要求

1. 保持双方横向屏幕间距不低于现有回归阈值。
2. 为双方槽位设置非零且可读的固定纵深差。
3. 使用交错的 3+2 视觉布局，不实现规则意义上的前排/后排。
4. 更新场景提示为“错位列阵”。
5. 测试屏幕 X 间距、屏幕边界和屏幕 Y 跨度。
6. 保留攻击、防御、受击、倒地、逃跑和重新开始功能。

## 开发限制

- 禁止新增阵法、位置属性、距离判定、范围位置规则或自由移动。
- 禁止修改战斗公式、AI、技能、行动顺序和胜负逻辑。
- 禁止改变真人模型资源和青溪村战斗试炼入口。


---

# 六、验收标准

## 功能测试

- 场景仍生成 5 名玩家和 3 名敌人。
- 战斗规则、动作事件、逃跑演示和重开不回归。

## 视觉测试

- 敌方整体在左、我方整体在右。
- 双方相邻槽位横向间距充足。
- 每方槽位的屏幕 Y 坐标存在明显跨度，不再位于同一水平线。
- 角色脚底接地，纵深错位不会造成严重遮挡或出屏。

## 数据测试

- 纵深错位只存在于场景表现层。
- HP、MP、状态、目标、指令、行动顺序和战斗结果不受影响。


---

# 七、测试记录

测试人员：

Codex（架构与代码检查）、QA（回归检查）

测试结果：

2026-07-29：Godot 4.7.1 无界面运行 `battle_3d_scene_headless_test.gd` 通过，确认 5 对 3、敌左我右、横向间距、屏幕边界和纵向跨度均通过；我方屏幕 Y 跨度约 76 像素，敌方约 73 像素。

2026-07-29：`battle_3d_action_headless_test.gd`、`battle_headless_test.gd` 和 `battle_edge_cases_test.gd` 全部通过。

发现问题：

用户前台视觉确认仍待执行；模型最终比例、材质和 UI 遮挡不在本任务的后台测试能力内。


---

# 八、审核结果

Codex 审核：

通过：[x]

需要修改：[ ]

审核意见：

本任务只解决“单一水平线”的构图问题，不把视觉纵深错位扩展为阵法或位置战斗系统。


---

# 九、完成记录

完成时间：

2026-07-29（首轮实现，待前台视觉确认）

修改文件：

- `scripts/3d/battle_3d_scene.gd`
- `scripts/ui/battle_3d_screen.gd`
- `scripts/tests/battle_3d_scene_headless_test.gd`
- `docs/BATTLE_DESIGN.md`
- `docs/SYSTEM_ARCHITECTURE.md`
- `docs/ART_GUIDE.md`
- `tasks/TASK_024_battle_staggered_depth_layout.md`
- `PROJECT_STATUS.md`

最终结果：

已将双方战斗表现从单一水平线调整为宽间距、纵深错位的视觉战列；阵法和位置规则继续后置。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
