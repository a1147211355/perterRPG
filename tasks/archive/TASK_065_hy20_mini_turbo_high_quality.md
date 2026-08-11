# TASK_065: Hunyuan3D 2 Mini Turbo High-Quality Profile

## Goal

Switch the local Gen Mesh Only with Hy20 workflow to the installed Hunyuan3D 2 Mini Turbo model and use a quality-first profile that remains suitable for an RTX 3060 12 GB.

## Final profile

- Loader: `Hy3DMiniTurboModelLoader`
- Diffusion model: `hunyuan3d-dit-v2-mini-turbo-fp16.safetensors` (loaded by the Mini loader)
- Mini VAE: `hunyuan3d-vae-v2-mini-fp16.safetensors` (loaded by the Mini loader)
- Steps: `50`
- Guidance: `8.0`
- Scheduler: `ConsistencyFlowMatchEulerDiscreteScheduler`
- Generation `force_offload`: `true`
- VAE decode `force_offload`: `true`
- Octree resolution: `512`
- Decode chunks: `128000`
- Max faces: `1000000`
- Smooth normals: `true`
- Flash VDM: `true`

## Rationale

The Mini Turbo model is smaller and has already run on this machine without an out-of-memory error. Steps 50 and Guidance 8.0 are quality-first values without using the unbounded numeric ranges as a proxy for quality. Octree 512 and one million faces preserve geometry detail; decode chunks 128000 and both offload flags reduce peak memory pressure. The output prefix identifies Mini Turbo results separately.

## Acceptance

- The stored workflow JSON parses successfully.
- Node 86 is `Hy3DMiniTurboModelLoader`.
- The next Hunyuan generation uses the profile above.
- Any already-submitted prompt is left untouched.

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
