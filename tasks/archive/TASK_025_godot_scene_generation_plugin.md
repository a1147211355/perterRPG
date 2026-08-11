# TASK_025：MMORPG World Editor Godot 场景编辑器

状态：第七阶段已完成，待用户前台确认；全部阶段待统一验收

## 一、目标

在 Godot 4.7.1 中分阶段建立一个 MMORPG 风格 3D 地图编辑器。编辑器需要支持资源预览、地图摆放、规则生成、地图数据保存和大地图扩展；每次只实现一个模块，并在每阶段完成 Godot 验证。

## 二、背景

当前项目已经拥有独立的 3D GLB 资源、资产 manifest 和手工组装的村庄场景，但缺少统一的编辑器内地图编辑流程。当前主场景为 `scenes/3d/expanded_starting_village.tscn`，本任务不得直接覆盖或破坏它。

## 三、第一阶段范围：插件框架和 UI

本阶段只实现框架与界面，不实现资源扫描、拖拽实例化、摆放工具、JSON、程序化生成、Chunk 或植被散布。

### 3.1 插件结构

- 正式插件目录：`addons/mmorpg_world_editor/`。
- 使用 Godot 4 `EditorPlugin` 架构。
- 在 Godot 编辑器顶部增加 `Tools -> MMORPG World Editor` 菜单入口。
- 建立可停靠的 Editor Dock Panel。

### 3.2 三栏界面

- 左侧：资源浏览器占位和分类树。
- 中间：Godot 原生 3D 编辑视口/预览占位。
- 右侧：当前选中对象属性占位，包括 Position、Rotation、Scale、Asset Name、Category。
- 本阶段的按钮和列表可以是占位控件，但必须保留清晰的模块边界，方便后续接入真实功能。

### 3.3 兼容边界

- 本阶段不修改当前村庄运行时逻辑和主场景。
- 先保留此前实验性的 `addons/scene_generator/` 文件，不作为正式入口；正式开发路径为 `addons/mmorpg_world_editor/`。
- 不在运行时依赖 EditorPlugin。

## 四、长期七阶段范围

### 4.1 第二阶段：资源库系统

- 扫描 `res://Assets/`，兼容项目当前 `tmp/test_assets/3d/` 资源布局。
- 支持 Buildings、Trees、Rocks、Props、NPC、Effects 分类。
- 显示缩略图和预览。
- 支持拖拽资源进入 3D 场景并实例化 `PackedScene`，保留实例引用。

### 4.2 第三阶段：摆放工具

- 支持移动、旋转、缩放。
- 使用 W/E/R 快捷键切换工具。
- 支持 0.5m、1m、5m 网格吸附。
- 支持 Ctrl+D 复制、删除和 Ctrl+Z 撤销。

### 4.3 第四阶段：地图保存

- 保存 Godot 场景预览。
- 同时保存 `WorldData/<map_name>.json`。
- JSON 保存资产路径、位置、旋转和缩放。
- 支持从 JSON 重建地图。

### 4.4 第五阶段：程序化生成

- 支持 Chinese Village、Forest、Mountain、City 类型。
- 支持地图大小、建筑数量和树木密度参数。
- 生成道路、建筑、树木、装饰和 NPC 出生点。
- 生成结果仍为普通 `Node3D`/`PackedScene` 实例，并可人工继续编辑。

### 4.5 第六阶段：World Map 与 Chunk

- 以 256m × 256m 为基础 Chunk。
- 支持创建、加载、卸载和编辑 Chunk。
- 为未来无缝大地图保留 World/Chunk 数据边界。

### 4.6 第七阶段：Vegetation Painter

- 选择树木等资源并刷入地图。
- 支持密度、随机旋转和随机缩放。
- 使用 `MultiMeshInstance3D` 支持大规模植被。
- 道路附近减少植被，河流附近增加植被。

## 五、技术边界

- 使用 Godot `EditorPlugin` 和编辑器 Dock。
- 资产扫描、编辑器生成和地图工具逻辑放在 `addons/mmorpg_world_editor/`。
- 场景草稿使用 `PackedScene`/`.tscn`，运行时不加载编辑器插件。
- 生成节点必须记录 `asset_id`、源资源路径和生成器版本 metadata。
- 初版不实现 AI 自动规划完整地图，不自动覆盖正式主场景。
- 复杂碰撞、导航和遮挡规则保留为后续扩展；初版至少给出可见警告。

## 六、第一阶段计划文件

```text
addons/mmorpg_world_editor/plugin.cfg
addons/mmorpg_world_editor/editor_plugin.gd
addons/mmorpg_world_editor/mmorpg_world_editor_dock.gd
addons/mmorpg_world_editor/mmorpg_world_editor_dock.tscn
addons/mmorpg_world_editor/asset_browser/
addons/mmorpg_world_editor/scene_tools/
addons/mmorpg_world_editor/generator/
addons/mmorpg_world_editor/save_system/
addons/mmorpg_world_editor/vegetation/
```

## 七、第一阶段验收标准

1. Godot 可以启用 `MMORPG World Editor` 插件且无脚本错误。
2. 顶部 `Tools` 菜单中可以看到 `MMORPG World Editor` 入口。
3. 插件可以打开或关闭 Dock Panel。
4. Dock 中存在左侧资源分类、中间 3D 视口、右侧属性面板。
5. 右侧属性面板包含 Position、Rotation、Scale、Asset Name、Category 占位字段。
6. 本阶段不改变当前主场景和既有运行时功能。
7. 无界面 Godot 检查通过。

## 八、长期验收原则

- 不一次实现全部功能，每阶段只引入一个可验证模块。
- 每完成一个阶段，先运行 Godot 检查，再更新 `PROJECT_STATUS.md`。
- 保持资源库、场景工具、地形工具、生成器、植被和保存系统模块化。
- 不修改已有稳定功能，生成结果优先保存为独立验证场景。

## 九、风险

- GLB 的语义类别可能只能由路径和命名推断，需要允许用户修正。
- GLB 原点、脚底和导入比例需要通过 Godot 实际预览确认，manifest 尺寸不能完全替代实机验证。
- 编辑器场景写入必须使用 Undo/Redo，并避免重复应用产生不可控的节点堆积。

## 十、第一阶段执行记录

2026-07-30：

- 已建立 `addons/mmorpg_world_editor/` 正式插件目录。
- 已建立 `EditorPlugin`、Godot 工具菜单入口和可停靠 Dock Panel。
- 已建立左侧资源分类占位、中间原生 `SubViewport` 预览和右侧 Node3D 属性读取面板。
- 已建立 `asset_browser`、`scene_tools`、`generator`、`save_system` 和 `vegetation` 后续模块边界脚本。
- 已将此前实验性的 `addons/scene_generator/` 从项目启用入口移除，但暂不删除文件。
- Godot 4.7.1 `--headless --editor --quit` 插件加载检查通过。
- 当前未进行用户前台 Dock 布局确认；第二阶段资源扫描和拖拽功能未开始。

## 十一、第二阶段执行记录

2026-07-30：

- 已将左侧分类占位替换为真实资源浏览器，扫描优先使用 `res://Assets/`，当前项目不存在该目录时兼容 `res://tmp/test_assets/3d/`。
- 已支持 `.glb`、`.gltf` 和 `.tscn` 的 `PackedScene` 资源读取。
- 已读取现有 manifest 的资源 ID、类别、状态和尺寸，并补充运行时网格、动画播放器和碰撞体统计。
- 已建立 Buildings、Trees、Rocks、Props、NPC、Effects 分类和资源数量提示。
- 已加入 3D 资源缩略图生成和点击预览。
- 已加入从资源列表拖入插件原生 3D 预览区域的实例化流程；生成对象保留 `PackedScene` 实例引用，不复制 Mesh。
- 已加入预览对象 metadata：`asset_id`、`asset_path`、`asset_name`、`category`。
- Godot 4.7.1 编辑器缩略图烟雾检查、项目启动和现有玩家/战斗/背包测试通过。
- 当前拖拽目标是插件内部预览场景；主编辑器 3D 视口的 W/E/R 摆放、吸附、复制、删除和撤销留待第三阶段。

## 十二、第三阶段执行记录

2026-07-30：

- 已建立插件预览场景对象列表，支持点击列表或点击 3D 预览对象进行选择。
- 已实现 W 移动、E 旋转、R 缩放工具模式，并支持在预览视口内鼠标拖动变换。
- 已实现 Position、Rotation、Scale 右侧数值编辑。
- 已实现 0.5m、1m、5m Grid Snap，移动和放置时生效。
- 已实现 Ctrl+D 复制和 Delete 删除。
- 所有添加、变换、复制和删除操作通过 Godot `EditorUndoRedoManager` 注册，支持 Ctrl+Z 撤销。
- 撤销/重做后的对象列表和属性面板会由编辑器状态同步刷新。
- 当前工具仍编辑插件预览场景，不直接修改正式游戏场景；第四阶段负责场景与 JSON 持久化。
- Godot 4.7.1 编辑器加载、缩略图烟雾检查、项目启动和现有回归测试通过。

## 十三、第四阶段执行记录

2026-07-30：

- 已建立 `save_system/world_data_store.gd`，将地图对象记录统一转换为 Godot 场景数据和 JSON 数据。
- 已加入地图名、场景路径和 JSON 路径输入，以及“保存场景 + JSON”“从 JSON 重建”“打开保存场景”操作。
- 保存结果写入独立的 `scenes/generated/validation/<map_name>.tscn` 和 `WorldData/<map_name>.json`，不会自动覆盖正式主场景。
- JSON 记录 `asset`、`asset_path`、`asset_id`、`asset_name`、`category`、`position`、`rotation` 和 `scale`，并保留 `format_version`。
- Godot 场景保存使用原始 PackedScene 的 `ExtResource` 实例引用；只为外层对象包装节点设置地图 owner，不复制资产内部 Mesh 节点。
- JSON 重建会解析资源路径，重新实例化 PackedScene，并恢复变换与对象 metadata；无法解析的资源会跳过并返回数量提示。
- 新增 `scripts/tests/mmorpg_world_editor_save_headless_test.gd`，验证 JSON 字段、Godot 场景加载和 PackedScene ExtResource 引用。
- Godot 4.7.1 保存回归测试、编辑器插件加载烟雾检查和既有项目回归测试通过。
- 当前仍未把生成地图自动应用到正式青溪村主场景；应用流程留待后续明确的“Final 场景应用”切片。

## 十四、第五阶段执行记录

2026-07-30：

- 已建立 `generator/world_generator.gd`，使用固定随机种子输出可重复的规则生成结果。
- 支持 `Chinese Village`、`Forest`、`Mountain` 和 `City` 四类地图，以及地图尺寸、建筑数量、树木密度和随机种子参数。
- 生成内容包括道路、建筑、树木、装饰和 NPC 出生点；建筑会优先靠近道路，树木会避开道路和建筑，装饰与 NPC 会围绕建筑分布。
- 道路使用带 metadata 的程序化 `Node3D`/`MeshInstance3D` 预览对象，不依赖资产库；资产对象仍通过原始 PackedScene 路径实例化并保留引用。
- Dock 已加入程序化生成参数面板和“生成地图”入口，生成结果会替换当前插件预览对象，并可继续使用第三阶段的选择、变换、复制、删除和撤销工具。
- 第四阶段保存系统已扩展 primitive/generated metadata，可将生成道路与资产实例一并保存为 Godot 场景和 JSON，并从 JSON 重建。
- 新增 `scripts/tests/mmorpg_world_editor_generator_headless_test.gd`，验证计数、确定性、建筑靠路、树木规则、NPC 生成和程序化道路持久化。
- Godot 4.7.1 脚本检查、程序化生成测试、保存测试、项目启动、编辑器加载烟雾检查及既有回归测试均通过。
- 当前生成结果仍属于插件预览和独立地图数据，不会自动覆盖正式主场景；第六阶段将处理 World Map/Chunk 边界。

## 十五、第六阶段执行记录

2026-07-30：

- 已建立 `world_map/world_map_manager.gd`，以 `256m × 256m` 的 X/Z 平面 Chunk 作为大地图数据边界。
- 坐标约定为 `Chunk_0_0` 覆盖世界原点周围的 `[-128, 128)` 区域，支持负坐标 Chunk，方便生成地图围绕原点布局。
- World Map 数据层支持按对象位置划分 Chunk、创建空 Chunk、加载 Chunk、卸载 Chunk、记录 active Chunk 和保留 Chunk 编辑状态。
- 卸载只改变 Chunk 的 loaded 状态并从插件预览移除其 Node3D；对象记录仍保留在 World Map 内存索引中，重新加载时恢复 PackedScene/程序化对象和变换。
- Dock 已加入 Chunk 坐标、对象划分、Chunk 列表、创建、加载、卸载和编辑入口；当前已加载 Chunk 中的对象继续使用第三阶段摆放工具编辑。
- 保存前会同步已加载 Chunk 的对象编辑，并将已加载与已卸载 Chunk 的对象记录一并写入地图 JSON，避免卸载造成未保存数据丢失。
- 新增 `scripts/tests/mmorpg_world_editor_chunk_headless_test.gd`，验证坐标划分、边界、创建、加载、卸载、编辑状态和 World Map 快照恢复。
- Godot 4.7.1 Chunk 测试、程序化生成测试、保存测试、编辑器加载烟雾检查、项目启动和既有回归测试均通过。
- 当前尚未实现真正的磁盘流式加载、邻接 Chunk 预加载和运行时无缝切换；这些属于后续优化，不改变本阶段编辑器数据边界。

## 十六、第七阶段执行记录

2026-07-30：

- 已完成 `vegetation/vegetation_painter.gd`，以固定随机种子生成当前 Chunk 的植被实例记录。
- Dock 已加入 Trees 资源选择、密度、实例上限、随机旋转、随机缩放、缩放变化幅度和随机种子参数，并提供“刷当前 Chunk”和清除入口。
- 植被使用 `MultiMeshInstance3D` 预览和保存，树木源资源仍通过 `asset_path` 保留；JSON 保存实例变换数据，重新加载时从源树木资产重建 MultiMesh。
- 单个 Chunk 最多生成 10000 棵树；道路影响会降低采样接受率，河流对象会提高采样接受率；生成结果仍可作为普通 Node3D 外层对象继续移动、旋转、缩放、复制和删除。
- 植被对象带有 Chunk metadata，可与第六阶段 World Map 一起加载、卸载和保存；卸载不会丢失植被实例变换。
- 新增 `scripts/tests/mmorpg_world_editor_vegetation_headless_test.gd`，验证确定性、道路排斥、10000 实例上限以及 MultiMesh 场景保存/重建。
- Godot 4.7.1 植被测试、Chunk 测试、生成器测试、保存测试、编辑器加载烟雾检查、项目启动和既有回归测试均通过。
- 当前“刷”以选中 Chunk 为最小编辑单位，后续若需要更细的鼠标笔刷半径、地形射线和碰撞过滤，可在不改变数据格式的情况下扩展。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
