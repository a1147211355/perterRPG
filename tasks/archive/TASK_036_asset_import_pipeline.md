# TASK_036 Asset Import Pipeline

状态：已完成 / 第一轮实现

## 目标

为 `addons/mmorpg_world_editor/` 增加可重复执行的 Asset Import Pipeline，自动扫描项目资产目录，分析 3D 模型与场景，生成每资产 Metadata 和统一 Asset Database，并把待审核的 AI 分类建议接入现有资源浏览器。

## 背景

当前 World Editor 已支持资源浏览、3D 预览、PackedScene 引用、摆放、WorldData 保存、Chunk 和植被基础，但资源记录主要依赖 manifest 或路径推断。`TASK_030` 的 `Asset Metadata Registry` 已能规范化摆放规则，却还没有自动导入分析、模型统计、预览持久化、AI 分类建议和人工确认闭环。

## 已确认规则

- 扫描根目录优先使用 `res://Assets/`；不存在时兼容当前项目的 `res://tmp/test_assets/3d/`。
- 首轮识别 `.glb`、`.gltf` 和 `.tscn`，不把 `.blend`、贴图源文件或 `.import` 当作可实例化资产。
- Godot 场景/模型分析结果属于机器生成的 `analysis`，每次源文件签名变化可以更新；人工确认的分类、标签和摆放规则必须保留。
- AI 分类结果先保存为 `ai_suggestion` 和 `review_status=pending`，只有用户点击确认后才写入正式 `type/category/tags/allowed_zone/placement_rules`。
- Asset Database 是静态编辑器数据，不保存运行时节点状态；World Generator 和 AI World Designer 只读取已确认或明确允许使用的资产记录。
- AI 调用必须通过可替换适配器；当前没有外部服务地址和 API 凭据，默认使用本地确定性分类回退，同时生成可供外部 AI 使用的结构化输入/结果接口，不在 JSON 中执行任意脚本。
- 现有 `asset_metadata_registry.gd`、WorldData v1/v2 和正式村庄场景保持兼容，不自动覆盖正式主场景。

## 修改范围

### 新增

- `addons/mmorpg_world_editor/asset_import/asset_scene_analyzer.gd`
  - 读取 PackedScene/GLB/GLTF，统计 Mesh、三角面、Bounds、Pivot、材质、贴图、骨骼、动画、LOD 和碰撞等信息。
- `addons/mmorpg_world_editor/asset_import/asset_ai_classifier.gd`
  - 定义分类建议结构、字段白名单、提示输入和本地确定性回退；为未来外部 AI 适配保留接口。
- `addons/mmorpg_world_editor/asset_import/asset_database.gd`
  - 管理单资产 Metadata、统一数据库索引、源文件签名、review 状态和保存/读取。
- `addons/mmorpg_world_editor/asset_import/asset_import_pipeline.gd`
  - 递归扫描、manifest 兼容索引、增量分析、分类建议、数据库写入和 Asset Registry 输出。
- `scripts/tests/mmorpg_world_editor_asset_import_headless_test.gd`
  - 覆盖扫描过滤、分析字段、分类建议、人工确认持久化和数据库读取。

### 修改

- `addons/mmorpg_world_editor/mmorpg_world_editor_dock.gd`
  - 用导入管线结果驱动资产列表；显示分析摘要、预览路径和审核状态。
  - 增加“扫描并生成 Metadata”“AI 分类”“确认 Metadata”入口。
  - 允许编辑类型、标签、适用区域和摆放规则，确认后持久化。
  - 预览图写入 `data/world_editor/asset_previews/`，不改变原始美术文件。
- `addons/mmorpg_world_editor/pipeline/world_editor_pipeline.gd`
  - 增加 Asset Database 加载/查询入口，并继续向现有 Asset Metadata Registry 提供兼容记录。
- `PROJECT_STATUS.md`
  - 记录任务完成内容、验证结果、限制和后续工作。

## Metadata 输出约定

单资产文件写入 `data/world_editor/asset_metadata/<stable_key>.json`，至少包含：

```json
{
  "format_version": 1,
  "schema": "mmorpg_asset_metadata",
  "asset_id": "art.asset.village.building.residence_a",
  "path": "res://tmp/test_assets/3d/village/houses/CN_Village_Building_Residence_A.glb",
  "source_signature": {"size": 0, "modified_time": 0},
  "analysis": {
    "mesh_count": 0,
    "triangle_count": 0,
    "bounds": {"min": [0, 0, 0], "max": [0, 0, 0], "size": [0, 0, 0]},
    "pivot": [0, 0, 0],
    "materials": [],
    "textures": [],
    "skeletons": [],
    "animations": [],
    "lod": {"detected": false, "levels": []}
  },
  "ai_suggestion": {},
  "review_status": "pending",
  "type": "building",
  "category": "",
  "tags": [],
  "allowed_zone": [],
  "placement_rules": {}
}
```

统一索引写入 `data/world_editor/asset_database.json`，包含 `format_version`、资产根目录、生成时间、资产记录摘要、Metadata 文件路径和统计信息。

## 测试方式

- Godot 4.7.1 `--headless` 加载新脚本和测试场景。
- 运行 Asset Import Pipeline 无界面回归，验证现有 `res://tmp/test_assets/3d/` 的 GLB 记录可以分析并生成数据库。
- 运行现有 Asset Metadata、World Editor Pipeline、Generator、WorldData 和项目启动回归。
- 检查 `.tscn`/`.glb`/`.gltf` 过滤、缺失资源错误、重复 ID、Metadata 重载和人工确认字段保留。
- 预览图和 Dock 视觉表现只记录为编辑器验证项；若无可用 Godot 可执行文件，不伪造前台验收结论。

## 验收标准

1. 扫描 `Assets` 或兼容的 `tmp/test_assets/3d` 时只登记支持的可实例化场景资源，并能保留已有 manifest 的稳定 ID。
2. 每条资产记录包含 Mesh 数、三角面估算、Bounds、Pivot、材质/贴图引用、骨骼、动画和 LOD 字段；分析失败有明确错误。
3. 新资产能生成单资产 Metadata 和统一 Asset Database；重复扫描在源文件未变化时不重复覆盖人工确认内容。
4. 资产可生成预览图路径；Headless 环境使用可识别的回退预览，不影响数据库生成。
5. AI 分类建议包含类型、类别、风格、适用区域和摆放建议，且未经确认不会成为正式规则。
6. 用户可以在 Dock 修改标签、区域和摆放规则并确认；重新扫描后确认结果仍保留。
7. World Generator/现有 Asset Metadata Registry 能读取新记录，既有 WorldData v1/v2、编辑器加载和回归测试不被破坏。

## 风险与未决内容

- Godot 对不同 GLTF 导入器版本暴露的 Mesh/LOD 属性可能不同；分析器必须对缺失属性降级为明确的空值/警告。
- 三角面数是导入后的估算，不替代最终 GPU 性能采样。
- 真实云端 AI 分类需要用户提供服务地址、模型和凭据；本任务首轮不把凭据写入项目，也不宣称本地回退等同于视觉大模型。
- 预览图生成依赖编辑器渲染环境；无界面模式只保证回退图和数据链路。

## 交付记录

- 修改原因：让 World Generator 和 AI World Designer 使用可审计的资产语义，而不是依赖路径或人工逐条填写。
- 实现内容：新增场景分析器、AI 分类适配器、Asset Database 和递归导入管线；Dock 已接入扫描、分析摘要、预览、AI 建议、字段编辑和 Metadata 确认；Pipeline Facade 提供数据库加载/查询入口。默认根目录严格优先 `res://Assets/`，兼容当前项目的 `res://tmp/test_assets/3d/`。
- 测试结果：Asset Import 无界面测试通过；编辑器无界面加载和一次全量扫描通过，当前生成 20 条资产记录、单资产 Metadata 和预览路径；现有 Asset Metadata、World Editor Pipeline 及相关项目回归通过。
- 已知问题：当前没有外部视觉 AI 服务地址和凭据，默认 `local_heuristic` 只依据路径、名称和导入结构生成待确认建议，不等同于视觉大模型；贴图引用取决于 Godot 导入后材质属性是否暴露；LOD 为节点命名和可见距离的静态检测，不替代 GPU 性能采样；前台缩略图需要在非 headless 编辑器中确认实际画面质量。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
