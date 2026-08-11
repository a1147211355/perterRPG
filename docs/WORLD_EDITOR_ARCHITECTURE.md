# MMORPG WORLD EDITOR ARCHITECTURE

版本：
v0.1（平台扩展架构提案）

状态：
架构提案；尚未作为正式实现合同冻结

适用范围：
`addons/mmorpg_world_editor/` 编辑器、`WorldData` 地图数据、未来运行时地图加载器，以及 AI World Designer 的 JSON 输入输出。

本文件不表示功能已经实现。凡标记为“提案”的字段、默认值和性能预算，都必须在对应任务的验证切片中确认后，才能写入正式架构基线。

文档边界：本文只负责世界编辑器、WorldData、Chunk、资源组合和地图运行时架构，不负责单个地图的故事、任务、阵营或地标设定。地图设定必须读取 `docs/maps/` 下的单体文档，地图 ID 和状态以 `docs/GAME_CONTENT_DATABASE.md` 为准。

---

## 一、需求理解与边界

目标是把当前已经具备资源浏览、对象摆放、保存、程序化生成、Chunk 索引和植被散布的验证编辑器，扩展为一条可持续的 MMORPG 世界生产流水线：

```mermaid
flowchart LR
    A[Terrain 地形] --> B[Asset Metadata 资产规则]
    B --> C[Prefab / Blueprint 组合对象]
    C --> D[Gameplay Layer 地图逻辑]
    D --> E[Rule Generator 规则生成]
    E --> F[AI World Designer JSON]
    F --> G[WorldData / Chunk]
    G --> H[Streaming / LOD / Visibility]
    H --> I[Validation 地图验证]
    I --> J[Godot 场景与运行时地图]
```

当前项目已经确认的事实：

- 引擎为 Godot 4.7.1，正式表现目标为中国元素东方幻想 3D、固定对角线斜俯视透视 `Camera3D` 和五人回合制核心；探索镜头首轮以水平朝向约 45°、向下俯角 35°～40°、FOV 32°～38°为 validation 范围。
- 当前编辑器位于 `addons/mmorpg_world_editor/`，主数据格式为 `format_version=1` 的单文件 `WorldData/<map_name>.json`。
- 当前 Chunk 为 256m × 256m 的编辑器内存索引；尚未实现磁盘级运行时流式加载、LOD 或真正的可见性剔除。
- 当前资产以 `PackedScene`/GLB 引用保存，不复制 Mesh；当前程序化生成规则写在 `world_generator.gd` 中。
- 当前正式村庄 `scenes/3d/expanded_starting_village.tscn` 不得被新编辑器自动覆盖。

本提案的非目标：

- 不提前实现网络同步、服务器部署或账号系统。
- 不把 AI 直接连接到 Godot 进程执行任意代码。
- 不用编辑器数据替换当前五人回合制战斗规则。
- 不在未完成 `validation` 实机确认前批量生产 `final` 美术资源。

## 二、推荐系统分层

新增世界编辑器能力按以下边界组织：

| 层 | 模块 | 责任 | 不负责 |
|---|---|---|---|
| 编辑器表现层 | `WorldEditorDock`、Terrain View、Outliner、Gizmos | 选择、绘制、预览、提交编辑命令 | 直接定义持久化格式或运行时规则 |
| 编辑器领域层 | Terrain Brush、Placement Solver、Rule Executor、Validator | 对数据执行可重复编辑、摆放、生成和验证 | 依赖具体 UI 控件 |
| 世界数据层 | `WorldData v2`、Chunk、Prefab、Gameplay、Rule JSON | 保存静态地图设计和生成来源 | 保存临时节点或动画状态 |
| 运行时地图层 | `WorldStreamManager`、Chunk Loader、LOD、Gameplay Builder | 按玩家/镜头加载世界和构建逻辑节点 | 修改编辑器源数据 |
| 资源规则层 | Asset Registry、Prefab Definition、Connector Registry | 描述资源可如何摆放、连接和组合 | 决定完整地图布局 |

编辑器和运行时共用数据契约，但不共用编辑器插件本身。运行时不得依赖 `EditorPlugin`。

## 三、WorldData v2 数据契约（提案）

### 3.1 文件组织

推荐将大地图拆为一个索引文件和按 Chunk 分片的文件，避免把全部地形高度和对象一次写入单个 JSON：

```text
WorldData/
└─ <map_id>/
   ├─ world.json                 # 世界索引、版本、流式参数、生成来源
   ├─ chunks/
   │  ├─ Chunk_0_0.json          # 对象、Gameplay 引用、统计和 LOD 引用
   │  └─ Chunk_0_0.terrain.json   # 小规模验证阶段的高度/材质数据
   ├─ prefabs/                    # 可选：外部 Blueprint 定义
   ├─ gameplay/                   # 可选：跨 Chunk 的逻辑数据
   └─ validation/                 # 最近一次验证报告
```

初期可以继续输出旧路径 `WorldData/<map_name>.json`，由兼容适配器读取；迁移完成前不删除已有 v1 文件。

### 3.2 世界索引示例

```json
{
  "format_version": 2,
  "schema": "mmorpg_world",
  "map_id": "map.chapter01.sanhe_market",
  "world": {
    "size_m": [2048.0, 2048.0],
    "origin": [0.0, 0.0, 0.0],
    "chunk_size_m": 256.0,
    "streaming": {
      "load_radius_chunks": 2,
      "preload_radius_chunks": 3,
      "unload_radius_chunks": 4,
      "lod_distances_m": [128.0, 320.0, 640.0]
    }
  },
  "terrain": {
    "chunk_resolution": 257,
    "sample_spacing_m": 1.0,
    "material_layer_limit": 4,
    "material_layers": ["grass", "soil", "stone", "mud"]
  },
  "chunks": [
    {
      "key": "Chunk_0_0",
      "file": "chunks/Chunk_0_0.json",
      "terrain_file": "chunks/Chunk_0_0.terrain.json",
      "lod_files": ["", "", ""],
      "object_count": 0,
      "gameplay_count": 0
    }
  ],
  "generation": {
    "rule_set_id": "",
    "seed": 0,
    "source_design_id": "",
    "generator_version": ""
  }
}
```

### 3.3 Chunk 对象示例

```json
{
  "format_version": 2,
  "chunk_key": "Chunk_0_0",
  "bounds_m": {"min": [-128.0, -128.0], "max": [128.0, 128.0]},
  "terrain": {
    "heightmap": "chunks/Chunk_0_0.height.json",
    "splatmap": "chunks/Chunk_0_0.splat.png",
    "water_ids": ["water.sanhe_market.main_channel"]
  },
  "objects": [
    {
      "object_id": "obj.sanhe_market.house.001",
      "kind": "prefab",
      "prefab_id": "prefab.sanhe_market.residence_a",
      "asset_id": "",
      "transform": {
        "position": [12.0, 0.0, -6.0],
        "rotation": [0.0, 90.0, 0.0],
        "scale": [1.0, 1.0, 1.0]
      },
      "placement": {"surface": "terrain", "snap": "ground"},
      "gameplay_ids": ["point.sanhe_market.house.001.entrance"]
    }
  ],
  "gameplay_ids": [],
  "stats": {
    "mesh_count": 0,
    "triangle_count_estimate": 0,
    "draw_call_estimate": 0,
    "multimesh_instance_count": 0
  }
}
```

### 3.4 兼容规则

1. `WorldDataStore` 必须继续读取 `format_version=1`。
2. v1 的扁平对象记录在内存中转换为 v2 `objects[]`，缺省 `object_id` 用稳定哈希或迁移序号生成，并记录 `migration_warnings`。
3. v1 的 `kind=primitive` 道路和 `kind=vegetation_multimesh` 植被先保留为兼容对象类型，不强制一次重写。
4. v2 的写入必须显式带 `format_version`、`schema`、`map_id` 和 `chunk_key`，解析失败不能静默变成默认地图。
5. 保存与重建仍然保持“JSON 为可移植源数据，Godot 场景为可重建快照”的原则。

## 四、Terrain 地形编辑系统

### 4.1 数据模型

Terrain 采用 Chunk 对齐的高度场，而不是把每次笔刷操作保存为大量 Mesh 节点：

- `heightmap`：单通道高度样本；边界采样共享，避免 Chunk 接缝。
- `splatmap`：最多四层材质权重；每次材质笔刷后归一化。
- `terrain_materials`：材质 ID、纹理、物理标签和可行走属性。
- `water_features`：河流中心线、宽度、岸线、流向、水位和水体多边形。
- `landform_features`：山脊、谷地、台地、侵蚀、噪声和种子等可重放生成输入。

### 4.2 第一版笔刷操作

高度笔刷：`raise`、`lower`、`flatten`、`smooth`、`terrace`。

材质笔刷：`paint`、`erase`、`replace`，每次编辑限定在受影响的 Chunk，跨 Chunk 时写入边界邻居的共享样本。

水体工具：河流使用有序中心线 + 宽度/水位参数；湖泊/池塘使用闭合多边形 + 水位参数。首轮不实现流体模拟，先生成可编辑水面、岸线和 Gameplay 水域标签。

地貌生成：所有噪声、侵蚀和河流生成必须接受显式 seed，并输出可复现的参数快照；生成结果仍可以被笔刷继续修改。

### 4.3 运行时构建边界

编辑器领域层输出高度/材质/水体数据，Terrain Builder 再生成 `ArrayMesh`、材质参数、碰撞和可选导航输入。Terrain Builder 不读取 UI 状态，也不直接写入玩家或战斗系统。

## 五、Asset Metadata 资产规则系统

现有 manifest 保留原字段，新增可选 `world_editor` 区块，避免破坏既有美术资源登记：

```json
{
  "asset_id": "art.asset.village.building.residence_a",
  "category": "building",
  "dimensions_m": [8.28, 6.275, 4.69],
  "world_editor": {
    "kind": "building",
    "tags": ["village", "residential", "wood"],
    "suitable_zones": ["settlement", "flat_ground"],
    "pivot": [0.0, 0.0, 0.0],
    "placement": {
      "surface": "terrain",
      "snap": "ground",
      "max_slope_deg": 12.0,
      "allow_rotation_y": true,
      "allow_mirror": false
    },
    "connectors": [
      {
        "id": "entrance",
        "type": "door",
        "position": [0.0, 0.0, 3.12],
        "forward": [0.0, 0.0, 1.0],
        "tags": ["npc_access", "player_access"]
      }
    ],
    "lod": {
      "lod_assets": ["", "", ""],
      "distances_m": [0.0, 80.0, 220.0]
    },
    "cost": {
      "triangle_estimate": 0,
      "draw_call_estimate": 0,
      "collision_shape_count": 0
    }
  }
}
```

资产注册表由 manifest 扫描生成，稳定键为 `asset_id`；路径、名称和类别只能作为兼容回退，不能替代重复 ID 检查。智能摆放至少需要：地面吸附、最大坡度、禁用区域、占地重叠、连接点匹配和适用区域标签。

### 5.1 Asset Import Pipeline

Asset Import Pipeline 是 Asset Metadata 的唯一自动生产入口。编辑器扫描根目录时优先使用大小写严格匹配的 `res://Assets/`，当前项目不存在该目录时回退到 `res://tmp/test_assets/3d/`；首轮只登记 `.glb`、`.gltf` 和 `.tscn`，贴图源文件与 `.import` 文件不作为可实例化资产。

每条扫描记录由两部分组成：

- `analysis`：由 Godot 导入后的 `PackedScene` 计算 `mesh_count`、`triangle_count`、Bounds、Pivot、材质、贴图引用、骨骼/骨骼数量、动画、LOD 可见距离和碰撞形状数量；同时保存源文件大小与修改时间签名。
- 语义 Metadata：由 manifest 稳定 ID 或兼容路径生成资产 ID，并保存 `type`、`category`、`style`、`tags`、`allowed_zone`、`placement_rules`、`world_editor` 和 `review_status`。

输出路径固定为：

```text
data/world_editor/asset_database.json
data/world_editor/asset_metadata/<stable_key>.json
data/world_editor/asset_previews/<stable_key>.png
```

`asset_database.json` 只保存统一索引和可查询摘要；完整分析数据保存在单资产 Metadata，World Generator 和 AI World Designer 可通过 `WorldEditorPipeline.query_asset_database()` 按类型、类别、区域、标签和审核状态筛选。重新扫描时，如果源文件签名未改变，已确认的人工字段不会被 AI 建议覆盖；源文件变化只更新机器分析，并把新的分类建议标为待审核。

AI 分类通过可替换的 `AssetAIClassifier` 适配器生成 `ai_suggestion`，字段使用白名单，不能写入脚本或命令。当前没有外部视觉模型地址和凭据，默认使用本地确定性启发式分类，同时生成结构化提示输入，未来可以接入受控的视觉 AI 服务。未点击确认前，建议不会成为正式摆放规则；Dock 支持编辑类型、类别、风格、标签、适用区域和摆放规则后再持久化确认。

## 六、Prefab / Blueprint 系统

Prefab 是可重复放置的“功能组合”，不等同于一个 Mesh。推荐使用 `PackedScene` 作为运行时根节点，并用伴随的 `.prefab.json` 描述可审计接口：

```text
data/world_editor/prefabs/sanhe_market_residence_a.prefab.json
scenes/prefabs/sanhe_market_residence_a.tscn
```

Blueprint 最低内容：

- 根 `prefab_id`、版本、主场景路径和可替换变量。
- 模型/LOD 子组件。
- 碰撞和导航组件引用。
- 入口、NPC 出生点、交互点、装饰插槽和连接点。
- 运行时 Gameplay 对象的稳定 ID 模板。
- 资产缺失时的错误信息和可选占位策略。

编辑器保存 Prefab 实例时保存 `prefab_id + transform + overrides`，不把完整 Mesh 树复制进地图 JSON。Prefab 解析后可以展开为只读子对象用于验证，但实例根仍是唯一编辑单元。

## 七、Gameplay Layer

Gameplay 数据与视觉对象分离，统一使用稳定 `gameplay_id`：

| 类型 | 主要字段 | 运行时目标 |
|---|---|---|
| `npc_spawn` | `npc_id`、朝向、条件 | NPC 实例或出生点 |
| `monster_spawn_area` | 形状、刷怪表、数量、周期 | 刷怪区域 |
| `interaction_point` | 交互类型、目标、半径 | 交互触发点 |
| `teleport_point` | 目标地图、目标点、条件 | 传送点 |
| `trigger_area` | 形状、事件 ID、进入/离开条件 | `Area3D`/触发区域 |
| `navigation_area` | 多边形、层、代价 | `NavigationRegion3D` 输入 |
| `water_area` | 水位、通行标签、伤害/游泳规则 | 水体逻辑区域 |

Gameplay Layer 只描述地图逻辑数据；NPC、任务、战斗和传送系统在运行时通过明确接口消费它，不把任务状态写回静态地图对象。

## 八、程序化规则与 AI World Designer

### 8.1 外部规则文件

现有 `world_generator.gd` 的地图类型分支逐步迁移为 `data/world_editor/rules/*.json`：

```json
{
  "format_version": 1,
  "rule_set_id": "rule.chapter01.sanhe_market.v1",
  "seed": 20260730,
  "parameters": {"map_size_m": 256.0},
  "zones": [
    {"id": "settlement", "kind": "village_core", "weight": 1.0},
    {"id": "forest", "kind": "vegetation", "weight": 0.6}
  ],
  "layers": [
    {"id": "terrain", "generator": "height_noise", "parameters": {"amplitude": 6.0}},
    {"id": "water", "generator": "river_polyline", "parameters": {"width_m": 8.0}},
    {"id": "settlement", "generator": "prefab_scatter", "prefab_pool": ["prefab.sanhe_market.residence_a"]},
    {"id": "gameplay", "generator": "gameplay_points", "parameters": {"npc_count": 3}}
  ],
  "constraints": {
    "main_path_width_m": 5.0,
    "building_min_gap_m": 6.0,
    "spawn_clearance_m": 2.0
  }
}
```

规则执行器只允许登记过的 generator 名称和资源 ID；禁止从 JSON 执行 GDScript、表达式或任意文件路径。每次执行输出 `execution_plan`、对象记录、Gameplay 记录、seed、输入哈希和警告，用户确认后才提交到 WorldData。

### 8.2 AI 输入输出契约

AI World Designer 只生成设计方案 JSON：地图尺寸、区域、地貌意图、规则集、Prefab ID、Gameplay 意图、约束和 seed。编辑器负责：

1. Schema 校验。
2. 资源/Prefab/规则 ID 解析。
3. 预览生成。
4. 验证并显示可修复问题。
5. 用户确认后写入 Chunk 数据。

AI 不直接操作编辑器节点，不直接覆盖现有地图，不携带任意脚本。

## 九、World Streaming、LOD 与可见性

### 9.1 Chunk 状态

运行时 `WorldStreamManager` 使用 `UNLOADED → LOADING → LOADED → UNLOADING` 状态，至少支持：

- 以玩家位置为主、摄像机位置为辅的加载中心。
- 加载半径、预加载半径和卸载半径分离，避免边界抖动。
- Chunk 场景、Terrain、Gameplay 和导航数据的独立加载。
- 已加载资源缓存、重复请求合并、加载失败重试和错误报告。
- 编辑器预览与运行时加载使用相同 `chunk_key`/`file` 描述，但两者生命周期分离。

### 9.2 LOD 与可见性

资产 metadata 提供 LOD 资源和距离；Chunk 描述提供 Chunk 级 LOD。实现顺序建议为：

1. 先用 `GeometryInstance3D` 可见距离和 Chunk AABB 粗剔除。
2. 再接入 LOD0/LOD1/LOD2 场景或简化网格。
3. 植被使用 MultiMesh 分块和距离裁剪。
4. 建筑、地形和远景按层分别设置预算，不用隐藏对象掩盖缺失引用。

首轮预算只作为验证默认值，不能直接视为最终 MMORPG 性能指标：每 Chunk 对象数、三角形估算、draw call 估算、植被实例数、碰撞形状数和导航多边形数均由验证报告记录。

## 十、地图验证系统

验证器输出 `errors`、`warnings` 和可定位的 `issues[]`，每条至少包含：

```json
{
  "code": "WORLD_OBJECT_FLOATING",
  "severity": "error",
  "object_id": "obj.sanhe_market.house.001",
  "chunk_key": "Chunk_0_0",
  "message": "对象底部与地形相差 0.42m",
  "fix_hint": "重新执行 ground snap 或调整 prefab pivot"
}
```

首轮规则：

- `ASSET_MISSING`：资产路径、稳定 ID、PackedScene 或 LOD 引用不存在。
- `PREFAB_INVALID`：Prefab 结构、入口、碰撞或必需插槽缺失。
- `COLLISION_MISSING`：建筑/结构件缺少可审计碰撞或碰撞层不符合规则。
- `OBJECT_FLOATING` / `OBJECT_BURIED`：对象底部与地形高度超出容差。
- `PLACEMENT_OVERLAP`：不可重叠对象占地相交。
- `CONNECTOR_UNMATCHED`：连接点没有对应入口、道路或桥梁。
- `PATH_DISCONNECTED`：主路、入口、传送点或导航区域图不连通。
- `GAMEPLAY_INVALID`：Gameplay 引用缺失、区域无效或跨 Chunk 链接断裂。
- `CHUNK_BOUNDARY`：对象越界、邻接地形边界不连续或共享边缘不一致。
- `PERFORMANCE_BUDGET`：对象、三角形、draw call、碰撞、导航或 MultiMesh 实例超过 Chunk 预算。

验证分为纯数据检查、编辑器预览检查和运行时烟雾检查；不能用纯数据检查宣称碰撞、导航或视觉比例已经通过实机验收。

## 十一、分阶段实现队列

| 任务 | 目标 | 最小可验收结果 |
|---|---|---|
| `TASK_027` | 平台扩展架构、WorldData v2 兼容层和统一 ID 规则 | v1 可读、v2 schema 可验证、现有编辑器回归不变 |
| `TASK_028` | WorldData v2 兼容底座 | v1 可读、v2 schema 可验证、统一 object ID 和编辑器适配 |
| `TASK_029` | Terrain 高度/材质笔刷与基础水体 | 单 Chunk 高度编辑、材质混合、河流/水体数据可保存重建 |
| `TASK_030` | Asset Metadata 与智能摆放 | 资产规则扫描、地面吸附、坡度/占地/连接点约束 |
| `TASK_036` | Asset Import Pipeline | 自动扫描、模型分析、Metadata/Asset Database、预览、AI 建议和人工确认闭环 |
| `TASK_031` | Prefab/Blueprint 与 Gameplay Layer | 建筑组合实例、NPC/刷怪/交互/传送/触发/导航数据可编辑 |
| `TASK_032` | 外部规则生成与 AI JSON 接口 | JSON 设计方案校验、预览执行、确定性输出、禁止任意脚本 |
| `TASK_033` | World Streaming、LOD、可见性优化 | 运行时加载/卸载/预加载、LOD 切换、失败可诊断 |
| `TASK_034` | 地图验证系统 | 资源、碰撞、悬空、路径、Gameplay、Chunk 和性能报告 |
| `TASK_035` | 编辑器工作流整合与端到端 QA | 地形→对象→逻辑→生成→验证→保存→运行时加载闭环 |

每个任务开始实现前，都要单独创建任务文件并确认修改文件、数据迁移、测试和验收范围；不把八个系统放进一次巨型提交。

## 十二、当前未决问题

以下内容不能在没有实机数据时伪装成最终设定：

- Terrain 首批正式采样间距与材质层数量。
- 水体使用平面/曲面网格、流向材质和角色通行规则的最终组合。
- 运行时每 Chunk 的对象、三角形、draw call 和导航预算。
- LOD 资源由美术提供多套模型，还是由 Godot 导入/运行时简化。
- Gameplay Layer 首批是否只做编辑器数据，还是同步接入当前第一章起始地图运行时 NPC/交互。
- AI World Designer 的调用入口是本地文件导入，还是后续接入外部服务；当前推荐只做本地 JSON 导入。

推荐默认值：先使用 256m Chunk、1m 高度样本、4 层材质、确定性 seed、本地 JSON 导入和独立验证场景；这些默认值只用于第一轮技术原型，不冻结最终生产规格。

## 十三、架构审核结论

本提案与当前项目的兼容关键点是：

1. 不删除或改写现有 `WorldData v1` 字段含义。
2. 不让 Terrain、Streaming 或 Gameplay 依赖当前战斗 UI/规则。
3. 不把 Prefab 展开成不可追踪的 Mesh 副本。
4. 不把 AI 生成的文本直接当作 Godot 脚本执行。
5. 每个阶段都有纯数据/无界面测试和独立保存重建验收。
6. 正式主场景继续只由用户确认后的应用任务更新。

END
