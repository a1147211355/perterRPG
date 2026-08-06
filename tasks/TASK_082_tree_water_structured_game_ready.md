# TASK_082：树木与流水结构化 GameReady/LOD 输出

任务编号：`TASK_082`

状态：`in_progress`（结构化输出与后台场景接入已完成，等待固定 45 度镜头下的前端视觉验收）

创建时间：2026-08-02

## 目标

修复树木被压缩成不可读团块、流水被压缩成无语义薄片的问题，生成可供 Godot 场景生成器调用的低面数模块化 GLB。原始用户 GLB 只读且不得覆盖。

## 背景与判断

Blender 5.2 检查确认，旧树木 GameReady 版本的包围尺寸接近球体，缺少可读树干；旧流水版本主要是薄片状几何，不能稳定表达河床、河岸和水面边界。因此本任务采用结构化重建作为 validation 版本，而不是继续对旧网格盲目降面。

## 修改范围

- 新增 `scripts/tools/inspect_tree_water_assets_blender.py`：扫描树木/流水的层级、包围盒、面数和结构信号。
- 新增 `scripts/tools/build_tree_water_game_ready.py`：用 Blender 生成树干/主枝/叶簇和河床/河岸/水面/泡沫模块，并输出 LOD0/LOD1/LOD2。
- 更新 `data/world_editor/maps/map.chapter01.sanhe_market.validation.input.json`：三河集验证地图改用结构化 LOD0 树木与流水。
- 更新 `scripts/tools/generate_sanhe_market_validation_scene.gd`：树木使用外部结构化 GLB 实例并挂树干碰撞；流水使用外部结构化 GLB 实例并挂不可行走 Area3D。
- 更新 `scripts/tests/sanhe_market_validation_scene_headless_test.gd`：验证 30 个外部 GLB 实例、16 个结构化树木、1 个结构化流水模块、29 个静态验证碰撞和 0 个占位节点。
- 更新资源目录、资源包 README、TASK_078/TASK_081 和 PROJECT_STATUS，记录输出、状态和待验收边界。

## 输出

- 树木：broadleaf、bamboo、willow、withered 四种变体，共 12 个 LOD 输出。
- 流水：segment、bend、waterfall 三种变体，共 9 个 LOD 输出。
- 总计：21 个结构化 GLB，均位于 `assets/source/environment/validation/task_076/game_ready_glb/`，状态均为 `review_required`。
- 转换报告：`assets/source/environment/validation/task_076/reports/conversion/TASK_082_tree_water_structured_conversion.json`。
- 三河集验证场景：`scenes/generated/validation/maps/map.chapter01.sanhe_market.tscn`。

## 验收标准

- [x] 原始 `source_glb/` 未被覆盖，`source_1m_glb/` 仍按只读约定管理。
- [x] 所有 21 个结构化输出均具备 LOD0/LOD1/LOD2 和转换统计。
- [x] 三河集场景使用外部 GLB PackedScene，不把 GLB 网格复制进 `.tscn`。
- [x] Godot 后台场景测试通过：30 个外部实例、0 个占位节点、16 个树干碰撞、1 个水域不可行走区域、0 个嵌入 ArrayMesh。
- [ ] Godot 前端固定 45 度镜头下完成树冠轮廓、接地、河岸衔接、水面材质和遮挡检查。
- [ ] 前端视觉验收通过后，才允许进入正式运行时资源登记；在此之前不得标记为 `final` 或 `confirmed`。

## 风险与后续

- 当前输出是语义和运行时结构验证版，树叶材质、风动、水流 Shader、泡沫粒子和最终美术细节仍需前端验收。
- 若固定镜头下发现树冠穿插或河岸比例不合适，只调整结构化脚本和变体输出，不修改用户源 GLB。
- 通过视觉验收后，再由后续任务接入正式 `assets/3d/environment/` 运行时目录。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
