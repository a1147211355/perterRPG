# 世界资产重建计划

版本：v1.1  
更新时间：2026-08-03  
任务：`TASK_094`  
状态：`waiting_user_acceptance`

## 一、目标与当前边界

本计划是世界生成器环境资源重建的唯一生产入口。先完整登记缺口，再严格串行生产；当前只允许处理 `art.validation.environment.terrain.cliff_straight_a` 悬崖直段母版；该资产已按退回意见改用拓扑保持简化并回到用户验收。

当前禁止批量生成其他图片或模型，禁止启动 TASK_095～TASK_104，禁止删除、覆盖、移动或改名旧高模。机器可读单一清单见 [asset_generation_plan.json](../data/world_editor/asset_generation_plan.json)。

## 二、审计结论

- 已只读审计 TASK_076 的 22 个单体环境 validation 资产：4 建筑、4 植被、3 旧水体混合模型、2 桥梁、9 道具。
- 22 个旧资产均有稳定 ID 和源 GLB；多数源模型约 38 万～100 万 triangles，四类植被约 63 万～454 万 triangles，水体模型需要结构拆分。它们不再作为普通环境资产的默认生产基线。
- 当前正式 Asset Database 只激活 TASK_090 的茶馆 validation 闭环；WorldData v2 已具备 Terrain 数据段和对象分类边界，但当前 Generator 主要识别 Buildings、Props、Trees、Rocks，缺类时仍存在旧的 Props 降级逻辑。TASK_094 只登记缺口，不修改这些公共合同。
- 所有旧资产统一标记为 `legacy_pending_retirement` 语义：替代项未逐件通过前必须原位保留；退役必须另建精确文件/引用/恢复清单。
- 本计划登记 87 个生产项：13 个程序/材质项、74 个 GLB 模型项。当前只处理的悬崖直段 GLB 已到位并完成单资产门禁，其他 73 个 GLB 项仍保持 `planned`。

## 三、系统与模型边界

| 类别 | 数量 | 交付 | 说明 |
|---|---:|---|---|
| Terrain/地表 | 8 | 程序系统 1 + 可平铺材质 7 | 高度场/Chunk 与草地、干草、泥土、石地、沙地、农田、河床；不制作整张地图 GLB |
| 道路主体 | 1 | spline/材质系统 | 道路曲线、宽度与地表投射；台阶、路缘、桥头等才制作 GLB |
| 动态水体 | 3 | spline/区域网格/Shader/VFX | 河流、湖池、瀑布水幕；不制作整条固定水体高模 |
| 植被散布 | 1 | MultiMesh 规则系统 | 密度、坡度、水边距离与 Zone 规则 |
| 岩壁/岩石/洞口 | 12 | GLB | 悬崖 5、岩石/洞口 7 |
| 河岸/瀑布承托 | 9 | GLB | 河岸 7、瀑布承托与湿岩 2（另有顶部岩计入岩石） |
| 道路/结构/桥梁 | 13 | GLB | 结构 11、桥梁 2 |
| 植被模型 | 10 | GLB | 树木 4、灌木/芦苇/草花/作物簇 6 |
| 建筑 | 10 | GLB + 后续 Prefab | 民居 3、茶馆、客舍、粮仓、商铺、工坊、祠庙、医棚 |
| 道具 | 22 | GLB | 市场、村落、农田、河岸四组 |

## 四、完整缺口清单

以下 ID 全部已写入机器清单，每项均含用途、Hunyuan 档位、源路线、LOD0/1/2、贴图预算、宽高深、Zone、变体数、依赖、状态和旧资产替代关系。

### 4.1 程序与材质（不制作 GLB）

- Terrain：`system.environment.terrain.heightfield_chunks`。
- 地表材质：`material.environment.surface.grass`、`dry_grass`、`mud`、`stone`、`sand`、`farmland`、`riverbed`。
- 道路：`system.environment.road.spline`。
- 水体：`system.environment.water.river_spline`、`system.environment.water.area`、`system.environment.water.waterfall_vfx`。
- 植被散布：`system.environment.vegetation.multimesh`。

### 4.2 岩壁、岩石与洞口

- 悬崖：`art.validation.environment.terrain.cliff_straight_a`、`cliff_inner_corner_a`、`cliff_outer_corner_a`、`cliff_end_a`、`cliff_top_cap_a`。
- 岩石：`rock_slope_a`、`boulder_large_a`、`rubble_cluster_a`、`cave_entrance_a`。
- 瀑布承托：`art.validation.environment.waterfall.top_rock_a`、`bottom_rock_a`、`wet_rock_cluster_a`。

### 4.3 河岸

- `art.validation.environment.bank.straight_a`
- `art.validation.environment.bank.inner_corner_a`
- `art.validation.environment.bank.outer_corner_a`
- `art.validation.environment.bank.ford_a`
- `art.validation.environment.bank.rocky_a`
- `art.validation.environment.bank.dock_a`
- `art.validation.environment.bank.bridgehead_a`

### 4.4 道路、结构与桥梁

- 道路结构：`art.validation.environment.structure.stair_a`、`curb_straight_a`、`curb_corner_a`、`ramp_a`。
- 桥梁：`art.validation.environment.bridge.stone_arch_b`、`wood_small_b`。
- 围墙：`art.validation.environment.structure.wall_straight_a`、`wall_corner_a`、`wall_end_a`、`wall_gate_a`。
- 其他结构：`art.validation.environment.structure.bamboo_fence_b`、`paifang_a`、`dock_platform_a`。

### 4.5 植被

- 树木：`art.validation.environment.vegetation.broadleaf_tree_b`、`willow_tree_b`、`withered_tree_b`、`bamboo_cluster_b`。
- 植被簇：`art.validation.environment.vegetation.shrub_a`、`reed_a`、`grass_cluster_a`、`flower_cluster_a`、`rice_crop_a`、`wheat_crop_a`。

树叶、透明材质和批量散布必须走植被专项结构，不套用封闭单网格建筑流程。

### 4.6 建筑

- 民居：`art.validation.environment.building.residence_b`、`residence_c`、`residence_d`。
- 功能建筑：`tea_house_b`、`guesthouse_b`、`grain_warehouse_b`、`market_shop_a`、`workshop_a`、`shrine_a`、`medical_tent_a`。

建筑后续必须补齐语义尺寸、入口 connector、占地、碰撞、遮挡策略和 Zone 白名单；TASK_094 不制作这些 Prefab。

### 4.7 道具

- 市场：`art.validation.environment.prop.market_stall_b`、`lantern_b`、`cargo_crate_a`、`basket_b`、`cloth_banner_a`。
- 村落：`well_b`、`clay_jar_b`、`handcart_b`、`firewood_stack_a`、`bench_a`、`signpost_a`、`talisman_brazier_b`。
- 农田：`haystack_a`、`farm_tools_a`、`grain_sack_a`、`field_fence_a`、`scarecrow_a`。
- 河岸：`dock_mooring_post_b`、`boat_small_a`、`fishing_net_a`、`fish_basket_a`、`wood_pile_river_a`。

## 五、统一生产预算

| 类型 | 在线选项 | LOD0 / LOD1 / LOD2 | 贴图 |
|---|---:|---:|---:|
| 岩壁、洞口、大型岩石、河岸 | 5万 | 50k / 20k / 8k triangles | 2K PBR |
| 普通建筑 | 5万 | 60k / 30k / 12k | 2K PBR |
| 桥梁、牌坊、码头、大型结构 | 5万 | 50k / 25k / 10k | 2K PBR |
| 大型树木、竹簇 | 5万，专项结构 | 30k / 15k / 6k | 2K 叶片专项 |
| 灌木、芦苇、作物簇 | 5万，处理器大幅优化 | 10k / 5k / 2k | 1K～2K |
| 中型道具 | 5万 | 20k / 10k / 4k | 1K～2K |
| 小型重复道具 | 5万 | 8k / 4k / 1.5k | 1K |

所有尺寸均按 `width × height × depth` 米记录。在线“5万”只代表生成档位，真实 faces/triangles、材质和贴图必须在 GLB 到位后扫描。

## 六、Zone 合同

当前计划只使用机器清单中登记的通用生产标签：`market`、`village_center`、`outskirts`、`farmland`、`riverside`、`river`、`ford`、`dock`、`waterfall`、`road`、`landmark`、`all`。它们服务三河集已确认的集市、粮仓、渡口、客舍、医棚和使者驻点空间用途，不新增正式地图地名；TASK_103 接入前仍属生产标签。

## 七点五、生成前资产合同门禁

每个参考图/GLB 资产必须先创建 `asset_request.json`，并作为 `asset_generation_plan.json` 对应条目的执行副本保存。合同产生 Prompt、Hunyuan 档位、文件名/投放目录、处理器 Profile、LOD、材质、碰撞、尺寸和验收镜头；导入时只使用稳定 `asset_id` 配对。缺合同、ID/源路径不匹配、语义冲突或 Profile 未注册时处理器直接 `blocked/review_required`，自动分类只记录建议。

当前悬崖合同：`assets/source/environment/validation/task_094/contracts/terrain_cliff_straight_a/asset_request.json`。它锁定 `environment/terrain/cliff`、`natural_stone`、`forced_zero`、`terrain_cliff`、`5万`、`50k/20k/8k`、`8m × 4m × 2.5m`、左右拼接/顶部地形连接/底面闭合、`G=Roughness/B=Metallic`，以及 `blender_decimate_collapse_qem`。

## 七、旧资产替代与恢复

| 旧组 | 数量 | 新路线 | 处理规则 |
|---|---:|---|---|
| 建筑 A 组 | 4 | TASK_101 中面数新母版 | 原位保留，逐件验收后才可另建退役任务 |
| 植被 A 组 | 4 | TASK_100 植被专项结构 | 原位保留，不以普通封闭网格强降面代替 |
| 旧水体混合模型 | 3 | TASK_097 动态水 + TASK_098 岸/岩结构 | 原位保留，水和岸拆分后再评估退役 |
| 桥梁 A 组 | 2 | TASK_099 中面数新母版 | 原位保留 |
| 道具 A 组 | 9 | TASK_099/102 中面数替代 | 原位保留 |

22 个旧 ID、源 Catalog 与一对多替代关系已逐条登记在 JSON 的 `legacy_assets`。本任务不修改 Catalog active 条目、WorldData 引用或旧文件路径。

## 八、严格串行生产计划

1. `TASK_094`：完整清单 + 悬崖直段母版；当前唯一活动项。
2. `TASK_095`：Terrain 与 7 类地表材质。
3. `TASK_096`：岩壁、岩石与洞口。
4. `TASK_097`：动态水体。
5. `TASK_098`：河岸与瀑布承托结构。
6. `TASK_099`：道路与村落结构。
7. `TASK_100`：植被。
8. `TASK_101`：建筑。
9. `TASK_102`：道具。
10. `TASK_103`：Prefab、Catalog 与生成规则。
11. `TASK_104`：三河集单 Chunk 综合验收。

当前任务进入交付门禁前不得启动下一项；悬崖母版即使通过，也不自动授权 TASK_095。

## 九、悬崖直段母版投放与门禁

参考图：[terrain_cliff_straight_a_validation_01.png](../assets/source/environment/validation/task_094/references/terrain_cliff_straight_a_validation_01.png)

参考图符合一图一资产、完整无遮挡、背景简洁、正面/顶部/侧面和接地边界可判断的门禁。单图仍不能证明实际背面、底面闭合和左右端无缝，这些必须在 GLB 到位后验证。

用户唯一操作：使用 5万档生成 `GLB + PBR`，旋转检查后把文件放入：

`res://assets/source/environment/validation/task_094/source_glb/terrain_cliff_straight_a_validation_01.glb`

GLB 到位后固定执行：

`源扫描 → asset_processor_batch_runner.gd → 独立 Assets_Game → LOD/碰撞/metadata/报告 → Godot 导入 → 固定斜俯视单资产/人物比例/LOD 距离截图 → waiting_user_acceptance`

本次源扫描确认 30.8 MB、50,000 triangles、3 张 4096×4096 PBR 贴图；合同绑定的 Asset Processor 输出 LOD0 50,000（保留源几何）、LOD1 19,999、LOD2 8,000 triangles，LOD1/2 均使用 Blender QEM 并保护 Normal/Material/Seam/UV 边界，贴图为 2048×2048，并生成 1 个 mesh 碰撞。合同尺寸比例已写入 GameReady 包装场景，运行时 bounds 复核为 `8m × 4m × 2.5m`，metadata 的 `contract_dimensions_applied=true`。非金属门禁强制 `metallicFactor=0`、合法低中高光和粗糙度 0.65～0.9，MR 报告明确 G/B 通道并将 B 归零；源 SHA-256 为 `3CE6A33DF814B5AD3CE4C88D81184BA4B3A72906F9569DD4EEFDF983EE1AC108`，源文件未被覆盖。

Godot 4.7.1 已加载独立验证场景，Base Color、Normal、Roughness 三类贴图在三档 LOD 均有绑定。直接运行入口：

`res://assets/source/environment/validation/task_094/validation/terrain_cliff_straight_a_validation.tscn`

关键证据位于 `res://assets/source/environment/validation/task_094/screenshots/`，其中包含 LOD0 近景、LOD1/LOD2 近景和源模型材质/修复后 LOD0 同镜头对比图。当前资产保持 `validation/review_required`，任务状态为 `waiting_user_acceptance`；不得启动 TASK_095。
