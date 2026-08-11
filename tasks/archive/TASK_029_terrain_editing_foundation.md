# TASK_029：Terrain 地形编辑数据与基础构建

状态：已完成；编辑器连续笔刷 UI 与正式地图接入后置

## 一、任务目标

在 WorldData v2 的边界上建立可测试的 Terrain 单 Chunk 数据切片，覆盖：

- 高度样本与高度编辑。
- Raise、Lower、Flatten、Smooth、Terrace 笔刷。
- 四层材质权重混合与归一化。
- 确定性基础地貌生成。
- 河流中心线和水体多边形数据。
- Terrain sidecar JSON 保存/读取。
- 从高度场构建基础 `ArrayMesh`。

本任务不修改正式青溪村场景，不接入运行时世界流式，不实现流体模拟，也不把编辑器 UI 的鼠标事件写入数据模块。

## 二、参与角色

- 游戏制作人：确认本阶段只做可玩地图生产底座，不扩大到完整水文模拟。
- 游戏设计师：确认地形、水体和区域数据可服务探索地图。
- 系统架构师：审核 Terrain 与 WorldData v2、Chunk、导航和 Gameplay 的边界。
- 程序开发工程师：实现数据、笔刷、生成器、sidecar 和测试。
- 技术美术：审核高度网格、材质层数、接缝和未来碰撞接口。
- QA：执行 Godot 无界面数据、保存重建和网格构建回归。
- Codex：审核代码职责、确定性和兼容性。

## 三、设计方案

Terrain 以 Chunk 对齐高度场保存，样本使用局部 X/Z 坐标；高度、材质权重和水体特征均为可序列化数据。第一轮材质上限为四层，水体只描述河流/湖泊的几何和水位，不做流体模拟。

## 四、修改文件

新增：

- `addons/mmorpg_world_editor/terrain/terrain_data.gd`
- `addons/mmorpg_world_editor/terrain/terrain_brush_engine.gd`
- `addons/mmorpg_world_editor/terrain/terrain_landform_generator.gd`
- `addons/mmorpg_world_editor/terrain/terrain_water_tools.gd`
- `addons/mmorpg_world_editor/terrain/terrain_data_store.gd`
- `addons/mmorpg_world_editor/terrain/terrain_mesh_builder.gd`
- `scripts/tests/mmorpg_world_editor_terrain_headless_test.gd`

同步：

- `PROJECT_STATUS.md`
- `tasks/TASK_027_world_editor_platform_expansion.md`

不修改：

- `scenes/3d/expanded_starting_village.tscn`
- 当前 `WorldDataStore.save_world()` v1 输出合同。
- 当前 Dock 的旧对象序列化逻辑。

## 五、技术要求

1. 高度和材质操作必须使用显式输入，不能依赖 UI 或场景节点。
2. 相同 terrain、参数和 seed 必须产生确定性相同结果。
3. 材质绘制后每个样本的权重总和保持为 1。
4. 所有错误返回 `ok=false`、错误码和上下文。
5. sidecar JSON 不能把 `Vector2`、`Vector3`、Mesh 或 Godot 节点直接写入 JSON。
6. 高度网格构建只负责几何，不直接创建碰撞、导航或水面运行时逻辑。
7. 河流和水体数据要保留稳定 `feature_id`，重复 ID 必须拒绝。

## 六、验收标准

- 高度场创建、读取、修改和 sidecar 重建通过。
- Raise/Lower/Flatten/Smooth/Terrace 在目标半径内修改样本，半径外不修改。
- 材质 Paint/Erase/Replace 后权重总和为 1。
- 同 seed 地貌生成结果相同，不同 seed 能产生不同高度样本。
- 河流至少包含两个点，水体至少包含三个多边形点；非法输入被拒绝。
- 高度网格可构建为一个三角形表面，顶点包围盒反映高度变化。
- World Editor 现有保存、生成、Chunk、植被和 v2 数据测试继续通过。

## 七、测试方式

```text
E:\Godot\Godot_v4.7.1-stable_win64.exe --headless --path E:\godot\project\peter-rpg --script res://scripts/tests/mmorpg_world_editor_terrain_headless_test.gd
```

## 八、执行记录

2026-07-30：

- 已完成 Terrain 数据、笔刷、确定性地貌生成、河流/水体特征、sidecar 保存/读取和基础高度网格构建。
- 已通过 Godot 4.7.1 无界面 Terrain 回归与既有 World Editor 回归。
- 编辑器连续鼠标笔刷、材质 Shader 混合、碰撞/导航生成和正式地图接入留给后续任务。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
