# TASK_128：第一章战斗、角色与装备 UI 视觉

任务编号：`TASK_128`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_111`、`TASK_127`；UI 不得创建未登记内容 ID  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

建立第一章固定斜俯视 RPG 所需的 UI 视觉母版：五人同步指令条、敌方意图/读条、六专精资源、角色创建轮廓、装备卡和最小对话标记。UI 只表达已有规则，不新增技能、角色或阵营设定。

## 【资产清单、稳定 ID 与源目录】

`ui.chapter01.battle_command_bar_a`、`ui.chapter01.enemy_intent_a`、`ui.chapter01.specialization_resource_a`、`ui.chapter01.character_creation_a`、`ui.chapter01.equipment_card_a`；内容引用 `character.player_avatar`、六专精和既有 NPC/Boss 文档。源目录：`res://Assets_RAW/TASK_128/<asset_id>/`（PNG/SVG/字体/可选小型图标模型）。

### `asset_request` 合同与资源规格

合同 `res://Assets_RAW/TASK_128/contracts/<asset_id>/asset_request.json` 必须含稳定 ID、源路径、`hunyuan_option=5万`（UI 不调用 Hunyuan）、`ui_2d` Profile、纹理尺寸、无骨骼/动作或图标挂点、贴图语义、固定镜头/屏幕分辨率和验收问题。若有可选 3D 图标，源约 `50,000 faces`、LOD0 `5,000`/LOD1 `2,500`/LOD2 `1,000`；UI 默认 1K/2K 无损 PNG/SVG，字体保持可读。Base Color/图标/字体/Mask 无损，Emission 仅在需要时使用；不得套用 3D 模型有损 WebP 批处理。

## 【Asset Processor、Godot 与用户验收】

UI 资产由处理器输出 `Assets_Game/TASK_128` 的尺寸、格式、颜色空间和导入报告；Godot 固定 Battle Camera/实际窗口提交 5v3 指令、敌意图、资源条、角色创建和装备卡最小截图，检查遮挡、缩放、文字可读性和中文字体。用户只查看运行入口，不编辑 JSON、节点或贴图；若有图标模型只旋转检查并投放源目录。风险 `medium`；母版确认后才允许换肤和阵营色变体。


## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
