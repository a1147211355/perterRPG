# TASK_119：梁祀首领母版

任务编号：`TASK_119`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_110`、`TASK_118`；`npc.chapter01.liang_si` 单体文档为唯一设定来源  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

梁祀是黄巾激进祭司和第一章最终首领，视觉重点是方术祭司、祭痕、异色光和过度规整的仪式装束；不能直接制作无告君完整本体，也不能把他的视觉设定扩写为全部黄巾。

## 【资产清单、稳定 ID 与源目录】

内容 ID：`npc.chapter01.liang_si`；资源 ID：`art.validation.chapter01.boss.liang_si`、`art.validation.chapter01.boss.liang_si.ritual_focus`；源目录：`res://Assets_RAW/TASK_119/<asset_id>/`。两项资产均独立，祭器不烘焙进身体。

### `asset_request` 合同与资源规格

合同 `res://Assets_RAW/TASK_119/contracts/<asset_id>/asset_request.json` 必须含 content/asset ID、源文件、`hunyuan_option=5万`、`boss_humanoid`、LOD、`1.76m`、`rig.humanoid.chapter01.v1`、`idle/walk/attack/skill/cast/hit/down/defend`、法器挂点、贴图语义、固定镜头和验收问题。Hunyuan 明确选择 `5万`；源约 `50,000 faces`，LOD0 `45,000`、LOD1 `22,000`、LOD2 `9,000`；Base Color/Emission sRGB，Normal/Roughness/Metallic/AO/Mask/符文 ID 无损。

## 【Asset Processor、Godot 与用户验收】

参考图空手、完整无遮挡、正常成人比例、轻微 A-Pose、简洁背景；祭器、符箓和污染图案独立。GLB 先入 `Assets_RAW/TASK_119`，处理器输出 `Assets_Game/TASK_119` 的 LOD、碰撞、动作、材质语义和 Boss 标记。Battle Camera 提交仪式起手、技能读条、受击、倒地、与祭坛/五人队同场的固定斜俯视截图，确认不展示无告君完整本体。用户只生成/选择、旋转检查并投放，不编辑 GLB/JSON/节点。风险 `high`；用户确认后才可做阶段外观变体。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的 Boss 母版，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态；旧的 A-Pose 描述不再作为本任务执行依据。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 视觉准备登记（2026-08-06）

- T-Pose 参考图已生成并归档：`Assets_RAW/Source_Images/TASK_119_liang_si_tpose_reference.png`（WOW 风格化写实、掌心朝下、vision 核验通过）。
- 形象：黄巾激进方术祭司——面容阴鸷俊秀带仪式祭痕（纹理非文字）、玄黑祭袍金线符纹滚边、黄巾法衣、仪式法器带。
- 用户按"参考图+提示词"生成 `TASK_119_liang_si.glb` 投放 `Assets_RAW/Source_GLB/`（绑定骨骼+动作）。
