# TASK_090：验证建筑比例、材质与 LOD 质量返工

任务编号：`TASK_090`

状态：`completed`

前置任务：`TASK_085`、`TASK_086`、`TASK_089`

## 目标

只完成当前最小垂直切片的视觉返工：

```text
原茶馆 GLB
→ 现有 Asset Processor 强制门禁
→ 每资产 asset_metadata.json
→ Registry Builder 生成只读 Asset Catalog
→ 现有 World Generator / Placement Solver
→ WorldData v2 单 Chunk
→ 现有 WorldStreamRuntime / Runtime Adapter
→ 1.55m validation proxy 围绕建筑移动并碰撞
```

本任务不是角色正式管线、NPC、Gameplay、批量村庄、完整 AI World Designer 或大地图 Streaming。

## 用户补充约束的处理结论

1. `tea_house_b` 是低面数新候选，视觉上不如原模型，已判定失败；它不进入 Asset Catalog、WorldData 或运行时资产池。
2. 原 `tea_house_a` 源模型保留为唯一 active validation 资产。原文件仍在只读源目录，旧 TASK_084/TASK_086 Game Asset 保留作回滚基线。
3. 旧处理器的确定性顶点聚类会把屋檐、瓦片、梁柱和 UV 破坏成融化条纹。现有 Processor 新增显式保真选项：
   - LOD0 保留源几何、法线、UV 和 4096 PBR 贴图。
   - 本验证资产的 LOD1/LOD2 暂时同样保留源几何，阻止未经视觉验证的聚类结果进入运行时。LOD 结构和切换契约保留，但质量简化延期到经过视觉门禁的算法。
4. 茶馆按语义尺寸确定统一运行时比例 `standard_scale=10.5`，不是统一 5m：
   - 宽 `9.266m`
   - 深 `5.161m`
   - 屋脊/整体高 `7.607m`
   - 门净高记录为 `2.25m`
   - 人物参考高 `1.55m`
5. `runtime_bounds_m`、`footprint`、碰撞包装、门连接点、道路入口和 WorldData 对象记录一起更新。
6. 人物只作为 `validation_proxy`，视觉、碰撞和脚底均使用 `PLAYER_REFERENCE_HEIGHT_M=1.55` 与 `PLAYER_COLLISION_RADIUS_M=0.28`，不宣称正式角色完成。

## 现有模块复用范围

必须复用且不得另建平行系统：

- `scripts/tools/asset_processor_batch_runner.gd`
- `addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd`
- `scripts/tools/optimize_validation_glb.py`
- `addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd`
- `addons/mmorpg_world_editor/asset_metadata/asset_catalog_builder.gd`
- `addons/mmorpg_world_editor/asset_metadata/placement_solver.gd`
- `addons/mmorpg_world_editor/validation/world_validator.gd`
- `WorldData/chapter01/sanhe_market/`
- `scripts/map/world_stream_runtime.gd`
- `scripts/map/world_stream_manager.gd`
- `scripts/map/world_data_runtime_entry.gd`
- `scripts/3d/player_controller.gd`

每资产 `asset_metadata.json` 是权威数据源；`data/world_editor/asset_database.json` 只由 Registry Builder 生成。

## 修改文件

代码与验证：

- `scripts/tools/optimize_validation_glb.py`
- `scripts/tools/asset_processor_backend.py`
- `addons/mmorpg_world_editor/asset_processor/asset_backend_adapter.gd`
- `addons/mmorpg_world_editor/asset_processor/asset_processor_pipeline.gd`
- `scripts/tools/asset_processor_batch_runner.gd`
- `addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd`
- `addons/mmorpg_world_editor/asset_processor/asset_lod_switcher.gd`
- `scripts/map/world_data_runtime_entry.gd`
- `scripts/tests/mmorpg_world_editor_single_building_vertical_slice_headless_test.gd`
- `scripts/tests/mmorpg_world_editor_task089_single_chunk_runtime_headless_test.gd`
- `scripts/tests/mmorpg_world_editor_task090_visual_capture.gd`

数据与报告：

- `Assets_Game/_task090_task089_tea_house_a/building_tea_house_a_validation_01/asset_metadata.json`
- `WorldData/chapter01/sanhe_market/chunks/0_0.json`
- `data/world_editor/asset_database.json`
- `data/world_editor/asset_processor/TASK_090_tea_house_a_asset_processor_gate.json`
- `data/world_editor/asset_processor/visual/TASK_090/`

失败候选保留作审计证据，但不接入正式索引：

- `assets/source/environment/validation/task_090/source_glb/building_tea_house_b_validation_01.glb`
- `Assets_Game/_task090_task089/building_tea_house_b_validation_01/`

## 测试方式

1. 对原 `tea_house_a` 执行 `asset_processor_batch_runner.gd`，使用 `model_filter` 只处理一个模型，检查门禁报告、LOD 路径、碰撞包装、源哈希和 4096 贴图。
2. 运行 Godot 独立导入，再运行：
   - `mmorpg_world_editor_single_building_vertical_slice_headless_test.gd`
   - `mmorpg_world_editor_task089_single_chunk_runtime_headless_test.gd`
3. 检查：
   - 三个 LOD PackedScene 均可加载；
   - 运行时保留 `asset_id`，实际读取 Catalog 的 `runtime_scene_path`；
   - Base Color、Normal、Roughness 实际绑定，未使用 building material override；
   - proxy 实际高度、碰撞高度、半径和脚底一致；
   - 玩家移动、接地和建筑碰撞有效；
   - WorldData v2 保存并重新加载后尺寸、连接点和稳定 object_id 不变；
   - 相同 seed 生成结果一致；
   - World Validator 无阻断错误。

## 固定 45° 视觉验收

由 `mmorpg_world_editor_task090_visual_capture.gd` 使用真实 OpenGL 窗口生成 1280×720 证据，源模型、LOD0/1/2 使用相同相机、距离、光照、地面和 `standard_scale=10.5`：

- `source_model_45deg.png`
- `processed_lod0_45deg.png`
- `processed_lod1_45deg.png`
- `processed_lod2_45deg.png`
- `runtime_single_chunk_overview_45deg.png`
- `runtime_proxy_front_door_45deg.png`
- `runtime_proxy_steps_45deg.png`
- `runtime_proxy_side_45deg.png`
- `runtime_collision_ground_45deg.png`
- `visual_acceptance_report.json`

报告必须记录实际启用 LOD、建筑最终宽/高/深、人物高度/碰撞尺寸、每级三角面数、贴图分辨率、材质数量和真实纹理绑定路径。截图只作为人工验收证据，不自动把 validation 资产升级为 confirmed/final。

## 验收标准

- 建筑与 1.55m 人物的比例可读，门、台阶、屋檐和道路关系合理。
- 原模型与处理后 LOD0 轮廓、硬边、法线、UV 和主要装饰结构一致，不出现破碎、融化、脏乱条纹。
- LOD1/LOD2 不得使用已经证明会破坏建筑的暴力顶点聚类；当前可暂时保留源几何。
- 材质不是白模；Base Color、Normal、Roughness 真实绑定且色彩空间正确。
- 建筑接地、碰撞、入口朝向道路、占地和连接点一致。
- 保存/重载、一致 seed、Runtime 单 Chunk 和原有回归测试保持通过。
- 状态保持 `validation` / `review_required`，任务保持 `waiting_user_acceptance`，等待用户确认比例、清晰度、材质和整体观感。

## 回滚方案

- 源 GLB 保持只读，不删除或覆盖 TASK_076 源文件。
- 若 TASK_090 视觉不通过，将 WorldData 和 Catalog 的 active metadata 路径恢复到旧 `tea_house_a` 回滚输出；删除/移出本任务新增的输出、报告和截图即可。
- `tea_house_b` 只标记为失败候选，不设置为 `replacement_id`，不进入 Catalog。
- 不使用 `git reset --hard`、批量删除或覆盖无关模块。

## Codex 验收记录（2026-08-03）

审核结论：`通过本轮技术与视觉返工审核，等待用户最终视觉确认`。

- 五份关键 JSON 可正常解析：视觉报告、资产 metadata、Asset Processor gate、WorldData Chunk 和只读 Asset Catalog。
- Godot 4.7.1 最小相关测试通过：`mmorpg_world_editor_task089_single_chunk_runtime_headless_test.gd`、`mmorpg_world_editor_single_building_vertical_slice_headless_test.gd`。
- 源模型与处理后 LOD0 同镜头一致；运行时人物、门、台阶和建筑比例明显改善，未见旧版融化、破碎或白模问题。
- 未运行 17 项全量 World Editor 回归：本轮复核未发现跨模块失败信号，两项直接相关测试已经覆盖 Catalog → WorldData → Runtime 单 Chunk 和碰撞/材质关键链路。
- 本审核不代表正式性能 LOD 完成。LOD0/1/2 当前均保留约 999,522 三角面和 4096 贴图，只能作为保证画质的 validation 基线；质量可接受的减面与远景资源预算必须另立后续任务。
- 在用户确认比例、清晰度、材质和整体观感前，任务继续保持 `waiting_user_acceptance`，资产继续保持 `validation/review_required`。

## 用户验收记录（2026-08-03）

- 用户确认：“画面可以了”。TASK_090 的比例、清晰度、材质和整体观感验收通过，任务状态更新为 `completed`。
- 用户同时指出性能可能仍不合格。该判断与资产报告一致：LOD0/1/2 均约 999,522 三角面，三档均使用 4096 PBR 贴图，当前输出不能作为批量世界资产的性能基线。
- TASK_090 只完成视觉质量返工；资产继续保持 `validation/review_required`，不得进入正式批量 Generator 池。质量保持型 LOD、纹理复用和性能预算作为后续独立任务候选，尚未授权开始。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
