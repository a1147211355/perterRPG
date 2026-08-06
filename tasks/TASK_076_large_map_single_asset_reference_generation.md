# TASK_076：第一章大地图与单体环境资源参考图生产

状态：已完成（23 张 validation 参考图已生成、逐张目检并归档；3D 转换与自动场景实现待后续）

类型：大地图参考 / 环境资源参考 / 3D 建模输入 / 资源归档

前置任务：`TASK_074_visual_resource_reset.md`、`TASK_075_environment_reference_auto_scene_pipeline.md`

## 一、目标

根据第一章《枯蝗之年》的故事背景，生成一张大地图区域总览参考图，并为后续 3D 建模准备一批可拆分、可管理、单体清晰的房屋、树木、河流、桥梁和场景道具参考图。

本任务只生产 `validation` 参考图，不直接生成正式运行时场景。用户完成 3D 转换后，模型再由 TASK_075 的自动发现/验证场景管线接入。

## 二、管线选择

- `map_mode`：`scene_mode`（大地图为区域空间参考，运行时仍由 Godot 对象和场景数据组成）。
- `visual_model`：`layered_raster` 参考图；大地图总览作为 foundation/reference，不作为最终运行时底图。
- `runtime_object_model`：`separate_props + y_sorted_props + interactive_scene_objects + scene_hooks`。
- `collision_model`：后续由 3D 模型、碰撞和地图 JSON 明确提供，不从图片像素推断。
- `engine_target`：Godot project-native。
- `art_style`：项目已确认的东方 WOW 风格体量感 + 模块化手绘低多边形中国环境。
- `camera`：固定约 45° 斜俯视 `Camera3D`；单体资产采用建模友好的三分之四视角。

## 三、强制美术规则

### 3.1 单图单资产

从本任务开始，房屋、树木、河流模块、桥梁和场景道具全部一项一图：

- 一张图只能有一个可交付建模主体。
- 不生成多物体混合图、道具合集、九宫格、拼板或多个独立模型同框。
- 单体图不加入其他房屋、树木、桥、船、箱子、灯笼或装饰来“丰富画面”。
- 允许地面接触阴影和极简中性背景；不允许其他可建模物体遮挡主体。
- 大地图可以同时包含多个区域地形、道路和水系，但只作为地图参考图。

### 3.2 建模可用性

- 主体完整可见，底部接地，轮廓清楚。
- 避免极端透视、鱼眼、过度俯视、密集小装饰和互相穿插结构。
- 不生成文字、Logo、水印、UI、角色或武器。
- 所有图片标记为 `validation`，经过用户 3D 转换和 Godot 实机检查后才能考虑 `final`。

## 四、首批资源清单（先列清单，再逐步生成）

### A. 大地图总览（1 张）

| 序号 | 资源 ID | 文件名 | 内容 |
|---|---|---|---|
| A01 | `art.validation.environment.chapter01.world_overview_01` | `chapter01_heluo_campaign_world_overview_validation_01.png` | 第一章河洛—巴蜀—吴会—枯蝗荒原的大地图基础地形、道路和水系总览；不放独立建筑/树木/道具 |

### B. 房屋与大型建筑（4 张，一图一栋）

| 序号 | 资源 ID | 文件名 | 内容 |
|---|---|---|---|
| B01 | `art.validation.environment.building.residence_a` | `building_residence_a_validation_01.png` | 中原村镇普通民居 |
| B02 | `art.validation.environment.building.tea_house_a` | `building_tea_house_a_validation_01.png` | 集市茶舍/客舍 |
| B03 | `art.validation.environment.building.grain_warehouse_a` | `building_grain_warehouse_a_validation_01.png` | 粮仓 |
| B04 | `art.validation.environment.building.waystation_guesthouse_a` | `building_waystation_guesthouse_a_validation_01.png` | 粮道驿站/简易客舍 |

### C. 树木与植被（4 张，一图一个独立植被资产）

| 序号 | 资源 ID | 文件名 | 内容 |
|---|---|---|---|
| C01 | `art.validation.environment.vegetation.broadleaf_tree_a` | `vegetation_broadleaf_tree_a_validation_01.png` | 河洛/中原阔叶乔木 |
| C02 | `art.validation.environment.vegetation.willow_tree_a` | `vegetation_willow_tree_a_validation_01.png` | 水岸垂柳 |
| C03 | `art.validation.environment.vegetation.bamboo_cluster_a` | `vegetation_bamboo_cluster_a_validation_01.png` | 可作为一个整体实例的竹丛资产 |
| C04 | `art.validation.environment.vegetation.withered_tree_a` | `vegetation_withered_tree_a_validation_01.png` | 枯蝗荒原枯树 |

### D. 河流与水体模块（3 张，一图一个水体模块）

| 序号 | 资源 ID | 文件名 | 内容 |
|---|---|---|---|
| D01 | `art.validation.environment.water.stream_segment_a` | `water_stream_segment_a_validation_01.png` | 直线浅溪/河流段 |
| D02 | `art.validation.environment.water.stream_bend_bank_a` | `water_stream_bend_bank_a_validation_01.png` | 单个弯曲河岸模块 |
| D03 | `art.validation.environment.water.waterfall_edge_a` | `water_waterfall_edge_a_validation_01.png` | 小型落差水岸模块 |

### E. 桥梁（2 张，一图一座桥）

| 序号 | 资源 ID | 文件名 | 内容 |
|---|---|---|---|
| E01 | `art.validation.environment.bridge.wood_small_a` | `bridge_wood_small_a_validation_01.png` | 村镇木桥 |
| E02 | `art.validation.environment.bridge.stone_arch_a` | `bridge_stone_arch_a_validation_01.png` | 石拱桥 |

### F. 场景道具（9 张，一图一个道具）

| 序号 | 资源 ID | 文件名 | 内容 |
|---|---|---|---|
| F01 | `art.validation.environment.prop.lantern_a` | `prop_lantern_a_validation_01.png` | 单盏村镇灯笼 |
| F02 | `art.validation.environment.prop.well_a` | `prop_well_a_validation_01.png` | 单口水井 |
| F03 | `art.validation.environment.prop.market_stall_a` | `prop_market_stall_a_validation_01.png` | 单个集市摊位 |
| F04 | `art.validation.environment.prop.grain_basket_a` | `prop_grain_basket_a_validation_01.png` | 单个粮篮 |
| F05 | `art.validation.environment.prop.clay_jar_a` | `prop_clay_jar_a_validation_01.png` | 单个陶罐 |
| F06 | `art.validation.environment.prop.handcart_a` | `prop_handcart_a_validation_01.png` | 单辆木手推车 |
| F07 | `art.validation.environment.prop.bamboo_fence_segment_a` | `prop_bamboo_fence_segment_a_validation_01.png` | 单段竹篱笆 |
| F08 | `art.validation.environment.prop.dock_mooring_post_a` | `prop_dock_mooring_post_a_validation_01.png` | 单根渡口系船桩 |
| F09 | `art.validation.environment.prop.talisman_brazier_a` | `prop_talisman_brazier_a_validation_01.png` | 单个符箓火盆 |

首批总量：`1 + 4 + 4 + 3 + 2 + 9 = 23 张`。

## 五、生成顺序

1. 生成 A01 大地图基础参考图。
2. 生成 B01-B04 房屋。
3. 生成 C01-C04 树木/植被。
4. 生成 D01-D03 河流/水体模块。
5. 生成 E01-E02 桥梁。
6. 生成 F01-F09 场景道具。
7. 每批生成后立即视觉检查、复制到项目目录、保存 Prompt，并更新 manifest。

## 六、归档目录

```text
assets/source/environment/validation/task_076/
├─ chapter01_heluo_campaign_world_overview_validation_01.png
├─ building_*.png
├─ vegetation_*.png
├─ water_*.png
├─ bridge_*.png
├─ prop_*.png
├─ PROMPTS.md
├─ resource_catalog.json
└─ README.md
```

## 七、OpenCode 后续开发指令

用户完成 3D 转换后，程序开发任务按以下顺序执行：

1. 读取本任务 `resource_catalog.json`，只把单体资源记录作为独立资产候选。
2. 扫描 `assets/3d/environment/<content_id>/`，为每个模型生成独立 metadata 和稳定 `asset_id`。
3. 将地图总览图登记为参考来源，不允许将其作为可碰撞运行时地图。
4. 接入 TASK_075 的自动场景生成器，按单体模型、地图 JSON 和确定性 seed 生成验证场景。
5. 生成结果写入 `scenes/generated/validation/`，不覆盖正式场景。

## 八、验收标准

- A01 大地图能够表现第一章主要区域、山脉、河流和道路关系，不依赖文字标注。
- B/C/D/E/F 每张图只有一个独立建模主体，主体不被其他可建模对象遮挡。
- 所有图片 Prompt 可追踪，资源 ID、文件名、内容类别和状态一致。
- 图片均存放于 `assets/source/environment/validation/task_076/`。
- 不生成多物体道具板或混合资源图。
- 图片仅作为 `validation` 建模输入，不能替代 Godot 场景、碰撞、导航和地图数据。
- 归档后 JSON、Markdown 链接和文件完整性检查通过。

## 九、当前记录

- 清单：已建立。
- 单图单资产规范：已同步到 `docs/ART_RESOURCE_HANDOFF.md` 和 `docs/AI_PROMPT_STANDARD.md`。
- 图片生成：已完成；23 张图片已复制到本任务归档目录，并由 resource_catalog.json 记录稳定 ID、文件大小和 SHA-256。
- 逐张目检：已完成；B/C/D/E/F 每张图只保留一个独立建模主体，A01 仅作为多区域总览参考。
- 后续 3D 转换：待用户按 stable asset_id 转换模型、材质和碰撞资源。
- 自动场景生成：待 TASK_075 的 OpenCode 实现接入本目录 catalog。
- 3D 模型转换：待用户执行。
- Godot 自动场景生成：依赖 TASK_075，待模型进入运行时目录。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
