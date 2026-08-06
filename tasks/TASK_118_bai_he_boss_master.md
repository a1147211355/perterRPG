# TASK_118：白河首领母版

任务编号：`TASK_118`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_110`、`TASK_117`；`npc.chapter01.bai_he` 单体文档为唯一设定来源  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

白河必须同时呈现民间医者、方术士和长期失眠者，不得用纯黑邪教模板覆盖她的救苦动机。首轮只制作一个角色母版和独立药囊/符箓法器。

## 【资产清单、稳定 ID 与源目录】

内容 ID：`npc.chapter01.bai_he`；资源 ID：`art.validation.chapter01.boss.bai_he`、`art.validation.chapter01.boss.bai_he.medicine_kit`；源目录：`res://Assets_RAW/TASK_118/<asset_id>/`。单体文档已有 `planned` 状态，不能在任务内改成其他角色。

### `asset_request` 合同与资源规格

合同 `res://Assets_RAW/TASK_118/contracts/<asset_id>/asset_request.json` 必须含 content/asset ID、源 GLB、`5万`、`boss_humanoid`、LOD、`1.68m`、`rig.humanoid.chapter01.v1`、`idle/walk/attack/skill/cast/hit/down`、药囊挂点、贴图语义、固定镜头和验收问题。Hunyuan 明确选择 `5万`；源约 `50,000 faces`，LOD0 `45,000`、LOD1 `22,000`、LOD2 `9,000`；Base Color/Emission sRGB，Normal/Roughness/Metallic/AO/Mask 无损，梦雾 Mask 不得有损。

## 【Asset Processor、Godot 与用户验收】

人物图空手、无遮挡、成人比例、轻微 A-Pose、简洁背景；药囊、符箓和梦雾载体独立。Asset Processor 由只读 `Assets_RAW/TASK_118` 输出 `Assets_Game/TASK_118` 的 LOD、碰撞、动作与贴图报告；固定 Battle Camera 提交施法、梦雾预备、受击、倒地及与玩家队伍比例证据，检查半透明边缘和动作可读性。用户只投放源 GLB，不编辑后处理文件。风险 `high`；母版未获用户确认前不得做梦境变体。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的 Boss 母版，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态；旧的 A-Pose 描述不再作为本任务执行依据。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 视觉准备登记（2026-08-06）

- T-Pose 参考图已生成并归档：`Assets_RAW/Source_Images/TASK_118_bai_he_tpose_reference.png`（WOW 风格化写实、掌心朝下、vision 核验通过）。
- 形象：黄巾医者方术士（女）——鹅蛋脸清丽带倦意、束发缠黄巾、素色麻布医袍、药囊药葫芦符箓袋、低饱和土黄。
- 用户按"参考图+提示词"生成 `TASK_118_bai_he.glb` 投放 `Assets_RAW/Source_GLB/`（绑定骨骼+动作）。
