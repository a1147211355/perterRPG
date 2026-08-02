# AI PROMPT STANDARD DOCUMENT

AI 协作提示词规范

版本：
v1.8（主文档/单体文档分层；A 人物 + C 建筑/地形混合基调）

状态：
协作与资源生成基线，已同步用户确认的混合美术基调、人物空手约束和建筑/地形/道具建模优先约束；动作、比例、碰撞、遮挡和模块化资源仍需实机验证

说明：
本文件统一项目中 Codex、OpenCode、设计 AI、美术生成 AI 和测试 AI 的工作上下文与输出要求。提示词中的视角、比例和画风属于当前首轮测试基线，不等于最终美术定稿。所有 AI 必须遵守 `docs/README.md` 和 `CONTENT_DOCUMENTATION_STANDARD.md` 的主文档/单体文档分层，不能用 Prompt 复制一套独立设定。


---


# 一、工作目标


所有 AI 工作都必须服务于一个长期维护、逐步扩展的 3D + 固定45°摄像机 + WOW 风格纯中国元素东方回合制 RPG。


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
- 固定约 45° 摄像机、比例、模型根节点和动画片段。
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


- WOW 风格的 3D 东方幻想、中国传统村镇方向。
- 已确认的混合基调：人物采用 A 方案的东方 WOW 风格 3D 角色语言；建筑和地形采用 C 方案的模块化手绘低多边形体块语言。
- 具有体积感、材质层次和强轮廓的非 Q 版模型比例。
- 只使用中国元素：传统建筑、服饰、器物、山水、神话、纹样、文字和色彩语汇。
- `fixed 45-degree oblique Camera3D`，不要求严格数学等距。
- 角色模型以统一世界单位和标准身高基准导入。
- 角色脚底接地、碰撞体和建筑空间比例必须一致。
- 探索角色使用八方向或连续方向的 Idle、Walk/Run；如果玩法区分 Walk 与 Run，必须分别验证。
- 战斗优先制作固定 45° 镜头下的前方和后方 Idle、Attack、Skill、Hit、Down/Death。
- 动作验证必须逐项覆盖待机、移动/跑步、攻击、技能、受击和倒地/死亡，并检查关键姿态、动画衔接、播放速度、循环方式、结束状态、脚底接地和遮挡关系。
- 模型根节点、骨骼、材质、碰撞、导航和统一导入比例。
- 角色材质细节必须与模块化环境的尺度、光照和手绘色块语言统一，不能回到照片级写实立绘。
- 建筑、地形和道具默认以建模友好的单体或模块化套件生成，清楚展示主体轮廓、底部接地、连接接口、碰撞和遮挡边界。


源模型和材质可以高于运行时规格制作，但美术生成必须分为两个阶段：先生成低成本的 `validation` 简单验证资源，按动作验证矩阵逐项确认关键姿态、动画衔接、播放速度、循环方式、结束状态、根节点、脚底接地、比例、碰撞、导航和可读性；用户确认全部必需动作的验证结果后，才允许生成 `final` 最终资源。验证资源和最终资源必须使用不同的 manifest 或目录，不得混为同一批成果。


## 6.2 必须提供的资源信息


每个美术请求至少说明：


- 内容 ID。
- 资源阶段：`validation`（简单验证）或 `final`（最终资源）。
- 资源类型：地图、建筑、角色、技能特效或 UI。
- 游戏用途：探索、战斗、交互或装饰。
- 目标摄像机和方向。
- 运行时目标比例和世界单位。
- 模型格式、场景层级、骨骼、材质和动画片段。
- 动作验证矩阵：每个动作的关键姿态、方向、FPS、是否循环、结束状态和脚底接地。
- 模型根节点、碰撞、导航、遮挡和材质要求。
- 参考素材或已接受的风格基准。
- 实机验证方式。

如果资源处于 `validation` 阶段，Prompt 必须优先保证轮廓、动作名称、方向、关键姿态、骨骼/动画片段、脚底接地、占地、碰撞和目标可读性，可以主动降低材质细节、颜色复杂度和特效数量。验证时必须同时进行“姿态检查”和“播放检查”，不能只确认模型文件能够导入。`final` 阶段的 Prompt 只能在全部必需动作通过实机检查并获得用户确认后使用。


## 6.3 正向关键词


根据资源类型选择：


```text
Playable 3D RPG Game Asset
WOW-style Chinese-element fantasy 3D, non-chibi proportions
fixed 45-degree oblique Camera3D
consistent world scale and grounded feet
strong silhouette, volumetric forms and layered materials
stylized WOW-like East Asian Chinese fantasy character for character assets
empty hands, no weapons and no held props for base character validation assets
modular hand-painted low-poly Chinese environment for building and terrain assets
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


---


# 七、地图生成 Prompt 模板


```text
Create a playable 3D RPG game map asset for Godot.

Content ID:
Map purpose:
Style: WOW-style Chinese-element fantasy 3D village,
modular hand-painted low-poly environment, non-chibi proportions,
strong silhouettes and layered materials.
Camera: fixed 45-degree oblique Camera3D, no free camera rotation.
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
Style: stylized WOW-like East Asian Chinese fantasy 3D character,
non-chibi RPG proportions, broad readable silhouette, simplified sculpted
facial planes, chunky layered cloth/light-armor masses and hand-painted
material blocks; unify the character with the modular hand-painted
low-poly Chinese environment.
View: model must read clearly under a fixed 45-degree Camera3D;
support eight-direction or continuous ground movement.
Animation: idle and walk/run clips.
Pose validation: idle weight and grounded feet; walk/run contact, support,
pass, ending pose and stable root/feet contact.
Requirements: consistent model scale, clean skeleton and materials,
Godot-compatible GLB/glTF or PackedScene, collision-ready,
no concept art, empty hands, no weapons, no held props,
separate and readable body/clothing parts for modeling and rigging.
Runtime target: standardize world-unit height and validate
in the Godot 3D village scene.
```


## 8.2 战斗角色


```text
Create a playable 3D RPG battle character model and animation set.

Content ID:
Profession and role:
Style: match the accepted hybrid style baseline: stylized WOW-like East Asian
Chinese fantasy 3D character plus modular hand-painted low-poly Chinese
environment; do not use non-Chinese cultural motifs or chibi proportions.
View: fixed 45-degree Camera3D battle presentation, front/back readability.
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
生成 validation 简单验证资源
  ↓
导入 Godot
  ↓
在目标窗口和固定 45° Camera3D 原型场景运行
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


所有 AI 工作的最终目标不是单独生成代码、图片或文档，而是共同完成一个稳定、可玩、可测试、可持续扩展的 3D WOW 风格、固定约 45° 摄像机、仅使用中国元素的东方五人组队回合制 RPG。


END
