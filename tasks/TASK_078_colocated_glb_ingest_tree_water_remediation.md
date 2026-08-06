# TASK_078：同目录 GLB 资源分层与树木/流水专项修复

任务编号：TASK_078

任务名称：TASK_076 环境资源同目录 GLB 交接、GameReady 输出与树木流水质量修复

状态：首批源扫描、GameReady LOD0 和树木/流水结构化输出已完成；Godot 前台视觉验收待执行

创建时间：2026-08-02

前置任务：

- TASK_076：第一章大地图与单体环境参考图生产
- TASK_077：高模源资源到 Godot 游戏版的批量转换规范

前置文档：

- docs/ART_RESOURCE_HANDOFF.md
- docs/AI_PROMPT_STANDARD.md
- docs/ART_GUIDE.md
- assets/source/environment/validation/task_076/resource_catalog.json

## 一、任务目标

1. 将用户提供的环境 GLB 按图片资源归档包进行同目录管理。
2. 保留用户的 1M 面源模型和其他原始 GLB，不覆盖、不重命名、不静默修改。
3. 将后续优化后的 GameReady GLB 和 LOD GLB 输出到同一个 TASK_076 资源目录下，便于按图片、模型、报告和稳定 asset_id 管理。
4. 对树木和流水采用专门的技术美术处理路线，禁止直接把当前效果不稳定的图片重建结果批量登记为游戏版。
5. 只有完成源模型扫描、转换报告、Godot 导入和固定约 45° 镜头验证后，才允许把结果复制或登记到 assets/3d/ 运行时目录。

## 二、同目录资源合同

任务资源根目录：

assets/source/environment/validation/task_076/

目录分层：

assets/source/environment/validation/task_076/
├─ *.png                         # 单图单资产参考图
├─ PROMPTS.md
├─ resource_catalog.json
├─ README.md
├─ source_1m_glb/                 # 用户提供的约 1M 面高质量源 GLB，只读
├─ source_glb/                    # 用户提供的其他原始 GLB，只读
├─ game_ready_glb/                # 本任务生成的游戏版验证 GLB，不覆盖源文件
└─ reports/
   ├─ source_scan/                # 源模型扫描报告
   ├─ conversion/                # GameReady/LOD 转换报告
   └─ godot_import/              # Godot 导入与实机验证记录

目录职责：

- source_1m_glb：只放用户称为 1M 面源的 GLB；实际 faces 和 triangles 必须以扫描报告为准。
- source_glb：放其他原始 GLB、人工修正版源 GLB 或未达到 1M 生成档位的源文件。
- game_ready_glb：输出 <asset_slug>_game_ready.glb、<asset_slug>_lod1.glb、<asset_slug>_lod2.glb。
- reports：每个 asset_id 至少有 source scan、conversion 和 Godot import 状态。
- 参考图、源 GLB、GameReady GLB 和报告必须通过同一个稳定 asset_id 关联。
- source_1m_glb 和 source_glb 默认只读；任何转换都必须产生独立输出。
- game_ready_glb 是同目录 validation 交付副本，不自动替代 assets/3d/ 中的运行时资源。

命名规则：

- 保留现有用户文件名，不为方便转换覆盖或移动。
- 新增源模型推荐使用 <asset_slug>_source.glb。
- 游戏版使用 <asset_slug>_game_ready.glb、<asset_slug>_lod1.glb、<asset_slug>_lod2.glb。
- 同一个 asset_id 不允许存在无法解释的多个“final”“new”或“fixed”文件；变体必须进入报告并增加明确版本字段。

## 三、当前源模型接收情况

当前在实际工作区的 `source_glb/` 发现 22 个用户源 GLB。它们均为用户补充的原始 GLB；当前 `source_1m_glb/` 未发现文件，因此本任务按实际路径记录，不移动或覆盖用户文件：

- B01-B04：四个建筑。
- C01-C04：四个植被源模型。
- D01-D03：三个河流/水体模块。
- E01-E02：两座桥梁。
- F01-F09：九个场景道具。

当前 22 个源文件已完成只读结构扫描；所有资源都是单网格/单 primitive 的烘焙视觉模型。树木四类仍需按树木专项规则做几何、叶簇、接地和固定 45° 镜头质量检查，不能因为文件存在或已降面就直接进入 final。

用户声称的 1M 面属于源质量档位，不视为实际面数。首步必须扫描并记录 source_faces、source_triangles、材质数、贴图尺寸、UV、开放边界、非流形、根节点、碰撞候选和文件哈希。

## 四、树木专项修复方案

### 4.1 当前问题

单张树木概念图缺少背面、枝杈深度、叶片层次和真实比例。直接使用图片转 3D，常见结果是树冠变成封闭块、树枝粘连、树干背面错误、叶片过密、底部接地不稳定，固定 45° 镜头下也容易出现穿插和遮挡问题。

### 4.2 处理决策

C01-C04 当前图片保留为风格和轮廓 validation，不直接作为批量自动建模的唯一几何依据。

推荐的游戏树结构：

- TreeRoot：统一世界单位和接地点。
- TrunkBranch：低到中面数的树干与主枝，负责轮廓和碰撞。
- FoliageClusters：若干可复用的低面数叶簇实例或叶片卡片，负责体积和色块。
- OptionalWind：仅在需要时使用材质风动，不把每片叶子雕成高模。
- Collision：默认只为树干、主枝和根部提供简单碰撞，叶冠不作为完整实体碰撞。

树木的 GameReady 重点不是保留 1M 面，而是：

- 固定 45° 镜头下的树冠轮廓。
- 树干与主枝的可读分叉。
- 叶簇的分层、颜色和风动方向。
- LOD 远景能快速降为少量叶簇或 billboard。
- 不出现树冠内部的大体积实心高模和无意义隐藏面。

本轮为四类树木生成了 `game_ready_lod0` 几何降面预览，但状态仍为 `review_required`；它们不进入正式运行时目录。

## 五、流水专项修复方案

### 5.1 当前问题

流水不是传统意义上的实体雕像。图片只能表达水面反光、流向、泡沫、透明度和岸边关系，无法可靠提供水体厚度、底部、流速和背面。直接图片转 3D，通常会生成厚重的蓝色实体块、错误水岸、不可拼接的边缘或没有可控 UV 的水面。

### 5.2 运行时拆分

D01-D02 直段/弯段建议拆成：

- Riverbed：低面数河床和两侧岸坡。
- WaterSurface：独立薄水面或样条带，不雕刻成 1M 面实体。
- BankEdge：必要时作为岸边过渡模块。
- WaterMaterial：Godot ShaderMaterial，使用 flow direction、UV distortion、泡沫遮罩和透明度。
- Collision/Nav：碰撞和导航只放在岸坡、桥面和可行走区域，不把水面当作可站立地面。

D03 瀑布建议拆成：

- 上游水面。
- WaterfallSheet：垂直水幕薄片或带状网格。
- Foam/Spray：泡沫和粒子效果。
- 下方水池水面。
- 岩壁/岸边碰撞体。

流水的 GameReady 优先级是拼接边、流向 UV、水面材质、岸边碰撞和固定镜头可读性，不是保留高模水体体积。已有 D01-D03 高模若把水和岸做成一个实心块，转换时先做结构识别和人工拆分，不能直接自动降面后标记为 final。

## 六、后续执行顺序

1. 扫描 `source_glb/` 中的 22 个 GLB，生成 `reports/source_scan/` 和转换报告。
2. 已先转换建筑、桥梁、普通道具以及树木/流水的几何降面预览，输出 `game_ready_glb/*_game_ready_lod0.glb`。
3. 对 D01-D03 进行水面/河床/岸边分类，必要时人工拆分材质和网格。
4. C01/C03 先做树木专项质量检查；C02/C04 等待源模型或人工修正，四类树木均不得绕过专项检查。
5. 用户后续补充 `source_1m_glb/` 或 `source_glb/` 后，按同一 asset_id 追加扫描，不覆盖已有源文件。
6. 执行 Godot 导入、固定 45° 镜头、接地、碰撞、遮挡和资源加载验证。
7. 用户确认后，再将通过验证的 GameReady 资源复制或登记到 assets/3d/environment/。

## 七、验收标准

- source_1m_glb、source_glb、game_ready_glb 和 reports 目录职责清晰。
- 用户原始 GLB 文件哈希不变，源文件没有被覆盖。
- 当前 22 个源 GLB 的三角形、顶点数、文件大小和 SHA-256 已写入 `resource_catalog.json` 与 `reports/conversion/TASK_078_game_ready_lod0_conversion.json`。
- 22 个 `game_ready_lod0` 输出已生成；建筑/桥梁/道具为待 Godot 导入验收，树木/流水为专项 review_required 预览。
- 每个输出 GLB 都能追溯到 asset_id、参考图、源文件和转换报告。
- GameReady/LOD 面数、材质数、贴图尺寸、文件大小和碰撞状态均有记录。
- 建筑、桥梁和普通道具可以通过 Godot 导入检查。
- D01-D03 不再把流水作为不可控的厚重实体；水面材质和岸边碰撞可以独立验证。
- 树木资源在专项质量检查通过前保持 review_required 或 pending_source_model，不伪装为可用的游戏版。
- 没有任何结果被自动登记为 final；用户确认前全部保持 validation。
## TASK_082 执行记录（2026-08-02）

- 使用 Blender 5.2 对旧 GameReady 树木/流水几何做结构审计：树木呈近球形团块，流水呈薄片状几何，确认继续单纯降面不能解决可读性问题。
- 生成 21 个结构化 validation GLB：4 种树木变体 × 3 个 LOD，3 种流水变体 × 3 个 LOD；全部写入同目录 `game_ready_glb/`，原始 GLB 未覆盖。
- 结构化输出均标记为 `review_required`；转换报告见 `reports/conversion/TASK_082_tree_water_structured_conversion.json`。
- 三河集验证地图已改用结构化 LOD0。Godot 后台回归通过，前端固定 45 度镜头视觉验收仍待执行。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
