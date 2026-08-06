# TASK_122：枯蝗污染野兽母版（先补单体文档）

任务编号：`TASK_122`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_115`、`TASK_121`；先建立怪物单体文档与稳定 ID  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

为河洛疫线/枯蝗荒原建立一个污染野兽母版，表现灾年和祭坛影响，但不把所有野生动物做成同一邪恶模板。正式怪物内容需先有单体 Markdown、数据库和索引。

## 【资产清单、稳定 ID 与源目录】

拟议内容 ID：`monster.chapter01.corrupted_wildlife_a`（登记前不生效）；资源 ID：`art.validation.chapter01.monster.corrupted_wildlife_a`，独立污染/骨刺/眼部发光配件 `art.validation.chapter01.monster.corrupted_wildlife_mark_a`。源目录：`res://Assets_RAW/TASK_122/<asset_id>/`。

### `asset_request` 合同与资源规格

合同 `res://Assets_RAW/TASK_122/contracts/<asset_id>/asset_request.json` 必须含已登记 content/asset ID、源 GLB、`hunyuan_option=5万`、`monster_creature` Profile、LOD、`1.1m × 0.6m × 0.9m`、`rig.creature.chapter01.v1`、`idle/walk/run/attack/skill/hit/down`、挂点、贴图语义、固定镜头和验收问题。Hunyuan 明确选择 `5万`；源约 `50,000 faces`，LOD0 `30,000`、LOD1 `15,000`、LOD2 `6,000`；Base Color/Emission sRGB，Normal/Roughness/Metallic/AO/Mask 无损；污染发光单独 Emission，不把 Mask 转有损。

## 【Asset Processor、Godot 与用户验收】

参考图完整无遮挡、成人世界单位可判断、简洁背景，污染配件独立；不要生成多只动物拼板。由 Asset Processor 输出 `Assets_Game/TASK_122` 的 LOD、简化碰撞、动作和材质报告，固定对角线斜俯视 Exploration/Battle 镜头提交接地、奔跑、攻击、受击、死亡及玩家比例截图，检查污染发光不遮蔽轮廓。用户只生成/选择、旋转检查和投放 GLB，不编辑 JSON、碰撞、LOD、骨骼或节点。风险 `high`；文档/母版确认后才允许同类野兽变体。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的怪物母版，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 前置文档与视觉准备登记（2026-08-06）

- 怪物单体文档已创建：`docs/monsters/monster.chapter01.corrupted_wildlife_a.md`（腐化野兽，污染配件独立），内容 ID `monster.chapter01.corrupted_wildlife_a` 已登记数据库/索引。
- 参考图已生成并归档：`Assets_RAW/Source_Images/TASK_122_corrupted_wildlife_reference.png`（四足腐化狼形、骨刺+发黄光眼，WOW 风格化写实、vision 核验通过）。
- 用户按参考图生成 `TASK_122_corrupted_wildlife_a.glb` 投放 `Assets_RAW/Source_GLB/`（动作 idle/walk/run/attack/skill/hit/down）。
