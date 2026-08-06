# TASK 006

任务编号：

TASK_006


任务名称：

3D 固定 45° 摄像机项目方向文档同步


状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[x] 已完成


阶段：

Pre-Alpha 项目方向与文档基线修订


完成时间：

2026-07-29


---


# 一、任务目标

## 背景

项目正式目标由原先的“2D 东方幻想回合制 RPG”修订为“3D + 固定 45° 摄像机 + WOW 风格纯中国元素东方回合制 RPG”。此前已经形成的 2D 村庄、战斗和外部原型适配内容属于历史验证原型或第三方上游内容，不应继续被文档描述为最终运行时方向。

## 用户价值

- 让游戏设计、美术、系统架构和后续开发任务共享同一个 3D 目标。
- 保留当前可复用的回合制规则验证结果，避免因视觉技术路线调整而重复设计战斗系统。
- 明确当前 2D 原型的历史/临时定位，为后续 3D 迁移提供边界。


---


# 二、修改范围

## 权威项目文档

- `AGENTS.md`
- `AI_GAME_STUDIO_MANAGER.md`
- `PROJECT_STATUS.md`
- `docs/GAME_DESIGN.md`
- `docs/SYSTEM_ARCHITECTURE.md`
- `docs/ART_GUIDE.md`
- `docs/AI_PROMPT_STANDARD.md`
- `docs/CODING_STANDARD.md`
- `docs/DEVELOPMENT_PLAN.md`
- `docs/MAP_ASSET_PIPELINE.md`

## 任务文档

- `tasks/TASK_002_village_camera_layout.md`
- `tasks/TASK_003_village_reference_replica.md`
- `tasks/TASK_004_modular_2_5d_map_asset_pipeline.md`

历史记录中的事实、第三方仓库原始说明和上游项目路径保留原意，但新增或更新的当前方向必须标注为 3D 目标，2D 内容必须标明是临时验证或历史实现。


---


# 三、统一设计基线

- 正式项目类型：3D WOW 风格、纯中国元素东方 RPG、五人组队回合制。
- 正式镜头：探索和战斗均采用固定约 45° 的斜俯视 `Camera3D`；首轮不开放玩家自由旋转镜头。
- 正式资源：优先使用 3D 场景、模型、材质、骨骼和动画；地图由可复用地形、结构件、建筑 `PackedScene` 和交互组件组成。
- 现有 2D 原型节点（`Node2D`、`CharacterBody2D`、`Camera2D`、Sprite/Sprite Sheet 和 TileMap）仅作为历史实现记录，不作为最终 3D 运行时合同；相关外部原型工作目录已删除。
- 回合制规则、五人队伍、村庄探索和独立战斗闭环继续复用，除非后续设计任务另行变更。


---


# 四、技术要求

- 文档不得把 2D 原型的像素尺寸、Y 排序和 2D 节点类型写成最终 3D 资源合同。
- 3D 目标需要在后续实现任务中明确 `Node3D`、`CharacterBody3D`、`Camera3D`、碰撞、导航、遮挡和动画播放边界。
- 本任务只同步文档，不修改现有 Godot 场景、脚本、资源或项目入口；3D 迁移必须另建任务并经过架构审核。


---


# 五、验收标准

- 权威项目文档中的正式项目类型统一为 3D + 固定 45° 摄像机 + WOW 风格纯中国元素东方回合制 RPG。
- 2D 相关内容均能明确判断为临时验证原型、历史记录或第三方上游事实。
- 美术提示词不再默认生成 2D Sprite/TileMap 作为最终资源，改为 3D 模型、材质、场景组件和动画验证。
- 系统架构和编码规范保留现有 2D 原型兼容说明，同时明确未来 3D 表现层的节点边界。
- `PROJECT_STATUS.md` 已记录本次方向变更、影响范围、当前未迁移部分和下一步计划。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
