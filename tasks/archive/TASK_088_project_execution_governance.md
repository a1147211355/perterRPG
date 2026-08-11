# TASK_088：面向非开发者的项目执行治理

任务编号：`TASK_088`

任务状态：`completed`

创建时间：2026-08-02

负责人：Codex 技术负责人

任务类型：文档与流程治理，不修改游戏代码、场景、资产或运行时数据

## 一、目标

解决当前任务过多、状态写法不一致、多 AI 可能同时写入、后台测试被误认为完成、项目状态文档过长以及用户难以验收的问题。用户不需要理解 Git、Godot 或代码；流程必须把技术工作转换成可操作入口、截图、普通语言结论和明确的确认问题。

## 二、已确认规则

- 同一时间只能有一个主要开发任务处于 `in_progress`。
- 同一工作区同一时间只能有一个写入者；其他 AI 只能只读审核。
- 资产状态、内容状态和任务状态分开管理，不能混用 `validation` 代替任务进度。
- 涉及画面的任务没有实机截图或可直接运行入口时，不能标记为完成。
- 后台测试通过只代表技术检查通过，不代表用户视觉验收通过。
- 任务完成后必须先交付报告、证据和恢复点，用户确认后才能关闭并开始下一项。
- `PROJECT_STATUS.md` 顶部必须保持一页式当前控制面板；历史记录后续归档，不阻塞当前任务读取。
- 产品、战斗、美术和架构规则分别以对应权威文档为唯一来源，流程文档只引用，不复制完整定义。

## 三、修改范围

- 新增 `docs/PROJECT_EXECUTION_STANDARD.md`。
- 更新 `tasks/TASK_TEMPLATE.md`。
- 更新 `AGENTS.md`、`AI_GAME_STUDIO_MANAGER.md`、`docs/AI_PROMPT_STANDARD.md`、`docs/VERSION_CONTROL.md`、`docs/CONTENT_DOCUMENTATION_STANDARD.md` 和 `docs/README.md` 的流程入口。
- 在 `PROJECT_STATUS.md` 顶部增加当前控制面板。
- 将实际正在执行的 `TASK_086` 状态同步为 `in_progress`。

## 四、验收

- 任一 AI 能从 `PROJECT_STATUS.md` 顶部判断唯一当前任务、唯一写入者、等待用户确认内容和禁止启动事项。
- TASK 模板包含范围、禁止修改、用户验收、视觉证据、测试证据、恢复点和交付报告。
- 流程明确禁止多个开发 AI 同时写入同一工作区。
- 状态枚举统一，且与资产/内容状态明确区分。
- 文档链接检查通过，旧规则没有与新门禁冲突。

## 五、结果

本任务只完善管理合同。规则能约束后续 AI，但仍需要每次任务开始和结束时真实执行检查，不能把“文档已写”误认为“流程自动得到保证”。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
