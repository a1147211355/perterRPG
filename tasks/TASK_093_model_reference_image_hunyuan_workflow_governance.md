# TASK_093：模型参考图与 Hunyuan3D 交接逻辑固化

任务编号：`TASK_093`

任务状态：`completed`

负责人：Codex 技术负责人

唯一写入者：Codex（文档修改期间；现已释放）

用户验收人：用户

创建与完成时间：2026-08-03

## 目标

保证以后用户要求“给我图片用于生成模型”时，AI 不只生成漂亮概念图，而是根据资源用途选择普通批量、重要高模或专项结构路线，交付适合 Hunyuan3D/Image-to-3D 的单体参考图，并告诉用户如何生成、检查、命名和放置模型。

## 修改文件

- `docs/AI_PROMPT_STANDARD.md`
- `docs/ART_RESOURCE_HANDOFF.md`
- `docs/ART_GUIDE.md`
- `AGENTS.md`
- `PROJECT_STATUS.md`

## 已固化规则

- 普通重复资产默认采用结构清晰参考图和中等/游戏面数源输出，不默认生成百万面高模。
- 地标和重要资产允许高模母版，但必须明确后续需要重拓扑/质量简化、烘焙、LOD 和性能门禁。
- 角色、植被、水体、透明薄片和动画资源使用专项结构路线。
- 参考图必须一图一资产、完整无遮挡、背景简洁、底部清楚，并避免强阴影、悬浮碎件和无意义细碎几何。
- AI 随图提供在线设置建议、GLB/PBR 输出、下载前360度肉眼检查、目录和后续处理说明。
- 用户只负责生成/选择模型并放入源目录，不负责编辑 GLB、JSON、碰撞、LOD 或 Godot 节点。

## 测试与验收

测试风险等级：`low`。

只执行文档引用、标题、版本和规则一致性检查，不运行 Godot 或全项目回归。本任务没有修改运行时代码、数据、场景或资产。

## 恢复

逐文件移除本任务新增的 Hunyuan3D/Image-to-3D 路线分级段落；不使用整库回滚。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
