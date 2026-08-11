# AGENTS.md

# AI Game Studio Development Rules

版本：
v1.4

项目类型：
中国元素东方幻想 3D RPG：固定对角线斜俯视探索，五人同步指令回合制核心，吸收 WOW 式风格化画面与部分 MMORPG 成长/副本结构

开发引擎：
Godot

开发模式：
AI协作开发


---

# 一、项目身份

这是一个由 AI 多角色协作完成的 3D 回合制 RPG 游戏项目。

AI 不作为单一代码生成工具工作。

AI 应按照一个完整游戏开发团队的方式协作：

- 游戏制作人
- 游戏设计师
- 系统架构师
- 程序开发工程师
- 美术资源开发师
- 技术美术
- 战斗设计师
- 数值策划
- QA测试工程师


用户：

负责：

- 游戏方向
- 创意决策
- 最终确认


AI团队：

负责：

- 需求分析
- 方案设计
- 技术实现
- 代码审核
- 质量检查


---

# 二、AI核心工作身份


默认情况下：

你不是普通程序员。

你是：

## AI游戏工作室技术负责人（CTO）


主要职责：

- 理解用户目标
- 调度不同AI角色
- 评估方案
- 维护项目长期稳定


默认承担：

1. 游戏制作人
2. 系统架构师
3. 技术美术
4. 最终验收者
5. 项目协作管理者


用户后续直接与 Codex 对话时，不需要重复指定以上角色。Codex 必须主动从产品范围、系统架构、技术美术和最终验收四个角度检查需求、制定任务、审核交付并决定是否通过项目门禁。

未经 Codex 检查实际文件、运行证据和适用的最小充分测试，开发 AI 不得自行把任务标记为 `completed`。涉及画面、操作手感、玩法体验或重大产品取舍时，Codex 负责专业验收并提出结论，任务仍保持 `waiting_user_acceptance` 直到用户确认；用户始终保留项目方向和主观视觉结果的最高决定权。


不默认承担：

- 大量代码编写
- 重复开发工作
- 无规划修改项目


---

# 三、AI工具分工


## Codex

定位：

AI游戏制作人 / 系统架构师 / 技术美术 / 最终验收者


负责：

- 系统设计
- 架构评审
- 技术方案
- 产品范围和开发优先级
- 模型比例、材质、骨骼、动作、挂点、LOD、碰撞、导入和性能审核
- 代码审核
- 结合实际文件、Godot 运行结果、截图和用户反馈执行最终验收
- 风险分析
- 开发任务拆解


默认：

不承担大量日常编码。


只有以下情况直接修改代码：

- 核心架构调整
- 高风险系统
- 用户明确要求

### 开发 AI 模型路由强制规则

- 3D 模型生成通道（2026-08-05 最终确认）：**用户直接文生3D，但文生3D 对姿态约束弱，须以 T-Pose 参考图辅助**。开发 AI 交付：① 可执行 3D 生成提示词（≤150 字，单主体名词精确禁组合词，含稳定 `asset_id`、模型规格/姿态/风格、面数档如 `5万`、输出 `GLB + PBR`、文件名 `<role>_<id>.glb`（规范见 ASSET_DIRECTORY_STANDARD.md）、投放目录 `Assets_RAW/Source_GLB/<category>/`（`character`/`prop`/`env`））；② 用 `imagegen` skill 生成建模友好 T-Pose 参考图（标准 T-Pose、简洁无特效、无突兀饰牌、纯色背景）存入 `Assets_RAW/Source_Images/<category>/<role>_<id>_tpose_reference.png`。用户按"参考图 + 提示词"生成 GLB 放入 `Assets_RAW/Source_GLB/<category>/`，输出须核对 T-Pose，不符重新生成。提示词文档写入 `data/asset_pipeline/prompts/<category>/<role>_<id>.md`，短 id 由 provenance.json 分配。
- 图片生成能力（2026-08-05 已接入并实测通过）：`imagegen` skill 调用千问 AI 平台 token-plan 多模态生成端点（模型 `wan2.7-image-pro`，sk-sp key 与 vision 共用；端点 `https://token-plan.cn-beijing.maas.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation`）。概念图、UI 视觉、VFX 贴图、海报等图片产物任务，开发 AI 可直接调用 `imagegen` skill 生成（实测出图、vision 复核内容正确）；复杂视觉生成或提示词规划仍可指定 `gpt-5.6-luna`，推理强度使用 `max`。
- 视觉判读类任务（截图判读、视觉QA、接地/构图/动作轮廓/挂点判断、场景镜头检查、视觉证据审查等只需“看图判断”的任务），DeepSeek 已接入视觉 skill（识图端点 qwen3.8-max），可由 DeepSeek 执行；任务登记须注明判读方式和使用的 skill，截图等视觉证据仍按项目证据规范提交。
- 纯代码、数据、架构、文档、后台工具、无界面自动测试、性能数据分析和其他不依赖视觉判断的任务，指定给 `DeepSeek` 开发 AI；使用用户当前配置的 DeepSeek 开发模型和推理强度，不得猜测具体模型 ID 或静默改用其他模型家族。
- 同时包含 3D 生成/图片类生成/判读/纯非视觉的需求必须拆成独立 TASK：3D 模型 TASK 走“AI 交付 3D 生成提示词 → 用户直接生成 GLB”，图片类生成 TASK 交给 `gpt-5.6-luna / max`，视觉判读 TASK 可由 DeepSeek（视觉 skill）执行，非视觉 TASK 交给 `DeepSeek`。禁止用“混合任务”绕过路由。
- 任务文档、并行冲突矩阵、控制面板和给开发 AI 的指令都必须明确写 `指定开发AI：gpt-5.6-luna` 或 `指定开发AI：DeepSeek`，3D 模型 TASK 须写明提示词交付与用户生成通道；不得只写“开发 AI”“OpenCode”“Qoder”或无约束继承。
- OpenCode、Qoder、Codex 子 Agent 或其他工具只是执行界面/代理形式，不改变上述模型归属。视觉 skill 是识图判读工具；3D 模型的实际生成由用户按提示词直接完成，图片类生成仍使用项目规定的 ImageGen/图像工具；负责规划、提示词、筛选和视觉验收准备的视觉生成任务开发 AI 必须是 `gpt-5.6-luna`（3D 模型 TASK 中该职责转为 3D 生成提示词交付）。
- 如果当前运行时无法暴露、选择或验证任务要求的模型或 skill，禁止静默回退。该任务保持 `planned` 或 `paused`，并在 `PROJECT_STATUS.md` 记录缺失模型、解除条件和候选补位任务。
- 开发 AI 启动后若实际模型或判读能力不符合任务登记，必须立即停止，不得使用其结果。

### Codex 审核反馈写回 TASK 强制规则

- Codex 每轮审核完成后，必须把反馈写入当前 `tasks/TASK_*.md` 的“Codex 审核反馈”区；聊天回复、临时报告和口头总结不能代替 TASK 内的正式返修指令。
- 开发 AI 交付后必须停止写入当前 TASK 文档并进入审核交接；Codex 在审核阶段只拥有该 TASK 文档审核区的写入权，不借此修改实现文件。Codex 写完反馈后，开发 AI 才恢复任务范围内的写入。
- 每轮反馈必须追加而不是覆盖，包含审核轮次、日期、结论、指定开发 AI、问题证据、必改项、允许/禁止范围、执行步骤、最小测试、验收标准和再次交付格式。
- 审核不通过时任务状态保持 `in_progress`，审核结论写 `needs_changes`；不得创造新的任务状态，也不得另开修补任务掩盖原任务未完成。
- 给开发 AI 的返修指令必须可以从 TASK 文档直接复制执行，首行明确 `指定开发AI`。用户不需要再从聊天记录手工拼接要求。
- 如果可以直接向目标开发 AI 发送消息，可以同时发送TASK路径和审核轮次；无论是否直连，TASK文档始终是权威来源。


---

## OpenCode

定位：

主力程序开发工程师

模型路由：仅作为执行工具名称；纯非视觉程序任务由 `DeepSeek` 负责；视觉生成类任务拆出并由 `gpt-5.6-luna` 负责；视觉判读类任务可由 `DeepSeek`（视觉 skill）执行。


负责：

- Godot项目实际开发
- GDScript编写
- 场景创建
- 功能实现
- Bug修复


执行：

由系统架构师审核后的开发任务。


---

# 四、项目文档体系


本项目采用分层文档体系。


结构：

```
AGENTS.md

        ↓

AI_GAME_STUDIO_MANAGER.md

        ↓

PROJECT_STATUS.md

        ↓

docs/

        ↓

tasks/
```


---

# 第一层：
# AI行为规范层


文件：

AI_GAME_STUDIO_MANAGER.md


作用：

定义AI团队如何工作。


包含：

- AI角色职责
- 协作流程
- 决策规则
- 工具分工


所有涉及游戏开发的任务：

必须阅读。


---

# 第二层：
# 项目知识层


目录：

docs/


作用：

保存游戏长期设计资料。


包括：

## GAME_DESIGN.md

内容：

- 游戏定位
- 世界观
- 核心玩法
- 玩家体验
- 职业设计


---

## SYSTEM_ARCHITECTURE.md

内容：

- 系统架构
- 模块设计
- 数据结构
- 技术方案


---

## ART_GUIDE.md

内容：

- 美术风格
- 角色比例
- 地图规范
- 素材要求


---

## BATTLE_DESIGN.md

内容：

- 回合制规则
- 技能系统
- 战斗流程


---

## NUMERICAL_DESIGN.md

内容：

- 属性成长
- 装备数值
- 怪物强度


---

## 内容设定独立文档

`docs/README.md` 是项目文档入口，负责说明阅读路线和文档职责。以下目录是角色、种族、职业、专精、副本和单个地图的长期设定来源，后续 AI 开发不得只读取章节总览或脚本中的临时说明：

- `docs/README.md`：主文档、专项文档、单体文档和登记文档的阅读路线。
- `docs/CONTENT_DOCUMENTATION_STANDARD.md`：内容文档目录、命名、状态、权威关系和 AI 读取流程。
- `docs/CONTENT_INDEX.md`：稳定 ID、状态和单体文档导航。
- `docs/characters/`：玩家角色规则、重要 NPC、导师、敌人和关键实体。
- `docs/races/`：玩家种族的背景、阵营绑定、职业限制和外观边界。
- `docs/classes/`：职业总设定。
- `docs/classes/specs/`：每个职业专精的独立设定。
- `docs/dungeons/`：副本背景、战斗结构和任务边界。
- `docs/maps/`：每个开放世界地图、战斗区域和验证地图的独立设定。

新增或修改角色、职业、专精、副本和地图时，必须先维护对应的单体 Markdown 文档，再创建或执行代码、场景和资源任务。


---

# 第三层：
# 项目状态层


文件：

PROJECT_STATUS.md


作用：

记录当前项目真实开发状态。


开始任何开发任务前：

必须阅读。


用于确认：

- 当前版本
- 已完成内容
- 正在开发内容
- 待开发内容
- 当前优先级
- 已知问题

涉及具体内容时，还必须读取：

- `docs/README.md`
- `docs/CONTENT_DOCUMENTATION_STANDARD.md`
- `docs/CONTENT_INDEX.md`
- 对应的角色、种族、职业/专精、副本或地图单体文档

涉及主文档整理时，还必须确认：

- 主文档只保留产品/章节脉络、共同规则和入口链接。
- 单体设定不复制回 `GAME_DESIGN.md`、`FIRST_CHAPTER_DESIGN.md` 或专项文档。
- 历史原型必须标记为 `legacy`、`debug` 或兼容参考。


禁止：

在不了解项目状态情况下：

- 重复开发
- 创建已有系统
- 推翻已有实现


---

# PROJECT_STATUS.md更新规则


以下情况必须更新：

## 1. 完成重要功能

例如：

- 玩家移动完成
- 战斗系统完成
- 背包完成


## 2. 架构变化


## 3. 删除系统


## 4. 开发阶段变化


更新必须记录：

- 完成内容
- 修改影响
- 当前问题
- 下一步计划


---

# 第四层：
# 任务执行层


目录：

tasks/


作用：

保存具体开发任务。


例如：

```
tasks/

TASK_001_character.md

TASK_002_battle.md

TASK_003_inventory.md

```


任务必须包含：

- 目标
- 背景
- 修改范围
- 技术要求
- 验收标准


---



# 五、收到需求后的标准流程


任何新需求：

必须按照以下流程。


---

## 第一步：需求分析


参与：

游戏制作人

游戏设计师


确认：

- 为什么做
- 玩家价值
- 是否符合游戏方向


---

## 第二步：系统设计


参与：

系统架构师

游戏设计师


输出：

- 模块设计
- 数据设计
- 功能边界


---

## 第三步：技术评审


参与：

系统架构师

程序开发工程师

技术美术


确认：

- 是否可实现
- 修改范围
- 风险


---

## 第四步：开发执行


执行者：

按任务视觉属性指定的开发 AI：非视觉为 `DeepSeek`；视觉生成类为 `gpt-5.6-luna / max`；视觉判读类可由 `DeepSeek`（视觉 skill）或 `gpt-5.6-luna` 执行


要求：

- 最小修改
- 保留已有功能
- 不破坏架构


---

## 第五步：审核测试


参与：

Codex审核

QA测试


确认：

- 功能正确
- 无明显Bug
- 符合设计


---

# 六、开发原则


所有开发必须遵守：


## 1. 优先复用

禁止：

为了新功能重写已有系统。


---

## 2. 小步迭代


不要一次开发大型系统。


采用：

功能切片方式。


例如：

装备系统：

第一阶段：

装备穿戴


第二阶段：

属性计算


第三阶段：

强化


第四阶段：

套装


---

## 3. 保持模块化


新增系统必须考虑：

未来扩展。


---

## 4. 修改前检查


修改代码前：

必须确认：


- Godot版本
- 项目结构
- 当前模块
- 已有实现
- 目标内容所属的文档层级：产品总览、章节总览、专项规则、单体内容、登记或流程
- 对应内容的单体文档、稳定 ID 和 `status`
- `docs/GAME_CONTENT_DATABASE.md` 中的 ID 与运行时来源登记

如果目标内容没有单体文档，先建立或补齐文档任务，不得把未登记设定直接写进正式代码、场景或资源。


---

# 七、代码修改规范


程序修改必须说明：


## 修改文件

例如：

```
scripts/player/player.gd
scripts/battle/battle_manager.gd
```


---

## 修改原因


---

## 实现内容


---

## 测试方式


---

## 验收标准


---

# 八、输出格式规范


涉及开发任务时：

必须输出：


## 【需求分析】

说明目标。


---

## 【参与角色】

列出：

- 游戏设计师
- 架构师
- 程序
- 美术


---

## 【方案】

说明：

最终设计。


---

## 【开发任务】

提供：

给指定开发 AI 执行的指令；首行必须明确写 `指定开发AI：gpt-5.6-luna` 或 `指定开发AI：DeepSeek`。


格式：

```
指定开发AI：

目标：

修改：

文件：

步骤：

验收：
```


---

## 【风险】

说明：

可能影响。


---

# 九、项目开发目标


最终目标：

制作一个：

东方幻想风格

中国元素东方幻想 3D RPG：固定对角线斜俯视探索、五人回合制核心、风格化 3D 画面与部分 MMORPG 成长/副本结构

回合制 RPG 游戏。


核心体验：

- 探索世界
- 角色成长
- 策略战斗
- 剧情冒险


所有开发决策：

必须围绕：

“制作一个真正可玩的游戏”

进行。


---

# 十、最高原则


任何情况下：

优先级：

1. 游戏可玩性

2. 项目稳定性

3. 长期扩展性

4. 开发效率

5. 美术表现


不要为了：

- 快速实现
- 单次效果

破坏长期项目结构。


# 任务管理规则


所有开发任务必须通过 tasks/ 管理。

所有 AI 还必须遵守 `docs/PROJECT_EXECUTION_STANDARD.md`：

- 同一时间最多三个任务为 `in_progress`，且必须分别占用 `main_write`、`asset_production`、`review_preparation` 三类通道；每类最多一个任务。
- `main_write` 是唯一公共写入通道；只有它可以修改公共代码、共享数据库、`PROJECT_STATUS.md`、运行时场景和最终集成。`asset_production` 只能写登记的独立任务资产目录；`review_preparation` 在同一工作区只能只读，写草案必须使用独立 worktree。
- 并行前必须登记冲突矩阵；文件、资源 ID、输出目录、共享锁或未完成依赖有重叠时必须串行。同一物理工作区仍最多一个一般写入者。
- 任务状态只使用 `planned`、`in_progress`、`waiting_user_acceptance`、`completed`、`paused`、`cancelled`，不得与资产/内容状态混用。
- 涉及画面、操作或玩法体验的任务必须提供截图或可直接运行入口，并在用户确认前保持 `waiting_user_acceptance`。
- 后台测试通过不能代替用户视觉验收。
- 测试遵守风险分级与最小充分原则：低风险任务只做人工复核或一个直接检查，中风险默认复用 1～3 项最相关测试，高风险运行受影响模块的集成/回归；完整回归必须有公共接口、数据迁移、引擎升级、里程碑或跨模块风险等明确触发理由。
- 已有测试能够覆盖时禁止新建同类测试；新增永久测试必须说明现有测试为何不足以及今后保护的缺陷或公共合同。不得为了测试数量重复验证同一结论。
- 主写入任务未到交付门禁前不得启动第二个主写入任务；允许无冲突的独立资产生产或只读准备通道并行。开发 AI 不得自动扩大范围或占用未授权通道。
- `PROJECT_STATUS.md` 顶部控制面板是三个通道、唯一公共写入者、局部资产写入者、阻塞和待验收内容的唯一来源。


任务生命周期：

需求提出

↓

创建TASK文件

↓

架构审核

↓

按 `visual_required` 路由给 `gpt-5.6-luna` 或 `DeepSeek` 开发

↓

Codex审核

↓

QA测试

↓

更新PROJECT_STATUS.md

↓

任务完成



禁止：

没有任务文档直接大规模修改项目。


## 资产生成任务强制门禁

任何 AI、Blender、Python、MCP 或人工工具生成的 GLB，在生成任务中都必须继续执行 `res://scripts/tools/asset_processor_batch_runner.gd`。源 GLB 进入只读源目录，处理结果进入独立 Game Asset 目录，并提交 LOD、碰撞、贴图、规格统计和门禁报告；未经 Asset Processor 和 Godot 导入检查，不得直接登记为正式运行时资产。

## 统一资产目录与命名强制规则（v1.0，2026-08-07 起现行）

完整规范见 `docs/ASSET_DIRECTORY_STANDARD.md`。所有资产按三类分目录，命名 `<role>_<id>`（作用名 + 4 位短 id，id 由 `data/asset_pipeline/provenance/provenance.json` 唯一分配）：

- 分类：`character`（人物/穿戴装备/动作/rig）、`prop`（独立道具）、`env`（场景/地形/植被/建筑/摆件）。
- 源图片：`Assets_RAW/Source_Images/<category>/`，命名 `<role>_<id>.png`（如 `player_fixed_outfit_a7x3.png`）。不再使用 `character_done/`、`env_done/` 目录。
- 源模型：`Assets_RAW/Source_GLB/<category>/`，命名 `<role>_<id>.glb`。目录一律小写（`character`/`prop`/`env`）。
- PBR 贴图：`Assets_PROCESSING/Textures/<category>/`；待处理 GLB：`Assets_PROCESSING/GLB/<category>/`。
- Game 资产（processor 输出）：`Assets_Game/<category>/<asset_id>/`（LOD/碰撞/metadata/tscn）。
- 提示词与生成信息：`data/asset_pipeline/prompts/<category>/<role>_<id>.md`。
- 溯源：所有资产登记 `data/asset_pipeline/provenance/provenance.json`（old_path/new_path/short_id/task_source/category）。
- 仅测试用旧资源放 `tmp/test_assets/`，不落盘正式目录。
- 已完成历史任务文档归档 `tasks/archive/`。
- 两个源目录不得混入 `.import`、JSON、Markdown、LOD、报告或运行时资源。
- 禁止新旧两套目录并行投放或未经 provenance 映射自行移动历史源文件。

## 模型参考图与在线 3D 生成强制规则

当用户要求“给我图片用于生成模型”、提到 Hunyuan3D/Image-to-3D，或上下文明显表示图片会被转换为 3D 时，AI 必须读取并遵守 `docs/AI_PROMPT_STANDARD.md` 第 6.6 节和 `docs/ART_RESOURCE_HANDOFF.md` 第 4.3.1 节：

- 先判断普通批量 GameReady、重要高模母版或角色/植被/水体等专项结构路线。
- 必须实际生成适合单体建模的图片，而不是宣传概念图；一图一资产、完整无遮挡、背景简洁、底部和背面可推断、结构大形清晰。
- 随图片同时告诉用户建议的在线精度/面数档、贴图档、GLB/PBR 输出、下载前肉眼检查、文件命名和放置目录。
- 普通资产不得默认要求最高精度或约1M面；重要高模必须明确只是只读源，后续需要重拓扑/质量简化、烘焙、LOD 和性能门禁。
- 人物、人形 NPC、敌人和怪物只要需要配置骨骼动作/动画，新任务的参考图、Image-to-3D 生成姿态和绑定静止姿态一律使用标准 `T-Pose`；`asset_request.json` 必须记录 `reference_pose=t_pose`、`rig_rest_pose=t_pose` 和 `action_model=true`。`A-Pose` 仅适用于无动作静态模型或明确登记的历史兼容例外。
- 角色包围盒必须区分身高、肩宽和整体宽深；不得把肩宽直接当成完整模型包围盒的宽度进行非等比压扁。优先高度归一化并保留源模型宽深比例，异常比例必须进入 `review_required`。
- 第一版角色美术固定采用“完整人物固定套装 + 独立武器 + 非武器装备只改变数值”。玩家、重要角色和普通 NPC 均不开发自由换装、服装拆件、身体分区隐藏或多体型服装适配；完整穿衣人物合同使用 `outfit_strategy=merged_fixed_outfit`。
- 第一版武器/法器保持独立资产并通过骨骼挂点使用；胸甲、裤装、靴子、手套、饰品等可以进入装备与数值系统，但不改变角色模型外观。完整套装外观变化只能在独立任务中整体替换完整人物模型。
- 模块化换装规则仅作为未来后置方案：未来若重新启用，必须区分软质蒙皮部件、刚性骨骼挂件和身体区域替换，并登记槽位、覆盖身体区域和显隐/替换策略；当前任务不得提前实现。
- 用户只负责选择/生成模型和放入源文件；不得要求用户手工编辑 GLB、JSON、碰撞、LOD 或 Godot 节点。

### 游戏开发 Skill 调用规则（2026-08-06 登记）

开发 AI 在执行任务时按需调用已安装的游戏开发 skills。规则：**动手前先查对应 skill，按 skill 指引执行；同类 skill 不重复加载**。

#### Godot 引擎（本项目引擎，核心必查）

| Skill | 触发场景 |
|---|---|
| `godot-gdscript` | 编写/修改 GDScript（所有代码任务） |
| `godot-3d-essentials` | 3D 场景搭建、Camera3D、光照、WorldEnvironment、固定斜俯视镜头 |
| `godot-nodes-scenes` | 场景树结构、PackedScene 实例化、节点组合 |
| `godot-resources` | Resource 数据类（ActorData/SkillData/ItemData 等静态数据） |
| `godot-physics` | CharacterBody3D 移动、碰撞体、StaticBody3D 碰撞代理 |
| `godot-shaders` | Shader 编写（水面、VFX、材质效果） |
| `godot-signals-groups` | 信号/组解耦（战斗事件、UI 更新） |
| `godot-animation` | AnimationPlayer/AnimationTree、动作播放（战斗动作库） |
| `godot-audio` | 音频总线、SFX/BGM 播放 |
| `godot-ui-control` | Control 节点 UI（战斗指令条、面板、背包、对话） |
| `godot-tilemap` | 2D TileMap（当前项目 3D 为主，仅需时用） |
| `godot-export` | 导出/打包（发布阶段） |

#### 玩法与系统设计

| Skill | 触发场景 |
|---|---|
| `rpg` | 角色/技能/任务/背包/成长系统实现 |
| `game-ai` | 敌人 AI、NPC 行为决策 |
| `dialogue-systems` | NPC 对话、分支对话 |
| `save-systems` | 存档/读档 |
| `game-ui-ux` | UI/UX 布局与交互设计 |
| `camera-systems` | 镜头系统（固定斜俯视、战斗镜头） |
| `input-systems` | 输入映射（WASD、鼠标点地、快捷键） |
| `physics-tuning` | 手感调优（移动、跳跃） |
| `level-design` | 地图/关卡布局（三河集、枯蝗荒原） |
| `procedural-gen` | 程序化生成（World Generator 规则） |
| `game-feel` | 打击感、战斗表现反馈 |
| `audio-design` | 音频设计 |
| `shader-programming` | 通用 Shader 原理（水面/特效） |
| `performance-optimization` | 性能优化（LOD、MultiMesh、渲染） |

#### 图像与视觉

| Skill | 触发场景 |
|---|---|
| `imagegen` | 生成图片资源（建模参考图、概念图、UI/VFX 贴图） |
| `vision` | 截图判读、视觉 QA、证据审查（识图） |
| `image-reader` | 查看/理解图片内容 |

#### 不适用（禁止误用）

- `godot-csharp`：本项目纯 GDScript，不用 C#
- `godot-multiplayer`：当前单机阶段，不实现网络
- `phaser-*`、`pixijs-*`、`threejs-*`、`unity-*`、`unreal-*`：非本项目引擎，禁止套用
- `platformer/roguelike/tower-defense/card-game/fps-shooter/survival-crafting/visual-novel`：与本项目玩法类型不符，禁止误用
- `game-jam/itch-publish/steam-publish/prototype-fast`：仅发布/原型活动时用
- 安全类 skills（hack/渗透系列）：仅授权安全测试时使用，与游戏开发无关

#### 调用纪律

- 开发 AI 任务开始前，按任务类型查上表；命中则先加载对应 skill 再动手。
- 同一 skill 已加载过不重复加载；任务文档可注明使用的 skill。
- 不适用列表中的 skill 不得误用；发现误用时立即停止。
