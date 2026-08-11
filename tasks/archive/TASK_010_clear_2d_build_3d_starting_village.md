# TASK 010

任务编号：

TASK_010

任务名称：

清理旧 2D 表现内容并建立 Blender → Godot 3D 初始村镇固定资产管线

状态：

[ ] 未开始
[ ] 规划中
[x] 开发中
[ ] 待审核
[ ] 已完成

计划日期：

2026-07-29

---

# 一、需求分析

用户明确要求：

1. 清除项目现有的旧 2D 表现、地图和资源生产内容，不再继续维护旧 2D 原型。
2. 新建一个 3D 初始村镇，使用固定约 45° 摄像机。
3. 通过 Blender MCP 进行建模。
4. 将建模结果整理为可长期复用的固定资产，并接入 Godot。
5. 项目方向保持 WOW 风格、纯中国元素、非 Q 版东方回合制 RPG。

本任务不删除与表现层无关、可被 3D 战斗复用的规则层、数据层和测试层，避免重复实现五人回合制核心。

---

# 二、旧 2D 内容清理范围

## 计划删除的项目内容

以下内容属于旧 2D 表现或 2D 地图生产链，建立新的 3D 场景入口后删除：

- `node_2d.tscn`
- `scenes/eastern_village_start.tscn`
- `scenes/misty_valley_village_v2_start.tscn`
- `scenes/main.tscn`（旧单人战斗表现入口）
- `scripts/eastern_village_start.gd`
- `scripts/misty_valley_village_start.gd`
- `scripts/village_player.gd`
- `scripts/character_visual.gd`
- `scripts/main.gd`
- `scripts/battle_controller.gd`
- `scripts/battle_ui.gd`
- `scripts/assemble_brute_eastern_*.py`
- `scripts/build_eastern_village_preview_v3.py`
- `scripts/create_brute_eastern_v5_run_guide.py`
- `scripts/rebuild_brute_walk_atlas.py`
- `scripts/map_kits/`
- `data/map/`
- `data/art/`
- `archive/legacy_map_kits_20260728/`
- `tasks/TASK_002_village_camera_layout.md`
- `tasks/TASK_003_village_reference_replica.md`

关联的 `.uid` 文件随对应脚本一并清理；删除前必须再次解析真实路径并确认不包含新的 3D 文件。

## 明确保留并复用的内容

- `scripts/battle/`
- `scripts/party/`
- `scripts/data/`
- `scripts/tests/`
- `scripts/ui/`
- `scenes/battle/debug_5v3_battle.tscn`
- `data/actors/`
- `data/skills/`
- `data/encounters/`
- `docs/`
- `assets/generated/concept/` 中的 3D 村镇概念参考图

这些内容不依赖旧 2D 地图表现，后续用于 3D 场景、战斗入口和五人回合制闭环。

`third_party/open_rpg_candidates/` 为第三方源码/许可证存档，不接入项目；除非用户另行要求，不在本任务中删除或使用。

---

# 三、3D 初始村镇目标

## 场景范围

首轮只制作可运行的最小初始村镇，不制作完整开放世界：

- 中央可行走广场。
- 一条主街和一条连接水岸的支路。
- 村镇入口。
- 一组可复用中国传统木构建筑模块。
- 一处水岸、桥梁或码头作为空间识别点。
- 简单山体/林木背景和地面材质。
- 玩家出生点、NPC 占位点、战斗入口占位点和出村出口。

## 视觉合同

- WOW 风格化 3D 体积感、材质层次、强轮廓和史诗氛围。
- 仅使用中国建筑、服饰、器物、山水、神话、纹样和色彩元素。
- 非 Q 版；角色和建筑使用中等写实的比例关系，避免卡通幼态化。
- 运行时采用固定约 45° 的 `Camera3D` 斜俯视镜头。
- 不复制任何具体商业游戏资产，只借鉴抽象的体积、材质和氛围语言。

---

# 四、Blender 固定资产合同

## Blender 场景组织

- `COLLISION`：碰撞代理，不参与最终渲染。
- `ENV_TERRAIN`：地形、道路、水岸和桥梁。
- `ENV_ARCHITECTURE`：建筑主体、屋顶、门窗、台阶和围墙。
- `ENV_PROPS`：灯笼、木箱、摊位、石井、旗幡、农具等可复用道具。
- `ENV_NATURE`：树木、竹林、灌木、花草和岩石。
- `EXPORT`：待导出的固定资产集合。

## 资产命名

使用稳定名称：

`CN_Village_<Category>_<AssetName>_<Variant>`

示例：

- `CN_Village_Building_TeaHouse_A`
- `CN_Village_Prop_Lantern_A`
- `CN_Village_Structure_StoneBridge_A`
- `CN_Village_Nature_BambooCluster_A`

## 导出要求

- 优先使用 GLB/glTF 导出到 `tmp/test_assets/3d/village/`。
- 每个固定资产可独立实例化，不能只保留一张不可拆分的完整场景图。
- 资产保留材质槽、原点、尺寸单位和实例命名。
- 碰撞代理单独导出或在 Godot 中生成可审计的 `StaticBody3D` 碰撞。
- 资产目录必须包含 manifest，记录资产 ID、来源、版本、材质、碰撞和使用场景。

---

# 五、Godot 接入合同

- 新建 `Node3D` 村镇场景作为项目主入口。
- 使用 `Camera3D` 固定约 45° 斜俯视角，镜头参数集中管理。
- 使用 `CharacterBody3D` 玩家占位体，先完成移动、地面碰撞和出生点。
- 建筑、桥梁、水岸和道具使用独立 `PackedScene` 或可复用场景实例。
- 场景保留与 `PartySystem`、`BattleCoordinator` 和战斗 UI 的连接预留。
- 不在 3D 表现节点中写入战斗规则；战斗核心继续复用已有规则层和数据层。

---

# 六、执行顺序

1. [x] 已接入并确认可调用的 Blender MCP。
2. [x] 已建立资产目录、manifest 和 Blender 场景命名合同。
3. [x] 已在 Blender 中创建最小模块化村镇资产集并固化导出版本。
4. [x] 已在 Godot 中建立 3D 主场景、固定 `Camera3D`、地面、碰撞和出生点。
5. [x] 已确认 3D 场景可加载后清理旧 2D 表现内容。
6. [ ] 接入旧有五人战斗核心的入口预留并完成玩家移动、碰撞、镜头和资产复用 QA。

---

# 七、验收标准

## 清理验收

- 旧 2D 场景、地图数据、2D 资源生产脚本和旧验证包不再存在。
- `project.godot` 不再指向旧 2D 主场景。
- 规则层、数据层、战斗 UI 和测试仍可被 3D 入口引用。

## 3D 资产验收

- Blender 场景中存在可独立复用的地形、建筑、桥梁/水岸、自然和道具资产。
- GLB/glTF 文件、manifest 和版本信息齐全。
- 资产有稳定命名、正确原点、材质槽和碰撞代理。

## Godot 验收

- 项目可加载新的 `Node3D` 主场景。
- 固定约 45° `Camera3D` 下村镇空间层次清晰。
- 玩家 `CharacterBody3D` 能在地面移动并受到碰撞约束。
- 建筑和道具可重复实例化，新增实例不需要复制网格数据。
- 无界面加载检查、前台画面检查和资产引用检查通过。

---

# 八、本次垂直切片执行记录

2026-07-29 已通过 Blender MCP 完成第一栋房屋资产：

- 资产 ID：`art.asset.village.building.residence_a`
- Blender 集合：`CN_Village_Building_Residence_A`
- 模型部件：50 个
- 材质：9 个
- Blender 碰撞代理：3 个
- 尺寸：约 `8.28m × 6.275m × 4.69m`
- 风格：WOW 风格体积感、纯中国木构民居、非 Q 版
- 输出：`.blend` 源文件、`.glb` 固定资产、预览 PNG 和 manifest

已建立 Godot 验证入口：

- `scenes/3d/starting_village_house_validation.tscn`
- `scripts/3d/house_validation.gd`
- `project.godot` 已暂时切换到该 3D 验证场景。
- Godot 已完成 GLB 导入，编辑器导入检查和主场景无界面启动检查通过。
- 场景内包含固定约 45° `Camera3D`、地面、房屋碰撞代理、光照和验证标签。

当前仍需用户前台确认房屋比例、镜头构图、材质观感和碰撞边界；资产状态保持 `validation`，尚未提升为 `confirmed`。

---

# 九、本次清理与村镇组装执行记录

2026-07-29 已按用户确认完成旧 2D 内容清理：

- 已删除旧 2D 场景、旧单人表现入口、角色/地图表现脚本、2D 资源生产脚本、地图数据目录、旧验证包和 `TASK_002`/`TASK_003`。
- 已删除上述脚本对应的 `.uid` 文件，并验证目标路径均不存在。
- 已保留 `scripts/battle/`、`scripts/party/`、`scripts/data/`、`scripts/tests/`、`scripts/ui/`、五人战斗场景、角色/技能/遭遇数据、`docs/` 和 3D 概念参考图。
- `third_party/open_rpg_candidates/` 仍是未接入项目的第三方源码/许可证存档，不参与运行和设计；本任务未删除它。

2026-07-29 已通过 Blender MCP 完成起始村镇固定资产集：

- 地形：`CN_Village_Terrain_Base_A.glb`，包含草地、主路、中央广场、水面和岸线。
- 结构：`CN_Village_Structure_Paifang_A.glb`、`CN_Village_Structure_StoneBridge_A.glb`。
- 道具：`CN_Village_Prop_Well_A.glb`、`CN_Village_Prop_Lantern_A.glb`。
- 自然：`CN_Village_Nature_Bamboo_A.glb`、`CN_Village_Nature_Tree_A.glb`。
- 已保存 Blender 总资产库 `CN_Village_Starter_Asset_Library.blend`，并写入 `starting_village_asset_manifest.json`。

2026-07-29 已完成 Godot 起始村镇组装第一切片：

- 主场景：`scenes/3d/starting_village.tscn`。
- 场景脚本：`scripts/3d/starting_village.gd`。
- `project.godot` 已将主入口切换为起始村镇场景。
- 场景包含两栋可复用住宅、入口牌坊、跨水石桥、水井、四盏灯笼、竹丛、树木、地面/建筑/桥梁/道具碰撞代理、玩家出生点、战斗入口点和出村点。
- Godot GLB 导入和无界面主场景启动检查通过；资产及村镇组合仍保持 `validation`。

---

# 十、当前阻塞与下一步

- 当前无 Blender MCP 工具阻塞。
- 旧 2D 内容已清理，运行入口已切换为 3D 起始村镇。
- 小型基线切片已完成；扩展工作已转入 `TASK_011_expand_starting_village_10x.md`，由该任务负责新增建筑、水系、草地和大面积村镇组装。后续以扩展主场景的用户前台确认、`CharacterBody3D` 玩家移动和村镇交互为准。

---

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
