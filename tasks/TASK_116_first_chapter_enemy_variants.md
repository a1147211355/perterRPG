# TASK_116：第一章黄巾敌人变体

任务编号：`TASK_116`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_110`、`TASK_115` 用户确认；每个敌人单体文档已登记  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

在普通敌人母版通过后，按战斗职责拆分黄巾侦察、护粮、祭司三种变体。变体只改变体型、服装、独立武器和动作包装，不临时新增未登记敌人或技能规则。

## 【资产清单、稳定 ID 与源目录】

拟议内容 ID（须先有单体文档）：`enemy.chapter01.yellow_scarf.scout_a`、`enemy.chapter01.yellow_scarf.grain_guard_a`、`enemy.chapter01.yellow_scarf.ritualist_a`；资源 ID：`art.validation.chapter01.yellow_scarf.scout_a`、`...grain_guard_a`、`...ritualist_a`。源目录：`res://Assets_RAW/TASK_116/<asset_id>/`。

### `asset_request` 合同与资源规格

每件合同 `res://Assets_RAW/TASK_116/contracts/<asset_id>/asset_request.json` 必须引用已登记 content ID，含源文件、`hunyuan_option=5万`、`character_humanoid_enemy`、LOD、尺寸、`rig.humanoid.chapter01.v1`、动作/武器挂点、贴图语义、固定镜头和验收问题。Hunyuan 明确选择 `5万`；每件源约 `50,000 faces`，LOD0 `28,000`、LOD1 `14,000`、LOD2 `5,000`；身高 `1.60～1.85m`；动作至少 `idle/walk/run/attack/skill/hit/down`，祭司增加 `cast`；Base Color sRGB，数据贴图和透明 Mask 无损。

## 【Asset Processor、Godot 与用户验收】

每种变体一张完整单体图，人物空手/无遮挡/成人比例/轻微 A-Pose；粮袋、长刀、符具等独立资产。经 Asset Processor 输出 `Assets_Game/TASK_116` 的 LOD、碰撞、动作和贴图语义报告后，在固定 Battle Camera 提交三种变体单独近景和同一 5v3 构图截图，确认职责轮廓、接地、遮挡和动作读条。用户只旋转检查并投放模型，不编辑后处理文件。风险 `high`；未登记单体文档或母版未确认时不得执行。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的敌人变体，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态；旧的 A-Pose 描述不再作为本任务执行依据。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 变体参考图预制备选（2026-08-06，母版验收后可启动）

- 3 张变体 T-Pose 参考图已生成归档（`Assets_RAW/Source_Images/TASK_116_yellow_scarf_{scout,grain_guard,priest}_tpose_reference.png`）：
  - 侦察（轻装敏捷）/ 护粮（重装壮实）/ 祭司（玄黑法袍）
- 前置：`TASK_115` 黄巾母版验收通过后，按变体规则正式登记（体型/服装/独立武器/动作包装差异）
- 当前为备选准备，不视为已启动；未登记变体内容 ID
