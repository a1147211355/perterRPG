# TASK 015

任务编号：

TASK_015

任务名称：

修正固定镜头下 WASD 实际移动方向

状态：

[ ] 未开始
[ ] 开发中
[ ] 待审核
[x] 已完成

计划日期：

2026-07-29

---

# 一、需求分析

## 背景

用户反馈 TASK_014 的 180° 玩家朝向补偿没有解决实际 WASD 方向问题。原因是玩家仍按世界 X/Z 轴移动，镜头切换到左侧后，屏幕方向与用户输入方向不一致。

## 用户需求

- 使用 WASD 时，人物应按当前固定镜头的屏幕方向移动。
- W 应沿镜头 forward 方向移动，S 沿反方向移动；A/D 使用镜头 left/right 方向。
- 人物视觉朝向应与实际移动向量一致。

## 约束与假设

- 当前项目没有鼠标点地移动逻辑；本任务修正的是 WASD 与固定 Camera3D 的方向映射。
- 保持固定约 45° 镜头、现有移动速度、碰撞、动画和场景结构。

---

# 二、参与角色

- 游戏制作人：确认范围为输入方向修正，不新增鼠标移动功能。
- 游戏设计师：确认固定镜头下 WASD 的屏幕方向体验。
- 系统架构师：设计表现层 Camera3D basis 到玩家移动向量的边界。
- 程序开发工程师：实现 camera-relative WASD 和正确朝向计算。
- 技术美术：检查人物面向、锤子方向和镜像视角可读性。
- QA 测试工程师：验证独立玩家回退、主场景镜头方向和实际移动。

---

# 三、设计方案

## 功能描述

玩家从父场景读取同级 `Camera3D` 的水平 forward/right basis，将 WASD 输入转换为相对镜头的世界移动向量；没有摄像机时回退到原世界 X/Z 轴。删除此前错误的 180° 补偿，并用本地 `-Z` 约定的正确 yaw 公式让模型朝向与运动方向一致。

## 玩家体验

在当前左下至右上的固定镜头中，W/S 控制镜头前后方向，A/D 控制镜头左右方向；人物不会出现按键方向和屏幕实际移动方向相反的感觉。

## 系统影响

只修改 `player_controller.gd` 的输入向量和朝向计算，以及测试断言；不修改 Camera3D 的位置、资源、碰撞或战斗模块。

---

# 四、技术方案

## 涉及模块

- `scripts/3d/player_controller.gd`
- `scripts/tests/player_headless_test.gd`
- `PROJECT_STATUS.md`

## 修改范围

- 读取父场景中的 `Camera3D`，投影其 forward/right 到 XZ 平面。
- 按 `right * input_x - forward * input_y` 生成移动方向。
- 用 `atan2(-x, -z)` 计算 local `-Z` 模型朝向。
- 增加主场景 W 键沿摄像机 forward 移动的测试。

## 数据变化

- 新增：无。
- 修改：玩家移动方向映射和测试断言。
- 删除：错误的 180° 朝向补偿。

---

# 五、OpenCode 开发指令

## 开发目标

修复固定镜头下 WASD 的实际移动方向，使输入、屏幕方向和人物朝向一致。

## 实现要求

1. 从玩家父节点查找同级 `Camera3D`，计算水平 forward/right basis。
2. W/S 使用 forward，A/D 使用 right；输入释放后保持现有 idle 逻辑。
3. 无 Camera3D 的独立玩家测试仍使用世界轴回退。
4. 移除 180° 补偿，使用正确的 local `-Z` 朝向公式。
5. 增加主场景方向回归断言。

## 开发限制

- 禁止新增鼠标点地移动、导航或自由镜头。
- 禁止修改移动速度、碰撞体、动画名称、角色 GLB/Blend 和战斗系统。

---

# 六、验收标准

## 功能测试

- `player_headless_test.gd` 通过。
- 独立玩家场景仍可使用 W 移动并切换 `walk`。
- 主场景 W 移动方向与摄像机水平 forward 同向。
- 玩家朝向与实际移动向量一致。

## 视觉测试

- 前台使用 WASD 时，人物不再向用户期望方向的反方向移动。
- 左下至右上的固定镜头保持不变，人物和锤子可读。

## 数据测试

- GLB、manifest、输入动作和地图资源路径不变。
- 主场景无界面启动通过。

---

# 七、测试记录

测试人员：Codex / QA

测试结果：通过。Godot 4.7.1 无界面玩家回归测试确认独立玩家仍可使用 W 移动并切换 `walk`，主场景 W 与 Camera3D 水平 forward 同向，角色朝向与移动方向一致；主场景无界面启动检查通过。

发现问题：TASK_014 的 180° 朝向补偿只改变视觉旋转，未改变实际 WASD 移动映射；已改为以 Camera3D basis 为输入方向基准并完成验证。

---

# 八、审核结果

Codex 审核：

通过：[x]

需要修改：[ ]

审核意见：通过。W/S 使用镜头水平 forward，A/D 使用镜头水平 right；无 Camera3D 的独立玩家场景保留世界轴回退；角色 local -Z 朝向公式与实际移动向量一致。未新增鼠标点地移动、自由镜头或其他系统。

---

# 九、完成记录

完成时间：2026-07-29

- `scripts/3d/player_controller.gd`
- `scripts/tests/player_headless_test.gd`
- `PROJECT_STATUS.md`
- `.learnings/LEARNINGS.md`
- `.learnings/ERRORS.md`

最终结果：固定左下至右上的镜头下，WASD 已改为相对 Camera3D 的屏幕方向映射，人物实际移动方向和视觉朝向一致；人物移动切片可以收尾。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
