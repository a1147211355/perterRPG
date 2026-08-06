# TASK_092 质量保持型 LOD 门禁报告

状态：`waiting_user_acceptance`

资产状态：`validation/review_required`

结论：自动质量简化未通过视觉门禁，TASK_092 active Game Asset 未生成，Catalog/WorldData 未修改，运行时继续使用 TASK_090 回滚基线。

## 只读基线

- 源 GLB：`res://assets/source/environment/validation/task_076/source_glb/building_tea_house_a_validation_01.glb`
- SHA-256：`5d8aa2d4667d14b2129ffbc8d342e56b743d05fdb692bc2eaa3f8db980c6044f`
- 源体积：`76,313,264` bytes
- 源几何：`999,522` triangles
- TASK_090 12 个 GLB/PNG 有效载荷：`304,168,689` bytes（`290.0779 MiB`）
- TASK_090 比例、镜头、构图、`standard_scale=10.5`、入口、道路布局和回滚目录均未修改。

## 自动候选

| 后端/候选 | 三角面 | 几何减少 | 技术合同 | 同镜头人工检查 | 决定 |
|---|---:|---:|---|---|---|
| Blender quadric collapse 60k | 60,000 | 93.9971% | UV 层、材质槽保留 | 屋瓦/立面密集黑点与破面 | reject |
| Blender quadric collapse 80k | 80,000 | 91.9952% | UV 层、材质槽保留 | 屋瓦/立面密集黑点与破面 | reject |
| Blender quadric collapse 100k | 100,000 | 89.9952% | UV 层、材质槽保留 | 屋瓦/立面密集黑点与破面 | reject |
| Blender quadric collapse 120k | 120,000 | 87.9943% | UV 层、材质槽保留 | 仍有明显黑点与破面；未达到 TASK_090 基线 | reject |
| collapse 60k + 退化面清理/法线重算 | 60,000 | 93.9971% | 清理和重算成功 | 黑点仍存在，证明不是单纯旧法线问题 | reject |
| Blender unsubdivide ×2 | 981,093 | 1.8438% | 轮廓保持 | 远超 120k 硬上限 | reject |
| Blender planar dissolve 5°，保护 UV/材质/法线/Seam/Sharp | 637,708 | 36.1987% | 轮廓与边界保持 | 远超 120k 硬上限 | reject |

按 TASK_092 规则，120k 仍无法保持画质时必须停止并报告人工重拓扑/结构拆分需求，不能扩大预算、保留百万面或移动 LOD 距离规避门禁。

## 贴图与载荷

- 因 LOD0 没有通过视觉门禁，未继续生成 active LOD1/LOD2，也未建立三档正式纹理有效载荷。
- 被拒绝候选只位于 `data/world_editor/asset_processor/TASK_092_candidates/`，不计作 active Game Asset。
- 没有向 `Assets_Game/_task092_task090_tea_house_a/` 写入候选，没有三档重复 4K 贴图进入运行时目录。
- `≤50 MiB` 和相对 TASK_090 减少 `≥80%` 的 active payload 验收项状态为 `blocked_by_visual_gate`，不能虚报通过。

## 性能证据

- 固定设备：NVIDIA GeForce RTX 3060，OpenGL 3.3 Compatibility，1280×720。
- 1/10/50 实例的加载、实例化、12 帧平均时间、draw calls、renderer primitives 和可取得的显存监控见 `TASK_092_performance_report.json`。
- TASK_090 声明几何：1/10/50 栋分别为 `999,522` / `9,995,220` / `49,976,100` triangles。
- 被拒绝 120k 候选：1/10/50 栋分别为 `120,000` / `1,200,000` / `6,000,000` triangles。
- 性能数字只证明减面潜力；120k 候选因视觉失败不能晋级。

## 最小相关测试

- Asset Processor 单资产/扫描门禁：PASS，22 个源模型，`28,874,065` 总 triangles，failures=0。
- `mmorpg_world_editor_single_building_vertical_slice_headless_test.gd`：PASS。
- `mmorpg_world_editor_task089_single_chunk_runtime_headless_test.gd`：PASS，碰撞探针命中。
- 非建筑静态 GLB canary（clay jar）：PASS；`383,194 → 4,999` triangles，UV 层与材质槽保留。该 canary 只验证后端基本输入/输出合同，不代表茶馆视觉通过。
- 未运行 17 项 World Editor 全量回归；直接测试未暴露跨模块失败，没有触发扩大范围条件。

## 视觉证据

- `visual/TASK_092/candidates/source_45deg.png`
- `visual/TASK_092/candidates/task090_45deg.png`
- `visual/TASK_092/candidates/lod0_60000_45deg.png`
- `visual/TASK_092/candidates/lod0_80000_45deg.png`
- `visual/TASK_092/candidates/lod0_100000_45deg.png`
- `visual/TASK_092/candidates/lod0_120000_45deg.png`
- `visual/TASK_092/candidates/lod0_60000_normals_45deg.png`

所有截图使用 TASK_090 相同的 1280×720、35° FOV、45°斜俯视语义构图、光照、地面和 `10.5` 比例。

## 恢复与下一步边界

- TASK_090 回滚资产保持原样，当前 Runtime/Catalog/WorldData 无需恢复操作。
- 失败候选可整体隔离保留作为诊断输入；未删除任何基线文件。
- 若用户同意继续，仍应在 TASK_092 内进行屋顶瓦片/梁柱/台阶分区与人工重拓扑或法线烘焙方案，不启动批量村庄或下一任务。
