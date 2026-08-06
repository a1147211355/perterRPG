# TASK_126：蝗灾、黑水与符文环境 VFX 母版

任务编号：`TASK_126`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_120`、`TASK_121`；枯蝗祭坛地图/副本文档为唯一场景边界  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

先做三类环境 VFX 母版：低空蝗灾、黑水污染、祭坛符文/泡沫。VFX 必须服务地图层次和战斗可读性，不能以整条水体或大块高模替代程序水体系统，也不能提前展示无告君完整本体。

## 【资产清单、稳定 ID 与源目录】

`vfx.chapter01.environment.locust_swarm_a`、`vfx.chapter01.environment.blackwater_a`、`vfx.chapter01.environment.altar_rune_a`；内容引用 `map.chapter01.withered_locust_waste`、`map.chapter01.withered_locust_altar_arena`、`instance.chapter01.withered_locust_altar`。源目录：`res://Assets_RAW/TASK_126/<asset_id>/`（PNG/纹理/可选小型 GLB 只读）。

### `asset_request` 合同与资源规格

每项合同 `res://Assets_RAW/TASK_126/contracts/<asset_id>/asset_request.json` 必须写稳定 ID、源路径、`hunyuan_option=5万`（2D/Shader 不调用 Hunyuan）、`vfx_environment` Profile、LOD/粒子预算、尺寸、无骨骼或 emitter 挂点、动作/循环、贴图语义、固定镜头和验收问题。若有 3D 发射器基底，源约 `50,000 faces`，LOD0 `8,000`、LOD1 `4,000`、LOD2 `1,500`；区域尺寸由地图 spline/Decal 控制；循环 `idle/loop/burst/stop`。Base Color/Emission sRGB，Noise/Mask/Opacity/Height 无损，HDR 保留 EXR/HDR。

## 【Asset Processor、Godot 与用户验收】

处理器只处理实际源纹理/小型 GLB，输出 `Assets_Game/TASK_126` 的语义报告、mipmap/透明检查和资源规格；固定对角线斜俯视 Exploration/Battle 镜头提交远近景、黑水边界、符文读条、蝗群遮挡强度和性能帧率截图。用户只旋转检查可选模型并投放源文件，不编辑 Shader、JSON、碰撞、LOD 或节点。风险 `high`；母版通过后才允许区域/颜色变体。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
