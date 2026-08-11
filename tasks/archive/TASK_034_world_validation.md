# TASK_034：地图验证系统基础

状态：已完成；Dock 结果面板、真实物理/导航烘焙和运行时性能采样后置

## 一、任务目标

建立统一的 World Validator，让编辑器和后续运行时烟雾检查都能输出相同错误码、对象/Chunk 定位、严重级别和修复提示。

## 二、修改范围

新增：

- `addons/mmorpg_world_editor/validation/world_validator.gd`
- `scripts/tests/mmorpg_world_editor_validation_headless_test.gd`

不把纯数据验证冒充实机碰撞、导航或视觉比例验收；真实物理/导航场景仍需后续适配器和前台检查。

## 三、检查范围

- Asset/Prefab 引用和 Blueprint 结构。
- 建筑碰撞、对象悬空/埋入、占地重叠和连接点。
- Gameplay 类型、区域几何、Prefab/对象/传送目标引用。
- 导航/逻辑链接连通性、Chunk 边界和对象归属。
- Chunk 对象数、三角形、draw call、碰撞形状和植被实例预算。

每条报告至少包含 `code`、`severity`、`object_id`、`chunk_key`、`message` 和 `fix_hint`。

## 四、验收标准

- 缺失资源、Prefab、碰撞、越界、悬空、重叠、断路和性能超预算有稳定代码。
- 错误和警告分开，报告能按 Chunk 和 code 统计。
- valid 世界可以通过；故意损坏的世界能同时定位多个问题。
- Godot 4.7.1 无界面测试通过，现有轻量验证和保存测试不回归。

## 五、执行记录

2026-07-30：

- 已完成数据级 World Validator、统一报告格式、资产/Prefab/Gameplay/Chunk/预算检查和导航链接连通性检查。
- 已新增多故障场景无界面测试。
- Dock 结果面板、物理射线/导航烘焙和实机性能采样留给端到端整合。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
