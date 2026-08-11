# TASK_033：World Streaming、LOD 与可见性数据管理

状态：已完成；异步线程/节点池和真正 GPU/遮挡指标后置

## 一、任务目标

建立不依赖 EditorPlugin 的运行时 `WorldStreamManager`，以 WorldData v2 的 Chunk 描述为输入，提供加载、预加载、卸载、失败恢复、LOD 选择和对象可见性策略。

## 二、修改范围

新增：

- `scripts/map/world_stream_manager.gd`
- `scripts/map/world_stream_runtime.gd`
- `scripts/tests/mmorpg_world_editor_streaming_headless_test.gd`
- `scripts/tests/mmorpg_world_editor_stream_runtime_headless_test.gd`

不修改编辑器 Chunk 数据语义；首轮运行时适配器使用同步 PackedScene/primitive 构建，异步线程和节点池仍后置。

## 三、流式策略

- `load_radius_chunks` 内请求 LOADING，调用方完成资源构建后标记 LOADED。
- `preload_radius_chunks` 内请求 PRELOADING，用于邻接 Chunk 预热。
- 已经加载的 Chunk 只有离开 `unload_radius_chunks` 才进入 UNLOADING，提供滞回避免边界抖动。
- 加载失败进入 FAILED，保留稳定错误码和重试入口。
- 状态管理只保存 Chunk/对象数据，不依赖 EditorPlugin。

## 四、LOD/可见性策略

使用 WorldData 的 LOD 距离表和资产/对象覆盖字段选择 LOD 0/1/2；按 Chunk 中心距离和对象 `max_view_distance_m` 过滤可见记录。遮挡剔除仍由运行时场景适配器和实机指标负责。

## 五、验收标准

- 玩家跨 Chunk 时，目标 Chunk 可进入 LOADING，邻接 Chunk 可进入 PRELOADING。
- 旧 Chunk 在卸载半径外才进入 UNLOADING，具有可观察滞回。
- `mark_chunk_loaded/unloaded/failed` 状态变化可追踪；失败不静默吞掉。
- LOD 距离、Chunk 可见性和对象视距过滤结果稳定。
- Godot 4.7.1 无界面测试通过，脚本不引用 EditorPlugin 或 Dock。

## 六、执行记录

2026-07-30：

- 已完成独立 WorldStreamManager、Chunk 状态机、滞回规划、LOD 选择和数据级可见性过滤。
- 已新增跨 Chunk、加载失败、LOD 和可见性无界面测试。
- 已补充同步 WorldStreamRuntime Node3D 适配器，可按流式状态实例化基础 PackedScene/primitive 节点、卸载 Chunk 并记录 LOD。
- PackedScene 异步线程、节点池、遮挡查询和正式地图运行时场景接入仍留给后续优化。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
