# TASK_127：六专精技能 VFX 可读性母版

任务编号：`TASK_127`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_111`、`TASK_126`；六专精单体文档和战斗规则为唯一效果来源  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

为镇岳、破军、五雷、玄诏、慈佑、镇劫各做一个技能 VFX 母版，确保单体/群体、保护/治疗、延迟/打断和敌方意图在固定战斗镜头下可读；不在 VFX 任务改变技能数值或临时创造技能。

## 【资产清单、稳定 ID 与源目录】

资源 ID：`vfx.chapter01.spec.zhenyue_a`、`vfx.chapter01.spec.pojun_a`、`vfx.chapter01.spec.wulei_a`、`vfx.chapter01.spec.xuanzhao_a`、`vfx.chapter01.spec.ciyou_a`、`vfx.chapter01.spec.zhenjie_a`；内容 ID 使用现有六专精。源目录：`res://Assets_RAW/TASK_127/<asset_id>/`。

### `asset_request` 合同与资源规格

合同 `res://Assets_RAW/TASK_127/contracts/<asset_id>/asset_request.json` 必须含 content/asset ID、源文件/贴图、`hunyuan_option=5万`（VFX 2D/Shader 不调用 Hunyuan）、`vfx_skill` Profile、LOD/粒子预算、目标尺寸、无骨骼或挂点、`cast/impact/loop/stop`、贴图语义、Battle Camera 和验收问题。可选 3D 基底源约 `50,000 faces`，LOD0 `8,000`、LOD1 `4,000`、LOD2 `1,500`；Base Color/Emission sRGB，Normal/Roughness/Metallic/AO/Mask/Noise 无损，HDR 保留。

## 【Asset Processor、Godot 与用户验收】

Asset Processor 输出 `Assets_Game/TASK_127` 的粒子/材质语义报告、mipmap/透明检查和可选 LOD；固定 Battle Camera 提交六专精各一个单体/群体效果、读条开始/命中/结束、受击遮挡和五人队同场截图，确认颜色不混淆敌方意图。用户只旋转检查可选基底并投放源文件，不编辑 Shader/JSON/节点。风险 `high`；母版确认后才允许技能组变体。


## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
