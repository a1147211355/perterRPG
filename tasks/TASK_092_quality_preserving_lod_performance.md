# TASK_092：茶馆质量保持型 LOD 与真实性能预算

任务编号：`TASK_092`

任务状态：`completed`

负责人：Codex 技术负责人

唯一写入者：无（已释放）

前置任务：`TASK_077`、`TASK_085`、`TASK_090`

用户验收人：用户

创建时间：2026-08-03

## 【需求分析】

TASK_090 已由用户确认画面通过，但当前茶馆 LOD0/1/2 均保留源模型约 `999,522` 三角面和三套 4096 PBR 贴图。12 个 GLB/PNG 运行时文件合计约 `290.08 MiB`，LOD 切换没有减少几何负担，不能作为批量世界资产。

本任务只建立一栋茶馆的质量保持型 GameReady/LOD 性能闭环。不得改变 TASK_090 已确认的尺寸、镜头、构图、材质风格、入口位置或人物比例；不得启动批量村庄、NPC、Gameplay、AI World Designer 或大地图 Streaming。

## 【参与角色】

- 系统架构师：限定 Asset Processor 扩展边界、输出合同和回滚方式。
- 技术美术：确定硬边、UV、法线、瓦片、屋檐和梁柱的保护策略。
- 程序开发工程师：实现或接入质量保持型静态网格简化后端。
- QA：执行最小相关测试、同镜头视觉对比和性能采样。
- 用户：确认优化后画面是否仍达到 TASK_090 基线。

## 【方案】

### 1. 权威基线

- 只读高模源：`res://assets/source/environment/validation/task_076/source_glb/building_tea_house_a_validation_01.glb`
- 已通过画面验收的参考：`res://data/world_editor/asset_processor/visual/TASK_090/`
- TASK_090 输出保留为回滚基线，不覆盖、不删除。
- 新输出进入独立目录：`res://Assets_Game/_task092_task090_tea_house_a/`

### 2. 质量保持型简化

禁止再次使用已证明会造成融化条纹的简单顶点聚类作为本建筑正式输出。

开发 AI 应优先复用 Blender 5.2 或可审计的 meshoptimizer/quadric-error 后端，保护：

- UV 岛、UV seam 和材质索引。
- 屋檐、屋脊、瓦面外轮廓和翘角。
- 梁柱、台阶、门框和硬边。
- 顶点法线、切线、正反面和接地基准。
- 相同 asset_id、pivot、standard_scale、bounds、footprint 和门 connector。

允许生成多个候选，但只有一组通过视觉与性能门禁的 LOD 写入 active validation 输出。失败候选写入报告，不进入 Catalog。

### 3. 几何预算

| 等级 | 目标预算 | 允许边界 |
|---|---:|---|
| LOD0 | `≤60,000` triangles | 如果该预算无法保持 TASK_090 画质，可提交 `80k/100k/120k` 候选；`120,000` 是 validation 硬上限，超出即失败 |
| LOD1 | `≤30,000` triangles | 30m 距离下不得出现屋顶破洞、UV 撕裂或明显轮廓跳变 |
| LOD2 | `≤12,000` triangles | 80m 距离保持建筑剪影、屋顶方向和主体色块 |

不得通过修改 LOD 距离，把高模常驻或把损坏模型推到看不见的位置来规避预算。

### 4. 贴图与文件预算

- LOD0 允许保留 4096 贴图，但必须证明 2048 不能满足固定镜头画质；默认优先 2048。
- LOD1 默认不超过 2048，LOD2 默认不超过 1024。
- Base Color、Normal、Roughness 必须保持正确色彩空间和真实绑定。
- 禁止在三个 GLB 中嵌入字节完全相同的三套 4K 贴图。优先输出可追踪的共享外部纹理或等效的单份权威运行时纹理资源。
- 新 active validation 目录的唯一运行时 GLB/纹理有效载荷目标 `≤50 MiB`；超出必须阻断并报告，不得自动晋级。
- 源贴图和 TASK_090 回滚贴图不计入新目录预算，但必须保持只读。

### 5. 运行时与性能采样

复用现有 LOD wrapper 和 `asset_lod_switcher.gd`，验证任一时刻只有一个 LOD 可见。生成固定 1280×720、45°透视镜头下的三组数据：

- 1 栋建筑：导入/首载时间、稳定后帧时间、渲染三角形、draw call、运行时纹理/网格内存可取得值。
- 10 栋建筑：同上。
- 50 栋建筑：同上。

必须同时记录 TASK_090 高模基线和 TASK_092 优化结果。优化结果至少满足：

- LOD0 几何减少 `≥88%`；LOD1/LOD2 满足上表预算。
- 新目录有效载荷相对当前约 290.08 MiB 减少 `≥80%`，且不含重复的字节相同贴图。
- 10/50 实例没有因 LOD 节点同时渲染导致三倍几何负担。
- 若当前机器无法可靠取得 GPU/VRAM 指标，报告 `not_available` 和原因，不能伪造；三角形、文件体积、LOD 可见性和加载时间仍为强制证据。

### 6. 视觉门禁

使用 TASK_090 相同相机、距离、光照、地面、尺寸和构图，提供：

- source / TASK_090 preserved / TASK_092 LOD0 三方对比。
- LOD0、LOD1、LOD2 各自目标距离截图。
- LOD0↔LOD1、LOD1↔LOD2 切换前后截图或短序列。
- 实际 Runtime 单 Chunk 人物站在正门、台阶和侧面的截图。

必须人工检查屋檐、瓦片、梁柱、门框、台阶、UV、法线、阴影和轮廓。图像相似度只能作为辅助数据，不能代替用户判断。

## 【开发任务】

目标：

为 `art.validation.environment.building.tea_house_a` 生成质量保持型 LOD0/1/2，消除三档百万面和重复 4K 贴图，同时保持 TASK_090 已通过的画面。

允许修改：

- `scripts/tools/optimize_validation_glb.py`
- `scripts/tools/asset_processor_backend.py`
- `scripts/tools/asset_processor_batch_runner.gd`
- `addons/mmorpg_world_editor/asset_processor/asset_backend_adapter.gd`
- `addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd`
- `addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd`
- 本任务新增的质量简化后端/适配器，必须放在 `scripts/tools/` 或现有 Asset Processor 目录
- `Assets_Game/_task092_task090_tea_house_a/`
- `data/world_editor/asset_processor/TASK_092_*`
- `data/world_editor/asset_processor/visual/TASK_092/`
- 本任务直接相关的 targeted test/benchmark 文件
- 验收通过后才允许更新茶馆 metadata、Catalog、WorldData 引用、`PROJECT_STATUS.md` 和本任务状态

禁止修改：

- TASK_076 只读源 GLB 和源贴图。
- TASK_090 回滚目录及已通过截图。
- 玩家比例、Camera Profile、茶馆 `standard_scale=10.5`、入口和道路布局。
- 战斗、NPC、任务、地形、批量村庄、Streaming 范围和无关资产。
- 第二套 Asset Database、Registry、Loader 或 LOD Runtime。

步骤：

1. 扫描当前高模、UV、法线、纹理和现有失败聚类输出，记录基线哈希与体积。
2. 在独立候选目录生成 LOD0 的 60k/80k/100k/120k 梯度，使用相同 45°门禁选择最低可接受候选。
3. 从通过的 LOD0 生成满足预算的 LOD1/LOD2，检查切换轮廓。
4. 消除三档重复纹理，写入纹理来源、尺寸、哈希和共享关系。
5. 执行现有 Asset Processor 强制门禁，生成 collision、metadata、report 和 Runtime PackedScene。
6. 运行最小相关测试与 1/10/50 实例性能采样。
7. 生成固定镜头证据并进入 `waiting_user_acceptance`；用户确认前不得替换 active Catalog/WorldData，也不得提升资产状态。

## 测试范围与预算

测试风险等级：`high`，因为修改 Asset Processor 公共简化后端；但只处理一个目标建筑，不运行无关全项目回归。

必须复用：

1. Asset Processor 单资产门禁测试。
2. `mmorpg_world_editor_single_building_vertical_slice_headless_test.gd`。
3. `mmorpg_world_editor_task089_single_chunk_runtime_headless_test.gd`。
4. TASK_092 同镜头视觉/性能采样入口。
5. 一个小型非建筑静态 GLB canary，仅验证公共后端没有破坏原有基本输入合同；不得为每种资产重复新建测试。

不默认运行17项 World Editor 全量回归。只有公共后端 canary 或上述直接测试暴露跨模块失败时，才扩大到受影响模块回归，并记录触发原因。

新增永久测试只允许保护以下新合同：质量简化模式选择、LOD 预算、重复纹理阻断和单 LOD 可见性。不得重复建设已有 Catalog、WorldData 或 JSON 字段检查。

## 【验收标准】

- 用户确认 TASK_092 LOD0 画面仍达到 TASK_090 基线。
- LOD0/1/2 满足几何预算或按规则阻断，不存在百万面假 LOD。
- 新目录有效载荷 `≤50 MiB`，相对当前基线减少至少80%，无三套重复4K贴图。
- 材质、UV、法线、轮廓、接地、碰撞、入口和语义尺寸正确。
- LOD 实际按距离切换，任一时刻只显示一个等级。
- 最小相关自动测试通过；失败、跳过和 unavailable 性能指标全部如实记录。
- 用户确认前保持 `waiting_user_acceptance` 和 `validation/review_required`。

## 【风险】

- 单 primitive 的 AI 高模可能无法仅靠自动减面同时达到60k和当前细节；必须允许生成梯度候选，不能再次用破坏性聚类强行达标。
- 法线烘焙或外部纹理改写可能改变 Godot glTF 导入结果，必须以真实导入材质为准。
- 当前硬件 FPS 不能代表所有玩家设备，因此几何、文件体积和可见 LOD 是强制预算，FPS/显存作为设备实测记录。
- 如果120k LOD0仍无法保持画质，应停止并报告需要人工重拓扑/拆分屋顶瓦片，而不是继续扩大预算或保留百万面。

## 回滚

- 不覆盖 TASK_090 输出。
- 未通过前不修改 active Catalog/WorldData。
- 若候选失败，删除或隔离 TASK_092 新输出并保留失败报告；运行时继续使用 TASK_090 validation 基线。
- 禁止使用 `git reset --hard`、整库覆盖或批量删除。

## 【执行结果（2026-08-03）】

- Blender 5.2 quadric collapse 的 60k/80k/100k/120k 梯度均准确命中预算并保留 UV 层与材质槽，但同镜头截图在屋瓦和立面出现密集黑点/破面；退化面清理与法线重算后仍未消除。
- `unsubdivide ×2` 仅降到 `981,093` triangles；保护 UV/材质/法线/Seam/Sharp 的 5° planar dissolve 仅降到 `637,708` triangles，均超过 `120,000` validation 硬上限。
- 按本任务既定规则，自动简化被阻断；未生成 active LOD0/1/2，未写入 `Assets_Game/_task092_task090_tea_house_a/`，未更新 Catalog/WorldData，运行时继续使用 TASK_090 validation 回滚基线。
- 已完成 TASK_090 高模与被拒绝 120k 候选的 1/10/50 实例性能诊断；数据只证明减面潜力，不代表候选可晋级。
- Asset Processor 扫描门禁、单建筑垂直切片、TASK_089 单 Chunk Runtime 三项直接测试通过；非建筑 clay jar canary 基本输入/输出合同通过。未触发 17 项全量回归。
- 权威报告：`data/world_editor/asset_processor/TASK_092_quality_lod_gate_report.md`；性能数据：`data/world_editor/asset_processor/TASK_092_performance_report.json`；截图：`data/world_editor/asset_processor/visual/TASK_092/candidates/`。
- 当前需要用户确认：接受“自动方案阻断，需要在本任务内转人工重拓扑/结构拆分与法线烘焙”这一结论，或结束/暂停本任务并继续保留 TASK_090 高模基线。

## 【用户决策（2026-08-03）】

- 用户接受自动强降面无法保持当前百万面茶馆质量的结论，并选择结束本任务，不转入该茶馆的人工重拓扑。
- 后续普通环境资产改为按用途直接生成约 5 万面附近的中等面数源模型，由 `TASK_094` 建立完整资源重建计划和首个母版门禁。
- TASK_090 高模仅作为可恢复的历史视觉基线；未经替代清单、引用审计和用户确认不得永久删除。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
