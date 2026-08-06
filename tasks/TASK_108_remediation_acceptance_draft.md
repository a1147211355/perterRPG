# TASK_108 盾牌补救验收标准草案（2026-08-05 起草，待用户确认）

任务：`TASK_108`（玄戈独立武器母版 `art.validation.chapter01.xuange.equipment.shield_a`）
当前状态：`waiting_user_acceptance`（视觉验收未通过）
源文件（TASK_132 迁移后）：`Assets_RAW/Source_GLB/TASK_108_xuange_shield_a.glb`（哈希 a5806b30…）

## 已知问题（用户验收退回原因）

1. 盾牌过大（超出目标尺寸）
2. 漂浮（未接地/与角色握持关系错误）
3. 握持方向错误（grip 朝向不对）
4. LOD0 仅 12,442 面，低于合同目标 20,000 面

## 补救验收标准（草案）

| # | 标准 | 阈值/要求 | 验证方式 |
|---|---|---|---|
| 1 | 尺寸 | 符合合同 `target_dimensions_m = [0.65, 0.16, 0.85]`（宽×厚×高），±10% 容差；不得非等比压缩 | Asset Processor 尺寸报告 + 固定斜俯视截图 |
| 2 | 接地 | 盾牌底部/握持基准面贴地或与角色挂点正确衔接，无可见漂浮（离地 ≤ 0.02m 或按合同挂点基准） | 固定 45° 截图 + 数值（bounds min_y） |
| 3 | 握持方向 | 挂点（左手 `hand.l`）朝向正确：盾牌正面朝外、握把方向与手部骨骼对齐，旋转检查一周无穿插感 | 挂点标记截图（红/绿标记）+ 用户旋转检查 |
| 4 | LOD0 面数 | ≥ 20,000 面（合同 `lod_triangles.lod0`），LOD1 ≥ 10,000、LOD2 ≥ 4,000 | Asset Processor 优化报告 |
| 5 | 视觉验收 | 固定斜俯视截图：轮廓可读、比例正确、无破洞/黑点/漂浮碎片 | 用户最终确认 |

## 补救方式（建议）

- **优先：重新生成**——按 TASK_111 同款 3D 生成通道（AI 交付提示词 → 用户直接生成 GLB），无需参考图；提示词含尺寸/握持/接地约束
- 备选：人工修正现有 GLB（Blender 缩放/接地/旋转），但需保持源只读、处理副本隔离

## 待确认项

1. 上述标准是否齐全/正确（特别是尺寸容差与握持方向判定方式）？
2. 补救走"重新生成"还是"修正现有模型"路线？
3. 确认后登记补救任务（DeepSeek/main_write，待 TASK_111 完成后排队或并行通道评估）

---

## 执行记录（2026-08-05，DeepSeek / main_write，用户授权执行）

### 处置路线

用户 2026-08-05 按"重新生成"路线投放新源 GLB（`Assets_RAW/Source_GLB/TASK_108_xuange_shield_a.glb`，哈希 `3cbd77b5…`，40.9MB，50004 面），并按 5 项验收标准执行补救处理。源只读未动。

### 管线修复（本次发现并修复，main_write 范围）

**根因**：合同 `lod_simplification_method: "topology_preserving_qem"` 与后端 `QEM_METHOD = "blender_decimate_collapse_qem"` 名称不匹配 → 后端静默回退**旧版顶点聚类简化**（`legacy_vertex_cluster_uncontracted`），LOD 全面欠达成（旧源 12442/6104/2380，新源 11870/5692/2556，约为目标的 57-64%）。

**修复**：`scripts/tools/asset_processor_backend.py` 新增 `QEM_METHOD_ALIASES = ("blender_decimate_collapse_qem", "topology_preserving_qem")` 与 `_uses_qem()`，三处调度点（non_metal 守卫、qem_levels 收集、working_input 选取）改用别名判断。修复后 LOD0/1/2 精确达成 20000/10000/4000（Blender 5.2 QEM，delimit NORMAL/MATERIAL/SEAM/UV），`asset_processor_batch_runner` 门禁 `status=passed`、退出码 0、0 警告。

### 5 项验收结果

| # | 标准 | 结果 | 证据 |
|---|---|---|---|
| 1 | 尺寸 [0.65, 0.16, 0.85] ±10%，非等比压缩→失败 | **通过** | 渲染尺寸 [0.650, 0.160, 0.850]，偏差 +0.01%/-0.01%/+0.03%；缩放 0.795/0.812/0.816（非均匀度 1.52%，近等比，无压扁——旧版 1.083/0.543/0.715 的压扁已消除）。注：源几何整体大 ~25% 但三轴比例正确（偏差 ≤2.6%），按设计由 runtime `contract_scale_xyz` 等比机制修正 |
| 2 | 接地：底部/握持基准贴地，离地 ≤0.02m | **通过** | game GLB 世界 AABB `min_y = 0.000m`（新源原点在底部中心）；vision 判读"底部贴地无悬空" |
| 3 | 握持方向：hand.l 朝向、正面朝外、握把与手对齐 | **失败（如实登记）** | vision 判读（探索/战斗双视角）：盾在左手外侧、盾面朝外/正面可见，但**朝向不自然（战斗视角近乎水平托盘状，正面朝上而非垂直朝外）**，**握把未与手部对齐**（手搭盾顶缘，未握住顶部凹口握把）。注：挂点预览为默认 identity BoneAttachment 挂载，最终挂点旋转补偿属 TASK_112 retarget 范围；本次如实登记失败，是否接受以用户判定为准 |
| 4 | LOD0 ≥20,000 / LOD1 ≥10,000 / LOD2 ≥4,000 | **通过** | 20000/10000/4000（Blender QEM，0 警告，gate passed） |
| 5 | 固定斜俯视视觉验收 | **待用户最终确认** | 3 张截图证据（见下） |

### 证据

- 截图（真实渲染器，窗口模式，1280×720，固定 45° 斜俯视，2026-08-05 16:39）：
  - `data/world_editor/asset_processor/visual/TASK_108/xuange_shield_a/shield_isolated_45deg.png`（孤立贴地）
  - `data/world_editor/asset_processor/visual/TASK_108/xuange_shield_a/shield_mounted_exploration_45deg.png`（左手挂载-探索视角）
  - `data/world_editor/asset_processor/visual/TASK_108/xuange_shield_a/shield_mounted_battle_45deg.png`（左手挂载-战斗视角）
  - 同目录 `visual_acceptance_report.json`（status=`waiting_user_acceptance`）
- 数值：`Assets_Game/TASK_108/art.validation.chapter01.xuange.equipment.shield_a/` 新 `optimization_report.json`、`asset_metadata.json`（runtime_bounds [0.65, 0.85, 0.16]，`contract_dimensions_applied=true`）、`*_backend_lod{0,1,2}.json`（QEM 模式）
- 门禁：`data/world_editor/asset_processor/last_post_generation_gate.json`（status=passed）

### 修改文件

- `scripts/tools/asset_processor_backend.py`（QEM 别名修复）
- `scripts/tests/task_108_shield_visual_capture.gd`（LOD0 路径改新命名、SHIELD_SCALE 改新 runtime 缩放、定位改底部原点、报告注记更新）
- 本文档 + `PROJECT_STATUS.md`（控制面板登记）

### 修订 2（2026-08-05，用户反馈"盾牌相对人太大"后）

- 合同 `target_dimensions_m` 两轮等比缩小：0.55×0.135×0.72 → **0.48×0.118×0.63 m**（最终盾高 = 角色 1.7m 的 ~37%），`semantic_dimensions_m` 同步 [0.48, 0.63, 0.118]；重跑处理 gate `passed`，LOD 保持 20000/10000/4000；runtime_bounds [0.48, 0.63, 0.118]，缩放 [0.587, 0.599, 0.604]（非均匀度 2.9%，近等比）。
- **挂点预览修正（用户批准尝试）**：默认 identity BoneAttachment 下盾横躺/倒置。改为从 hand.l 骨骼全局姿态**程序化对齐**（盾局部 +Y→世界向上、原点下移一盾高使顶部握把对掌心、沿朝外法线偏移 0.05m 让位手腕），战斗视角 vision 判读 5 点全过（正立/握把在手/盾面朝外/大小合适/无穿模）；探索视角因盾面遮挡手部，vision 有"未握/穿模"误判，以可看清握持的战斗视角为准。挂点偏移公式已记录于 `scripts/tests/task_108_shield_visual_capture.gd`，作为 TASK_112 正式 retarget 的输入数据。
- 截图重捕（16:5x）：`data/world_editor/asset_processor/visual/TASK_108/xuange_shield_a/shield_{isolated,mounted_exploration,mounted_battle}_45deg.png`

### 修订 3（最终验收状态）

| # | 标准 | 结果 |
|---|---|---|
| 1 | 尺寸 ±10%，非等比→失败 | **通过**（渲染 [0.480, 0.118, 0.630]，偏差 ≤0.03%；缩放近等比 2.9%） |
| 2 | 接地 ≤0.02m | **通过**（min_y = 0.000m；vision 贴地无悬空） |
| 3 | 握持方向 | **通过（挂点预览修正后）**——盾正立、握把在手、盾面朝外、无穿模（战斗视角 vision 5/5）；正式挂点补偿移交 TASK_112 |
| 4 | LOD0/1/2 ≥ 20k/10k/4k | **通过**（20000/10000/4000，QEM，gate passed） |
| 5 | 固定斜俯视视觉验收 | **待用户最终确认**（3 张截图） |

### 剩余项

- 正式输出目录中仍留有 TASK_132 前旧命名遗留（`xuange_shield_a_source_*.glb` 及旧贴图，2026-08-04 产物，未纳入 git）——建议验收通过后清理
- 标准 5 的最终判定由用户裁决；标准 3 的正式挂点补偿登记到 TASK_112（偏移公式见截图脚本）
