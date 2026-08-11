# TASK_063: Hunyuan3D 2.0 Turbo Safe Quality Profile

## Goal

Raise the Hunyuan3D 2.0 Turbo quality controls while keeping the local RTX 3060 12 GB workflow within the memory profile already proven to run successfully.

## Scope

- Stored workflow: `C:/Users/peter/AppData/Roaming/3DGenStudio/data/assets/workflows/gen_mesh_only_with_hy20_1785572505402_997361171.json`
- Model: `hunyuan3d-dit-v2-0-turbo-fp16.safetensors`
- Standard Turbo mode: `is_mini_turbo: false`

## Final parameters

- `steps`: `100`
- `guidance_scale`: `7.5`
- Scheduler: `ConsistencyFlowMatchEulerDiscreteScheduler`
- Generation `force_offload`: `true`
- VAE decode `force_offload`: `true`
- `octree_resolution`: `512`
- `num_chunks`: `256000`
- `max_facenum`: `1000000`

## Memory rationale

The recent standard Turbo run on the RTX 3060 12 GB reported a PyTorch peak allocated value of about 4.69 GB with no out-of-memory error. Increasing steps changes runtime much more than peak activation memory; Guidance 7.5 is retained as a higher-quality setting without increasing geometry resolution or decode chunk size. The existing offload and chunking safeguards remain enabled.

## Persistence and acceptance

- The values are written to the stored workflow JSON, not only to a temporary UI state.
- The application startup path reads existing workflow files and does not overwrite them during normal startup.
- The workflow JSON parses successfully and contains the expected Turbo model, 100 steps, Guidance 7.5, and memory safeguards.

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
