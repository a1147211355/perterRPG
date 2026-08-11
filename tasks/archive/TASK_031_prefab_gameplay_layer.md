# TASK_031：Prefab/Blueprint 与 Gameplay Layer 数据基础

状态：已完成；Prefab 展开预览、编辑器 Gizmo、运行时实例化和正式村庄接入后置

## 一、任务目标

把建筑、桥梁、功能设施等资源从单一模型引用提升为可审计的 Prefab/Blueprint，并为 NPC 出生点、刷怪区域、交互点、传送点、触发区域、导航区域和水域建立统一 Gameplay Layer 数据边界。

## 二、修改范围

新增：

- `addons/mmorpg_world_editor/prefab/prefab_registry.gd`
- `addons/mmorpg_world_editor/gameplay/gameplay_layer.gd`
- `scripts/tests/mmorpg_world_editor_prefab_gameplay_headless_test.gd`

不修改正式村庄场景；不复制 Mesh；Prefab 实例只保存根 PackedScene 引用、稳定 `prefab_id`、变换和 overrides。

## 三、Prefab/Blueprint 规则

Blueprint 至少能够描述：

- 根 `scene_path`、模型资产引用和 bounds。
- collision 形状、navigation 配置。
- NPC 出生点、交互点、连接点和装饰插槽。
- 逻辑模板、必需资产和可选 LOD 信息。

建筑/结构类 Blueprint 没有可审计 collision 时拒绝注册；其他组件可以按资源类型选择性提供。

## 四、Gameplay Layer 规则

统一记录 `gameplay_id`、`kind`、`chunk_key`、位置/区域形状、标签、属性和引用：

- 点：`npc_spawn`、`interaction_point`、`teleport_point`。
- 区域：`monster_spawn_area`、`trigger_area`、`navigation_area`、`water_area`。
- 传送目标、Prefab 引用和对象引用在层级校验时解析，不把任意脚本写入地图数据。

## 五、验收标准

- Blueprint 缺少根场景、模型或建筑碰撞时返回稳定错误码。
- Blueprint 实例只保存引用和 overrides，展开结果是组件描述而不是 Mesh 副本。
- Gameplay ID 重复、区域形状非法、刷怪/传送必需字段缺失时被拒绝。
- Gameplay 层可按 Chunk、类型和 ID 建索引，并可校验 Prefab/对象/传送目标引用。
- Godot 4.7.1 无界面测试通过，既有 World Editor 回归不受影响。

## 六、执行记录

2026-07-30：

- 已完成 Blueprint 注册、组件规范化、实例记录和无 Mesh 复制的展开描述。
- 已完成 Gameplay Layer 点/区域记录、类型校验、索引和跨记录引用检查。
- 已新增 Prefab/Gameplay 无界面测试；编辑器面板、Gizmo、运行时 Node 构建留给后续整合任务。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
