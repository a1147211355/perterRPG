# TASK_028：WorldData v2 兼容底座

状态：已完成；待后续 Terrain/Prefab/Gameplay 任务复用

## 一、任务目标

建立 MMORPG World Editor 后续模块共用的 WorldData v2 只读解析、结构校验和 v1 兼容适配层。

本任务只处理数据边界，不实现 Terrain UI、Prefab 编辑器、运行时 Streaming 或 AI 服务接口；现有保存格式继续保持 v1，避免影响 `TASK_025` 的保存、Chunk、程序化生成和植被回归。

## 二、已确认规则

- Godot 4.7.1。
- 256m × 256m 为首轮 Chunk 数据边界。
- v1 的 `objects[]` 记录必须继续可读。
- v2 采用显式 `format_version=2`、`schema=mmorpg_world`、`map_id`、世界参数、Chunk 对象和变换结构。
- 编辑器仍使用当前扁平对象接口；v2 适配器负责将嵌套对象转换为兼容的编辑器记录。
- 解析失败必须返回 `ok=false`、错误码、路径和上下文，不静默生成默认地图。

## 三、修改文件

新增：

- `addons/mmorpg_world_editor/data/world_data_schema.gd`
- `addons/mmorpg_world_editor/data/world_data_compatibility.gd`
- `scripts/tests/mmorpg_world_editor_world_data_v2_headless_test.gd`

最小修改：

- `addons/mmorpg_world_editor/save_system/world_data_store.gd`

同步文档：

- `docs/WORLD_EDITOR_ARCHITECTURE.md`
- `tasks/TASK_027_world_editor_platform_expansion.md`
- `PROJECT_STATUS.md`

禁止修改：

- `scenes/3d/expanded_starting_village.tscn`
- 当前 `WorldData` 保存字段含义。

## 四、实现内容

1. `world_data_schema.gd` 提供 v2 空世界构造和根对象、世界参数、Chunk、对象 ID、变换、Gameplay 引用的类型/范围校验。
2. `world_data_compatibility.gd` 支持读取 v1/v2，v1 对象按稳定迁移序号生成 `object_id`，按世界坐标补齐 Chunk key，并把 v2 嵌套对象展平给现有编辑器。
3. `WorldDataStore.load_world_json()` 通过兼容层读取，同时返回：
   - `objects`：现有编辑器可继续使用的扁平记录。
   - `data`：标准化后的 v2 世界数据。
   - `source_format_version`、`format_version`、`warnings` 和 `errors`。
4. `save_world()` 暂时继续输出 v1，v2 writer 留给后续有独立迁移任务的切片，避免本任务改变既有保存合同。
5. 纯数据层不引用 Dock、Control、Node3D 或正式游戏场景。

## 五、测试方式

```text
E:\Godot\Godot_v4.7.1-stable_win64.exe --headless --path E:\godot\project\peter-rpg --script res://scripts/tests/mmorpg_world_editor_world_data_v2_headless_test.gd
```

并回归：

- `mmorpg_world_editor_save_headless_test.gd`
- `mmorpg_world_editor_generator_headless_test.gd`
- `mmorpg_world_editor_chunk_headless_test.gd`
- `mmorpg_world_editor_vegetation_headless_test.gd`
- Godot 编辑器 `--headless --editor --quit` 加载检查。

## 六、验收标准

- 最小 v2 世界可以加载、标准化并确定性输出。
- v1 旧 JSON 可以通过同一 API 读取，现有编辑器 `objects[]` 行为不变。
- v2 缺失 `format_version`、`schema`、`map_id`、Chunk key 或 object ID 时返回可定位错误。
- 相同 v1 输入两次迁移结果一致。
- 非法变换、重复 object ID、无效 Chunk 尺寸和错误数组类型会被拦截。
- 不执行任意规则脚本，不加载编辑器 UI，不修改正式主场景。
- 现有 World Editor 四个回归测试继续通过。

## 七、执行记录

2026-07-30：

- 已完成 v2 schema 构造与校验模块。
- 已完成 v1/v2 兼容读取和编辑器扁平对象适配。
- 已接入 `WorldDataStore.load_world_json()`，保存 API 保持 v1 不变。
- 已新增 WorldData v2 无界面回归测试。
- Godot 4.7.1 编辑器加载、World Editor 现有四个测试和本任务测试通过。

## 八、后续影响

`TASK_028` 后续 Terrain 任务可以直接在 `data.terrain`/Chunk terrain sidecar 上实现；Prefab、Gameplay、规则生成、Streaming 和验证任务不得重新定义根世界格式或另建平行对象 ID 体系。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
