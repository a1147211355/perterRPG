# TASK_117：高宁首领母版

任务编号：`TASK_117`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_110`、`TASK_115`；`npc.chapter01.gao_ning` 单体文档为唯一设定来源  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

高宁是枯蝗祭坛首位核心首领，视觉重点为疲惫、纪律、护粮和被迫坚硬，不得把他做成泛化邪教怪物。首轮只做一个空手身体/独立装备母版，战斗表现服从现有 Boss 文档和规则。

## 【资产清单、稳定 ID 与源目录】

内容 ID：`npc.chapter01.gao_ning`；资源 ID：`art.validation.chapter01.boss.gao_ning`、独立装备 `art.validation.chapter01.boss.gao_ning.grain_guard_kit`；源目录：`res://Assets_RAW/TASK_117/<asset_id>/`。高宁已有单体文档和数据库登记，执行前不得超出文档外观边界。

### `asset_request` 合同与资源规格

合同：`res://Assets_RAW/TASK_117/contracts/<asset_id>/asset_request.json`，含 content/asset ID、源文件、`hunyuan_option=5万`、`boss_humanoid` Profile、LOD、`1.78m`、`rig.humanoid.chapter01.v1`、`idle/walk/attack/skill/hit/down/defend`、武器挂点、贴图语义、固定镜头和验收问题。Hunyuan 明确选择 `5万`；源约 `50,000 faces`，LOD0 `45,000`、LOD1 `22,000`、LOD2 `9,000`；服装/护粮道具独立。Base Color/Emission sRGB，Normal/Roughness/Metallic/AO/Mask 无损。

## 【Asset Processor、Godot 与用户验收】

参考图须空手、完整无遮挡、正常成人比例、轻微 A-Pose、简洁背景；粮袋、兵器、符号独立。GLB 只入 `Assets_RAW/TASK_117`，处理器输出 `Assets_Game/TASK_117` 的 LOD、碰撞、骨骼/动作、贴图语义和 Boss 元数据。Battle Camera 提交入场、攻击读条、受击、倒地和与五人队同场的固定斜俯视证据，检查脚底、体态和轮廓。用户只生成/选择、旋转检查、投放源文件，不编辑 GLB/JSON/碰撞/LOD/骨骼/节点。风险 `high`；没有高模重拓扑/烘焙方案不得升档或制作 Boss 变体。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的 Boss 母版，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态；旧的 A-Pose 描述不再作为本任务执行依据。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 视觉准备登记（2026-08-06）

- T-Pose 参考图已生成并归档：`Assets_RAW/Source_Images/TASK_117_gao_ning_tpose_reference.png`（WOW 风格化写实、掌心朝下、vision 核验通过）。
- 形象：黄巾护粮校尉——方脸浓眉疲惫坚毅、束发缠黄巾、粗布军袍带修补、褐革甲胄铆钉磨损、粮袋绳带。
- 用户按"参考图+提示词"生成 `TASK_117_gao_ning.glb` 投放 `Assets_RAW/Source_GLB/`（绑定骨骼+动作）。
