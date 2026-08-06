# TASK_062：Hunyuan3D 2.0 Turbo 最大步数调优

状态：已完成

## 目标

将本机 3D Gen Studio 当前 Hunyuan3D 2.0 Turbo 图片转模型工作流的生成步数提高到可控上限，用于质量对比测试。

## 修改范围

- 本机 3D Gen Studio 工作流：`Gen Mesh Only with Hy20`
- 仅修改 `Hy3DGenerateMesh.steps`

## 技术要求

- 使用标准 Turbo 权重，不切换到 Mini 或 2.1。
- 保持种子、Guidance、调度器、输入预处理和网格解码参数不变。
- 步数设置为 100。

## 验收标准

- 工作流 JSON 可正常解析。
- `steps` 为 100。
- `model` 仍为 `hunyuan3d-dit-v2-0-turbo-fp16.safetensors`。
- `is_mini_turbo` 仍为 `false`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
