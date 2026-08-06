# TASK_027：MMORPG World Editor 平台扩展架构与任务拆分

状态：架构审计完成；`TASK_028`～`TASK_035` 第一轮数据/流程基础已完成，编辑器深度接入、运行时资源构建和前台 QA 待执行

## 一、任务目标

将用户提出的 Terrain、World Streaming、Asset Metadata、规则化程序生成、Prefab/Blueprint、Gameplay Layer、地图验证和 AI World Designer 需求，拆分为可以在现有 Godot 4.7.1 项目中逐步实现的世界编辑器平台任务。

本任务不把所有系统一次性实现；本任务的交付物是统一架构契约、兼容边界、任务队列和给 OpenCode 的第一阶段交接，避免在现有 Dock 和 `WorldData v1` 上继续堆叠互相冲突的字段和按钮。

## 二、背景

当前 `TASK_025` 已完成资源管理、PackedScene 摆放、Godot 场景 + JSON 保存、确定性程序化生成、256m Chunk 编辑器索引和 MultiMesh 植被散布；`TASK_026` 已完成工作流标签、视口导航、对象树、搜索、验证入口和状态摘要。

当前缺口：

- 没有高度场、材质权重、地形笔刷、河流和水体数据层。
- Chunk 只在编辑器内存中加载/卸载，尚无运行时磁盘流式、预加载、LOD 或可见性策略。
- 资产 metadata 不能表达适用区域、占地、最大坡度、连接点、LOD 和性能成本。
- 程序化地图规则仍以内置 GDScript 分支为主，不能由外部 JSON 复用或由 AI 提交设计方案。
- 建筑还不是包含模型、碰撞、NPC 点、交互点和装饰插槽的 Prefab/Blueprint。
- Gameplay 点位、刷怪区域、传送点、触发区域和导航区域没有统一数据层。
- 地图验证只有轻量资产引用、变换、Chunk 和植被数量检查。

## 三、参与角色

- 游戏制作人：控制平台扩展范围，防止编辑器需求取代当前可玩核心。
- 游戏设计师：定义区域、Gameplay 点位、生成规则的玩家价值和内容语义。
- 系统架构师：定义 WorldData、编辑器/运行时边界、迁移和模块依赖。
- 程序开发工程师：按子任务实现 Godot 插件、数据层、运行时加载器和测试。
- 技术美术：确认地形网格、材质、碰撞、导航、LOD、遮挡和资源成本字段。
- 美术资源开发师：提供 Prefab、连接点、LOD 和资源 manifest 的可验证数据。
- QA 测试工程师：执行无界面数据测试、编辑器加载检查和必要的前台地图/比例验收。
- Codex：审核架构、任务范围、兼容性、代码和交付状态。

## 四、已确认规则

1. Godot 版本为 4.7.1。
2. 编辑器正式入口为 `addons/mmorpg_world_editor/`。
3. `WorldData v1` 必须继续可读；新增格式通过显式版本和迁移适配器演进。
4. 当前 256m × 256m Chunk 是已存在的编辑器边界，第一轮继续复用。
5. 资源对象保存为稳定 ID + `PackedScene`/资产路径引用，不复制 Mesh。
6. 编辑器预览场景不得自动覆盖 `scenes/3d/expanded_starting_village.tscn`。
7. 运行时不得依赖 EditorPlugin；编辑器数据和运行时加载器使用明确共享契约。
8. AI 只能提交受 Schema 校验的 JSON/规则文件，不能执行任意脚本或直接改写场景。
9. 每个功能切片必须有无界面测试、保存/重建测试或明确的前台验收项。
10. 未经用户确认，地形、Prefab、LOD 和最终美术资源仍属于 `validation` 阶段。

## 五、架构方案

完整方案见 [`docs/WORLD_EDITOR_ARCHITECTURE.md`](../docs/WORLD_EDITOR_ARCHITECTURE.md)。核心设计如下：

- 以 `WorldData v2` 作为世界索引、Chunk、Terrain、Prefab、Gameplay、生成来源和验证报告的共同契约。
- 以高度场 + 材质权重 + 水体特征保存 Terrain，不把笔刷结果固化成大量 Mesh 节点。
- 以 Asset Registry、Placement Solver 和 Connector 规则支持智能摆放。
- 以 `PackedScene + .prefab.json` 形成可审计的建筑/功能组合。
- 以稳定 `gameplay_id` 保存 NPC 出生点、刷怪区域、交互点、传送点、触发区域、水域和导航区域。
- 以白名单 generator 执行外部规则，输出确定性对象/Gameplay 记录后再由用户确认提交。
- 以独立 `WorldStreamManager` 负责运行时 Chunk 加载、预加载、卸载、LOD、缓存和可见性优化。
- 以错误码 + 对象/Chunk 定位 + 修复提示输出地图验证报告。

## 六、实施队列

### TASK_028：WorldData v2 兼容底座

目标：完成 v1/v2 读取兼容、v2 schema 校验、稳定 object ID 和现有编辑器扁平对象适配。

状态：已完成，详见 `tasks/TASK_028_world_data_v2_foundation.md`。

### TASK_029：Terrain 地形编辑基础

目标：实现单 Chunk 高度场、Raise/Lower/Flatten/Smooth/Terrace、材质混合、河流中心线和水体多边形的数据操作与保存重建。

修改方向：`addons/mmorpg_world_editor/terrain/`、`WorldData v2` terrain 适配、地形无界面测试；首轮不修改正式村庄。

验收：同一 seed 结果可重复；高度边界连续；材质权重归一化；河流/水体数据可重建；旧 v1 保存测试不回归。

### TASK_030：Asset Metadata 与智能摆放

目标：扩展现有 manifest 的 `world_editor` 规则，建立资源注册表、占地/坡度/区域/连接点/LOD/成本检查，并将地面吸附和智能摆放接入编辑器预览。

修改方向：资产扫描、metadata 解析、Placement Solver、连接点 Gizmo 和资产验证测试。

验收：缺失/重复 ID 可诊断；树木、建筑、桥梁按规则落地；非法坡度、重叠和连接点不通过；原有资源浏览和拖拽保持兼容。

状态：已完成 registry、兼容默认值、Placement Solver 和无界面测试；编辑器拖放接入后置。

### TASK_031：Prefab/Blueprint 与 Gameplay Layer

目标：支持建筑作为包含模型、碰撞、导航、NPC 点、交互点、装饰插槽和逻辑模板的完整组合；统一编辑 Gameplay 点与区域。

修改方向：`data/world_editor/prefabs/`、`scenes/prefabs/`、`addons/mmorpg_world_editor/prefab/`、`gameplay/` 和运行时构建适配器。

验收：Prefab 实例只保存根引用和 overrides；展开预览不复制 Mesh；NPC/刷怪/交互/传送/触发/导航数据可保存、重建、定位和验证。

状态：已完成 Blueprint registry、Prefab 实例/展开描述、Gameplay Layer 规范化/索引/引用检查和无界面测试；编辑器 Gizmo 与运行时 Node 构建后置。

### TASK_032：规则化程序生成与 AI World Designer

目标：将当前代码内置地图类型抽离为 JSON rule set，并导入/校验 AI 生成的世界设计 JSON。

修改方向：`data/world_editor/rules/`、规则 Schema、白名单执行器、执行计划、预览/提交状态和无界面确定性测试。

验收：同规则 + 同 seed 输出字节级一致；引用缺失不执行；禁止任意脚本；AI 方案能输出地形、区域、Prefab、Gameplay 和约束；用户确认前不写入正式地图。

状态：已完成外部 Rule Set schema、白名单执行器、AI 设计预览/确认边界和无界面测试；Dock 导入和正式保存接入后置。

### TASK_033：World Streaming、LOD 与可见性

目标：建立运行时独立 `WorldStreamManager`，实现 Chunk load/preload/unload、资源缓存、LOD 和 Chunk/对象可见性策略。

修改方向：`scripts/map/` 或明确的运行时地图目录、WorldData v2 chunk loader、运行时烟雾场景和流式测试。

验收：玩家跨 Chunk 时状态可观察；邻接 Chunk 预加载和卸载有滞回；加载失败有错误；LOD 距离可验证；运行时不依赖编辑器插件。

状态：已完成运行时独立 WorldStreamManager、状态机、滞回、LOD/可见性过滤和无界面测试；实际 PackedScene 加载器后置。

### TASK_034：地图验证系统

目标：统一资源、Prefab、碰撞、悬空、埋入、路径、Gameplay、Chunk 边界和性能预算验证。

修改方向：`addons/mmorpg_world_editor/validation/`、验证报告 JSON、Dock 结果面板和无界面测试。

验收：每条错误包含 code/severity/object_id/chunk_key/message/fix_hint；错误与警告区分；验证结果可保存；不把轻量数据检查冒充实机碰撞/比例验收。

状态：已完成 World Validator、报告标准字段、跨模块引用/预算/路径检查和无界面测试；Dock 结果面板和实机检查后置。

### TASK_035：端到端工作流整合

目标：在不破坏现有 `TASK_025/026` 能力的前提下，串联 Terrain→资产→Prefab→Gameplay→规则生成→Chunk/Streaming→验证→保存→运行时加载。

验收：可生成独立 validation 地图，编辑后保存并从 JSON 重建，运行时加载同一地图；旧资源浏览、摆放、保存、生成、Chunk、植被和项目启动回归全部通过。

状态：已完成第一轮 Pipeline Facade、Terrain 数据原型 Dock 控件、新验证器入口和端到端无界面测试；AI/Prefab 面板、正式 v2 保存/运行时场景和前台 QA 后置。

## 七、OpenCode 第一阶段交接指令

`TASK_028` 已按以下交接完成；后续实现必须继续创建独立任务文件，不得把 Terrain、Prefab、Gameplay、Streaming 和验证一次性并入本任务：

```text
任务目标：建立 WorldData v2 的只读解析、v1 兼容适配和统一稳定 ID/错误报告边界。

背景：当前 WorldDataStore 只有 format_version=1 的 flat objects[]，未来 Terrain、Prefab、Gameplay、Streaming 和 AI JSON 需要共享版本化数据契约。

修改：
- 新增独立 schema/validation/compatibility 模块，不把 v2 字段继续堆进 Dock。
- 保留现有 WorldDataStore 的 save/load API 或提供明确适配层，确保 v1 测试继续通过。
- 为 v2 最小根对象、chunk descriptor、object transform、gameplay reference、generation metadata 添加类型校验。
- 所有错误返回 ok=false、稳定错误码和上下文，不静默回退。
- 先只做数据层和无界面测试，不接入正式主场景，不实现任意 AI 代码执行。

文件：
- 建议新增 addons/mmorpg_world_editor/data/world_data_schema.gd
- 建议新增 addons/mmorpg_world_editor/data/world_data_compatibility.gd
- 建议新增 scripts/tests/mmorpg_world_editor_world_data_v2_headless_test.gd
- 按需最小修改 addons/mmorpg_world_editor/save_system/world_data_store.gd
- 不直接修改 scenes/3d/expanded_starting_village.tscn

测试：
- v1 当前保存/重建测试继续通过。
- 最小 v2 JSON 可加载、标准化并回写。
- 缺失 format_version/schema/map_id/chunk_key/object_id 时返回可定位错误。
- 同一输入标准化结果确定性一致。
- Godot 4.7.1 无界面脚本/场景加载检查。

验收：
- 没有 Terrain/Prefab/Streaming 代码耦合到 Dock 的临时 UI 字段。
- v1 资源、道路和 MultiMesh 植被记录仍可读。
- v2 数据层为后续 TASK_029～035 提供单一入口。
```

## 八、修改文件

本次已修改/新增：

- `docs/WORLD_EDITOR_ARCHITECTURE.md`
- `tasks/TASK_027_world_editor_platform_expansion.md`
- `PROJECT_STATUS.md`

`TASK_028` 另行修改/新增：

- `addons/mmorpg_world_editor/data/world_data_schema.gd`
- `addons/mmorpg_world_editor/data/world_data_compatibility.gd`
- `addons/mmorpg_world_editor/save_system/world_data_store.gd`
- `scripts/tests/mmorpg_world_editor_world_data_v2_headless_test.gd`

没有修改正式村庄场景或现有 WorldData 文件；现有 `save_world()` 输出合同保持 v1。

## 九、风险

- 如果直接同时开发八个模块，最容易出现 Terrain、Chunk、Prefab 和 Gameplay 各自保存一套对象格式，后续无法统一验证。
- Terrain 高度场和 splatmap 的分辨率会直接影响存储量、缝合和性能，必须先做小 Chunk 验证。
- LOD 依赖美术资源和导入质量，数据字段可以先建立，但最终距离不能在没有实机指标时冻结。
- 当前项目仍处于 Pre-Alpha；世界编辑器可以服务长期内容生产，但不能抢占当前五人战斗可玩闭环的全部优先级。
- 命令行环境当前没有可调用的 Godot 4.7.1 可执行文件；所有实现阶段仍需在指定 Godot 环境完成无界面回归。

## 十、审核结论

架构层面通过，`TASK_028` WorldData v2 兼容底座已完成；本任务自身不代表 Terrain、Streaming、Prefab、Gameplay、AI 或验证系统已经完成。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
