# TASK_094：世界生成器资源重建计划与首个母版门禁

任务编号：`TASK_094`

任务状态：`completed`

负责人：OpenCode / 开发 AI

唯一写入者：已释放；任务完成后未自动分配下一任务

前置任务：`TASK_085`、`TASK_090`、`TASK_093`

替代任务：`TASK_092` 的百万面茶馆自动减面路线

用户验收人：用户

创建时间：2026-08-03

## 【需求分析】

现有环境资产以约百万面高模为主。TASK_092 已证明：对结构复杂、UV/法线质量不稳定的 AI 高模进行自动强降面，即使达到 60k～120k，也可能出现黑点、破面、屋瓦融化和材质退化。用户已验证直接生成约 5 万面的模型仍能保持良好观感，因此后续默认改为“按用途直接生成中等面数源模型 → Asset Processor 生成 LOD/碰撞/报告 → Godot 实机验收”，不再把百万面源模型作为普通环境资产的默认起点。

世界生成器目前还缺少完整的地形、水系、道路、植被、建筑和道具资源集合，也缺少明确区分“程序系统”和“GLB 模型”的生产清单。若继续随机生成模型，会再次出现比例不统一、资源缺口、重复资产和静态水面等问题。

本任务负责建立资源重建的唯一计划、机器可读清单、目录合同和首个悬崖母版验证。它不负责一次性生成全村模型，不负责永久删除旧高模，也不负责实现完整 Terrain/Water Runtime。

## 【参与角色】

- 游戏设计师：确认资源是否服务三河集的探索、交互和回合制入口。
- 系统架构师：区分程序生成元素、模型资产和材质资产。
- 技术美术：制定面数、纹理、尺寸、模块接口和 LOD 门禁。
- 程序开发工程师：建立清单、目录、状态和现有 Asset Processor 接口。
- QA：只验证本任务清单合同和一个悬崖母版，不运行无关全项目回归。
- 用户：使用参考图生成 GLB，并确认 Godot 固定斜俯视画面。

## 【已确认生产原则】

1. 普通环境资产默认直接生成中等面数源模型，不再默认生成百万面高模。
2. `50,000 faces` 是在线生成时的近似档位，不等于运行时三角形预算；导入后必须扫描真实 `faces`、`triangles`、材质和贴图。
3. 只有近景地标、首领或需要烘焙的雕刻母版允许单独申请高模路线。
4. 用户只负责根据参考图生成原始 GLB、旋转检查并放入指定源目录；不要求用户手工降面、制作碰撞、LOD、JSON 或 Godot 节点。
5. 所有 GLB 必须经过 `res://scripts/tools/asset_processor_batch_runner.gd`，源文件与 GameReady 输出分离。
6. 每类资产先做一个母版，经过模型检查、Asset Processor、Godot 导入、固定斜俯视截图和用户确认后，才允许批量制作同类变体。
7. 旧高模仅标记为 `legacy_pending_retirement`。替代资源未全部通过前不得删除、覆盖或改名；最终退役必须另建清单，精确列出文件、引用和恢复点。

## 【系统资产与模型资产边界】

### 不应制作成大块 GLB 的元素

- 大面积地形：由高度场、Chunk 网格和地表材质生成。
- 草地、泥土、石地、沙地、农田和河床：使用可平铺材质、混合权重和局部 decal，不制作整张地图模型。
- 河流、湖泊和池塘水面：由 spline/区域网格加 Water Shader 生成，流动依靠 UV、法线和泡沫动画，不制作整条固定水体高模。
- 道路主体：由道路曲线、宽度和地表材质生成；台阶、路缘、桥头等结构才使用模块模型。
- 大面积草丛：使用 MultiMesh、卡片或低成本植被簇，不为每根草制作独立高面模型。

### 需要制作成 GLB 的元素

- 悬崖、岩壁、洞口、大型孤石、河岸岩石和瀑布承托岩。
- 建筑、桥梁、牌坊、围墙、围栏、台阶、码头和结构件。
- 树木、竹簇、灌木、芦苇、作物和可重复植被簇。
- 市场、农田、村落、河岸和交互用道具。

## 【Hunyuan 四档选择与资源生产预算】

当前在线生成器只有 `5万`、`50万`、`100万`、`150万` 四个面数选项。以后每张建模参考图交付时，AI 必须明确写出其中一个具体选项，不得再只写范围或“中等精度”。默认选择规则：

- 普通环境资产统一先选 `5万`。
- 近景重要地标、首领雕像或需要高模烘焙的唯一母版，经过任务明确批准后可选 `50万`。
- `100万` 和 `150万` 只用于已经确认需要高模雕刻/烘焙的专项母版，必须先有 GameReady 重拓扑方案、时间预算和视觉收益说明；不得用于普通世界生成资产。
- 如果 `5万` 档仍生成了结构错误、黑点、破洞或错误材质，应重新生成该模型，而不是直接把面数提高到 50万。

下表中的“在线选项”是交给用户点击的具体档位；GameReady 三角面数仍由 Asset Processor 扫描和处理。

| 类型 | Hunyuan 在线选项 | GameReady LOD0 目标上限 | LOD1 | LOD2 | 默认贴图 |
|---|---:|---:|---:|---:|---:|
| 岩壁/洞口/大型岩石模块 | `5万` | 50k triangles（源约 50k 时保留） | 20k | 8k | 2K PBR |
| 普通建筑 | `5万` | 60k triangles | 30k | 12k | 2K PBR |
| 重要地标建筑 | 默认 `50万`，必须专项批准 | 80k triangles | 40k | 16k | 2K；4K需证明 |
| 桥梁/牌坊/码头/大型结构 | `5万` | 50k triangles | 25k | 10k | 2K PBR |
| 大型树木/竹簇 | `5万`，按植被专项结构生成 | 30k triangles | 15k | 6k | 2K；叶片专项 |
| 灌木/芦苇/作物簇 | `5万`，处理器必须大幅优化 | 10k triangles | 5k | 2k | 1K～2K |
| 中型道具 | `5万`，处理器按预算优化 | 20k triangles | 10k | 4k | 1K～2K |
| 小型重复道具 | `5万`，不得选择更高档 | 8k triangles | 4k | 1.5k | 1K |

角色、毛发、布料、骨骼动画和特效不纳入本环境批次，必须使用独立角色管线。

## 【完整资源缺口与后续串行任务】

以下任务只能按顺序启动；当前 TASK 未到交付门禁时不得启动下一项写入任务。

### TASK_094：资源重建清单与悬崖直段母版

- 审计现有 Catalog、WorldData、Generator 规则和 22 个环境验证资产。
- 建立机器可读的资源生产清单、状态、面数、尺寸、区域标签、变体数量和依赖。
- 接入首张 `terrain_cliff_straight_a` 参考图。
- 用户生成 GLB 后，仅处理这一件母版并完成固定斜俯视验收。

### TASK_095：Terrain 基础运行时

- 实现高度场/Chunk 地形构建、碰撞、材质混合和最小导航接入。
- 建立草地、干草、泥土、石地、沙地、农田、河床七类可平铺地表材质槽。
- 不生成大块地形 GLB。

### TASK_096：岩壁、岩石与洞口模块包

- 悬崖直段、内弯、外弯、端头、顶部收口。
- 岩坡、大型孤石、碎石簇、洞口。
- 每种先做一个母版；接口、底部和朝向统一后再扩展变体。

### TASK_097：动态水体运行时

- 河流 spline/带状网格、湖泊区域网格、水深颜色、流向、法线动画和岸边泡沫。
- 瀑布水幕和落水泡沫使用 Shader/VFX；不得使用固定整条水体高模替代。

### TASK_098：河岸与瀑布结构模块包

- 河岸直段、内弯、外弯、浅滩、岩岸、码头岸和桥头岸。
- 瀑布顶部岩、底部承托岩和潮湿岩石；水本身由 TASK_097 生成。

### TASK_099：道路与村落结构包

- 道路材质和曲线宽度规则。
- 台阶、路缘、坡道、石桥、木桥、围墙、栅栏、牌坊和码头。

### TASK_100：植被包

- 阔叶树、柳树、枯树、竹簇。
- 灌木、芦苇、草簇、花簇、稻谷/麦类作物。
- 建立 MultiMesh 密度、坡度、水边距离和区域生成规则。

### TASK_101：建筑包

- 民居至少 3 种轮廓变体。
- 茶馆、客栈、粮仓、商铺/市场建筑、工坊、祠庙/地标建筑。
- 每栋必须有语义尺寸、入口 connector、碰撞、遮挡策略和适用 Zone。

### TASK_102：场景道具包

- 市场：摊位、灯笼、货箱、篮筐、布幡。
- 村落：井、陶罐、手推车、柴堆、长凳、路标。
- 农田：草垛、农具、篱笆、粮袋。
- 河岸：系船柱、小船、渔网、鱼篓、木桩。

### TASK_103：Prefab、Catalog 与生成规则接入

- 把已通过的模型、材质和系统元素登记为稳定资产 ID。
- 建立建筑/结构 Prefab、占地、入口、碰撞、Zone 白名单、密度和间距规则。
- 缺少资源时明确报错或降级，不允许随机用错误类别补位。

### TASK_104：三河集单 Chunk 综合验收与预算

- 仅用已经通过的资源生成一个可玩的单 Chunk。
- 验收人物/建筑比例、地形、道路、动态水、植被密度、材质和镜头可读性。
- 在通过前不扩展 3×3 Streaming 或完整村庄。

## 【本任务允许修改】

- `tasks/TASK_094_world_asset_regeneration_program.md`
- 新增 `docs/WORLD_ASSET_REGENERATION_PLAN.md`，但不得复制与本 TASK 无关的产品设计
- 新增 `data/world_editor/asset_generation_plan.json`
- `docs/DEVELOPMENT_PLAN.md` 中仅增加本计划入口和顺序
- `PROJECT_STATUS.md` 顶部控制面板和本任务记录
- `assets/source/environment/validation/task_094/`
- 本任务单个悬崖母版的独立 `Assets_Game`、报告、验证场景和截图目录
- 复用现有 Asset Processor 所需的最小配置；发现公共处理器缺陷时先报告，不得顺带重构

## 【禁止修改】

- 不得永久删除、覆盖、移动或批量改名旧高模、TASK_090 回滚资产和 TASK_092 失败证据。
- 不得一次性处理全部 22 个旧资源。
- 不得批量生成 TASK_096～TASK_102 的模型或图片。
- 不得新建第二套 Asset Database、Catalog、Registry、Loader、Terrain 或 Water 系统。
- 不得修改战斗、角色、NPC、任务、职业、剧情和联网系统。
- 不得自动开始 TASK_095 或后续任务。

## 【开发步骤】

1. 开始前读取 `PROJECT_STATUS.md`、`docs/PROJECT_EXECUTION_STANDARD.md`、`docs/ART_GUIDE.md`、`docs/MAP_ASSET_PIPELINE.md`、`docs/ART_RESOURCE_HANDOFF.md` 和三河集地图单体文档。
2. 记录分支、工作区状态和既有修改；在控制面板登记 TASK_094 为唯一 `in_progress` 任务和自己的写入身份。
3. 审计现有 22 个环境验证资产、Catalog ID、WorldData 引用和 Generator 分类。只读，不清理。
4. 创建 `docs/WORLD_ASSET_REGENERATION_PLAN.md` 和 `data/world_editor/asset_generation_plan.json`；至少包含稳定 ID、类型、系统/模型边界、源面数目标、LOD 预算、尺寸、Zone、变体数量、依赖、状态和旧资产替代关系。
5. 验证首张参考图：`res://assets/source/environment/validation/task_094/references/terrain_cliff_straight_a_validation_01.png`。不得修改其主体设计；若不满足单体建模规则，停止并报告。
6. 创建用户投放目录和简明 README。用户模型建议文件名：`terrain_cliff_straight_a_validation_01.glb`。
7. 若用户尚未放入 GLB：任务交付到“等待用户提供模型”，不得伪造模型或自动开始下一批。
8. 若 GLB 已存在：扫描真实面数/三角形/材质/贴图；执行 Asset Processor；生成 LOD、碰撞、metadata、门禁报告和独立 Godot 验证场景。
9. 使用固定对角线斜俯视 Camera Profile 生成单资产与人物比例截图，进入 `waiting_user_acceptance` 后停止。
10. 用户确认后才允许将母版登记为 `validation/accepted`；仍不得自动启动 TASK_095。

## 【测试范围与预算】

测试风险等级：`medium`。本任务默认是文档、清单和单资产接入，不修改公共 Runtime 架构。

- 复用现有 Asset Processor 单资产门禁测试。
- 只检查 `asset_generation_plan.json` 能解析、ID 唯一、必填字段存在、源/输出目录分离。
- GLB 到位后只运行该悬崖资产的 Godot 导入、碰撞和验证场景检查。
- 视觉证据只需单资产近景、固定斜俯视比例和 LOD 目标距离三类关键截图。
- 不新增全项目永久测试，不运行 17 项 World Editor 全量回归；只有公共合同实际被修改并出现跨模块风险时才扩大测试，并记录原因。

## 【验收标准】

- 资源计划完整覆盖 Terrain、Water、岩壁/河岸、道路/结构、植被、建筑和道具，并明确哪些不应制作成 GLB。
- 机器可读清单与文档一致，所有资产有稳定 ID、用途、预算、尺寸、Zone、依赖和状态。
- 旧高模全部仍可恢复，未发生永久删除或引用破坏。
- 首张参考图、投放目录和文件名对用户清晰可见。
- GLB 未到位时如实停在等待状态；GLB 到位时必须通过 Asset Processor 和 Godot 导入门禁。
- 用户确认悬崖母版的比例、材质、黑点/破面、轮廓和固定斜俯视观感后，任务才可完成。

## 【风险】

- Hunyuan 的“5万面”可能是面数、三角形或档位描述，必须以导入扫描结果为准。
- 直接生成中等面数能避免极端自动降面，但不能自动保证 UV、法线、背面、底部和材质正确。
- 树叶、水体、透明材质和角色不能套用封闭单网格建筑流程。
- 资源数量在计划阶段可以完整，实际生产必须小批串行，否则视觉基线错误会污染整批资产。

## 【恢复方式】

- TASK_094 所有新文件使用独立目录和稳定前缀，可按任务清单单独隔离。
- 不覆盖旧资产、Catalog active 条目或 TASK_090 回滚目录。
- 禁止使用 `git reset --hard`、整库覆盖或无清单批量删除。

## 【开发 AI 完成后必须交付】

1. 修改/新增文件清单。
2. 完整资源缺口统计和分批顺序。
3. 用户下一步只需做什么、模型应放在哪里。
4. 实际运行的最小测试及结果。
5. 已知问题、未完成内容和恢复方式。
6. 若有 GLB：提供可直接运行入口和最少关键截图。
7. 状态改为 `waiting_user_acceptance` 后停止，不得开始下一任务。
## 【2026-08-03 执行记录】

- 已登记 TASK_094 为唯一任务，Codex 为唯一写入者；两名协作角色只读审计，未修改文件。
- 已审计 TASK_076 的 22 个环境 validation 资产、当前 Asset Database、WorldData 和 Generator 分类；旧资产全部保留，未删除、覆盖、移动或改名。
- 已建立 `docs/WORLD_ASSET_REGENERATION_PLAN.md` 与 `data/world_editor/asset_generation_plan.json`：共 87 个生产项（13 个程序/材质、74 个 GLB），逐项登记稳定 ID、用途、预算、尺寸、Zone、变体、依赖、状态和旧资产替代关系。
- 悬崖参考图通过单体建模输入门禁；源 GLB 已到位，SHA-256 为 `3CE6A33DF814B5AD3CE4C88D81184BA4B3A72906F9569DD4EEFDF983EE1AC108`。
- Asset Processor 门禁通过：50,000 源 triangles → LOD0 6,300 / LOD1 3,192 / LOD2 1,276；三张 4K PBR 贴图转为 2K；生成盒体碰撞、metadata、优化报告和独立 Game Asset。
- Godot 4.7.1 导入与独立验证场景加载通过；固定斜俯视近景、1.55m 人物比例和 LOD2 远距三类截图已生成。
- 当前资产状态：`validation/review_required`。盒体碰撞用于当前阻挡门禁，不代表最终精确岩壁表面碰撞；左右端无缝、材质色调、黑点/破面和轮廓需用户视觉确认。
- 未启动 TASK_095～TASK_104，未处理其他模型。

## 【2026-08-03 合同返工记录】

- 用户指出首轮悬崖视觉验收失败：源/旧 GameReady GLB 保留越界 `KHR_materials_specular.specularColorFactor=[2,2,2]`，未声明 `metallicFactor=0`，MR 通道报告不完整，并错误使用 `prop` Profile 导致 LOD0 约 6,300 triangles；本记录不再把首轮结果视为通过。
- 已建立生成前 per-asset 合同：`assets/source/environment/validation/task_094/contracts/terrain_cliff_straight_a/asset_request.json`。合同是 `asset_generation_plan.json` 对应条目的执行副本，稳定 `asset_id` 为 `art.validation.environment.terrain.cliff_straight_a`，登记 `environment/terrain/cliff`、`natural_stone`、`forced_zero`、`terrain_cliff`、`5万`、`50k/20k/8k`、`8m × 4m × 2.5m`、左右可拼接/顶部连接地形/底面闭合和固定斜俯视镜头。
- Asset Processor 现在要求读取合同；缺失合同、asset_id/源路径/计划条目不匹配、材质语义冲突或 Profile 未注册时直接 `blocked`。自动分类只保留为 `category_suggestion`，不能覆盖合同。
- 非金属材质门禁已修复：输出 glTF 强制 `metallicFactor=0`、`roughnessFactor=1`，将 `KHR_materials_specular` 限制为 `specularFactor=0.35`、`specularColorFactor=[0.5,0.5,0.5]`；MR 绑定按 glTF texture/source 识别并报告 `G=Roughness`、`B=Metallic`，非金属资产将 G 限制到 0.65～0.9、B 归零，原异常保留为 `review_required`。
- `terrain_cliff` LOD 使用合同目标，当前实际为源 50,000 → LOD0 50,000（保留源几何）/ LOD1 19,999 / LOD2 8,000 triangles；不再用 `prop` 的 6,300 级压缩。源 GLB 仍只读且 SHA-256 未变，Game Asset 输出独立重生成。
- Codex 验收退回：上一版 `deterministic_triangle_subset_contract_bound` 抽取三角形造成黑点与孔洞；本轮已移除该路径，LOD1/2 改用 Blender Decimate/QEM，并通过 Normal/Material/Seam/UV 边界保护和 LOD1/LOD2 近景截图检查，不启动 TASK_095～TASK_104。

## 【2026-08-03 二次退回返工记录】

- 任务按用户要求保持 `in_progress` 完成返工，随后仅因截图证据齐全回到 `waiting_user_acceptance`；未标记 `completed`，未启动 TASK_095。
- 合同与计划已将悬崖 LOD 改为 `50k/20k/8k`：LOD0 完整保留约 50,000 源 triangles，原因是源模型本身约 5 万面，强行抽取到 40k 会损害表面质量。
- 已删除 `deterministic_triangle_subset_contract_bound` 分支；正式减面入口为 `scripts/tools/blender_qem_decimate.py` 的 Blender `DECIMATE/COLLAPSE` QEM，并启用 `NORMAL/MATERIAL/SEAM/UV` 边界保护。简化器失败时不会生成占位 LOD。
- 正式 Asset Processor 门禁报告：LOD0 50,000、LOD1 19,999、LOD2 8,000；LOD0 `preserved_source_geometry`，LOD1/2 `blender_decimate_collapse_qem`。非金属规则仍为 `metallic=0`、粗糙度有效范围 0.65～0.9、MR `G=Roughness/B=Metallic`、异常保持 `review_required`。
- 已清理 `Assets_Game/TASK_094/test_manual*` 及其贴图、导入文件和对应的 `.godot/imported` 残留缓存；源 GLB 未删除、覆盖、移动或改名。
- 合同尺寸已由 Asset Processor 写入 GameReady 包装场景，运行时 bounds 为 `8m × 4m × 2.5m`，metadata 标记 `contract_dimensions_applied=true`；Godot 4.7.1 已重导入并重新生成 LOD0 近景、LOD1/LOD2 近景、LOD2 距离图及同镜头源模型/修复后 LOD0 对比图；当前停在 `waiting_user_acceptance`，等待用户视觉确认。

## 【2026-08-03 用户最终验收】

- 用户查看返修后的固定斜俯视、人物比例、LOD 和材质对比结果后确认“修复的不错”，TASK_094 的视觉验收通过。
- 任务状态更新为 `completed`，唯一写入者释放；悬崖资产仍按资源状态保持 `validation/review_required`，后续进入实际地形组合时继续验证左右接缝、顶部衔接和碰撞边界。
- 未自动启动 TASK_095～TASK_104。公共 `asset_texture_processor.gd` 的按贴图语义格式/压缩修复不属于本次验收通过内容，仍需独立任务处理。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
