# TASK_072：主文档与子文档层级整理

状态：已完成
类型：工程规范 / 文档重构 / AI 协作流程

## 一、目标

在单体内容文档体系完成后，重新整理项目主要文档，使主文档只保留产品脉络、跨内容规则、决策结论和子文档入口；角色、职业、专精、副本、地图等具体背景和设定全部通过链接读取，避免主文档复制完整内容。

同时把主文档/子文档分工写入文档规范、AI 管理规范和后续文档创建流程，确保未来 AI 不再把详细设定直接堆回主文档。

## 二、背景

当前 `GAME_DESIGN.md`、`FIRST_CHAPTER_DESIGN.md`、`BATTLE_DESIGN.md` 和 `GAME_CONTENT_DATABASE.md` 中存在历史原型、第一章当前规则和单体内容的重复记录。部分旧四职业和旧战斗参数会增加 AI 误读当前基线的风险。

## 三、重构范围

- 新增 `docs/README.md` 作为项目文档入口和阅读路线。
- 更新 `docs/CONTENT_DOCUMENTATION_STANDARD.md`，定义主文档、专项文档、单体文档和登记文档的边界。
- 精简并重排 `GAME_DESIGN.md`、`FIRST_CHAPTER_DESIGN.md`、`BATTLE_DESIGN.md`、`ART_GUIDE.md`、`NUMERICAL_DESIGN.md`、`SYSTEM_ARCHITECTURE.md` 和 `GAME_CONTENT_DATABASE.md`。
- 更新 `DEVELOPMENT_PLAN.md`、`AI_PROMPT_STANDARD.md`，使设计和开发任务引用文档入口而不是复制详细设定。
- 更新 `AGENTS.md`、`AI_GAME_STUDIO_MANAGER.md`、`PROJECT_STATUS.md`。

## 四、文档层级

- 项目入口：`docs/README.md`。
- 产品总览：`GAME_DESIGN.md`。
- 章节总览：`FIRST_CHAPTER_DESIGN.md`。
- 专项规则：战斗、美术、数值、系统架构和地图生产文档。
- 单体设定：`characters/`、`classes/`、`classes/specs/`、`dungeons/`、`maps/`。
- 登记与状态：`GAME_CONTENT_DATABASE.md`、`CONTENT_INDEX.md`。
- 流程规范：`CONTENT_DOCUMENTATION_STANDARD.md`、`AI_PROMPT_STANDARD.md`、`DEVELOPMENT_PLAN.md`、`CODING_STANDARD.md`、`VERSION_CONTROL.md`。

## 五、验收标准

- 主文档能在有限篇幅内说明项目定位、第一章路线、跨内容规则和当前边界。
- 主文档中的角色、职业、专精、副本、地图详情主要通过相对链接指向单体文档。
- 旧原型内容必须明确标记为兼容/历史参考，不能与当前第一章基线并列。
- 内容数据库只负责 ID、状态、路径、运行时来源和登记流程，不再重复保存完整剧情或职业设定。
- 新增 `docs/README.md` 并在规范中明确主文档的最小内容和禁止重复内容。
- 所有新增和修改后的 Markdown 相对链接、文档层级和状态登记通过检查。

## 六、明确不包含

- 不新增第二章内容。
- 不修改 Godot 代码、场景、资源和运行时数据。
- 不在本任务中重新设计第一章世界观、战斗规则或职业机制。

## 七、执行结果

- 新增 `docs/README.md` 作为项目文档入口。
- 新增 `docs/races/`，并将四个玩家种族拆为独立文档。
- 精简产品总览、第一章总览、战斗、美术、数值、系统架构、内容数据库和开发计划。
- 更新内容规范、AI 管理规范、AI Prompt、编码、地图管线、世界编辑器和版本管理文档。
- 通过 Markdown 链接路径、单体 ID、文件名、状态、索引/数据库登记和主文档结构检查。
- 本任务未修改 Godot 代码、场景、资源和运行时数据。

## 八、验证记录

2026-08-02：

- `LINK_PATH_CHECK_OK`
- `SINGLETON_ID_FILENAME_STATUS_CHECK_OK`
- `INDEX_DATABASE_SINGLETON_REGISTRY_CHECK_OK`
- `MAIN_DOCUMENT_LAYER_CHECK_OK`
- `git diff --check` 通过

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
