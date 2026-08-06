# TASK_121：蝗群怪物母版（先补单体文档）

任务编号：`TASK_121`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_115`、`TASK_116`；先建立蝗群单体文档与稳定 ID  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

建立第一章蝗灾中的一个可重复怪物母版，区分“怪物实体”和环境蝗群 VFX。当前没有正式怪物单体文档，必须先登记内容 ID，不能由开发 AI 临时创造怪物名称、等级或掉落。

## 【资产清单、稳定 ID 与源目录】

拟议内容 ID：`monster.chapter01.locust_swarm`（文档登记前不生效）；资源 ID：`art.validation.chapter01.monster.locust_swarm_a`；可选独立翼/足部贴图资产不合并到环境特效。源目录：`res://Assets_RAW/TASK_121/art.validation.chapter01.monster.locust_swarm_a/`。

### `asset_request` 合同与资源规格

合同 `res://Assets_RAW/TASK_121/contracts/art.validation.chapter01.monster.locust_swarm_a/asset_request.json` 必须引用已登记 content ID，含源 GLB、`hunyuan_option=5万`、`monster_creature` Profile、LOD、尺寸、`rig.humanoid.chapter01.v1` 或 `rig.locust.chapter01.v1`、动作、贴图语义、固定 Battle Camera 和验收问题。Hunyuan 明确选择 `5万`；源约 `50,000 faces`，单体 LOD0 `15,000`、LOD1 `8,000`、LOD2 `3,000`，群体实例总预算由 MultiMesh 控制；尺寸约 `0.25m` 身长；动作 `idle/fly/attack/hit/down`。Base Color sRGB，Normal/Roughness/Metallic/AO/Mask/透明裁切无损。

## 【Asset Processor、Godot 与用户验收】

单体参考图必须完整无遮挡、背景简洁、底部/背部可推断；不要把一群蝗虫做成拼板。GLB 先入 `Assets_RAW/TASK_121`，Asset Processor 输出 `Assets_Game/TASK_121` 的 LOD、透明材质、碰撞、动作报告。固定 Battle Camera 提交单体近景、三只小群体和战斗场景遮挡/可读性证据，另检查远景 mipmap/透明黑边。用户只旋转检查并投放源模型，不编辑后处理。风险 `high`；文档和母版未确认前不得扩展群体变体。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的怪物母版，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态；环境蝗群 VFX 不适用此模型姿态规则。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 前置文档与视觉准备登记（2026-08-06）

- 怪物单体文档已创建：`docs/monsters/monster.chapter01.locust_swarm.md`（枯蝗实体，与环境蝗群 VFX 区分），内容 ID `monster.chapter01.locust_swarm` 已登记数据库/索引。
- 参考图已生成并归档：`Assets_RAW/Source_Images/TASK_121_locust_swarm_reference.png`（巨型蝗虫，厚涂游戏渲染、结构清晰、vision 核验通过）。
- 用户按参考图生成 `TASK_121_locust_swarm.glb` 投放 `Assets_RAW/Source_GLB/`（动作 idle/fly/attack/hit/down）。
