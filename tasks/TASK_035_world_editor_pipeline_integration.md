# TASK_035：World Editor 生产流程整合与端到端数据闭环

状态：第一轮数据闭环与 Dock Terrain/Rule/AI/Validator 入口已完成；Prefab/Gameplay 专用面板、正式运行时场景接入和前台地图 QA 后置

## 一、任务目标

在不破坏 TASK_025/026 现有资源浏览、摆放、保存、生成、Chunk 和植被能力的前提下，提供一个统一 Pipeline Facade，把新模块按“地形→资产→Prefab→Gameplay→规则/AI→Chunk/Streaming→验证→JSON”串起来。

## 二、修改范围

新增：

- `addons/mmorpg_world_editor/pipeline/world_editor_pipeline.gd`
- `scripts/tests/mmorpg_world_editor_pipeline_headless_test.gd`

同步：

- `PROJECT_STATUS.md`
- `tasks/TASK_027_world_editor_platform_expansion.md`

不修改正式青溪村场景；现有 `WorldDataStore.save_world()` v1 API 保留，并新增显式 `save_world_v2_json()`；新 Pipeline 输出 v2 数据字符串/字典供后续保存层使用。

## 三、Pipeline 能力

- 统一注册资产和 Prefab，接收 Terrain Chunk 数据。
- 接收 Rule Set 或 AI Design preview，归一化为 v2 object/gameplay/chunk 记录。
- 生成稳定 object ID、Chunk 归属、Terrain 元信息和 generation source。
- 调用 World Validator 生成正式可审计报告。
- 提供 WorldStreamManager 配置入口和 JSON round-trip 边界。
- 不自动把 preview 写入正式地图；保存由明确的调用方确认。

## 四、验收标准

- 一份确定性规则方案能从 Terrain 和注册表生成 v2 WorldData。
- v2 数据通过 schema、验证器和 Streaming 配置。
- JSON 字符串 parse 后重新校验通过，object/gameplay/chunk 数量保持一致。
- 现有 World Editor 旧测试继续通过；正式场景没有被修改。

## 五、执行记录

2026-07-30：

- 已完成 Pipeline Facade、v2 对象/Gameplay/Chunk 归一化、规则/AI 预览接入、验证和 Streaming 接入。
- 已新增端到端无界面测试，覆盖 Terrain、Prefab、Gameplay、外部规则、WorldData schema、Validator 和 StreamManager。
- Dock 已接入 Terrain 数据原型控件、本地 Rule Set/AI JSON 校验预览和统一验证入口；Prefab/Gameplay 专用编辑面板、运行时 PackedScene 加载和前台 QA 仍是后续应用层工作。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
