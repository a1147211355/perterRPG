# TASK_080：生成三河集第一版验证地图壳

任务编号：TASK_080

任务名称：使用 World Editor/Scene Generator 创建第一章三河集初始地图

状态：`validation_shell_generated`（等待 Godot 前台资源导入和用户美术确认）

创建时间：2026-08-02

前置任务：`TASK_075_environment_reference_auto_scene_pipeline.md`、`TASK_076_large_map_single_asset_reference_generation.md`、`TASK_078_colocated_glb_ingest_tree_water_remediation.md`、`TASK_079_retire_qingxi_validation_and_realign_first_chapter.md`

## 一、需求分析

三河集是第一章人类玩家的中立起始区域，承担角色创建后的探索、三方信息汇聚、粮食/疫病线索和前往河洛疫线、巴蜀北门、吴会水网的出口。初始地图必须先建立可扩展的地面、道路、河道、桥位、区域和出口结构，再逐步替换验证占位资源；不能把一张概念图或含有模型数据的大型 `.tscn` 当作最终地图。

## 二、技术方案

- 生成器：`addons/mmorpg_world_editor/generator/world_generator.gd`，固定 `seed=20260802`。
- 输入：`data/world_editor/maps/map.chapter01.sanhe_market.validation.input.json`。
- 输出布局：`data/world_editor/maps/map.chapter01.sanhe_market.validation.generated.json`。
- 输出场景：`scenes/generated/validation/maps/map.chapter01.sanhe_market.tscn`。
- 资源来源：只引用 TASK_076 同目录 `game_ready_glb/*_game_ready_lod0.glb` 的外部路径；建筑、桥梁和普通道具已使用外部 PackedScene 实例，树木与流水仍保留轻量占位，避免把 GLB 网格复制进 `.tscn`。
- 地图大小：160m 验证区；8 个建筑生成点、低密度植被、三条主路线、石桥/河道模块挂点、三个交互区域和三个章节出口。
- 运行时边界：验证场景不覆盖正式地图，不把 `game_ready_glb` 自动登记到 `assets/3d/environment/`。

## 三、执行文件

- `scripts/tools/generate_sanhe_market_validation_scene.gd`：读取输入、调用确定性 WorldGenerator、保存布局 JSON 和轻量 Godot 场景。
- `scripts/tools/optimize_validation_glb.py`：保留源 GLB、生成 GameReady LOD0 的确定性几何降面工具。
- `assets/source/environment/validation/task_076/reports/conversion/TASK_078_game_ready_lod0_conversion.json`：22 个源模型的转换报告。
- `assets/source/environment/validation/task_076/reports/godot_import/TASK_080_sanhe_market_scene_generation.md`：生成与导入检查记录。

## 四、验收标准

1. 相同输入和 seed 可重复得到相同对象记录。
2. 场景文件保持轻量，不内嵌 GLB 网格；模型路径可在生成 JSON 中逐条追溯。
3. 地面碰撞、道路、河道不可行走面、桥位、区域和出口节点存在。
4. 固定约 45° Camera3D 结构存在。
5. 树木资源保持 `review_required`，流水资源保持“结构拆分待验收”，不能误报为 final。
6. Godot 4.7.1 headless 生成命令通过；前台比例、接地、遮挡、材质和真实 GLB 导入仍需用户确认。

## 五、后续切片

1. 在 Godot 前台完成 22 个 GameReady LOD0 的材质、比例、接地和实例可视化验收；静态建筑、桥梁和普通道具已完成后台外部实例接入。
2. 为建筑、桥梁和普通道具补齐碰撞/遮挡/导航验证。
3. 树木改为树干/主枝 + 叶簇 + LOD 结构；流水改为河床/岸边/水面 Shader/瀑布水幕/泡沫拆分。
4. 接入角色 manifest 和动作验证，再进行出生点与 NPC 交互验收。

后续执行任务：`TASK_081_sanhe_market_game_ready_ingest_and_tree_water_runtime.md`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
