# TASK_130 Asset Processor 处理速度优化（单次 Blender 会话 / 蒙皮单程 / 增量缓存）

任务编号：TASK_130

任务名称：Asset Processor 处理速度优化

任务状态：`completed`（2026-08-04 用户验收通过）

负责人：AI 游戏工作室（用户已批准）

AI角色：系统架构师 + 程序开发工程师 + QA测试工程师

唯一写入者：Qoder（主写入通道）

执行通道：`main_write`

工作区/Worktree：主项目 `e:\godot\project\peter-rpg`（用户要求直接在主项目开发）

允许路径：

- `addons/mmorpg_world_editor/asset_processor/`（管线、后端适配器、配置）
- `scripts/tools/asset_processor_backend.py`
- `scripts/tools/blender_qem_decimate.py`
- `scripts/tests/`（仅复用运行，必要时新增一项速度回归测试）
- `data/world_editor/asset_processor/`（测试报告输出）
- `Assets_Game/_task130_speed_test/`（临时测试输出，交付前清理）
- `tasks/TASK_130_asset_processor_speed_optimization.md`、`PROJECT_STATUS.md`

共享文件锁：`PROJECT_STATUS.md`、Asset Processor 公共代码；TASK_108 当前阻塞在等待用户源 GLB，无活动写入，本任务期间不处理任何盾牌资产。

并行冲突矩阵：

| 任务 | 通道 | 重叠检查 | 结论 |
|---|---|---|---|
| TASK_108 shield_a | main_write（登记中，实际等待用户 GLB，无写入） | 盾牌合同/源/输出目录本任务均不触碰；Asset Processor 代码 TASK_108 不修改 | 无冲突；TASK_108 转 `paused`，源 GLB 到达后按控制面板恢复 |
| asset_production | 未分配 | — | 空闲 |
| review_preparation | 未分配 | — | 空闲 |

前置任务：TASK_083/084/085/094/105/106/107（管线现状基线）

用户验收人：用户

创建时间：2026-08-04

---

# 一、任务目标

## 背景

用户反馈模型 GLB 处理太慢。代码审查确认慢点是结构性重复劳动：

1. 每个资产 LOD0/1/2 三档各自启动一个独立 Python 进程；静态资产每档再各自冷启动一次 Blender（3 次导入 + 3 次导出）。
2. 蒙皮角色走"保留几何"路径，三档几何完全相同，却完整重跑 3 遍（读源、压贴图、重写文档、哈希）。
3. 全程串行，批处理无并行、无增量缓存；同一资产重复处理全部重做；SHA256 在单次后端调用内计算 2 次。

估算：角色母版约 2/3 耗时为重复工作；走 QEM 的静态资产约 2/3 耗时为 Blender 冷启动与重复导入。

## 用户需求

用户放入源 GLB 后，Asset Processor 门禁在明显更短的时间内完成，产出内容、报告字段和验收语义与现在完全一致。用户操作方式不变。

## 功能目标

1. **单次 Blender 会话三档 LOD**：静态资产一次 Blender 启动、一次导入，同一会话内按三档目标面数依次 Decimate 并分别导出，替代每档一次冷启动。
2. **蒙皮资产单程处理**：几何保留路径只执行一次完整处理；LOD1/2 输出复用 LOD0 结果（复制文件），报告如实记录三档几何相同。
3. **增量缓存**：以源文件内容哈希为键，若输出与 metadata 已存在且源未变化则跳过重复处理；SHA256 每次后端调用只计算一次。
4. **耗时记录**：后端报告和管线日志记录各阶段耗时，供机读验证与前后对比。

不改变：输出文件结构、报告 schema、门禁状态语义、合同校验、贴图语义规则、碰撞生成。

---

# 二、参与角色

## 游戏制作人：确认优先级——处理速度直接影响资产任务节奏，用户已批准。
## 游戏设计师：不涉及玩法。
## 系统架构师：确定"语义不变、只改执行结构"的方案边界。
## 程序开发工程师：实现三项优化。
## 美术资源开发师：确认资产输出内容不变。
## QA测试工程师：真实资产门禁验证 + 复用既有回归。

---

# 三、设计方案

## 功能描述

- Blender QEM 脚本支持多目标输出：接收一组目标面数/输出路径对，一次导入源网格，逐档应用 Decimate 并导出；每档写独立报告或统一报告。
- Python 后端为静态 QEM 路径提供批量 LOD 调用模式：一次 Blender 子进程完成需要的降面档位；贴图优化与写出仍按档执行但共享已读入的几何结果。
- Godot 管线 LOD 循环改造：蒙皮/保留几何资产只调用一次后端，其余档位复制产出；静态资产合并为一次后端调用返回多档结果；每档原有的警告、预算校验、报告记录逻辑保持不变。
- 增量缓存：输出目录内以源哈希为键的缓存标记写入 metadata/报告；批处理时源哈希匹配且输出齐全则整段跳过并记录 skip。

## 玩家体验：无直接游戏内变化；资产任务等待时间缩短。

## 系统影响：仅 Asset Processor 管线内部；Runtime、WorldData、Catalog、战斗系统不受影响。

---

# 四、技术方案

## 涉及模块

Asset Processor Pipeline（asset_processor_pipeline.gd）、Backend Adapter（asset_backend_adapter.gd）、Python 后端（asset_processor_backend.py）、QEM 降面脚本（blender_qem_decimate.py）。

## 修改范围

允许修改：见文首允许路径。

禁止修改：

- WorldData、Catalog/Registry、Loader、运行时场景、战斗/角色系统
- TASK_108 合同、盾牌相关目录与输出
- 既有已验收资产的正式 `Assets_Game/TASK_*` 输出（测试只写 `_task130_speed_test/`）
- 与目标无关的重构

开始前工作区状态：

- 当前分支：`main`（HEAD `2a2b9d2`）
- 已有未提交修改：大量跨历史任务（TASK_074～108）的修改/删除/未跟踪文件，已记录，不计入本任务成果
- 与本任务重叠情况：未提交修改未涉及 `addons/mmorpg_world_editor/asset_processor/` 与 `scripts/tools/asset_processor_backend.py`、`blender_qem_decimate.py`

## 数据变化

新增：临时测试输出目录（交付前清理）、耗时字段（写入既有报告结构内）。
修改：无既有正式数据格式破坏。
删除：无正式数据删除。

## 角色 Image-to-3D 参考图门禁：不适用（本任务不生成模型）。

---

# 五、开发指令

## 开发目标

在不改变输出语义的前提下消除 Asset Processor 的重复执行：单次 Blender 会话多档 LOD、蒙皮单程、源哈希增量缓存、耗时记录。

## 实现要求

1. QEM 脚本扩展为多档输出；保持边界保护（NORMAL/MATERIAL/SEAM/UV）与报告字段。
2. Python 后端新增批量 LOD 模式并保留单档模式兼容；SHA256 每调用只算一次；记录阶段耗时。
3. Godot 管线：蒙皮保留几何路径单程 + 复制；静态路径合并调用；每档的预算校验、警告、review_required 语义不变。
4. 增量缓存：源哈希匹配且输出齐全则跳过；跳过必须写入批处理汇总与日志。
5. 测试输出只进 `Assets_Game/_task130_speed_test/`。

## 开发限制

禁止：重构无关代码、修改正式验收输出、触碰 TASK_108、并行写同一工作区、自动开始下一任务。

---

# 六、验收标准

## 测试范围与预算

测试风险等级：`high`（Asset Processor 属公共规则，按 PROJECT_EXECUTION_STANDARD §7.2）

直接影响范围：资产门禁吞吐与执行路径；输出内容语义应保持不变。

计划复用的已有测试：

- `scripts/tests/mmorpg_world_editor_task086_asset_processor_vertical_slice_test.gd`
- `scripts/tests/asset_processor_texture_semantics_headless_test.gd`

最小测试清单：

1. 两项既有 headless 回归通过。
2. 一个走 QEM 的静态资产（悬崖母版源）真实门禁到临时输出：三档 GLB 存在、面数符合目标、报告 completed、耗时记录存在。
3. 一个蒙皮角色资产（TASK_107 玩家源）真实门禁到临时输出：三档输出几何与源一致、动作/蒙皮保留、后端调用次数为 1（日志证据）。
4. 同一批处理立即重跑：命中缓存跳过，输出不变。
5. 优化前后同一资产耗时对比记录（至少 QEM 静态资产一项）。

默认预算：`high`——受影响模块集成检查；不扩大为全项目回归。

是否触发完整回归：否（无数据迁移、无公共接口契约变化、报告 schema 仅新增字段）。

是否新增永久测试：否。理由：既有 task086 垂直切片测试已覆盖管线合同；本任务以真实资产门禁运行 + 耗时日志为直接证据，一次性速度验证不值得新增永久测试。

## 功能测试

门禁状态、报告字段、三档输出与优化前语义一致。

## 视觉测试

不涉及画面变化（输出模型内容不变）；不提供新截图，以既有验收资产不受影响为准。

## 数据测试

正式 `Assets_Game/TASK_*` 目录内容不被本任务改写。

## 用户验收

用户操作：无需任何操作；后续正常放入源 GLB 即可感受到处理变快。

需要用户确认：

1. 是否认可耗时对比证据与"输出语义不变"结论？
2. 是否同意清理 `Assets_Game/_task130_speed_test/` 临时目录？

## 恢复点

安全 checkpoint：实现前对四个被改文件做备份（git 工作区 + 任务内记录 HEAD）。
恢复方法：`git checkout <HEAD> -- <四个文件>` 或从备份恢复。禁止破坏性整库回滚。

---

# 七、测试记录

测试执行日期：2026-08-04（Godot 4.7.1 headless / Python 3.12 / Blender 5.2）

## 回归测试（复用既有）

| 测试 | 结果 |
|---|---|
| `scripts/tests/mmorpg_world_editor_task086_asset_processor_vertical_slice_test.gd` | passed（输出仍为 3 档 backend 记录、PNG 贴图语义不变） |
| `scripts/tests/asset_processor_texture_semantics_headless_test.gd` | passed（failures=0） |

## 真实门禁测试（临时输出 `Assets_Game/_task130_speed_test/`）

1. 静态 QEM 资产（悬崖母版，TASK_094 合同）：三档 GLB 存在（50,000 / 19,999 / 8,000 面）、LOD0 保留、LOD1/2 走 `blender_decimate_collapse_qem`、三份 backend 报告 `completed`、耗时字段存在；LOD0 与旧基线字节级一致。
2. 蒙皮角色（TASK_107 玩家源）：三档输出几何与源一致（49,976 面）、蒙皮 1 / 动画 21 保留、LOD1/2 `copied_from_lod0=true` 且 SHA256 与 LOD0 相同；`backend_calls=1`（管线日志 + 批量汇总记录）。
3. 缓存：同批处理立即重跑命中 `_source_hash_cache.json`，player 1.16s / cliff 1.15s，`cache_hits=1`，输出与首轮字节一致。
4. 耗时对比（证据：`data/world_editor/asset_processor/TASK_130_timing_evidence.json`）：
   - 玩家：before 90.68s / 3 次后端调用 → after 30.71s / 1 次调用（2.95×）。
   - 悬崖：before LOD1/LOD2 门禁失败（既有 GBK+NoneType bug）→ after 90.07s 完成（单次 Blender 会话，会话内 2 档 QEM，Blender 子进程仅 4.4s）。
   - 重跑：121.4s → 2.94s（缓存命中）。

## 测试中发现并修复的既有 Bug

- `asset_processor_backend.py` 的 Blender 子进程在中文 Windows 默认 GBK 解码 UTF-8 输出导致 `UnicodeDecodeError`，reader thread 崩溃后 `process.stdout=None`，`process.stdout[-2000:]` 抛 `TypeError('NoneType' object is not subscriptable)`——所有静态 QEM LOD1/LOD2 均因此失败（基线记录可见）。修复：`encoding="utf-8", errors="replace"` + None 防护。

## 数据测试

- 正式 `Assets_Game/TASK_*` 目录未被本任务改写（前后 SHA256 对比仅针对 `_task130_speed_test/` 输出；正式资产目录未写入）。

## 视觉测试

- 不涉及画面变化；输出模型与旧管线字节级一致（玩家三档、悬崖 LOD0 均已对比 SHA256）。

# 八、审核结果

- 系统架构师（Codex 流程）：方案边界遵守"语义不变、只改执行结构"；报告 schema 仅新增字段（timing、cache、copied_from_lod0、blender_session），既有字段与每档记录结构保持不变；蒙皮/保留几何路径输出与旧管线字节级一致（玩家三档 + 悬崖 LOD0 SHA256 对比通过）。
- QA：两项规划回归（task086 垂直切片、texture semantics）+ scanner 扫描测试全部通过；真实门禁（玩家、悬崖）到临时输出全部 `completed`；缓存命中重跑输出一致。
- 用户验收（2026-08-04）：认可耗时对比证据与"输出语义不变"结论；同意清理 `Assets_Game/_task130_speed_test/`（已清理）。

# 九、完成记录

- 完成内容：
  1. `blender_qem_decimate.py` 多档 LOD 批处理（单次 Blender 会话、1 次导入、逐档 decimate+导出；保持边界保护与报告字段；单档模式兼容）。
  2. `asset_processor_backend.py` 批量 LOD 模式（单次调用服务全部档位；静态 QEM 共享 Blender 会话；蒙皮/保留几何单程处理 + 字节级复制；源 SHA256 每调用只算一次；阶段耗时记录；`--cache-marker` 增量缓存，键=源哈希+规格哈希）。
  3. `asset_backend_adapter.gd` 新增 `optimize_glb_lods`（单次进程调用、逐档报告解析、缓存/耗时回读；`optimize_glb` 保留兼容包装）。
  4. `asset_processor_pipeline.gd` LOD 循环改为每资产 1 次批量调用；每档预算校验、警告、review_required 语义不变；批处理汇总新增 `backend_calls`/`cache_hits`；缓存跳过写入日志与汇总。
  5. 顺带修复既有 bug：Blender 子进程 GBK 解码崩溃（`UnicodeDecodeError` → `TypeError('NoneType' object is not subscriptable)`）导致所有静态 QEM LOD1/LOD2 门禁失败；改为 UTF-8 解码 + stdout/stderr None 防护。
- 修改影响：仅 Asset Processor 管线执行结构；Runtime、WorldData、Catalog、战斗系统、正式 `Assets_Game/TASK_*` 输出均不受影响。
- 性能结果（证据：`data/world_editor/asset_processor/TASK_130_timing_evidence.json`）：
  - 玩家：90.68s / 3 次后端调用 → 30.71s / 1 次调用（2.95×），输出字节级一致。
  - 悬崖：before LOD1/LOD2 失败 → after 90.07s 完成（1 次 Blender 会话）。
  - 同批重跑：2.94s（缓存命中），输出一致。
- 当前问题：无阻塞问题。备注：静态资产每档贴图重编码（PNG optimize）仍是主要耗时，属既有逐档语义；未来如需要可单独立项优化（不在本任务范围）。
- 下一步计划：TASK_108 恢复等待用户源 GLB；后续任务按控制面板登记。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
