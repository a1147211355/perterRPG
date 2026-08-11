# TASK_064: Hunyuan3D 2.0 Turbo Steps 20

## Goal

Use a faster quality/speed compromise for the local Hunyuan3D 2.0 standard Turbo workflow.

## Change

- Stored workflow: `C:/Users/peter/AppData/Roaming/3DGenStudio/data/assets/workflows/gen_mesh_only_with_hy20_1785572505402_997361171.json`
- `steps`: changed from `100` to `20`
- `guidance_scale`: remains `7.5`
- Standard Turbo model, scheduler, offload, octree, and decode chunking remain unchanged.

## Acceptance

- The workflow JSON parses successfully.
- The saved Hunyuan workflow contains 20 steps and Guidance 7.5.
- The change applies to the next Hunyuan workflow execution; already-submitted prompts are not modified.

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
