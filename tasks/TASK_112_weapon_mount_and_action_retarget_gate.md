# TASK_112：武器挂点、动作重定向与跟手门禁

任务编号：`TASK_112`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_108`、`TASK_109`、`TASK_110`、`TASK_111`  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

建立武器/法器与人形骨骼之间的唯一挂点和重定向门禁，解决“模型看似导入成功但攻击时武器漂浮、穿手或脱离角色”的问题。本任务只验证一个刀盾和一个法器母版，不制作全职业挂件。

## 【资产清单、稳定 ID 与源目录】

`rig.humanoid.chapter01.weapon_mount_gate`（骨骼挂点合同）、`art.validation.chapter01.xuange.equipment.shield_a`、`art.validation.chapter01.tianlu_lingqi.equipment.talisman_book_a`。用户源目录：`res://Assets_RAW/TASK_112/<asset_id>/`；既有模型只读引用，输出单独归档。

### `asset_request` 合同与资源规格

合同路径 `res://Assets_RAW/TASK_112/contracts/<asset_id>/asset_request.json`，字段必须含稳定 ID、源路径、`hunyuan_option=5万`、`equipment_mount` Profile、LOD、尺寸、`RightHand/LeftHand/Back/Waist`、验证动作、贴图语义、固定镜头和验收问题；挂点/动作不匹配即 `blocked`。Hunyuan 明确选择 `5万`；武器源约 `50,000 faces`，LOD0 `20,000`、LOD1 `10,000`、LOD2 `4,000`；刀盾 `0.65×0.85m`，符箓册 `0.22m`；无独立骨骼，动作使用 `attack/skill/defend/hit`。Base Color sRGB，Normal/Roughness/Metallic/AO/Mask 无损数据语义。

## 【Asset Processor、Godot 与用户验收】

只读源 → `res://scripts/tools/asset_processor_batch_runner.gd` → `res://Assets_Game/TASK_112/`，报告必须记录挂点、旋转、缩放、碰撞和动作重定向结果。固定 Battle Camera 提交持握、攻击起手/命中/收招和法器施法四张最小截图，检查跟手、遮挡、接地和角色比例。用户只旋转检查并投放源模型；不编辑 GLB/JSON/碰撞/LOD/骨骼/节点。风险 `high`；两个母版通过后才可开放挂点变体，任务状态进入 `waiting_user_acceptance`。


## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
