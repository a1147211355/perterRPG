# TASK_124：羽祀族轮廓母版

任务编号：`TASK_124`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_106`、`TASK_110`；`race.yushi` 单体文档和阵营绑定为唯一来源  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

建立羽祀族成人轮廓母版，验证羽/饰物、体态和巴蜀阵营视觉识别。羽片、头饰、服装和武器必须独立，避免透明羽片被错误压缩或与身体合并。

## 【资产清单、稳定 ID 与源目录】

内容 ID：`race.yushi`；既有资源 ID：`art.validation.chapter01.yushi_silhouette`；资产清单为空手身体、独立羽片/头饰、服装适配。源目录：`res://Assets_RAW/TASK_124/art.validation.chapter01.yushi_silhouette/`。

### `asset_request` 合同与资源规格

合同 `res://Assets_RAW/TASK_124/contracts/art.validation.chapter01.yushi_silhouette/asset_request.json` 必须含 content/asset ID、源 GLB、`hunyuan_option=5万`、`race_humanoid` Profile、LOD、`1.72m`、`rig.humanoid.chapter01.v1`、`idle/walk/run/attack/skill/hit/down`、羽片/服装挂点、贴图语义、固定镜头和验收问题。Hunyuan 明确选择 `5万`；源约 `50,000 faces`，LOD0 `35,000`、LOD1 `18,000`、LOD2 `7,000`；人物图空手、无遮挡、成人比例、轻微 A-Pose、简洁背景；Base Color sRGB，羽片透明裁切 PNG/无损 WebP，Normal/Roughness/Metallic/AO/Mask 无损。

## 【Asset Processor、Godot 与用户验收】

Asset Processor 从 `Assets_RAW/TASK_124` 输出 `Assets_Game/TASK_124` 的 LOD、透明边缘报告、碰撞、骨骼动作和 metadata；固定斜俯视 Exploration/Battle 证据必须覆盖羽片远近景 mipmap、接地、遮挡和人类对比比例。用户只生成/选择、旋转检查、投放源目录，不编辑贴图语义、JSON、碰撞或节点。风险 `high`（透明材质）；母版确认后才可制作羽色/装备变体。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的特色种族母版，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态；旧的 A-Pose 描述不再作为本任务执行依据。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
