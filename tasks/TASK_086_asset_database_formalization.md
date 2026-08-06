# TASK_086：单建筑正式资产闭环与 WorldData v2 运行时接通

任务编号：`TASK_086`

任务状态：`in_progress`（用户已将任务交给开发 AI 执行；当前为唯一主要写入任务）

创建时间：2026-08-02

负责人：Codex 技术负责人审核；由 OpenCode 按本任务执行代码切片

前置任务：`TASK_028`～`TASK_035`、`TASK_083`、`TASK_084`、`TASK_085`

## 0. 编号与任务边界

`TASK_085` 已被 `“生成 GLB 的 Asset Processor 强制门禁”` 占用，本任务不修改其职责，也不复用其编号。

此前曾登记过一个仅做 Asset Database 的 `TASK_086` 草案。该草案尚未执行，现由本任务完整替代；不得按旧草案另建 Asset Database、Publisher、Registry 或 Generator 平行系统。

Phase 1～10 仍是长期产品目标，但暂停作为当前开发清单。本任务只做一个正式建筑资产的最小垂直切片。

## 1. 目标

打通以下闭环：

```text
源 GLB
  ↓
TASK_085 Asset Processor 门禁
  ↓
LOD / 纹理 / 碰撞 / Game Asset 包装场景
  ↓
该资产自己的 asset_metadata.json
  ↓
Asset Catalog（由 Registry Builder 自动生成，只读索引）
  ↓
现有 Asset Metadata Registry
  ↓
现有 Placement Solver、Terrain、Prefab/Gameplay、World Validator
  ↓
现有 World Generator
  ↓
WorldData v2 单 Chunk sidecar bundle
  ↓
现有 WorldStreamManager + WorldStreamRuntime
  ↓
运行时实例化带材质、碰撞、LOD 的 PackedScene
  ↓
玩家围绕建筑移动并发生碰撞
```

首个资产优先选择现有 `building_tea_house_a_validation_01`；若源资产门禁或视觉检查不适合，则选择现有客栈/驿站建筑。具体选择必须以实际源 GLB、处理报告和 Godot 导入结果为准，不能只按文件名推断。

## 2. 当前状态核对结论

### 2.1 已有且必须复用的实现

- `TASK_028` 已建立 WorldData v2 schema 与 v1 兼容迁移。
- `TASK_029` 已建立 Terrain 数据、地形 sidecar 和基础编辑能力。
- `TASK_030` 已建立 Asset Metadata Registry 与 Placement Solver，已有尺寸、区域、坡度、接地、重叠和连接点的基础规则。
- `TASK_031` 已建立 Prefab Registry 与 Gameplay Layer。
- `TASK_032` 已建立规则执行和 AI 设计预览边界；本任务不扩展为完整 AI World Designer。
- `TASK_033` 已建立 `scripts/map/world_stream_manager.gd` 和同步运行时适配边界。
- `TASK_034` 已建立 World Validator、稳定错误码、对象/Chunk/重叠/预算/Gameplay 基础检查。
- `TASK_035` 已建立 `world_editor_pipeline.gd`，负责连接 schema、Registry、Prefab、Gameplay、规则、Terrain、Validator 和 Streaming。
- `TASK_083`、`TASK_084` 已建立 Asset Processor，并对一批验证 GLB 生成 LOD、纹理、碰撞、Game Asset 包装场景和 `asset_metadata.json`。
- `TASK_085` 已建立源 GLB 不得绕过 Processor 的门禁流程；当前只证明了空源目录的 smoke gate，真实建筑的导入和视觉验收仍未完成。

### 2.2 核对出的实际缺口

- 当前 Processor metadata 使用 `raw.*` 处理 ID，字段仍以 Processor 统计为主，缺少正式 Catalog 所需的稳定 ID、运行时 bounds、footprint、区域/地表规则、材料/导入门禁和性能成本的统一表达。
- 现有 `asset_metadata_registry.gd` 能规范化旧记录，但尚未消费完整 Game Asset metadata，也没有明确的 per-asset metadata → 全局只读索引构建流程。
- 现有 `asset_import/asset_database.gd` / `asset_import_pipeline.gd` 是旧 Asset Import 体系；不能将它们继续作为正式资产真相。旧 API 只保留兼容读取或明确的 `legacy` 回退。
- 现有 `world_generator.gd` 的建筑分类、位置和间距仍依赖路径/类别推断及固定距离（例如 4m、6m 一类的候选规则），尚未以 Registry 的真实运行时占地和 Placement Solver 决定放置。
- 现有 Generator 会生成随机长方体道路，尚未输出可验证的节点—边道路图，也没有把建筑入口连接点接入道路。
- 现有 `scripts/map/world_stream_runtime.gd` 主要从对象的 `asset_path` 加载 PackedScene，还没有完成 `asset_id → Asset Catalog → runtime_scene_path` 的正式解析。
- 现有 schema 使用 `format_version: 2`、内存中的 `chunks` 数组和兼容的根 `objects`；尚未提供正式地图 manifest、Chunk sidecar、Terrain sidecar 的组合保存与原子写入。
- 现有 Validator 能检查一部分资源、接地、Chunk、重叠、预算和 Gameplay 错误，但尚未把材质/导入状态、资产状态、地表/坡度、入口道路连通性和道路图连通性作为垂直切片的阻断门禁。
- 工作树存在大量用户未提交的资源清理、旧场景删除和文档修改；不得使用 `git reset`、`git checkout` 或自动恢复旧资产来“修复”这些差异。当前无默认主场景的事实也不能由本任务擅自改变。

## 3. 范围与非目标

### 3.1 本任务范围

1. 真实处理并验收一个建筑资产。
2. 将该资产的单份 `asset_metadata.json` 补齐为 Registry/Editor/Generator/Runtime 共用的权威记录。
3. 增加 Registry Builder：从每个资产自己的 metadata 生成 `res://data/world_editor/asset_database.json` 只读索引。
4. 将现有 Asset Browser、World Editor Pipeline、World Generator 和 Validator 接到该 Catalog/Registry。
5. 将现有 Runtime Adapter 接到 `asset_id` 解析和 Game Asset 包装场景。
6. 用一个单 Chunk 的 WorldData v2 sidecar bundle 保存、重新加载并运行。
7. 完成目标 Exploration Camera Profile 下的三类截图验收，并把截图和报告作为任务证据。

### 3.2 明确不做

- 不开发完整 AI World Designer、自然语言地图生成或批量村庄生成。
- 不开发完整大地图 Streaming；不做异步加载、3×3 批量加载、节点池、跨 Chunk 大型对象策略和每帧预算优化。
- 不重写 WorldData、Terrain、Prefab、Gameplay、Validator 或 Streaming 的现有模块。
- 不创建 `scripts/world/runtime_world_loader.gd` 或任何功能重复的新 Loader。
- 不创建第二份人工维护的 Asset Database、语义 metadata、资产 Registry 或 Generator。
- 不把 `validation` / `review_required` 资产静默标记为 `final`，也不把未通过视觉验收的资产放入正式生成器资产池。
- 不恢复已删除的旧资产、旧场景、旧 `data/world_editor/asset_database.json` 或旧单资产 metadata。
- 不把整张地图重新塞进一个全局 `objects.json`。

## 4. 资产权威模型

### 4.1 单一真相原则

每个 Game Asset 输出目录中的 `asset_metadata.json` 是该资产的唯一权威记录。Processor 生成的统计字段与编辑器/策划补充的语义字段必须合并到这一个文件中，并通过字段归属和合并规则避免下一次 Processor 运行覆盖人工确认内容。

`res://data/world_editor/asset_database.json` 只能由 Registry Builder 自动生成，是 Editor、Generator、Validator 和 Runtime 的只读索引；禁止人工同时维护第二份等价数据。

旧 `asset_import` 数据库只能作为显式 `legacy` 兼容输入，不能覆盖或回写正式 Catalog。

### 4.2 每资产 metadata 最低字段

任务实现必须支持并验证以下字段（命名可在实现中保持一致，不得用 `size` 替代真实尺寸）：

```json
{
  "schema_version": 2,
  "asset_id": "稳定的语义 ID",
  "name": "显示名称",
  "kind": "building",
  "category": "village",
  "status": "validation|confirmed|deprecated|blocked",
  "source_path": "res://...source.glb",
  "runtime_scene_path": "res://..._game.tscn",
  "source_dimensions_m": [0.0, 0.0, 0.0],
  "runtime_bounds_m": [0.0, 0.0, 0.0],
  "standard_scale": 1.0,
  "pivot": [0.0, 0.0, 0.0],
  "ground_offset_m": 0.0,
  "footprint": [0.0, 0.0],
  "clearance_m": 0.0,
  "allowed_surfaces": ["terrain"],
  "suitable_zones": ["market", "village_center"],
  "max_slope_deg": 12.0,
  "connectors": [],
  "collision": {},
  "lod": {},
  "material_status": {},
  "import_status": {},
  "processor_version": "",
  "content_hash": "",
  "tags": [],
  "performance_cost": {},
  "aliases": [],
  "deprecated": false,
  "replacement_id": ""
}
```

要求：

- `source_dimensions_m` 与 `runtime_bounds_m` 必须区分；放置和碰撞使用运行时尺寸。
- `standard_scale` 必须解释 Processor 的缩放建议，并由导入后实际 bounds 验证；不能只把 `scale` 原样复制而不测量。
- `footprint` 是建筑平面占地，`clearance_m` 是规则间距；两者共同参与布局和 Validator。
- `size: small/medium/large` 只能作为 Asset Browser 筛选/显示字段，不得参与碰撞、接地、坡度或布局计算。
- `asset_id` 必须来自稳定的语义 manifest/人工确认 ID。`raw.<path-hash>` 只能作为 `aliases` 或 Processor provenance，不能作为正式 WorldData 主引用。
- 资产移动或重命名时，旧 ID 必须通过 `aliases`、`deprecated`、`replacement_id` 保持可诊断；不能因为路径变化让地图引用静默失效。
- `runtime_scene_path` 必须指向包含材质、碰撞和 LOD 入口的 Game Asset PackedScene/包装场景，不得指向源 GLB 作为正式运行时入口。

### 4.3 状态门禁

至少区分：

- `blocked`：Processor、纹理、碰撞、LOD 或 Godot 导入失败，不得进入 Catalog 可用集合。
- `validation` + `review_required: true`：可用于明确标记的验证预览，不得进入正式生成器资产池。
- `confirmed`：通过 Godot 导入、目标 Exploration Camera Profile 视觉检查、接地、碰撞、LOD 和 Validator 后，才允许正式 Generator/Runtime 使用。
- `deprecated`：保留旧 ID 和 replacement 映射，不能新增放置。

## 5. 复用模块与预计修改范围

### 5.1 必须复用

- `addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd`
- `addons/mmorpg_world_editor/asset_metadata/placement_solver.gd`
- `addons/mmorpg_world_editor/pipeline/world_editor_pipeline.gd`
- `addons/mmorpg_world_editor/generator/world_generator.gd`
- `addons/mmorpg_world_editor/validation/world_validator.gd`
- `addons/mmorpg_world_editor/data/world_data_schema.gd`
- `addons/mmorpg_world_editor/data/world_data_compatibility.gd`
- `addons/mmorpg_world_editor/save_system/world_data_store.gd`
- `addons/mmorpg_world_editor/prefab/prefab_registry.gd`
- `addons/mmorpg_world_editor/gameplay/gameplay_layer.gd`
- `addons/mmorpg_world_editor/terrain/` 下现有 Terrain 数据和基础编辑实现
- `scripts/map/world_stream_manager.gd`
- `scripts/map/world_stream_runtime.gd`
- `addons/mmorpg_world_editor/asset_processor/` 与 `scripts/tools/asset_processor_batch_runner.gd`
- 现有 Asset Browser/Dock，不另建浏览器

### 5.2 预计修改/新增文件

实现前由 OpenCode 依据现状再次确认文件，不得扩大范围：

- 修改 `addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd`：补齐完整 metadata 规范化、状态和稳定 ID/alias 规则，同时保持现有测试 API。
- 新增 `addons/mmorpg_world_editor/asset_metadata/asset_catalog_builder.gd`：仅负责扫描每资产 `asset_metadata.json`、调用现有 Registry 规范化并生成只读 `asset_database.json`；它不是第二个 Registry。
- 修改 `addons/mmorpg_world_editor/pipeline/world_editor_pipeline.gd`：正式 Catalog 读取/查询入口，旧 Asset Import API 保持兼容回退并标记 `legacy`。
- 修改 `addons/mmorpg_world_editor/mmorpg_world_editor_dock.gd` 和/或现有 Asset Browser：从只读 Catalog 显示名称、类型、区域、真实占地、碰撞、LOD、状态；旧路径扫描只能是明确的 legacy fallback。
- 修改 `addons/mmorpg_world_editor/generator/world_generator.gd`：保留现有 `generate()` API 和确定性行为，增加单建筑闭环模式；资产必须按 `asset_id` 从 Registry 查询，使用真实 bounds/footprint/scale、Terrain 高度/坡度、ground snap、区域和连接点，经 Placement Solver 与 Validator 通过后才提交。失败必须换候选位置或资产并返回错误，不能强行写入。
- 修改 `addons/mmorpg_world_editor/validation/world_validator.gd`：增加本切片所需的资产状态、material/import、尺寸、地表、坡度、接地、占地、入口连接和道路图门禁；保留现有错误码和报告结构。
- 修改 `addons/mmorpg_world_editor/data/world_data_schema.gd` 与 `world_data_compatibility.gd`：保留 `format_version: 2`，兼容增加明确的 `schema_version`、manifest 引用和 authored/generated/lock 字段，不破坏 v1 迁移和现有 v2 fixture。
- 修改 `addons/mmorpg_world_editor/save_system/world_data_store.gd`：增加 manifest/Chunk/Terrain sidecar 的组合保存、加载、引用完整性和原子写入；保留旧 `save_world()` 与 `save_world_v2_json()`。
- 修改 `scripts/map/world_stream_runtime.gd`：增加 Catalog 注入和 `asset_id → runtime_scene_path` 解析；`asset_path` 仅作兼容读取/诊断。继续复用 `world_stream_manager.gd`，不创建新 Loader。
- 视需要修改 `addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd` 和 `scripts/tools/asset_processor_batch_runner.gd`：只补充 metadata 字段合并、真实建筑单资产报告和门禁证据，不绕过现有 Processor。
- 新增最小回归测试，例如 `scripts/tests/mmorpg_world_editor_single_building_vertical_slice_headless_test.gd`；优先扩展现有测试，不复制一套测试框架。
- 生成/验证输出：`res://data/world_editor/asset_database.json`、单资产 `Assets_Game/.../asset_metadata.json`、任务报告和 `WorldData/chapter01/sanhe_market/` 下的验证 bundle。所有输出必须标注验证状态。

实现前不得预先创建或修改：完整 AI Designer、大地图 3×3 Streaming、批量村庄内容、`scripts/world/runtime_world_loader.gd`、全局 `objects.json`。

## 6. WorldData v2 单 Chunk 设计

验证 bundle 采用以下目录，不能把它宣称为已经完成的正式生产地图：

```text
WorldData/
└── chapter01/
    └── sanhe_market/
        ├── world.json
        ├── zones.json
        ├── gameplay.json
        ├── chunks/
        │   └── 0_0.json
        └── terrain/
            └── 0_0.json
```

`world.json` 是 manifest，至少引用地图版本、`schema_version`、兼容的 `format_version: 2`、环境、世界尺寸、Chunk 规格、sidecar 文件、生成器版本/seed、迁移信息和保存策略。

sidecar 载入后必须组合为现有内存 WorldData v2 `chunks` 结构，不能让 Runtime 另有一套地图数据结构。Chunk 文件至少包含稳定 `chunk_key`、对象记录、对象的稳定 `object_id`、`asset_id`、transform 和 source/lock 信息。

对象编辑约定：

- `source: generated` 的对象可由本次局部生成更新。
- `source: authored` 或 `locked: true` 的对象不能被重新生成覆盖。
- 局部重新生成只替换指定 Chunk、指定生成批次和未锁定 generated 对象。
- 保存前检查 manifest、sidecar、asset_id、prefab_id、Chunk 归属和文件存在性。
- 先写临时文件、校验成功后原子替换；失败不得留下半个 bundle。
- `asset_path` 可保留作兼容字段，但新对象的正式引用必须是 `asset_id`。

## 7. Generator 与 Placement Solver 接通规则

本切片只生成一栋正式建筑及其最小道路/地面上下文；不生成完整村庄。

生成顺序在当前可实现范围内必须体现：

```text
地标/建筑入口意图
→ Terrain 高度与坡度采样
→ Zone/地块规则
→ 道路节点—边图（至少包含入口、建筑入口和一条可达边）
→ 建筑候选
→ ground snap / 旋转对齐 / 占地与 clearance 检查
→ Validator
```

硬性要求：

- Generator 先以 `asset_id` 查询 Registry；找不到、状态不允许或 metadata 不完整时停止并返回稳定错误。
- 使用 `runtime_bounds_m`、`footprint`、`standard_scale` 和 `clearance_m`，不得再用固定 4m/6m 代替建筑尺寸。
- 检查 `allowed_surfaces`、`suitable_zones`、`max_slope_deg`，读取 Terrain 高度并执行 `snap_to_ground()`。
- 建筑入口 connector 必须朝向道路节点/边；放置记录保存连接关系。
- 用 `validate_candidate()` 检查占地、间距、区域、坡度和地面；失败后使用确定性候选序列尝试替代位置/资产，全部失败才阻断生成。
- 道路的宽度等属于道路设计参数，不能反过来伪造建筑占地；道路记录必须携带节点、边和连通性信息。
- 相同 map 参数与 seed 必须产生完全一致的对象 ID、候选顺序、transform、Chunk 归属和报告。

## 8. Runtime 接通规则

第一阶段只支持一个同步加载 Chunk：

```text
object.asset_id
  → injected Asset Catalog
  → status/metadata gate
  → runtime_scene_path
  → ResourceLoader.load(PackedScene)
  → instantiate
```

必须验证：

- 运行时对象不依赖新建 Loader。
- `runtime_scene_path` 可加载的是 Game Asset 包装场景，包含材质、碰撞和 LOD 入口。
- 对象 wrapper 保存 `object_id`、`asset_id` 和解析出的运行时路径，便于诊断。
- 缺失 Catalog、缺失 runtime scene、坏 PackedScene 或坏 LOD 路径必须让 Chunk 进入现有 `FAILED` 状态，并生成错误报告；不得静默生成白模或强行标记已加载。
- 旧 v1 数据仍可通过 `asset_path` 兼容读取，但新垂直切片和新对象禁止只写 `asset_path`。
- 玩家场景/控制器只需接入现有玩家移动与碰撞验证；不借此恢复被清理的旧主场景。

## 9. TASK_085 真实建筑门禁与视觉验收

必须使用项目现有 `res://scripts/tools/asset_processor_batch_runner.gd`，源 GLB 位于只读源目录，处理结果位于独立 `Assets_Game` 目录。不得手工复制处理结果绕过门禁。

建议证据路径：

```text
data/world_editor/asset_processor/TASK_086_tea_house_gate.json
data/world_editor/asset_processor/TASK_086_tea_house_optimization_report.json
data/world_editor/asset_processor/TASK_086_validation_report.json
data/world_editor/asset_processor/visual/TASK_086/
├── asset_thumbnail_exploration_profile.png
├── chunk_0_0_overview_exploration_profile.png
└── runtime_building_exploration_profile.png
```

真实建筑门禁必须逐项记录：

- 1 Godot unit = 1 meter；Processor 建议缩放与导入后实际 bounds 一致。
- 建筑高度、宽度、深度和 footprint 符合建筑类别，且 source dimensions 与 runtime bounds 分开记录。
- Base Color、Normal、Roughness 均正确绑定；无默认白色材质、无纹理解析失败。
- 原点、pivot、ground offset、接地和朝向正确。
- 碰撞资源可加载，玩家可实际碰撞；LOD0/LOD1/LOD2 路径可加载且距离切换不报错。
- 最终 runtime PackedScene 可实例化并在 `ART_GUIDE.md` 定义的 Exploration Camera Profile 下显示正确。
- 未通过前保持 `status: validation`、`review_required: true`，不得进入正式 Generator 资产池。

无界面测试只能证明数据/接口成立，不能替代以下人工视觉检查：

1. 单资产缩略图：比例、材质、接地、朝向。
2. 单 Chunk 总览图：建筑占地、道路入口、布局和地面关系。
3. 游戏运行时截图：玩家移动、碰撞和运行时材质/LOD。

三张截图必须记录实际 Exploration Camera Profile（投影、水平朝向、俯角、FOV、距离和目标偏移），并在任务报告中关联资产 ID、WorldData 版本、seed 和 Git 工作树状态。最终是否从 `validation` 提升为 `confirmed`，须由视觉验收确认，不能由 headless 脚本自动提升。

## 10. 测试方式

### 10.1 资产门禁

- 用 Godot 4.7.1 项目环境运行现有 Asset Processor batch runner，限制为一个真实建筑源 GLB。
- 检查源文件只读、输出目录隔离、LOD/纹理/碰撞/metadata/report 都存在。
- 检查 metadata 的 `runtime_scene_path`、collision wrapper、shape 和所有 LOD 路径能被 Godot 解析。
- 失败时报告为 `blocked` 或 `review_required`，不得写入可用正式资产集合。

### 10.2 Headless 回归

保留现有以下回归测试，并新增单切片断言：

- `mmorpg_world_editor_asset_metadata_headless_test.gd`
- `mmorpg_world_editor_pipeline_headless_test.gd`
- `mmorpg_world_editor_generator_headless_test.gd`
- `mmorpg_world_editor_world_data_v2_headless_test.gd`
- `mmorpg_world_editor_save_headless_test.gd`
- `mmorpg_world_editor_validation_headless_test.gd`
- `mmorpg_world_editor_streaming_headless_test.gd`
- `mmorpg_world_editor_stream_runtime_headless_test.gd`
- Asset Processor smoke/batch tests

新增单建筑测试至少断言：

1. per-asset metadata 能生成只读 Catalog，重复构建结果稳定，稳定 ID 不随路径重命名改变。
2. `raw.*` 不能作为正式主 ID；alias/deprecated/replacement 映射可诊断。
3. Catalog/Registry/Solver 能读取 runtime bounds、footprint、scale、状态、区域、地表、坡度、connector、collision、LOD 和性能成本。
4. 单建筑生成不写固定建筑间距，失败候选会替换或阻断；同 seed 两次结果的 JSON 完全一致。
5. WorldData sidecar manifest 可保存、原子替换、重新加载；对象 ID、asset_id、Chunk、transform 和 authored/locked 内容一致。
6. hand-authored/locked 对象在局部重新生成后仍存在且未被覆盖。
7. Validator 对未注册、错误状态、材质/导入失败、尺寸、接地、坡度、重叠、入口道路、道路图和 Chunk 错误产生阻断报告；有效切片无阻断错误。
8. Runtime Adapter 只用 `asset_id` 解析并实例化有效 PackedScene；坏引用进入现有 FAILED 状态并保留错误码。
9. 玩家能在运行时围绕建筑移动并发生碰撞；保存后重新加载结果一致。

当前命令行环境未发现可直接调用的 Godot 可执行文件，因此实现阶段必须在项目实际 Godot 4.7.1 环境完成上述 headless 和导入检查；不能把本机命令不可用误报为通过。

## 11. 验收标准

任务完成前，以下各项必须全部满足：

- [ ] 一个真实建筑完成源 GLB → Asset Processor → metadata → Godot 导入 → runtime PackedScene 闭环。
- [ ] 1 unit = 1m，最终高度和占地正确；`runtime_bounds_m`、`footprint`、`standard_scale` 可追溯。
- [ ] Base Color、Normal、Roughness 正常，画面不是默认白模。
- [ ] pivot、接地、ground offset、朝向正确。
- [ ] 碰撞可用，玩家围绕建筑移动时发生正确碰撞。
- [ ] LOD 路径可加载、包装场景可实例化。
- [ ] 每资产 `asset_metadata.json` 是权威；全局 `asset_database.json` 可由 Builder 重建且只读，不存在第二套人工真相。
- [ ] World Generator 通过 `asset_id`、Registry、Placement Solver 和 Validator 工作，不使用固定建筑尺寸替代真实 footprint。
- [ ] 建筑入口朝向道路，道路图最小连通，单 Chunk 记录合法。
- [ ] WorldData v2 manifest/sidecar 保存并重载结果一致，生成/手工/锁定字段边界有效。
- [ ] 同一 seed 重复生成结果一致。
- [ ] World Validator 无阻断错误。
- [ ] 现有 World Editor、WorldData、Asset Processor、Streaming 回归测试全部保持通过。
- [ ] Exploration Camera Profile 下的单资产、单 Chunk、运行时截图已保存并进入用户视觉确认。
- [ ] 资产在视觉验收前保持 `validation/review_required`；只有人工确认后才可提升为 `confirmed`。

## 11.1 当前实现记录（2026-08-02）

- [x] 已将茶馆 per-asset `asset_metadata.json` 补齐为 schema v2、稳定 `asset_id`、实际运行时 bounds/footprint、connector、碰撞、LOD、材质/导入待审状态。
- [x] 已新增只读 `Asset Catalog Builder`，并接入现有 Registry、World Editor Asset Browser、Pipeline、Generator、Validator 和 WorldStreamRuntime；全局索引标记为 Builder 生成结果。
- [x] 已接通单建筑垂直切片的 Registry 查询、Terrain/Zone/ground snap、真实占地、入口—道路 connector 与道路节点—边图。
- [x] 已新增 WorldData v2 单 Chunk manifest/sidecar 验证夹具、原子 JSON 写入、重载和 authored/locked 局部重新生成边界。
- [x] 已新增 TASK_086 headless 回归脚本，覆盖 Catalog、稳定 ID、确定性、WorldData bundle、局部重新生成和 Runtime PackedScene/碰撞检查。
- [x] 已将旧 Asset Import 的索引、metadata 和 preview 写入隔离到 `legacy_*` 路径，并阻止旧 API 回写正式 `asset_database.json`；正式 Catalog 记录在 Asset Browser 中保持只读。
- [x] 已保存静态门禁报告；资产仍为 `validation/review_required`。
- [ ] Godot 4.7.1 headless/import、玩家实际移动碰撞和固定 45° 三张截图尚未执行；未执行前不得将资产标记为 `confirmed`。

## 11.2 当前执行证据（2026-08-02）

本轮已按 TASK_085 的既有门禁处理一个真实建筑源 GLB：

- 源文件 `assets/source/environment/validation/task_076/source_glb/building_tea_house_a_validation_01.glb` 保持只读；通过现有 `res://scripts/tools/asset_processor_batch_runner.gd` / Asset Processor 管线生成 LOD0、LOD1、LOD2、碰撞资源、Game Asset 包装场景和处理报告。
- 处理后的 PBR 贴图统一为 Godot 可导入的 PNG；Godot 4.7.1 重新导入后，Base Color、Normal、Roughness 均已绑定，三档 LOD 的 PackedScene 材质检查通过。
- `asset_metadata.json` 仍是唯一权威记录，记录技术导入通过，但资产整体仍保持 `status: validation`、`review_required: true`、`review_status: pending`；未进入 confirmed 资产池。
- `data/world_editor/asset_database.json` 已由现有 Registry Builder 重建为只读索引，没有人工维护第二套资产真相。
- TASK_086 垂直切片 headless 测试通过：Catalog 稳定 ID、同 seed 确定性、Placement/Validator、WorldData v2 单 Chunk bundle 保存/重载、局部重生成保护、Runtime PackedScene、LOD、碰撞，以及复用现有 `player_controller.gd` 的移动/建筑碰撞探针均通过。
- 固定 45° 证据已保存：
  - `data/world_editor/asset_processor/visual/TASK_086/asset_thumbnail_45deg.png`
  - `data/world_editor/asset_processor/visual/TASK_086/chunk_0_0_overview_45deg.png`
  - `data/world_editor/asset_processor/visual/TASK_086/runtime_building_45deg.png`
  - `data/world_editor/asset_processor/visual/TASK_086/capture_manifest.json`
- 两项原有回归测试中的历史路径已迁移到现有资产根目录；Asset Import 和 Vegetation 回归均恢复通过。

当前仍需用户进行固定 45° 三张图的人工视觉确认，重点确认比例、接地、朝向和布局观感。人工确认前不得把资产提升为 `confirmed` 或正式生成器资产。

## 12. 回滚方案

- 所有新增验证输出放在任务专属目录；不覆盖源 GLB、旧验证地图或用户现有场景。
- Processor 失败时仅保留 `Assets_Game` 的验证输出和 `blocked/review_required` 报告，不把它写入正式可用池。
- Catalog Builder 失败时不替换上一次有效只读索引；生成临时文件，完整校验后才原子替换。
- WorldData bundle 写入失败时删除本次临时文件，保留旧 bundle；不得留下半写入 manifest 或 Chunk。
- Runtime 接通失败时保留现有 `asset_path` 兼容路径和原有 Stream Manager 状态接口，撤回新增 Catalog 注入调用即可恢复旧测试。
- Generator/Validator 接通失败时不提交生成对象，不覆盖 authored/locked 内容；单切片可回到现有 validation fixture 进行诊断。
- 不使用 `git reset --hard`、`git checkout --` 或批量恢复删除资产来回滚；回滚只针对本任务新增/修改的文件和任务专属输出。

## 13. 给 OpenCode 的执行指令

```text
目标：完成 TASK_086 的单建筑正式资产闭环，不开发 Phase 1～10 的并行大系统。

前置：先读取本任务、AGENTS.md、AI_GAME_STUDIO_MANAGER.md、PROJECT_STATUS.md、docs/WORLD_EDITOR_ARCHITECTURE.md、TASK_028～035、TASK_083～085，并检查用户工作树差异。不得恢复已删除旧资源。

修改：只升级现有 Asset Processor、Asset Metadata Registry、Placement Solver、Prefab/Gameplay、Terrain、WorldData v2、World Validator、World Generator、WorldStreamRuntime 和 Asset Browser；不得创建第二套 Registry/Database/Loader/Generator。

顺序：
1. 先选一个真实建筑并完成 TASK_085 的 Processor、Godot 导入、LOD、纹理、碰撞和 Exploration Camera Profile 视觉门禁；失败就停在 validation/review_required。
2. 补齐同一份 asset_metadata.json，建立只读 Asset Catalog Builder 和稳定 ID/alias/status 规则。
3. 将 Catalog 接入现有 Registry、Placement Solver、Pipeline、Generator 和 Validator；建筑使用实际 runtime bounds/footprint/scale，入口接道路节点—边图。
4. 将 Catalog 接入现有 WorldStreamRuntime，完成单 Chunk 同步加载和碰撞。
5. 建立 WorldData v2 manifest/sidecar 单 Chunk 验证 bundle，验证原子保存、重新加载、seed 一致性和 authored/locked 不被覆盖。
6. 运行现有回归测试与新增垂直切片测试，最后生成三张 Exploration Camera Profile 截图并提交报告。

验收：严格按本任务第 11 节；未通过视觉验收不得标记 confirmed 或进入正式 Generator 资产池。
```

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
