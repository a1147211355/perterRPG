# TASK_026：MMORPG World Editor 工作流升级

## 目标

将现有 MMORPG World Editor 从“功能按顺序堆叠的长面板”升级为可持续使用的 3D 地图编辑工作台，优先改善地图制作人员的操作路径和状态可读性；保留现有资产扫描、预览实例化、变换、Undo/Redo、保存/重建、程序化生成、Chunk 与植被模块。

## 背景

当前编辑器已经具备七个阶段的底层能力，但保存、规则生成、Chunk、植被和场景编辑全部纵向堆叠在同一列，视口缺少稳定的相机导航和选中反馈，场景对象列表也没有形成清晰的层级/搜索入口。这使编辑器看起来像一次性验证面板，而不像成熟的地图工作台。

## 参考原则

- 参考 Godot/Unity 3D 视口：中键平移、Alt+左键旋转、滚轮缩放、F 聚焦选中、网格可见性和吸附保持在视口工具栏。
- 参考 Unreal Level Editor：顶部常用操作、视口工具、场景 Outliner 和选中对象 Details 分离。
- 参考 Tiled：资源/对象按类别组织，支持搜索过滤和对象属性编辑。

## 本阶段范围

### 交互与布局

- 增加固定顶部工具栏：撤销、重做、保存、验证、聚焦全部、视图模式和当前地图摘要。
- 将视口工具和地图数据操作拆为标签页，避免保存/生成/Chunk/植被挤占场景编辑区域。
- 资源浏览器增加搜索过滤和结果计数。
- 右侧增加场景对象树，按类别分组并支持搜索、选中和聚焦。

### 3D 视口

- 增加可持续的透视相机状态：中键平移、Alt+左键旋转、滚轮缩放。
- 增加 F 聚焦选中、Home/聚焦全部、透视/顶视切换。
- 增加可见网格和 X/Z 轴辅助线。
- 增加选中对象的地面环形标记；已有 W/E/R、拖动、数值编辑和网格吸附保持兼容。

### 状态与验证

- 显示对象数量、当前 Chunk、当前工具和未保存状态。
- 增加轻量地图验证：资产引用、对象数量、Chunk 元数据和变换数值检查；不替代运行时 QA。

## 修改范围

- `addons/mmorpg_world_editor/mmorpg_world_editor_dock.gd`
- `addons/mmorpg_world_editor/scene_tools/preview_drop_area.gd`
- `addons/mmorpg_world_editor/editor_plugin.gd`
- `addons/mmorpg_world_editor/plugin.cfg`（仅在版本号需要同步时修改）
- `tasks/TASK_026_map_editor_workflow_upgrade.md`
- `PROJECT_STATUS.md`

## 技术要求

- 不修改 `WorldData` JSON 的既有字段含义，不改变场景保存/重建数据边界。
- 不直接覆盖 `scenes/3d/expanded_starting_village.tscn`。
- 新增的编辑器状态只属于插件预览场景；Undo/Redo 继续使用 `EditorUndoRedoManager`。
- 视口相机不应在每次变换后强制重置，只有初次载入、聚焦或明确切换地图时才自动适配。
- 无界面模式下不依赖前台渲染；新增视口装饰必须在 headless 检查中可安全创建。

## 验收标准

1. Godot 4.7.1 可以无脚本错误加载插件。
2. 场景编辑、地图保存/生成、Chunk 和植被操作不再全部堆叠在同一可见长页面中。
3. 资源搜索、场景对象搜索和对象选中可以驱动右侧属性面板。
4. 视口支持平移、旋转、缩放、聚焦选中、聚焦全部和顶视切换；原有 W/E/R、拖动、吸附、复制、删除、撤销仍可用。
5. 生成、Chunk、植被、保存/重建的既有无界面回归测试继续通过。
6. 项目状态记录本任务完成内容、验证结果和剩余的人机前台验收项。

## 风险与后续

- 本阶段仍使用插件内部 `SubViewport`，不会自动接管 Godot 正式 3D 主场景；需要后续用户前台确认视口手感和 Dock 尺寸。
- 多选、框选、地形雕刻、真正的笔刷连续绘制和磁盘级 Chunk 流式加载留到后续任务，不在本次工作流升级中混入。

## 实施记录

- 已完成 `mmorpg_world_editor_dock.gd` 0.8.0 工作流改造，并同步 `plugin.cfg` 版本。
- 已通过代码结构检查和 Godot 4 API 文档核对；当前命令行环境没有可调用的 Godot 可执行文件，因此 Godot 加载、后台回归和前台手感仍需在项目指定的 Godot 4.7.1 环境执行。
- 用户首次在 Godot 4.7.1 加载时反馈两个 GDScript 解析错误和一个焦点警告；已修复数组/字符串类型表达式、补齐 `_camera_last_mouse`，并设置递归焦点行为。静态复核通过，待用户重新加载插件确认无新的运行时输出。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
