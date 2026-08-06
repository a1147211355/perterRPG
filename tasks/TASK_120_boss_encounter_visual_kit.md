# TASK_120：首领战共用装备、读条与污染道具

任务编号：`TASK_120`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_117`、`TASK_118`、`TASK_119`  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

为三名首领建立可复用的首领战视觉套件：护粮标记、梦言符、祭坛祭器、读条指示物和可控污染道具。套件服务战斗可读性，不把无告君制作成完整实体，也不复制 Boss 身体。

## 【资产清单、稳定 ID 与源目录】

`art.validation.chapter01.boss.encounter.grain_mark_a`、`art.validation.chapter01.boss.encounter.dream_talisman_a`、`art.validation.chapter01.boss.encounter.ritual_vessel_a`、`art.validation.chapter01.boss.encounter.cast_marker_a`；内容引用 `npc.chapter01.gao_ning`、`npc.chapter01.bai_he`、`npc.chapter01.liang_si`、`encounter.chapter01.withered_locust_altar`。源目录：`res://Assets_RAW/TASK_120/<asset_id>/`。

### `asset_request` 合同与资源规格

每项合同 `res://Assets_RAW/TASK_120/contracts/<asset_id>/asset_request.json` 必须含 ID、源文件、`hunyuan_option=5万`（2D/Shader 资产仍记录该字段但不调用 Hunyuan）、`boss_prop_vfx` Profile、LOD、尺寸、无骨骼/挂点、贴图语义、Battle Camera 和验收问题。源约 `50,000 faces`；道具 LOD0 `20,000`、LOD1 `10,000`、LOD2 `4,000`；尺寸 `0.2～1.2m`；静态道具无动作，读条标记支持 `cast_start/cast_loop/cast_end`。Base Color/Emission sRGB，Normal/Roughness/Metallic/AO/Mask 无损。

## 【Asset Processor、Godot 与用户验收】

Asset Processor 输出 `Assets_Game/TASK_120` 的独立道具 LOD、碰撞、透明/发光语义和报告；Godot Battle Camera 提交三个 Boss 共用套件的读条方向、遮挡、距离、颜色分层和固定斜俯视截图。用户只旋转检查独立模型/贴图并投放源目录，不编辑 VFX 参数、JSON、碰撞、LOD 或节点。风险 `medium`；所有套件母版通过后才可做颜色变体。


## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
