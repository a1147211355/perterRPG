# TASK_091：风险分级与最小充分测试约束

任务编号：`TASK_091`

任务状态：`completed`

负责人：Codex 技术负责人

唯一写入者：Codex（文档修改期间；现已释放）

前置任务：`TASK_088`

用户验收人：用户

创建与完成时间：2026-08-03

## 目标

减少低价值、重复和无差别的测试成本，同时保留存档、数据、公共接口、运行时加载、Asset Processor 等高风险边界的必要门禁。

## 修改范围

- `docs/PROJECT_EXECUTION_STANDARD.md`
- `tasks/TASK_TEMPLATE.md`
- `AI_GAME_STUDIO_MANAGER.md`
- `AGENTS.md`
- `PROJECT_STATUS.md`

未修改游戏代码、场景、资产、运行时数据或 TASK_090 交付物。

## 规则结论

- 所有任务在开始前登记 `low`、`medium`、`high` 风险等级、直接影响范围、最小测试清单和测试预算。
- 低风险默认人工复核或一个直接检查；中风险默认复用 1～3 项最相关自动检查；高风险运行受影响模块的集成/回归。
- 完整回归必须有公共接口、数据迁移、引擎/插件升级、里程碑、版本交付或已暴露跨模块风险等明确触发理由。
- 已有测试足够时禁止新建同类测试；新增永久测试必须说明现有测试为何不足，以及今后保护的缺陷或公共合同。
- 测试证据充分后停止，不为增加报告数量重复验证同一结论。
- 视觉与操作任务继续以真实运行入口和用户验收为准；强制资产、导入和存档门禁不因本规则取消。

## 验证

测试风险等级：`low`

最小测试：检查五份文档中的规则互相引用、任务模板字段完整、Markdown 标题和状态值符合现有规范。

未运行 Godot 或全项目回归：本任务只修改流程文档，不影响运行时代码和数据。

## 恢复

逐文件移除本任务新增的风险分级段落和 TASK_091 状态摘要；不使用整库回滚。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
