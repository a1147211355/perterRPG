# TASK_133：项目臃肿清理与目录整理

任务编号：`TASK_133`  
任务状态：`completed`（2026-08-05 用户授权启动并确认清理结果）  
负责人：DeepSeek 开发 AI  
visual_required：`false`  
指定开发AI：`DeepSeek`  
模型选择理由：本任务是文件清理、清单、哈希存证与目录整理，不涉及视觉判断。  
执行通道：`main_write`（TASK_132 复核 `pass` 后释放，2026-08-05 生效）  
前置任务：`TASK_132`（已完成，统一源资产目录迁移）  
用户验收人：用户  
创建时间：2026-08-05

## 【需求分析】

项目经多轮历史任务积累后体积臃肿（约 4GB），存在大量已废弃、可再生成或历史归档产物。用户要求整理得条理清晰。本任务只清理明确确认项；所有删除前先移动/哈希存证，保证可恢复；不触碰正式资产、已验收输出与当前活动布局。

## 【盘点基线（2026-08-05 只读盘点）】

### 一、明确清理项（约 1.05GB）

| 路径 | 大小 | 性质 | 处置 |
|---|---|---|---|
| `data/world_editor/asset_processor/TASK_092_candidates/` | 688M / 71 文件 | 自动强降面候选（TASK_092 路线已确认失败并结束） | 删除 |
| `data/world_editor/asset_processor/TASK_107/cloth_top_binding/` | 255M | cloth_top 部件已 `cancelled/archived` | 删除 |
| `Assets_Game/_processor_validation/` | 76M | 处理器验证产物（可再生成） | 删除 |
| `Assets_Game/_task132_chain_test/` | 31M | 链测试输出（TASK_132 标注非正式，控制面板决定清理） | 删除 |
| `midscene_run/` | 3.6M | 一次性 UI 自动化报告 | 删除 |
| 根目录 `godot_task084.log` | 散落日志 | 历史日志 | 删除 |
| `archive/` | 空目录 | 空目录 | 删除 |
| `tmp/` | 30 项 | task107/110/131/132 一次性脚本、日志、probe | 删除日志与旧 probe；`task132_*.gd` 为一次性迁移验证工具，经确认后删除（TASK_132 已验证完成） |

### 二、待用户确认项（约 680M，默认不删）

| 路径 | 大小 | 性质 | 建议 |
|---|---|---|---|
| `Assets_Game/_task084_task076/` | 388M | TASK_084 批量处理归档 | 移出项目至恢复备份 or 删除（用户确认） |
| `Assets_Game/_task090_task089_tea_house_a/` | 291M | 茶馆 A 返工历史输出 | 移出项目至恢复备份 or 删除（用户确认） |
| `Assets_Game/_task090_task089/` | 2.5M | 茶馆 B 历史输出 | 移出项目至恢复备份 or 删除（用户确认） |
| `assets/source/environment/validation/task_090/`（茶馆 B blend/glb/纹理） | 待测 | 曾判定失败、另行处置项 | 移出项目至恢复备份 or 删除（用户确认） |
| `assets/source/environment/validation/` 其余（task_076 图片+game_ready_glb+reports、task_094） | ~400M | 历史 validation 源（图片保留，游戏 GLB 被场景引用） | 暂不动 |

### 三、禁止触碰

- 正式输出 `Assets_Game/TASK_###/`（TASK_094/106/107/108/110/131 等已验收资产）
- `Assets_RAW/Source_Images|Source_GLB|legacy/`、`Assets_PROCESSING/`、`data/asset_pipeline/`（TASK_132 新布局）
- `docs/`、`tasks/`、`scripts/`、`addons/`、`scenes/`、`workflow/`（SPAR3D 配置）、`assets/animation_sources/`（38 个动作源）、`third_party/`（许可证存档）
- `WorldData/`（运行数据）、`project.godot`、`PROJECT_STATUS.md`、`AGENTS.md`、`AI_GAME_STUDIO_MANAGER.md`（仅控制面板登记由 main_write 更新）

## 【允许修改】

- 明确清理项所列路径（删除/移动）
- `PROJECT_STATUS.md`（控制面板登记）
- 本 TASK 文档与清理清单/哈希存证报告

## 【禁止】

- 修改任何源图片像素、GLB 二进制、合同、正式输出
- 在用户确认前删除"待确认项"
- 删除未被盘点覆盖或来源不明的文件（先记录，再向控制面板登记）
- 与 TASK_111 或其他任务并行写入公共文件

## 【执行步骤】

1. 生成精确删除清单（文件级，含大小）；对每个删除对象先记录 SHA-256 至存证报告。
2. 按"可恢复优先"原则：对非 git 跟踪的大文件先移动至项目外恢复备份目录（如 `E:/godot/project/peter-rpg_backup_TASK133/` 或用户指定位置），确认无回归后报告，由用户最终确认再物理删除；git 跟踪文件可直接 `git rm`（可从 git 恢复）。
3. 删除 `tmp/` 运行日志、`godot_task084.log`、空 `archive/`。
4. 输出清理报告：删除清单、移动备份清单、哈希存证、释放空间统计。
5. 更新 `PROJECT_STATUS.md` 控制面板与 TASK 文档记录区。

## 【最小测试与验收】

- 清理后 `git status` 确认无意外删除（git 跟踪文件只删清单内项）。
- Godot 4.7.1 headless 启动与最相关回归（如 pipeline_smoke）通过——确认清理未破坏活动资源引用。
- 确认 `Assets_Game/TASK_###/` 正式输出与 `Assets_RAW/Source_*` 未受影响。
- 用户确认清理结果后标记 `completed`。

## 【给 DeepSeek 的执行指令】

```text
指定开发AI：DeepSeek
visual_required：false
执行通道：main_write（2026-08-05 用户授权）

范围：TASK_133 明确清理项（见任务文档盘点表一）＋待确认项须先经用户确认。
原则：删除前 SHA-256 存证；非 git 大文件先移备份再删；git 跟踪文件用 git rm；
     不触碰正式资产/新布局/待确认项；清理后跑 pipeline_smoke 确认无回归。
交付：精确删除/移动清单、哈希存证、释放空间统计、测试命令与退出结果、剩余风险。
```

## 开发 AI 回应

（2026-08-05 由 DeepSeek 执行，本次会话完成清理执行与回归，`backup/` 待用户确认后物理删除。）

### 执行摘要

- **哈希存证**：`tasks/TASK_133_cleanup_manifest.txt` — 677 文件 / 1.69 GiB，全部 SHA-256 + 大小 + 路径（含 2 行头注释，679 行）。
- **移入 `backup/`（确认项，非 git 跟踪，可恢复优先）**：
  - `backup/data/world_editor/asset_processor/TASK_092_candidates/`（688M）
  - `backup/data/world_editor/asset_processor/TASK_107/cloth_top_binding/`（255M）
  - `backup/Assets_Game/_processor_validation/`（76M）
  - `backup/Assets_Game/_task132_chain_test/`（31M）
  - `backup/midscene_run/`（3.6M）
  - 合计 1.1G；`backup/` 已加入 `.gitignore`。
- **物理删除（用户 2026-08-05 确认）**：
  - `Assets_Game/_task084_task076/`（388M）、`Assets_Game/_task090_task089_tea_house_a/`（291M）、`Assets_Game/_task090_task089/`（2.5M）— 待确认项，用户选择直接物理删除（均未 git 跟踪，删除前已哈希存证）。
  - `tmp/` 全部（含 task110 日志、task107 probe、task131 日志、5 个 task132_*.gd — 用户确认删除）
  - `godot_task084.log`、`archive/.gdignore`（唯一 git 跟踪项，`git rm` 执行，可从 git 恢复）
- **回归验证**：Godot 4.7.1 headless `pipeline_smoke` — `models=11 lods=3 collision=true failures=0`，退出码 0。注意：smoke 测试自带 `output_root=Assets_Game/_processor_validation`，已再生该目录（8.9M，可再生成，如需瘦身可再次删除）。
- **git 状态**：本次仅 `D  archive/.gdignore`（清单内项）；工作树其余 `D` 项为本会话前既有状态，与本任务无关。
- **剩余待确认**：`assets/source/environment/validation/task_090/`（2.2M source_glb，文档列为待确认项，默认保留）；`backup/` 1.1G 待用户确认无回归后物理删除。
- **未触碰**：`Assets_Game/TASK_###/` 正式输出、`Assets_RAW/Source_*`、`Assets_PROCESSING/`、`data/asset_pipeline/`、`docs/tasks/scripts/addons/scenes/workflow/third_party/WorldData/` 及权威文档。

### 释放空间统计

- 已物理删除：约 681.6M（待确认项）+ 81K（tmp）+ 1K（日志）
- 移出工作树至 `backup/`：约 1.1G（用户 2026-08-05 确认无回归后物理删除）
- 总计：约 1.78G 退出项目工作树（删除 + 移动），项目不再包含 `backup/`

## Codex 审核反馈

### 复核第 1 轮（2026-08-05）

审核结论：`pass`（独立核验通过；`main_write` 释放）

- **存证完整**：`tasks/TASK_133_cleanup_manifest.txt` 存在，677 文件 SHA-256 + 大小 + 路径（可追溯）。
- **清理确认**：`backup/` 已不存在（1.1G 物理删除）；`tmp/`、待确认项、`godot_task084.log`、`archive/.gdignore` 均已按清单处置。
- **正式资产无损**：`Assets_Game/TASK_110/`、`TASK_131/` 抽查存在；`Assets_RAW/Source_GLB/` 11 个、`data/asset_pipeline/contracts/TASK_105~110` 新布局完好。
- **体积效果**：项目约 4GB → 2.2GB（约 1.78G 退出工作树）。
- **剩余项**：`assets/source/environment/validation/task_090/`（2.2M）按默认保留，后续如需另行处置。
- 审核结论：**`pass`**，TASK_133 标记 `completed`。

## 完成记录

- 2026-08-05：用户确认清理结果（`可以`）→ `backup/`（1.1G）物理删除；`.gitignore` 的 `backup/` 条目移除；`PROJECT_STATUS.md` 控制面板标记 `TASK_133` 为 `completed`，`main_write` 已释放。
- 存证报告保留：`tasks/TASK_133_cleanup_manifest.txt`（677 文件 SHA-256 + 大小 + 路径，可追溯）。
- 剩余项：`assets/source/environment/validation/task_090/`（2.2M source_glb）按默认保留，未删除；如后续需要可另行处置。
