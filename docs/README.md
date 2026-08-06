# 项目文档入口

版本：v1.1
当前范围：第一章《枯蝗之年》、基础战斗和第一批美术 validation 资源

本文件是 `docs/` 的阅读入口。它只说明文档脉络和职责，不重复保存世界观、职业、技能或地图的完整设定。

## 一、推荐阅读顺序

进行任何开发、设计、资源制作或测试前：

1. 根目录 [AGENTS.md](../AGENTS.md)。
2. [AI_GAME_STUDIO_MANAGER.md](../AI_GAME_STUDIO_MANAGER.md)。
3. [PROJECT_STATUS.md](../PROJECT_STATUS.md)。
4. [项目执行规范](PROJECT_EXECUTION_STANDARD.md)。
5. 本文件。
6. 任务涉及的主文档和专项文档。
7. [内容设定规范](CONTENT_DOCUMENTATION_STANDARD.md)、[内容索引](CONTENT_INDEX.md) 和对应单体文档。
8. 对应的 `tasks/TASK_*.md`。

## 二、文档层级

| 层级 | 文档 | 负责内容 | 不负责内容 |
|---|---|---|---|
| 项目入口 | 本文件 | 阅读路线、文档分工和当前入口 | 具体设定、完整规则 |
| 产品总览 | [GAME_DESIGN.md](GAME_DESIGN.md) | 游戏定位、玩家体验、阶段目标和产品边界 | 单个角色、职业、地图和副本详情 |
| 章节总览 | [FIRST_CHAPTER_DESIGN.md](FIRST_CHAPTER_DESIGN.md) | 第一章主题、剧情顺序、阵营关系、任务链和结尾方向 | 单体角色、专精、地图的完整设定 |
| 跨内容规则 | [BATTLE_DESIGN.md](BATTLE_DESIGN.md)、[ART_GUIDE.md](ART_GUIDE.md)、[NUMERICAL_DESIGN.md](NUMERICAL_DESIGN.md)、[SYSTEM_ARCHITECTURE.md](SYSTEM_ARCHITECTURE.md) | 所有内容共同遵守的规则、接口和边界 | 某一个内容的完整背景和独有细节 |
| 内容单体 | `characters/`、`classes/`、`classes/specs/`、`dungeons/`、`maps/` | 单个角色、职业、专精、副本和地图的具体设定 | 跨项目通用公式和流程 |
| 登记导航 | [GAME_CONTENT_DATABASE.md](GAME_CONTENT_DATABASE.md)、[CONTENT_INDEX.md](CONTENT_INDEX.md) | ID、状态、路径、运行时来源和导航 | 完整剧情、职业循环和地图描述 |
| 流程规范 | [PROJECT_EXECUTION_STANDARD.md](PROJECT_EXECUTION_STANDARD.md)、[CONTENT_DOCUMENTATION_STANDARD.md](CONTENT_DOCUMENTATION_STANDARD.md)、[AI_PROMPT_STANDARD.md](AI_PROMPT_STANDARD.md)、[ART_RESOURCE_HANDOFF.md](ART_RESOURCE_HANDOFF.md)、[DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md) | 当前任务、写入权限、验收、文档、AI、开发和资源交接流程 | 新增未经确认的游戏设定 |

## 三、第一章主要入口

- 世界和章节路线：[FIRST_CHAPTER_DESIGN.md](FIRST_CHAPTER_DESIGN.md)
- 角色与关键实体：[角色索引](CONTENT_INDEX.md#角色与关键实体)
- 职业与专精：[职业索引](CONTENT_INDEX.md#职业)、[专精索引](CONTENT_INDEX.md#专精)
- 副本：[副本索引](CONTENT_INDEX.md#副本)
- 地图：[地图索引](CONTENT_INDEX.md#地图)
- 战斗共同规则：[BATTLE_DESIGN.md](BATTLE_DESIGN.md)
- 美术共同规则：[ART_GUIDE.md](ART_GUIDE.md)
- 资源交接与自动验证场景：[ART_RESOURCE_HANDOFF.md](ART_RESOURCE_HANDOFF.md)
- 数值共同规则：[NUMERICAL_DESIGN.md](NUMERICAL_DESIGN.md)
- 运行时架构：[SYSTEM_ARCHITECTURE.md](SYSTEM_ARCHITECTURE.md)

## 四、新内容应放在哪里

- 单个角色、NPC、导师或关键实体：`characters/`。
- 一个职业：`classes/`；一个专精：`classes/specs/`。
- 一个可重复进入的副本：`dungeons/`。
- 一个可独立进入、探索、承担任务或验证的地图：`maps/`。
- 所有内容共同遵守的规则：对应专项主文档。
- ID、状态、路径和运行时来源：`GAME_CONTENT_DATABASE.md`。
- 章节顺序、任务关系或阶段范围：`FIRST_CHAPTER_DESIGN.md`。
- 只属于开发流程、代码或资源生产的规则：对应流程文档，不写入内容单体文档。

## 五、主文档维护规则

- 主文档保留“为什么、范围是什么、先后顺序是什么、应该遵守哪些共同规则”。
- 角色、种族、职业、专精、副本和地图的详细背景、外观、技能循环、首领机制和地标说明必须链接到单体文档。
- 主文档不得复制单体文档的完整段落；需要强调时只保留一句结论和一个链接。
- 历史原型可以保留，但必须明确标记为 `legacy` 或“兼容参考”，不得与当前基线并列。
- 新文档创建前必须先判断其层级；不能为了方便把所有内容写进 `GAME_DESIGN.md` 或 `FIRST_CHAPTER_DESIGN.md`。

详细执行规则见 [内容设定独立文档规范](CONTENT_DOCUMENTATION_STANDARD.md)。
