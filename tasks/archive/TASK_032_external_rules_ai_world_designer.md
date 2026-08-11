# TASK_032：外部规则生成与 AI World Designer 接口

状态：已完成；Dock 已接入本地 JSON 校验/预览，规则可视化编辑器和外部服务接入后置

## 一、任务目标

把地图生成从只能修改 GDScript 分支，推进到可审计的 JSON Rule Set，并提供 AI World Designer 的 JSON 导入、校验和预览接口。所有输出先形成 preview plan，用户确认后才允许交给正式地图保存层。

## 二、修改范围

新增：

- `addons/mmorpg_world_editor/rules/world_design_schema.gd`
- `addons/mmorpg_world_editor/rules/world_rule_executor.gd`
- `data/world_editor/rules/qingxi_village.json`
- `scripts/tests/mmorpg_world_editor_rules_ai_headless_test.gd`

不执行任意 GDScript、表达式、命令或外部脚本；不直接写入正式村庄场景。

## 三、规则能力

首轮白名单操作：

- `emit_prefab`：按基准点/步进生成 Prefab 实例。
- `emit_asset`：按基准点/步进生成资产对象。
- `grid`：确定性网格布局。
- `scatter`：带边界、最小距离和 seed 的确定性散布。
- `emit_gameplay`：生成 Gameplay Layer 记录。

Rule Set 可携带 terrain 请求、区域标签、性能/占地约束和生成 seed。输出只包含对象、Gameplay、Terrain 请求和警告。

## 四、AI World Designer 接口

AI 设计 JSON 可描述 `terrain`、`zones`、`prefab_placements`、`asset_placements`、`gameplay` 和 `constraints`。导入器拒绝脚本字段、`.gd` 路径、未知结构和缺失引用；预览结果标记为 `preview`，`commit_preview(..., true)` 只返回可交给保存层的确认 payload，不在本任务写正式地图。

## 五、验收标准

- 同一 Rule Set + seed 输出确定性一致。
- 缺失 Prefab/资产引用、非法操作、脚本字段和超限数量拒绝执行。
- Rule Set 能生成 Prefab、资产、Gameplay 和 Terrain 请求的统一 preview plan。
- AI JSON 能导入、校验、预览；用户确认前 `committed=false` 且不写正式地图。
- Godot 4.7.1 无界面测试通过，现有硬编码生成器仍可兼容使用。

## 六、执行记录

2026-07-30：

- 已完成 Rule Set/AI Design schema、禁止脚本扫描、白名单执行器和确定性布局操作。
- 已新增青溪村外部规则示例和规则/AI 无界面测试。
- Dock 已接入本地 Rule Set/AI JSON 文件选择、校验和 preview 状态；正式保存提交、规则可视化编辑和服务端调用留给后续整合任务。

END

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
