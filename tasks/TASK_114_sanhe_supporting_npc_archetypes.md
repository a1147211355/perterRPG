# TASK_114：三河集通用 NPC 原型（先补单体文档）

任务编号：`TASK_114`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_106`、`TASK_110`、`TASK_113`；先完成单体文档登记  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

三河集还需要商贩、守卫、难民/病患等通用 NPC，但当前内容库没有这些正式人物的单体 Markdown 和稳定内容 ID。本任务的第一门禁是由内容设计先建立单体文档、`GAME_CONTENT_DATABASE.md` 与 `CONTENT_INDEX.md` 登记；文档未完成时不得生成任何正式 NPC 模型。

## 【资产清单、稳定 ID 与源目录】

拟议但未生效的稳定内容 ID：`npc.chapter01.sanhe_market.merchant_a`、`npc.chapter01.sanhe_market.guard_a`、`npc.chapter01.sanhe_market.refugee_a`；拟议资源 ID：`art.validation.chapter01.sanhe_npc.merchant_a`、`...guard_a`、`...refugee_a`。它们只能在单体文档和数据库登记后使用。源目录：`res://Assets_RAW/TASK_114/<asset_id>/`。

### `asset_request` 合同与资源规格

合同路径 `res://Assets_RAW/TASK_114/contracts/<asset_id>/asset_request.json`，必须引用已登记的 `content_id`，并含源目录/文件名、`hunyuan_option=5万`、`character_humanoid` Profile、LOD、`1.60～1.85m` 尺寸、`rig.humanoid.chapter01.v1`、`idle/walk/talk/gesture/hit/down`、贴图语义、固定镜头和用户问题；未登记 ID 必须 `blocked`。Hunyuan 明确选择 `5万`；源约 `50,000 faces`，LOD0 `30,000`、LOD1 `15,000`、LOD2 `6,000`；Base Color sRGB，Normal/ORM/Roughness/Metallic/AO/Mask 无损线性。

## 【Asset Processor、Godot 与验收】

人物建模图必须空手、无遮挡、成人比例、轻微 A-Pose、简洁背景；围裙、武器、担架或货物均独立资产。登记完成后才允许用户投放 GLB 到 `Assets_RAW/TASK_114`，处理器输出 `Assets_Game/TASK_114` 的 LOD、碰撞、动作报告，Godot 固定三河集对角线斜俯视镜头提交三类 NPC 同场比例、接地、遮挡和对话姿态截图。用户只旋转检查并放入源目录，不编辑 GLB/JSON/节点。风险 `high`（内容 ID 合同）；文档缺失时任务保持 `planned/blocked`，不得制作变体。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的 NPC 原型，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态；旧的 A-Pose 描述不再作为本任务执行依据。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 前置文档与视觉准备登记（2026-08-06）

- 3 个支援 NPC 单体文档已创建并登记（`docs/characters/npc.chapter01.sanhe_market.{merchant_a,guard_a,refugee_a}.md`，内容 ID + 资源 ID 已入 CONTENT_INDEX / GAME_CONTENT_DATABASE）。
- T-Pose 参考图已生成归档（`Assets_RAW/Source_Images/TASK_114_{merchant_a,guard_a,refugee_a}_tpose_reference.png`，WOW 风格化写实、掌心朝下、角色贴合、vision 核验通过）。
- 用户按参考图生成 GLB 投放 `Assets_RAW/Source_GLB/`（`TASK_114_{merchant,guard,refugee}_a.glb`，动作 idle/walk/talk/gesture/hit/down）。
