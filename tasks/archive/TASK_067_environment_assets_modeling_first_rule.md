# TASK_067：建筑、地形与道具建模优先规则

状态：已完成（2026-08-01）

## 目标

统一后续建筑、地形、植被、装饰和交互道具图片的生成方式，使图片可以直接作为建模、拆分、碰撞和场景组装的参考。

## 背景

用户确认项目环境继续遵守 C 方案的模块化手绘低多边形中国环境风格，但后续素材不能只追求概念图效果，需要优先服务 3D 建模和 Godot 实机验证。

## 已确认规则

- 默认生成单个主体或清晰分离的模块化套件，不用复杂场景遮挡结构。
- 使用稳定正面、侧面或近正交 3/4 视图，避免极端透视和过度俯视。
- 明确展示主体轮廓、底部接地、顶部/侧面、连接接口、可行走面和拼接边界。
- 建筑拆分地基/墙体、屋顶、门窗、台阶、廊桥和装饰件；地形拆分地台、坡面、河岸、道路、台阶和边缘件；道具拆分底座、主体和交互部件。
- 遵守手绘低多边形、大色块、厚实体、清晰材质分区和中国元素方向。
- 避免透明材质、薄脆结构、密集小挂件、复杂藤蔓、隐藏底面、互相穿插和不可单独建模的装饰堆叠。

## 修改范围

- `docs/ART_GUIDE.md`
- `docs/AI_PROMPT_STANDARD.md`
- `PROJECT_STATUS.md`

## 验收标准

- 后续建筑、地形和道具 Prompt 默认包含 `modeling-friendly`、`modular parts`、`clear ground contact`、`clear connection interfaces` 和 `collision/occlusion ready`。
- 除非用户明确要求风格板，否则不以复杂场景概念图替代单体或模块化建模参考。
- 不覆盖已有建筑、地形、道具图片、模型或 Godot 场景。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
