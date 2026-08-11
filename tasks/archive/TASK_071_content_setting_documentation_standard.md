# TASK_071：内容设定独立文档体系

状态：已完成（规范、模板、索引、第一章单体文档和一致性检查已完成）
类型：工程规范 / 内容文档 / AI 协作流程

## 一、目标

建立长期维护的内容设定文档体系。每个重要角色、职业、专精、副本和单个地图都必须拥有独立的 Markdown 文件，且后续 AI 开发必须在开发前读取对应文档并遵守其状态、ID 和权威关系。

## 二、背景

当前第一章的重要内容主要集中在 `docs/FIRST_CHAPTER_DESIGN.md`、`docs/GAME_DESIGN.md` 和 `docs/GAME_CONTENT_DATABASE.md` 中。集中式章节文档仍然保留，用于描述章节范围和整体流程，但不适合作为每个单体内容的长期维护位置。

## 三、修改范围

- 新增 `docs/CONTENT_DOCUMENTATION_STANDARD.md` 与 `docs/CONTENT_INDEX.md`。
- 新增 `docs/characters/`、`docs/classes/`、`docs/classes/specs/`、`docs/dungeons/`、`docs/maps/` 及其 README、模板文件。
- 将第一章现有角色、玩家角色规则、职业、专精、副本和地图拆分为独立文档。
- 更新 `AGENTS.md`、`AI_GAME_STUDIO_MANAGER.md`，使后续 AI 将独立内容文档读取作为开发前置条件。
- 更新 `docs/GAME_CONTENT_DATABASE.md`、`docs/FIRST_CHAPTER_DESIGN.md` 和 `PROJECT_STATUS.md` 的索引、权威关系与状态记录。

## 四、权威关系

- 单体设定、背景、表现边界：对应目录中的独立内容文档。
- 第一章范围、剧情顺序、阵营关系和章节边界：`docs/FIRST_CHAPTER_DESIGN.md`。
- 稳定 ID、状态、运行时来源和登记关系：`docs/GAME_CONTENT_DATABASE.md`。
- 战斗、数值、美术和系统通用规则：对应的专项设计文档。
- 导航关系：`docs/CONTENT_INDEX.md`，不复制完整设定。

## 五、验收标准

- 五类内容目录均存在 README 和模板。
- 第一章当前已确认或已规划的角色、职业、专精、副本、地图均有独立文档和稳定 ID。
- 每份单体文档都包含状态、背景、当前范围、表现/运行时边界、关联内容和变更记录。
- AI 总规则明确要求先读项目状态、内容文档规范、内容索引和相关单体文档，再进行设计或代码修改。
- 第一章总文档改为引用单体文档，不产生第二套互相矛盾的完整设定。
- 文档链接、ID 和状态登记完成一致性检查。

## 六、明确不包含

- 不新增第二章内容。
- 不在本任务中实现新的战斗代码、地图代码或美术资源。
- 不改变已经确认的第一章战斗规则、阵营规则和美术方向。

## 七、执行记录

- 2026-08-02：创建内容目录，建立规范、模板、索引和第一章单体文档。
- 2026-08-02：通过目录、文件、ID、状态、Markdown 链接和必需章节检查；未发现重复单体 ID 或断链。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
