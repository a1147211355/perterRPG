# TASK 008

任务编号：

TASK_008


任务名称：

移除 2D 开源 RPG 原型及项目参考文档


状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[x] 已完成


阶段：

Pre-Alpha 原型清理与方向收敛


完成时间：

2026-07-29


---


# 一、任务目标

删除不再符合当前正式方向的 2D 开源 RPG 玩法验证原型及其项目文档引用，后续不再把该原型作为玩法、架构、美术或迁移参考。


---


# 二、删除范围

- `prototypes/open_rpg_validation/`
- `prototypes/README.md`
- `prototypes/.gdignore`
- `docs/OPEN_SOURCE_RPG_BASELINE.md`
- `tasks/TASK_005_open_source_rpg_baseline.md`

`third_party/open_rpg_candidates/` 作为第三方源码和许可证存档暂不删除；它不再属于当前开发路线，也不应被新任务引用。


---


# 三、同步范围

- 清理 `PROJECT_STATUS.md`、`docs/GAME_DESIGN.md`、`tasks/TASK_006_3d_direction_document_sync.md`、`tasks/TASK_007_wow_chinese_art_direction_document_sync.md` 和归档说明中的主动引用。
- 保留战斗设计、数值设计和项目自有原型内容，不修改正式 3D WOW 风格纯中国元素东方 RPG 方向。
- 不删除 `third_party/open_rpg_candidates/`，避免把第三方许可证存档与项目工作目录混为一谈。


---


# 四、验收标准

- `prototypes/` 原型工作目录不存在。
- 开源基线说明文档和 TASK_005 不存在。
- 项目 Markdown 中不再主动引用 `open_rpg_validation`、`OPEN_SOURCE_RPG_BASELINE` 或 `TASK_005`。
- `third_party/open_rpg_candidates/` 仍完整存在，但没有新的项目任务引用它。
- `PROJECT_STATUS.md` 已记录删除结果和当前后续方向。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
