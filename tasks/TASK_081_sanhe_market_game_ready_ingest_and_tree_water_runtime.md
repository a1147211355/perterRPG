# TASK_081：三河集 GameReady 资源接入与树木/流水运行时修复

任务编号：TASK_081

任务名称：将三河集验证场景从占位壳推进到可视资源接入，并完成树木、流水专项结构化处理

状态：in_progress（静态资源与树木/流水结构化后台接入已完成；等待 Godot 前台美术验收）

创建时间：2026-08-02

前置任务：`TASK_078_colocated_glb_ingest_tree_water_remediation.md`、`TASK_079_retire_qingxi_validation_and_realign_first_chapter.md`、`TASK_080_generate_sanhe_market_initial_validation_map.md`

## 一、目标

在不把高面数源 GLB 直接带入运行时的前提下，将三河集验证场景中的静态建筑、桥梁和场景道具替换为 `game_ready_glb/` 的 LOD0 资源；树木和流水不以单纯降面结果作为最终资源，而是进入专项结构化修复；人物模型和动作由用户放入约定目录后统一通过 manifest 接入。

## 二、执行范围

### A. Godot 前台接入

- 导入 TASK_076 同目录 `game_ready_glb/*_game_ready_lod0.glb`。
- 将三河集场景壳中的建筑、桥梁、市场设施和道具占位节点替换为外部 GLB 实例。
- 为建筑、桥梁和主要道具补齐简化碰撞、遮挡边界和可行走区域检查。
- 保持 `map.chapter01.sanhe_market`、固定 45° 摄像机、河道不可行走边界和三河集出口结构不变。

### B. 树木专项

- 资源结构至少拆分为树干/主枝、叶簇或叶片卡片、接地碰撞和 LOD。
- 明确近景、常规游玩距离、远景三档表现；不得只用当前顶点聚类结果作为最终树木。
- 在固定 45°镜头下检查树冠空洞、树干穿插、接地浮空和风摆占位方案。

### C. 流水专项

- 将当前水体验证模型拆成河床、岸缘、水面 Shader、瀑布/落差片段、泡沫或粒子表现和碰撞边界。
- 水面负责流向、透明度、反射/高光和岸边过渡；河床与岸缘负责可读地形和遮挡。
- 瀑布资源不得继续依赖单一静态“流水模型”完成运行时表现。

### D. 人物接入

- 读取用户放入 `assets/3d/characters/<content_id>/` 的模型、动作和 `character_manifest.json`。
- 先接入待机、移动、受击/攻击等已存在动作；缺失动作保留明确的 validation 状态，不伪造正式动作。
- 将角色出生点、NPC 交互和动作播放接入三河集验证场景。

## 三、给 OpenCode 的执行指令

目标：把三河集验证场景推进为可前台验收的 GameReady 资源接入版本。

修改：仅使用 `game_ready_glb/` 作为运行时输入；保留 `source_glb/` 和 `source_1m_glb/` 只读；树木、流水按专项结构拆分；人物按 manifest 接入。

文件：`scenes/generated/validation/maps/map.chapter01.sanhe_market.tscn`、`data/world_editor/maps/map.chapter01.sanhe_market.validation.generated.json`、`assets/source/environment/validation/task_076/`、`assets/3d/characters/<content_id>/` 及必要的导入/碰撞脚本。

步骤：先接建筑/桥/道具并做 Godot 前台导入验收；再处理树木；再处理流水；最后接入人物模型与动作。每一步更新资源 catalog、场景报告和本任务执行记录。

验收：三河集可在固定 45°镜头下打开；静态资源不引用 1M 源文件；建筑/桥/道具有可验证碰撞与遮挡边界；树木不再只有单一密集网格；流水具备河床/岸缘/水面表现分层；人物动作可由 manifest 追踪；所有未通过项标记为 `validation` 或 `review_required`。

## 四、风险与边界

- 当前 22 个 GameReady LOD0 只是确定性几何降面结果，树木与流水仍需人工或专用建模流程复核。
- 不自动把验证资源登记为正式 `confirmed` 运行时资源。
- 不恢复青溪旧地图，也不新增青溪命名路径。

## 五、执行记录

- 2026-08-02：修正 WorldGenerator 的路径分类优先级，避免竹篱笆因文件名包含 `bamboo` 被归入树木。
- 2026-08-02：建筑、桥梁和普通道具已改为外部 GameReady GLB PackedScene 实例；未将网格复制进三河集 `.tscn`。
- 2026-08-02：为 13 个静态实例挂载验证用简化 StaticBody3D 碰撞；16 个树木占位挂载树干碰撞，流水挂载 1 个不可行走 Area3D，树木与流水美术仍保持专项占位。
- 2026-08-02：新增 `sanhe_market_validation_scene_headless_test.gd`，后台实例化检查通过：13 个外部静态实例、17 个树木/流水结构节点、29 个 StaticBody3D（含 13 个静态资源碰撞和 16 个树干碰撞）、1 个水体 Area3D。
- 2026-08-02：修正外部实例保存逻辑，保留 13 个 GLB `PackedScene` 引用根节点而不递归打包内部网格；场景文件约 111 KB，`ArrayMesh` 子资源数量为 0。
## TASK_082 结构化资源接入记录（2026-08-02）

- 树木和流水已从占位结构切换为外部结构化 GLB PackedScene 实例；三河集场景不再保存树木/流水占位网格。
- 当前场景共引用 30 个外部 GLB 实例：8 个建筑、16 个结构化树木、4 个道具、1 个结构化流水模块和 1 座桥；场景文本无嵌入 `ArrayMesh`。
- 树木实例挂载树干专用 `TreeTrunkCollision`，流水实例挂载 `WaterNonWalkableArea`；场景测试通过：`external_instances=30 placeholders=0 structured_trees=16 structured_water=1 static_bodies=29 tree_trunk_collisions=16 water_areas=1`。
- 21 个结构化 LOD 输出与转换报告登记在 TASK_082；目前仍为 `review_required`，等待前端固定 45 度镜头视觉验收。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
