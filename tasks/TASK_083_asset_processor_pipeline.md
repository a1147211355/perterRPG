# TASK_083：MMORPG Asset Processor 自动资产处理流水线

任务编号：`TASK_083`

任务名称：AI 生成 3D 资产扫描、分析、优化、LOD、碰撞和 GameReady 导出

状态：`validation`

创建时间：2026-08-02

前置任务：

- TASK_077：高模源资源到 Godot 游戏版的批量转换规范
- TASK_078：同目录 GLB 资源分层与 GameReady 输出
- TASK_082：树木与流水结构化 GameReady/LOD 输出

前置文档：

- `AI_GAME_STUDIO_MANAGER.md`
- `PROJECT_STATUS.md`
- `docs/README.md`
- `docs/CONTENT_DOCUMENTATION_STANDARD.md`
- `docs/CONTENT_INDEX.md`
- `docs/SYSTEM_ARCHITECTURE.md`
- `docs/ART_GUIDE.md`
- `docs/ART_RESOURCE_HANDOFF.md`
- `docs/CODING_STANDARD.md`

## 一、任务目标

在 `addons/mmorpg_world_editor/asset_processor/` 建立可扩展的编辑器资产处理系统，将 `res://Assets_RAW/` 中的 AI 生成源资产分析并输出到 `res://Assets_Game/`，不覆盖源文件，并通过 Asset Processor Dock 提供批量操作入口。

本任务覆盖五个阶段：

1. Scanner：扫描模型、贴图、材质、骨骼、动画和文件大小。
2. Model Analysis：统计网格、顶点、三角形、材质、尺寸、LOD、碰撞和动画，并按资源类别给出预算建议。
3. Texture Processing：按资源类别缩放、转 WebP、保留透明通道，并为 Atlas 生成保守的处理计划。
4. LOD/Collision：生成 LOD0/LOD1/LOD2 输出、碰撞资源和带 LOD/碰撞的 GameReady 场景包装。
5. Pipeline：串联分析、优化、辅助数据、元数据、报告、批处理和 Dock。

## 二、修改范围

- 新增 `addons/mmorpg_world_editor/asset_processor/` 模块；不重写已有 `asset_import` 资产数据库。
- 复用现有 `asset_import/asset_scene_analyzer.gd` 作为 Godot 导入场景分析基础，并由新 Scanner 补充源文件/纹理维度与处理状态。
- 新增 Python 外部转换适配器，仅在可检测的 GLB 静态网格条件下执行保守降面；骨骼、动画、复杂多网格或不可用转换器必须返回可追踪的阻断报告，不得伪造 GameReady 成功。
- 新增独立 Asset Processor Dock，由 `editor_plugin.gd` 注册，不修改 World Editor 既有编辑操作。
- 新增 `Assets_RAW/README.md` 与 `Assets_Game/README.md`，明确源文件只读和输出分层。
- 更新 `PROJECT_STATUS.md`、`docs/SYSTEM_ARCHITECTURE.md` 和 `docs/ART_RESOURCE_HANDOFF.md`，记录真实落地范围和未决的 Blender/KTX2/复杂角色转换限制。

## 三、默认处理合同

- 输入模型：GLB、GLTF、FBX（Godot 可导入时分析；没有可靠外部导出器时不自动导出）。
- 输入贴图：PNG、JPG/JPEG、TGA、WebP。
- 输出根目录：`res://Assets_Game/`；输出目录按输入相对目录镜像。
- 默认模型预算：Building 50,000、Character 50,000、NPC 40,000、Tree 20,000、Prop 10,000 三角形。
- 默认 LOD 比例：LOD0 100%、LOD1 50%、LOD2 20%。
- 默认贴图上限：Character/Building 2048，NPC/Tree/Prop 1024。
- 任何转换都生成 `asset_metadata.json`、`optimization_report.json` 和阶段状态；源资产哈希必须保留。
- 输出状态默认为 `validation` 或 `pending_godot_validation`，用户完成固定约 45° 镜头、接地、材质、碰撞和动作检查前不得标为 `final`。

## 四、技术要求

- Godot 4.7.1 `@tool` 兼容；编辑器操作必须可重复、可取消或失败可追踪。
- 所有处理模块使用字典/JSON 契约，未来可以替换为 Blender、gltf-transform、KTX2 或自然语言任务调度器。
- 不允许把临时设定、未登记内容 ID 或高模源直接写入正式运行时目录。
- 批处理必须逐个资产记录成功/警告/失败，单个失败不得丢失其他结果。
- 外部工具路径从项目配置/自动探测获得，不能写死用户机器路径。
- Texture Atlas 只有在 UV 能同步重写时才能标为可用；否则只生成计划和明确阻断原因。

## 五、测试方式

- Godot headless：脚本解析、Asset Processor 核心单元测试、空目录扫描和已有 validation GLB 分析。
- Python：后端参数、源文件不覆盖、GLB 统计/降面、LOD 比例和错误报告测试。
- 编辑器前台：Asset Processor Dock 打开、扫描、选择、分析、预览摘要和批处理状态显示。
- 静态检查：生成的 JSON 可解析，输出路径位于 `Assets_Game/`，不改写 `Assets_RAW/`。

## 六、验收标准

- [x] 能扫描 `res://Assets_RAW/` 下的模型和贴图，并显示文件大小、三角形、材质、贴图、尺寸、骨骼、动画和状态。
- [x] 模型分析能按类别给出目标预算、降面建议和尺寸规范化建议。
- [x] 纹理可按角色类别缩放并输出 WebP，透明通道不丢失；不支持的格式有警告。
- [x] 在外部后端满足条件时能生成 LOD0/LOD1/LOD2；不满足条件时生成失败报告而非伪造文件。
- [x] 能生成 StaticBody3D/CollisionShape3D 包装场景或明确的碰撞阻断报告。
- [x] 能生成 `asset_metadata.json` 和可读优化报告，记录 before/after/reduction。
- [x] Dock 提供 Analyze、Optimize、Generate LOD、Generate Collision、Convert Texture、Export Game Asset 和批处理入口。
- [x] 不覆盖用户已有源资产和现有 World Editor 数据；Godot 4.7.1 解析/后台验证通过。

## 七、已知边界

- Godot 运行时/编辑器本身没有通用高质量 GLB decimation、GLB 写出和 KTX2 编码 API；这些能力由外部后端适配器提供。
- 当前内置 Python 后端优先处理单网格/单 primitive 静态 GLB；骨骼、动画、复杂多网格、材质合并和 FBX/GLTF 写出仍需 Blender 或 glTF 专用工具，并保持 `blocked`/`review_required`。
- 纹理 Atlas 不能在不改写 UV 的情况下直接使用；仅生成 Atlas 文件但不改 UV 会造成贴图错误，因此默认不自动启用不完整 Atlas。

## 九、当前实现验收记录（2026-08-02）

- [x] Phase 1：扫描 `Assets_RAW`，展示文件体积、模型/纹理数量、vertices、triangles、faces、materials、largest texture、尺寸、骨骼和动画。
- [x] Phase 2：按类别输出面数预算、降面建议、尺寸规范化建议，并记录 UV/法线状态。
- [x] Phase 3：静态 GLB 嵌入贴图已支持 4K/8K → 类别上限、PNG/JPG → WebP；透明通道保留；外部纹理支持独立转换。
- [x] Phase 4：生成 LOD0/LOD1/LOD2、碰撞资源和包装场景；复杂碰撞在超过 5000 面时使用尺寸包围盒兜底并写入 warning。
- [x] Phase 5：Dock、单资产、批处理、metadata、optimization report 和审计脚本已接入。
- [x] Godot 4.7.1 headless 回归：扫描 22 个 source GLB 通过；完整样本 LOD/碰撞/metadata 通过。

当前仍保持 `validation`：骨骼/动画、多网格、GLTF/FBX 写出和需要 UV 重写的 Atlas 交给后续专用后端；不会伪造 GameReady 成功。

## 八、现有 validation 输出审计结论

本任务开始前对 `assets/source/environment/validation/task_076/game_ready_glb/` 做了只读审计，确认该目录当前的普通 `*_game_ready_lod0.glb` 不能作为完整 GameReady 证明：

- 源 GLB 的三角形约 37 万到 453 万；原有 LOD0 输出约 1.3 万到 4.1 万三角形，几何降面有效。
- 但 22 个普通输出仍约 5.96 MB 到 43.36 MB；建筑、桥梁和水体多数仍在 36–43 MB。
- 主要原因是输出继续嵌入 4096×4096 PNG；单个建筑输出中嵌入贴图约 42 MB，几何优化没有同步降低贴图尺寸/格式。
- 该目录已有转换 JSON，但缺少统一的每资产 `vertices/faces/materials/textures/largest_texture/dimensions/scale/collision/LOD` 元数据；结构化树木/流水输出已有独立报告，但仍是 validation/review_required。

因此 TASK_083 的验收不再只看三角形，必须同时验证 GLB 内嵌贴图重采样/WebP、前后文件大小和规格元数据。已增加内置后端对静态单网格 GLB 的嵌入贴图处理；骨骼/动画/复杂多网格仍按外部 rig-safe 后端阻断。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
