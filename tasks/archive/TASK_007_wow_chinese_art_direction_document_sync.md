# TASK 007

任务编号：

TASK_007


任务名称：

WOW 风格纯中国元素东方 RPG 文档方向修订


状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[x] 已完成


阶段：

Pre-Alpha 项目美术与产品定位修订


完成时间：

2026-07-29


---


# 一、任务目标

将刚刚同步的“Q 版国风”正式定位进一步修订为：3D、固定约 45° 摄像机、WOW 风格的东方 RPG、回合制、仅使用中国元素。WOW 风格只作为空间表现、材质层次、体积感、强轮廓和史诗氛围的参考，不复制《魔兽世界》的具体角色、地图、UI 或受保护资产。


---


# 二、统一设计基线

- 正式项目类型：3D WOW 风格东方 RPG、固定约 45° 摄像机、五人组队回合制。
- 正式文化范围：仅使用中国元素，包括中国传统建筑、服饰、器物、山水、神话、纹样、文字和色彩语汇。
- 禁止把 Q 版作为角色比例或美术定位；角色采用具有体积感、材质层次和清晰轮廓的非 Q 版 3D 设计。
- 禁止直接复制《魔兽世界》或其他作品的具体资产、角色、界面和受保护设计。
- 既有 2D 原型工作目录已删除，不代表正式美术或运行时表现。


---


# 三、修改范围

- `AGENTS.md`
- `AI_GAME_STUDIO_MANAGER.md`
- `PROJECT_STATUS.md`
- `docs/GAME_DESIGN.md`
- `docs/DEVELOPMENT_PLAN.md`
- `docs/CODING_STANDARD.md`
- `docs/ART_GUIDE.md`
- `docs/AI_PROMPT_STANDARD.md`
- `docs/MAP_ASSET_PIPELINE.md`
- `tasks/TASK_004_modular_2_5d_map_asset_pipeline.md`
- `tasks/TASK_006_3d_direction_document_sync.md`

第三方仓库 README、许可证、上游路径和历史记录保留其事实内容；如在项目文档中引用，必须明确它们是第三方或历史/临时验证内容。


---


# 四、验收标准

- 权威文档不再把 Q 版写成正式项目定位。
- 权威文档统一使用 WOW 风格、东方 RPG、仅中国元素的正式描述。
- 美术规范和 AI Prompt 明确中国元素白名单与非 Q 版 3D 资源要求。
- 2D 原型、梦幻西游旧参考和第三方上游内容均不会被误写为当前正式目标。
- `PROJECT_STATUS.md` 记录本次修订及后续 3D 资源验证方向。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
