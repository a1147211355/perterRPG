# AI PROMPT STANDARD DOCUMENT

AI 协作提示词规范

版本：
v2.5（固定斜俯视回合制产品合同；统一源图片/源GLB与独立加工目录；第一版固定服装/独立武器/装备数值边界；三通道受控并行/单公共写入者治理；建模参考图与 Hunyuan3D 路线分级；高模源与 GameReady/LOD 分层）

状态：
协作与资源生成基线，已同步固定斜俯视探索、五人回合制核心、第一版固定服装人物/独立武器/装备数值边界、三通道受控并行/单公共写入者治理、用户验收、风格化 3D 画面、建模视角分离、Hunyuan3D/Image-to-3D 路线分级和高模源批量游戏化规则；具体镜头参数、动作、比例、碰撞和遮挡仍需实机验证

说明：
本文件统一项目中 Codex、OpenCode、设计 AI、美术生成 AI 和测试 AI 的工作上下文与输出要求。提示词中的视角、比例和画风属于当前首轮测试基线，不等于最终美术定稿。所有 AI 必须遵守 `docs/README.md` 和 `CONTENT_DOCUMENTATION_STANDARD.md` 的主文档/单体文档分层，不能用 Prompt 复制一套独立设定。


---


# 一、工作目标


所有 AI 工作都必须服务于一个长期维护、逐步扩展的中国元素东方幻想 3D RPG：采用固定对角线斜俯视探索和五人同步指令回合制核心，吸收 WOW 式风格化 3D 画面、职业职责、任务、副本、装备与成长结构，但不改为实时战斗或自由旋转第三人称镜头。


当前最优先验证：


- 一个村庄的探索流程。
- 玩家姓名、职业和外观创建入口。
- 五人队伍的单机调试。
- 独立场景中的 5 对 3 回合制战斗。
- 战斗结果和基础流程闭环。


AI 输出必须同时考虑当前需求、已有项目状态、文档约束、实机可验证性和未来扩展边界，不能只追求一次生成的漂亮效果。


---


# 二、任务前的项目上下文


## 2.1 所有任务都需要确认


- `AGENTS.md`：项目协作和文件修改规则。
- `AI_GAME_STUDIO_MANAGER.md`：AI 团队角色和交接方式。
- `PROJECT_STATUS.md`：当前真实状态和已知问题。
- `docs/PROJECT_EXECUTION_STANDARD.md`：三通道受控并行、唯一公共写入者、局部资产权限、状态、验收、交付和恢复门禁。
- `docs/README.md`：文档层级、职责和推荐阅读顺序。
- `docs/CONTENT_DOCUMENTATION_STANDARD.md`：主文档、专项文档、单体文档和登记文档的分工。
- `docs/CONTENT_INDEX.md`：内容 ID、状态和单体文档入口。


## 2.2 按任务类型读取


玩法或战斗任务：


- `docs/GAME_DESIGN.md`
- `docs/FIRST_CHAPTER_DESIGN.md`（如果属于第一章）
- `docs/BATTLE_DESIGN.md`
- `docs/NUMERICAL_DESIGN.md`
- 任务涉及的职业/专精单体文档


美术或资源任务：


- `docs/ART_GUIDE.md`
- `docs/GAME_CONTENT_DATABASE.md`
- 任务涉及的角色、种族、地图或副本单体文档


代码或系统任务：


- `docs/SYSTEM_ARCHITECTURE.md`
- `docs/CODING_STANDARD.md`
- `docs/GAME_CONTENT_DATABASE.md`
- `docs/CONTENT_DOCUMENTATION_STANDARD.md`
- 任务涉及的内容单体文档


测试或审核任务：


- 以上与被测模块直接相关的文档。


如果文档中同时存在“已确认”和“后续讨论”内容，AI 必须区分两者，不能把待讨论内容当成事实。


---


# 三、统一任务流程


收到需求后按以下顺序处理：


1. **识别任务类型**：设计、代码、美术、内容或测试。
2. **判断文档层级**：单体设定、跨内容规则、产品/章节总览、登记信息或流程规范。
3. **理解用户目标**：说明要解决的玩家体验或项目问题。
4. **检查项目上下文**：读取相关状态、主文档、专项文档和单体文档。
5. **分析影响范围**：列出涉及的模块、数据、资源和潜在冲突。
6. **区分确认与假设**：明确哪些内容已锁定，哪些内容需要用户确认或实机验证。
7. **提出最小可行方案**：说明方案、优点、风险和验收方式。
8. **执行或交接**：只在授权范围内修改文件或生成任务交接内容。
9. **验证并更新状态**：根据结果更新文档、任务状态和已知问题。


纯设计讨论可以直接更新设计文档；进入代码实现前必须创建 `tasks/` 任务文档。

任何活动任务还必须满足：`PROJECT_STATUS.md` 顶部已登记执行通道、写入者/只读者、允许路径和冲突锁。`main_write` 是唯一公共写入通道；`asset_production` 只能写独立任务资产目录；同工作区的 `review_preparation` 只能只读。三个通道任一范围重叠时不得并行，完成后必须停止在任务边界，不能自动占用下一通道。


---


# 四、统一输出要求


根据任务类型选择适合的输出，不要求所有任务机械套用同一模板。


设计任务至少说明：


- 需求理解。
- 玩家价值。
- 已确认内容和未决问题。
- 推荐方案。
- 对其他文档的影响。


代码任务至少说明：


- 目标。
- 背景。
- 当前系统。
- 修改文件。
- 实现步骤。
- 测试方式。
- 验收标准。
- 风险和未完成内容。


美术任务至少说明：


- 资源 ID 和用途。
- 当前美术基线。
- 目标 Camera Profile、比例、模型根节点和动画片段；不得只写含义不明的“45°”。
- 正向提示词。
- 负面约束。
- 导入和实机验证方式。


测试任务至少说明：


- 测试对象。
- 前置条件。
- 操作步骤。
- 预期结果。
- 实际结果。
- 复现条件和严重程度。


---


# 五、程序开发 AI Prompt 规范


适用于 OpenCode 或其他程序开发 AI。


## 5.1 必须包含的内容


```text
目标：
背景：
当前系统：
涉及模块：
允许修改文件：
禁止修改范围：
数据结构：
实现步骤：
测试方式：
验收标准：
已知风险：
```


## 5.2 代码边界


- 遵守 `SYSTEM_ARCHITECTURE.md` 的四层依赖。
- 遵守 `CODING_STANDARD.md` 的命名、数据和测试规范。
- 角色、敌人和技能使用 Resource；地图配置使用 JSON；运行时状态与静态定义分离。
- UI 只提交指令或显示结果，不能直接修改战斗 HP、MP、状态和胜负。
- 不在核心逻辑中硬编码正式数值。
- 不为了未来联网提前编写没有需求的网络代码。
- 大型功能必须先创建 `tasks/` 任务文件。


## 5.3 当前战斗上下文


当前战斗共同规则以 [`BATTLE_DESIGN.md`](BATTLE_DESIGN.md) 为准，主要包括：

- 同步指令、倒计时锁定和锁定后不可修改。
- 按有效 SPD 结算，同速随机并记录事件。
- 敌方攻击意图、明确读条、反应窗口和独立回合打断冷却。
- 主动单体/群体保护、5 格承伤资源和延迟技能。
- 三职业六专精，详细职责和输出节奏以 `CONTENT_INDEX.md` 指向的专精文档为准。

不要在新的 Prompt 中重新复制完整技能表或旧四职业规则。


---


# 六、美术生成 AI Prompt 规范


## 6.1 当前美术基线


以下内容用于首轮 3D 资源生成和实机测试，不是最终冻结值：


- 中国元素东方幻想、WOW 式风格化 3D 体量、手绘材质层次、强轮廓和区域色彩。
- 已确认的混合基调：人物采用中国元素风格化 3D 角色语言；建筑和地形采用模块化、手绘材质、结构块面明确且经过性能优化的环境语言。
- 具有体积感、材质层次和强轮廓的非 Q 版、适度夸张 RPG 比例。
- 只使用中国元素：传统建筑、服饰、器物、山水、神话、纹样、文字和色彩语汇。
- 探索 Camera Profile：透视 `Camera3D`，水平对角线朝向约 45°，向下俯角首轮验证 35°～40°，FOV 首轮验证 32°～38°；不是数学等距或正交投影。
- 首轮不自由旋转但允许有限缩放；探索 Camera Rig 需要平滑跟随、前向留白、遮挡处理、地形高度适配和镜头防穿透。
- 战斗使用独立 Battle Camera Profile，继承斜俯视视觉语言但独立配置距离、目标点、FOV 和构图。
- 角色模型以统一世界单位和标准身高基准导入。
- 角色脚底接地、碰撞体和建筑空间比例必须一致。
- 探索角色使用八方向或连续方向的 Idle、Walk/Run；如果玩法区分 Walk 与 Run，必须分别验证。
- 战斗优先制作标准 Battle Camera Profile 下前方和后方可读的 Idle、Attack、Skill、Hit、Down/Death。
- 动作验证必须逐项覆盖待机、移动/跑步、攻击、技能、受击和倒地/死亡，并检查关键姿态、动画衔接、播放速度、循环方式、结束状态、脚底接地和遮挡关系。
- 模型根节点、骨骼、材质、碰撞、导航和统一导入比例。
- 角色材质细节必须与模块化环境的尺度、光照和手绘色块语言统一，不能回到照片级写实立绘。
- 建筑、地形和道具默认以建模友好的单体或模块化套件生成，清楚展示主体轮廓、底部接地、连接接口、碰撞和遮挡边界。


源模型和材质可以高于运行时规格制作，但美术生成必须分为“高模源 → GameReady/LOD validation → final”三层：先保留可回滚的高模源，再生成低成本的 `validation` 游戏副本，按动作验证矩阵逐项确认关键姿态、动画衔接、播放速度、循环方式、结束状态、根节点、脚底接地、比例、碰撞、导航和可读性；用户确认全部必需动作的验证结果后，才允许生成 `final` 最终资源。高模源、验证资源和最终资源必须使用不同的 manifest 或目录，不得混为同一批成果。

当前允许采用“高模源优先”策略：模型生成工具可以按约 `1m` 面的高质量档位生成源模型，实际 `faces`/`triangles` 必须由程序扫描并写入 manifest。Prompt 必须同时声明 `source_quality`、`source_triangle_target`、`runtime_budget`、`lod_profile`、`texture_budget`、源文件目录和 GameReady 输出目录。高模源只用于保留细节和后续转换，不能在 Prompt 或资源状态中被直接称为 final；程序必须创建独立副本，按资源类别降面、处理贴图并生成 LOD 后再进入 Godot validation。

任何工具生成 GLB 后，生成任务必须调用 Asset Processor 后处理门禁 `res://scripts/tools/asset_processor_batch_runner.gd`。只有门禁报告成功、源/目标统计完整、LOD/碰撞/贴图处理结果可追踪并通过 Godot 导入检查，才算完成一次资源生成任务；不支持的复杂资产必须保留 `review_required`/`blocked`，不能用原始 GLB 绕过流程。

环境资源如果属于 TASK_076 这类图片归档包，源文件目录固定使用 assets/source/environment/validation/<task_id>/source_1m_glb 或 source_glb，GameReady/LOD validation 输出固定使用同一 task_id 下的 game_ready_glb，扫描和转换报告放入 reports。Prompt 不得把树木或流水描述成必须保留的封闭 1M 实体；树木应说明树干/叶簇结构，流水应说明河床/水面材质/瀑布水幕结构。


## 6.2 必须提供的资源信息


每个美术请求至少说明：


- 内容 ID。
- 资源阶段：`validation`（简单验证）或 `final`（最终资源）。
- 资源类型：地图、建筑、角色、技能特效或 UI。
- 游戏用途：探索、战斗、交互或装饰。
- 目标摄像机和方向。
- 运行时目标比例和世界单位。
- 模型格式、场景层级、骨骼、材质和动画片段。
- 源模型目标面数、GameReady 运行时面数上限、LOD 档位、贴图尺寸和高模/运行时输出目录。
- 动作验证矩阵：每个动作的关键姿态、方向、FPS、是否循环、结束状态和脚底接地。
- 模型根节点、碰撞、导航、遮挡和材质要求。
- 参考素材或已接受的风格基准。
- 实机验证方式。

如果资源处于 `validation` 阶段，Prompt 必须优先保证轮廓、动作名称、方向、关键姿态、骨骼/动画片段、脚底接地、占地、碰撞和目标可读性，可以主动降低材质细节、颜色复杂度和特效数量。验证时必须同时进行“姿态检查”和“播放检查”，不能只确认模型文件能够导入。`final` 阶段的 Prompt 只能在全部必需动作通过实机检查并获得用户确认后使用。


## 6.3 正向关键词


根据资源类型选择：


```text
Playable 3D turn-based RPG game asset
Chinese-element fantasy, stylized volumetric 3D, hand-painted material language
fixed diagonal oblique perspective exploration camera
45-degree horizontal azimuth, 35-to-40-degree downward pitch validation range
32-to-38-degree perspective FOV validation range, not orthographic or mathematical isometric
consistent world scale and grounded feet
strong silhouette, volumetric forms and layered materials
stylized WOW-like East Asian Chinese fantasy character for character assets
empty hands, no weapons and no held props for base character validation assets
modular hand-painted optimized Chinese environment, clear structural masses
Godot compatible GLB/glTF or PackedScene
modular mesh, material, collision and occlusion ready
```


## 6.4 默认负面约束


除非设计文档明确要求，否则禁止：


- 西方城堡、欧洲骑士和现代建筑。
- 科幻机械、蒸汽朋克和现代 UI。
- 日本神社、鸟居、和风庭院、武士等强识别符号。
- 韩国、欧洲、现代或其他非中国文化符号；除非设计文档明确登记中国元素的原创幻想变体。
- 像素块状画风、照片级或影视级写实 3D 渲染、宣传海报和概念艺术。
- UI 文字、Logo、水印和版权角色。
- 失控的发光、金属化、黑紫高饱和风格。
- 改变角色身份、服装轮廓或脚底锚点的随机变体。
- 人物基础建模参考图中出现剑、刀、枪、弓、盾、法杖、暗器或其他手持武器。
- 人物双手被武器、道具、交叉姿势或复杂挂饰遮挡。
- 建筑、地形或道具被复杂场景、植被、雾气、前景装饰或其他模块遮挡。
- 极端透视、鱼眼、过度俯视、悬浮主体、无法闭合的底部、互相穿插的模块和无法单独建模的装饰堆叠。
- 过薄、过长、透明或脆弱的结构，以及密集到无法拆分的细小装饰。

## 6.5 单图单资产生产规则

从 `TASK_076` 开始，环境资源生成采用严格的“一项一图”规则：每张用于建模的图片只能包含一个独立可交付资产。房屋、树木、河流/岸边模块、桥梁和场景道具都必须分别生成，禁止把多个对象拼成一张资源板、九宫格或合集图。大地图总览图可以包含多个区域的地形、道路和水系，但只能登记为地图参考图，不能替代独立资产图。

单体资源 Prompt 必须同时声明：唯一主体、完整轮廓、清晰底部接地、简洁背景、建模友好的正面/侧面/背面或三分之四弱透视视角，以及“不要出现其他可建模物体”。建模参考图不得强制使用游戏俯视镜头；游戏可读性由导入后的目标 Camera Profile 单独验收。

## 6.6 用户请求“给我图片去生成模型”时的强制流程

当用户要求生成一张图片，并明确或隐含表示要把图片交给 Hunyuan3D、其他 Image-to-3D 工具或建模 AI 时，AI 不能只交付一张漂亮概念图。必须先判断资源用途，再生成建模友好参考图并同时提供后续处理说明。

在生成任何参考图之前，AI 必须先从 `data/world_editor/asset_generation_plan.json` 对应条目创建并保存该资产唯一的 `asset_request.json`。参考图 Prompt、Hunyuan 面数档、GLB 文件名和投放目录、Asset Processor `processing_profile`、LOD、材质/碰撞策略和验收镜头都必须从合同读取；合同的稳定 `asset_id` 是图片、GLB、处理器和最终 metadata 的配对键。合同缺失、asset_id 不匹配、语义/材质冲突或 Profile 不存在时必须 `blocked/review_required`，不得按文件名或自动分类猜测并继续。

### 6.6.1 先选择生产路线

| 路线 | 适用资源 | 参考图重点 | Hunyuan/源模型建议 | 后续处理 |
|---|---|---|---|---|
| 普通批量 GameReady 路线（默认） | 普通房屋、树木、石头、家具、灯具、箱子和重复地图道具 | 大块结构、强轮廓、少碎件、少薄片 | 当前 Hunyuan 四档中明确选择 `5万`；默认2K贴图 | Asset Processor、LOD、碰撞和 Godot validation |
| 重要高模母版路线 | 地标建筑、城门、宫殿、副本入口、重要雕像、首领或用户明确要求保留高精度的资产 | 完整造型和可烘焙细节，同时避免结构融化和遮挡 | 默认选择 `50万`；`100万`/`150万` 仅在已有专项重拓扑与烘焙计划时批准，必须标记为只读高模源 | 专用重拓扑/质量简化、高模到低模烘焙、LOD、性能门禁 |
| 专项结构路线 | 角色、植被、水体、透明/毛发/布料或可动机械 | 按专项规则拆件、姿态和连接关系 | 不得套用普通封闭单网格建筑流程 | 角色骨骼/动作、树干与叶簇、水面 Shader 等专项管线 |

AI 默认选择普通批量 GameReady 路线。只有资源承担近景地标、剧情焦点、首领或用户明确要求高模母版时，才选择重要高模路线。不能把“最高精度”当成所有资源的默认最佳选择。

### 6.6.2 参考图必须满足

> **2026-08-05 用户修订（图生3D 生成图美术要求最终版）**：以下为本节现行要求，旧表述（三分之四弱透视优先、允许特效氛围）已被取代。

- 一张图只包含一个可交付模型主体；不得生成九宫格、资产合集或带环境的宣传图。
- 主体完整、居中、无遮挡；不得被人物、树木、雾、地面装饰或强光遮住。
- **视角（角色/可绑定骨骼主体）**：完全正面、近似正交的弱透视构图，标准 T-Pose（双臂水平展开、双手/手指分开可见、双脚自然分开平稳接地）；静态物可用正面单体视角。不得只交三分之四图作为首图（三分之四仅作补充材质/轮廓参考）。
- 完整展示顶部、侧面、底座/脚底和接地边界；不得裁切屋檐、武器、四肢、台阶或底部。
- 强调结构大形和轮廓。普通瓦片、木纹、裂纹和细雕优先描述为 PBR/法线细节，不要求全部生成独立几何。
- **画风要求（WOW 风格，2026-08-05 修正定义）**：WOW = 风格化写实（Stylized Realism）——**接近真实成人比例（约 6.5-7 头身，不夸张）**、手绘贴图质感（布纹/皮革/金属磨损以美术化笔触表现）、明快饱和色彩、清晰强轮廓；非 Q 版、非照片写实；仅中国元素。不得使用"夸张英雄比例/粗壮四肢"等错误表述（那是战神/暗黑类风格，不是 WOW）。
- **建模友好硬门禁**：参考图本身使用均匀平光、简洁纯色/浅灰背景；**不得包含任何特效光效**（雷光、金光、灵光、粒子、环境光晕等）——特效只描述为模型上的静态纹饰，不画成光效；**不得出现突兀饰牌/挂饰**（胸前饰牌、腰间符囊等易被误解为牌子的元素）；无复杂背景、无强烈景深、无运动模糊、无文字/Logo/水印。
- Base Color 方向保持干净，避免把强烈环境阴影、AO 和高光永久画进颜色贴图。
- 建模参考视角与游戏固定斜俯视验收视角分离；参考图优先帮助生成完整模型，导入后再用项目 Camera Profile 验收。
- **提示词要求（2026-08-05 取消 150 字限制）**：不再限制提示词字数；提示词应充分描述角色背景/形象/材质细节（参考图生成用详细版提示词，如黄巾步卒含背景设定、体型、服饰层次、材质）。仍须：单主体名词精确、禁止组合词（如"刀盾"会被误解为刀+盾两件套）；造型描述与输出设置（文件名/目录/面数档/GLB+PBR）分离，后者不进提示词。

### 6.6.2.1 角色单体参考图姿态与视角硬门禁

- 角色、人形 NPC、敌人、怪物和其他可绑定骨骼的单体参考图，若只交付一张图用于 Image-to-3D，必须使用严格正面、近似正交的弱透视构图；不得只交三分之四图。
- 只要人物、人形 NPC、敌人或怪物需要配置骨骼动作/动画，姿态必须为标准 T-Pose：双臂水平展开、双手/手指分开可见、双脚自然分开并平稳接地。合同必须记录 `reference_pose=t_pose`、`rig_rest_pose=t_pose` 和 `action_model=true`。
- `light_a_pose` 仅适用于无动作静态模型，或任务合同明确登记的历史兼容例外；不得作为新动作模型默认姿态。历史任务若沿用 A-Pose，必须在任务文档中注明，不得把该例外复制到新任务。
- 头顶、脸、肩、双手、双脚和服装边界必须完整显示；不得裁切、交叉遮挡、抱臂、持物或让手贴住身体。若追加侧面/背面图，必须保持同一人物、同一姿态和同一资产 ID。
- 三分之四图只能作为补充材质/轮廓参考，不能替代角色首张正面 A/T-Pose 建模图。角色合同缺少正面视角或姿态字段时必须 `blocked/review_required`。
- 身高、肩宽和整体包围盒必须分开记录；不得把肩宽直接作为完整模型宽度并通过非等比缩放压扁模型。优先保留源模型宽深比例，比例异常时必须 `review_required`。

### 6.6.2.2 人物本体、服装与护甲参考图分流

生成角色或装备图片前必须先声明 `outfit_strategy`，不得把以下三种输入混为一类：

1. **第一版固定服装人物（当前默认）**：玩家、重要角色和普通 NPC 均使用标准 T-Pose 的完整穿衣人物，合同使用 `outfit_strategy=merged_fixed_outfit`。双手必须空置，武器/法器不得嵌入人物模型；非武器装备只改变数值。
2. **第一版独立武器/法器**：剑、刀、枪、盾、法器等使用孤立物体图，不出现人物、手臂或固定服装，并在后续挂到角色骨骼。
3. **未来模块化人物（当前禁用）**：基础内衣人体、独立软衣、身体区域替换和自由组合只有独立任务重新启用后才允许生成；当前不得创建服装部件合同或要求用户拆衣服。

完整穿衣人物图只有在 `merged_fixed_outfit` 合同下才能作为第一版人物建模输入；它不能登记为独立护甲。用户不负责手工删人体、拆网格、传递权重或制作显隐规则。

模块化装备 Prompt/合同还必须写明 `equipment_slot`、`covered_body_regions`、`body_visibility_policy`、`target_body_id`、`target_skeleton_id`、`skinning_required`、`export_body_mesh` 和 `wearable_mesh_only`。缺少这些字段时不得宣称装备已经可以穿戴。

### 6.6.3 交图时必须同时告诉用户

AI 每次交付这类参考图时，必须用非技术语言附带：

1. 这是普通批量路线、重要高模路线还是专项结构路线，以及选择原因。
2. 必须从当前 Hunyuan 的 `5万`、`50万`、`100万`、`150万` 四个面数选项中明确指定一个，不能只写范围或“中等/高精度”；同时说明贴图档和输出格式。
3. 建议输出 `GLB + PBR`；角色或专项资源按对应文档补充骨骼、动作或拆件要求。
4. 用户下载前的肉眼检查：旋转一周，检查背面、底部、破洞、黑点、漂浮碎片、融合部件、门/台阶或角色手脚完整性；关闭贴图后主体仍应结构成立。
5. 用户只需保存原始 GLB、参考图和生成设置截图，不需要手工降面、编辑 JSON 或制作 LOD。
6. 建议放置目录和文件名；AI/开发工具随后负责扫描、metadata、Asset Processor、LOD、碰撞、Godot 导入和报告。
7. 明确说明该模型目前是 `source`/`validation`，不能未经处理直接进入正式运行时。
8. 先列出已保存的 `asset_request.json` 路径，并说明本次图片使用的合同 `asset_id`、具体面数档、文件名和投放目录；没有合同不得生成或交付参考图。

### 6.6.3.1 AI 必须先交建模图

> **2026-08-05 用户修订（最终版）：3D 生成 = 直接文生3D + T-Pose 参考图辅助。** 用户直接文生3D（无图生3D 参考图环节），但文生3D 对姿态约束弱，须以 T-Pose 参考图辅助。开发 AI 交付：① 可执行 3D 生成提示词（≤150 字，单主体名词精确禁组合词如"刀盾"，含稳定 `asset_id`、模型规格/姿态/风格、面数档、输出 `GLB + PBR`、文件名 `TASK_###_<content_slug>.glb`、投放目录 `Assets_RAW/Source_GLB/<category>/`）；② 用 `imagegen` skill 生成建模友好 T-Pose 参考图（标准 T-Pose、简洁无特效、无突兀饰牌、纯色背景）存入 `Assets_RAW/Source_Images/<category>/TASK_###_<slug>_tpose_reference.png`（`<category>` 为 `character` 或 `env`）。用户按"参考图 + 提示词"生成 GLB 放入 `Assets_RAW/Source_GLB/<category>/`，输出须核对 T-Pose，不符重新生成。以下为图生3D 时代历史规则，保留用于追溯已验收任务（如 TASK_107）；新任务以本节修订为准。

当用户准备把图片转换为 3D 时，AI 必须先生成/提供并登记适合单体 Image-to-3D 的参考图，再请用户生成 GLB。以当前 TASK_107 为例，AI 交付的图片是 `Assets_RAW\Source_Images\character\fixed_outfit_player_a_bm38.png`，合同是 `data/asset_pipeline/contracts/TASK_107/art.validation.chapter01.fixed_outfit_player_a/asset_request.json`；用户只需使用 Hunyuan `5万`、输出 `GLB + PBR`，生成 `TASK_107_fixed_outfit_player_a.glb` 并放入 `Assets_RAW/Source_GLB/character/`。用户不得编辑 GLB、骨骼、动作、LOD、碰撞、JSON 或 Godot 节点，后续门禁由 AI/工具执行。

> 上述TASK_107路径为迁移前历史记录。TASK_132完成后，新任务必须将canonical参考图写入 `Assets_RAW/Source_Images/<category>/TASK_###_<content_slug>.<ext>`（定稿后移入 `<category>_done/`），要求用户将同basename GLB放入 `Assets_RAW/Source_GLB/<category>/TASK_###_<content_slug>.glb`（`<category>`：`character` / `env`，GLB 侧环境目录名为 `ENV`）。合同放入 `data/asset_pipeline/contracts/TASK_###/`，任何可变处理副本放入 `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`；不得再创建混合TASK源目录。

同一任务的多件独立武器/道具统一投放到 `Assets_RAW/Source_GLB/<category>/`；每件资产仍必须一图一合同、一文件名一稳定 ID，不能因为共用目录而合并建模图、合同或处理范围。

### 6.6.4 默认交接目录

TASK_132迁移完成后，用户交付的在线生成结果固定放入：

```text
Assets_RAW/Source_Images/<category>/TASK_###_<content_slug>.png
Assets_RAW/Source_Images/<category>/TASK_###_<content_slug>_settings.png   # 在线设置截图，可选
Assets_RAW/Source_GLB/<category>/TASK_###_<content_slug>.glb
data/asset_pipeline/contracts/TASK_###/<asset_id>/asset_request.json
```

`<category>` 按资产类别取 `character` 或 `env`（GLB 侧环境目录名为 `ENV`）；图片定稿不再迭代后移入 `Assets_RAW/Source_Images/<category>_done/`。

用户只负责放入文件。AI 不得要求用户手工改 GLB、JSON、碰撞、LOD 或 Godot 节点；后续自动处理仍必须遵守 Asset Processor 强制门禁。


---


# 七、地图生成 Prompt 模板


```text
Create a playable 3D RPG game map asset for Godot.

Content ID:
Map purpose:
Style: Chinese-element fantasy 3D village with stylized volumetric forms,
modular hand-painted optimized environment, non-chibi proportions,
strong silhouettes and layered materials.
Camera: perspective diagonal oblique Camera3D; about 45-degree horizontal azimuth,
35-to-40-degree downward pitch and 32-to-38-degree FOV validation range;
no free rotation in the first version, limited zoom allowed, not orthographic.
Runtime baseline: use a consistent world-unit scale;
standardize character model height, grounded feet and building-to-character ratio;
all values are subject to in-engine validation.

Environment:
Warm daylight, green valley, natural wood, stone, soil and water materials.

Gameplay requirements:
Clear walkable roads, open activity areas, NPC positions,
building entrances, battle approach space and readable exits.

Asset requirements:
Playable 3D game asset, modeling-friendly modular meshes and PackedScenes,
single asset or clearly separated modular kit, readable ground contact,
connection interfaces, collision/navigation-friendly layout,
occlusion-ready, no concept art unless explicitly requested,
no hidden structural parts, no logo, no watermark.
```


地图生成结果必须经过 Godot 场景导入、角色移动、碰撞和镜头检查，不能只凭单张图片确认比例。


---


# 八、角色生成 Prompt 模板


## 8.1 探索角色


```text
Create a playable 3D RPG character model and animation set.

Content ID:
Profession and role:
Appearance preset:
Outfit strategy: merged_fixed_outfit for all first-version characters;
weapons are separate and non-weapon equipment changes stats only.
Style: stylized WOW-like East Asian Chinese fantasy 3D character,
non-chibi RPG proportions, broad readable silhouette, simplified sculpted
facial planes, chunky layered cloth/light-armor masses and hand-painted
material blocks; unify the character with the modular hand-painted
optimized Chinese environment.
View: use modeling-friendly front/side/back or three-quarter references;
the imported model must read clearly under the exploration Camera Profile;
support eight-direction or continuous ground movement.
Animation: idle and walk/run clips.
Pose validation: idle weight and grounded feet; walk/run contact, support,
pass, ending pose and stable root/feet contact.
Requirements: consistent model scale, clean skeleton and materials,
Godot-compatible GLB/glTF or PackedScene, collision-ready,
no concept art, empty hands, no weapons, no held props,
one complete fixed-outfit character mesh suitable for rigging;
never require a nude body, keep both hands empty, and embed no weapon.
Runtime target: standardize world-unit height and validate
in the Godot 3D village scene.
```


## 8.2 战斗角色


```text
Create a playable 3D RPG battle character model and animation set.

Content ID:
Profession and role:
Style: match the accepted hybrid style baseline: stylized WOW-like East Asian
Chinese fantasy 3D character plus modular hand-painted optimized Chinese
environment; do not use non-Chinese cultural motifs or chibi proportions.
View: modeling-friendly character references plus validation under the independent
fixed oblique Battle Camera Profile, with front/back readability.
Animation: idle, attack, skill, hit, down/death clips.
Action validation: attack anticipation/contact/recovery; skill
preparation/release/recovery; hit recoil; down/death landing and grounded pose.
Requirements: readable silhouette, grounded root and feet,
consistent model scale, Godot compatible, collision/occlusion ready,
clear action silhouette, no long cinematic effect, empty hands and no
weapons or held props by default; weapons must be separate assets and only
appear when explicitly requested.
```


探索八方向和战斗固定方向可以共享角色身份、材质和比例基准，但不要求使用完全相同的动作帧。


---


# 九、内容生成 AI 规范


AI 创建角色、技能、敌人、地图、NPC、装备或任务前必须：


- 检查 `GAME_CONTENT_DATABASE.md` 是否已经存在同类内容。
- 分配唯一 ID。
- 标记 `debug`、`prototype`、`confirmed`、`planned` 或 `deprecated` 状态。
- 指明内容服务的玩家体验和系统用途。
- 指明对应的设计、数值、美术和架构来源。
- 判断内容属于主文档还是单体文档；单个角色、种族、职业、专精、副本和地图必须写入对应单体文档。
- 主文档只补充范围、脉络和链接，不复制新建单体文档的完整背景。
- 不把剧情示例、临时名称或模型随机生成内容当作正式设定。


首轮不主动生成未确认的剧情、装备、掉落、宠物、Boss 和复杂任务链。


---


# 十、系统设计 AI 规范


设计系统时至少回答：


1. 为什么需要：玩家价值是什么。
2. 当前范围：是否属于首轮一个村庄和五人战斗闭环。
3. 如何使用：玩家流程和输入是什么。
4. 如何实现：模块、数据和场景边界是什么。
5. 如何测试：如何证明规则和体验成立。
6. 如何扩展：未来联网或内容扩展时哪些边界可以替换。
7. 哪些内容尚未确定：不能用假设掩盖设计空白。

如果系统设计会改变某个单体内容，先更新单体文档；如果只是共同规则，则更新专项文档并让单体文档引用它。不要把同一规则分别复制到产品总览、章节总览和每个单体文档中。


---


# 十一、实机验证闭环


美术和玩法提示词产生的结果必须遵循以下两阶段闭环：


```text
生成高模源资源
  ↓
执行 Asset Processor 生成后处理门禁（生成 GameReady/LOD validation 副本并写入统计报告）
  ↓
导入 Godot
  ↓
分别在目标窗口的 Exploration Camera Profile 或 Battle Camera Profile 原型场景运行
  ↓
逐项检查 Idle、Walk/Run、Attack、Skill、Hit、Down/Death 的关键姿态、动画衔接、播放速度、循环方式和结束状态
  ↓
检查移动、模型接地、碰撞、导航、遮挡、镜头、比例和可读性
  ↓
记录问题、世界单位比例和实机画面
  ↓
调整 validation 资源或 ART_GUIDE
  ↓
再次验证
  ↓
用户确认验证结果
  ↓
生成 final 最终资源
  ↓
导入 Godot 并进行最终实机复核
```

用户未确认前，不得跳过 `validation` 阶段直接批量生成 `final` 资源；如果验证未通过，只生成新的验证变体，不生成最终资源。


重点检查：


- 人物在道路和建筑前的可读性。
- 人物与建筑的相对比例是否自然。
- 角色脚底是否贴地、碰撞是否匹配。
- 每个必需动作的关键姿态是否清楚，动作过渡、速度、循环和结束状态是否自然。
- 前景遮挡和建筑层级是否影响探索。
- 战斗角色、目标、技能效果和 UI 是否清楚。
- 画风在地图、角色、战斗和界面之间是否统一。


如果实机结果与生成基线不一致，应记录为测试结论，再更新 `ART_GUIDE.md` 和相关资源合同；不能只对单个资源进行无记录的随意缩放。


---


# 十二、AI 交接规范


角色之间交接任务必须包含：


```text
任务目标：
背景：
当前状态：
已确认规则：
未决问题：
涉及模块：
输入文件：
输出文件：
测试方式：
验收标准：
风险：
```


交接内容必须说明哪些信息来自文档，哪些是临时假设，哪些需要用户确认。


---


# 十三、冲突和版本规则


如果发现设计、技术、美术或数据冲突：


1. 说明冲突双方和来源。
2. 说明对当前项目的影响。
3. 暂停扩展冲突部分。
4. 请求用户确认或更新权威文档。


AI 不得为了让 Prompt 看起来完整而自行决定未决内容。


每次重要提示词规则变化都要记录版本、日期、修改内容和受影响的资源类型。


---


# 十四、禁止 AI 行为


禁止：


1. 不了解项目上下文就直接设计或生成。
2. 把旧版示例当成已确认设定。
3. 创建没有 ID 的正式内容。
4. 生成无法导入 Godot 或无法在实机验证的资源。
5. 只追求图片漂亮而忽略角色比例、碰撞和可读性。
6. 未经确认推翻已有系统或大规模重构。
7. 为未来联网提前编写没有需求的网络代码。
8. 用单张图片结果替代实际游戏内测试。
9. 未完成简单验证或未获得用户确认就批量生成最终美术资源。
10. 只检查模型或动画文件是否存在，却不检查游戏内动作姿态、播放过渡和状态切换。


---


# 十五、最终目标


所有 AI 工作的最终目标不是单独生成代码、图片或文档，而是共同完成一个稳定、可玩、可测试、可持续扩展的中国元素东方幻想 3D RPG：固定对角线斜俯视探索、五人同步指令回合制核心，以及风格化 3D 画面、职业职责、任务、副本、装备和长期成长结构。


END
