# TASK_115：黄巾普通敌人母版（先补单体文档）

任务编号：`TASK_115`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_106`、`TASK_110`；先补第一章敌人单体文档与稳定 ID  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

建立第一章普通黄巾敌人的一个母版，服务开放世界和枯蝗祭坛首轮战斗。现有数据库只有 `art.validation.chapter01.yellow_scarf_common_enemy` 美术计划项，没有可直接作为正式人物的敌人单体文档；执行前必须先补 `docs/characters/` 单体文档、数据库和索引，不得临时命名或临时创造黄巾人物。

## 【资产清单、稳定 ID 与源目录】

拟议内容 ID：`enemy.chapter01.yellow_scarf.common_a`（文档登记前不生效）；既有资源计划 ID：`art.validation.chapter01.yellow_scarf_common_enemy`。资产清单为一名空手/独立武器的黄巾步卒母版，源目录 `res://Assets_RAW/TASK_115/art.validation.chapter01.yellow_scarf_common_enemy/`。

### `asset_request` 合同与资源规格

合同：`res://Assets_RAW/TASK_115/contracts/art.validation.chapter01.yellow_scarf_common_enemy/asset_request.json`，必须写已登记 content ID、源 GLB、`hunyuan_option=5万`、`character_humanoid_enemy` Profile、LOD、`1.70m`、`rig.humanoid.chapter01.v1`、`idle/walk/run/attack/skill/hit/down`、贴图语义、固定镜头和验收问题；ID 未登记即 `blocked`。Hunyuan 明确选择 `5万`；普通敌人源约 `50,000 faces`，LOD0 `30,000`、LOD1 `15,000`、LOD2 `6,000`；Base Color sRGB，Normal/Roughness/Metallic/AO/Mask 无损。

## 【Asset Processor、Godot 与用户验收】

参考图须空手、完整无遮挡、成人比例、轻微 A-Pose、简洁背景；黄巾标识和武器独立。登记完成后，GLB 只入 `Assets_RAW/TASK_115`，由 Asset Processor 输出 `Assets_Game/TASK_115` 的 LOD、简化碰撞、骨骼动作报告，Godot Battle Camera 提交待机/攻击/受击/倒地、五人队与三敌人的比例和可读性截图。用户只生成/选择、旋转检查和投放 GLB，不编辑 JSON、碰撞、LOD 或节点。风险 `high`；用户确认母版后才允许敌人变体。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的敌人母版，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态；旧的 A-Pose 描述不再作为本任务执行依据。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 前置文档补全登记（2026-08-05）

- 敌人单体文档已创建：`docs/characters/enemy.chapter01.yellow_scarf.common_a.md`（黄巾步卒，普通武装信徒层级，与激进祭司/无告君体系区分）。
- 内容 ID：`enemy.chapter01.yellow_scarf.common_a`（`planned`），已登记：
  - `docs/GAME_CONTENT_DATABASE.md`（`art.validation.chapter01.yellow_scarf_common_enemy` 条目绑定内容 ID）
  - `docs/CONTENT_INDEX.md`（角色区新增条目）
- 前置条件（"先补第一章敌人单体文档与稳定 ID"）已满足；任务可进入登记/启动阶段（待 `main_write` 通道）。

## 视觉准备登记（2026-08-05）

- 前置文档已补（`docs/characters/enemy.chapter01.yellow_scarf.common_a.md` + 数据库/索引登记）。
- T-Pose 参考图已生成并归档：`Assets_RAW/Source_Images/TASK_115_yellow_scarf_common_a_tpose_reference.png`（标准 T-Pose、无特效、无突兀饰牌、vision 核验通过）。
- 3D 生成提示词（94 字）：中国元素黄巾步卒，成年男性约1.70米，粗布短打简易布甲束发缠黄巾，朴素困苦，标准T-Pose双臂水平掌心向下，完全正面全身，纯色浅灰背景均匀平光，风格化3D，仅中国元素单主体无武器无文字。
- 用户按"参考图+提示词"生成 `TASK_115_yellow_scarf_common_a.glb` 投放 `Assets_RAW/Source_GLB/`；GLB 到位后：登记合同（内容 ID `enemy.chapter01.yellow_scarf.common_a`，`character_humanoid_enemy` Profile，LOD 30000/15000/6000）→ Asset Processor → 固定斜俯视证据 → 用户验收。
