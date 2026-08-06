# TASK 004

任务编号：

TASK_004


任务名称：

WOW 风格纯中国元素 3D 模块化地图素材库与 AI 工作流验证


状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[ ] 已完成

[x] 已暂停并归档验证包


阶段：

Pre-Alpha 地图素材生产管线验证

当前说明：

2026-07-28 用户临时改变路线，先暂停地图管线并验证核心玩法。本任务的已生成验证包已移至 `archive/legacy_map_kits_20260728/`，不参与当前活动资源；项目自有玩法确认后再决定是否恢复，或彻底删除归档内容。恢复时必须按最新的 WOW 风格、纯中国元素、3D 和固定约 45° 摄像机目标重做资源合同。


负责人：

系统架构师与技术美术设计，OpenCode 实现 Godot 工具和导入，Codex 审核，QA 与用户验收


创建时间：

2026-07-28


---

# 一、任务目标

## 背景

此前用户反馈“生成完整地图参考图，再摆放若干独立贴图”的方式与目标画面的场景层次、建筑规模、遮挡关系和可编辑性偏差较大；该旧参考已不再作为当前风格依据。

用户希望 AI 生产基础地形、结构件、建筑和装饰元素，由用户在 Godot 中自行组装地图，而不是由 AI 直接生成完整地图。

WOW 风格的具体制作工具和私有生产流程不作为本任务假设；本任务只借鉴可观察到的 3D 体积感、材质层次、强轮廓、固定约 45° 斜俯视、分层遮挡和模块化场景特征，并建立只使用中国元素的原创东方 RPG 素材体系。不得复制《魔兽世界》或其他作品的具体资产。

## 用户价值

- 用户可以像搭积木一样自由设计村庄、道路和建筑布局。
- 同一套资源可以复用于后续地图，不必每张地图重新生成整图。
- AI 负责耗时的素材探索、变体和整理，用户保留地图创作权。
- 碰撞、入口、交互和遮挡随组件复用，减少手工返工。

## 功能目标

建立并验证：

- 可拼接的 3D 地形网格、材质和场景组件。
- 可拼装的地台、台阶、围墙、桥梁等结构件。
- 可拖放的分层建筑 PackedScene。
- 可复用的 3D 装饰/交互道具。
- Godot 素材目录场景。
- AI 生成、后处理、manifest、导入和实机 QA 的完整流程。


---

# 二、参与角色

## 游戏制作人

确认素材库优先级和最终视觉方向。

## 游戏设计师

确认地图组装需要的道路、入口、功能区和可行走规则。

## 系统架构师

确定 Node3D、PackedScene、碰撞、导航、固定 Camera3D、遮挡、场景钩子和资源 ID 边界。

## 程序开发工程师

实现 Godot 3D 场景资源目录、导入/校验脚本和固定镜头测试场景。

## 美术资源开发师 / 技术美术

定义 WOW 风格的中国元素、材质、光照、网格、接地、拆层、提示词和资源验收标准。

## QA 测试工程师

验证拼接、比例、碰撞、遮挡、入口和资源可追踪性。


---

# 三、设计方案

采用：

`modular_terrain + layered_3d_scene + node3d_props + interactive_scene_objects + foreground_occluders + scene_hooks`

资源分为：

1. 3D 地形网格、材质和场景组件。
2. 地台、台阶、围墙、桥梁等结构件。
3. 分层建筑 PackedScene。
4. 装饰与交互道具。

完整生产合同见：

`docs/MAP_ASSET_PIPELINE.md`

当前青溪村整图与 `TASK_003` 保留为历史构图/技术验证，不再作为最终地图生产方式。用户实机截图只用于判断镜头、比例、空间层次和制作方法，不直接复制具体资产。


---

# 四、技术方案

## 涉及模块

- Godot `Node3D`、`MeshInstance3D` 和 `PackedScene`
- Godot `StaticBody3D`、`CollisionShape3D` 和导航组件
- Godot `Camera3D`、遮挡组件和 `AnimationPlayer`
- `PackedScene` 建筑/交互组件
- 地图资源 manifest
- 本地资源后处理与 QA 脚本

## 修改范围

允许修改或新增：

- `docs/MAP_ASSET_PIPELINE.md`
- `docs/ART_GUIDE.md`
- `PROJECT_STATUS.md`
- `tasks/TASK_004_modular_2_5d_map_asset_pipeline.md`
- `assets/map_kits/qingxi_village/validation/`
- `scenes/map_kits/qingxi_village/`
- 后续经审核的新建导入/校验脚本

## 数据变化

新增：

- 地图素材 manifest。
- 资源阶段、来源、参考、尺寸、锚点、占地、排序、碰撞和交互元数据。

保留：

- 现有地图 JSON、移动、出口和场景钩子作为兼容参考。

不修改：

- `docs/DEVELOPMENT_PLAN.md`
- 战斗规则、职业数值、联网和剧情系统。


---

# 五、OpenCode 开发指令

## 开发目标

先建立素材目录和 Godot 组装能力，再接入首批低成本 `validation` 素材。不得直接制作完整村庄地图。

## 实现要求

1. 建立 `assets/map_kits/qingxi_village/validation/` 和对应 manifest。
2. 建立地形、结构件、建筑、道具四类资源合同。
3. 记录两个 3D 世界单位网格候选作为首轮对比，不提前冻结正式尺寸。
4. 建立多层 `Node3D`/`PackedScene` 固定镜头验证场景。
5. 建立一栋民居 PackedScene，至少拆分阴影、主体、屋顶/前景、入口和碰撞。
6. 建立素材目录场景，陈列所有组件并允许用户手工拖放/绘制。
7. 使用非 Q 版代表角色验证脚底接地、空间遮挡、材质层次、强轮廓和比例。
8. 保存 AI 提示词、参考、资产 ID（如有）、文件哈希和阶段。

## 开发限制

- 不生成完整地图作为交付物。
- 不复制任何参考作品的具体地图、建筑、角色、UI 或其他受保护资源。
- 不把整张参考图切割成最终资源。
- 不使用未确认的 `validation` 素材覆盖 `final`。
- 不批量生成全部村庄资源。
- 不重构战斗、角色数据或其他无关系统。


---

# 六、验收标准

## 功能测试

- 用户能够在 Godot 中绘制地形并放置结构件、建筑和道具。
- 建筑入口、碰撞和交互标记随 PackedScene 一起工作。
- 角色可以在建筑前后移动，真实空间遮挡、碰撞和导航符合预期。

## 视觉测试

- 地形连接无明显断缝。
- 同系列资源的视角、光照、比例和材质一致。
- 一屏测试区域具有 WOW 风格的 3D 体积感、材质层次、强轮廓和固定约 45° 摄像机空间感，但保持原创中国元素资产。

## 数据测试

- manifest、3D 场景、模型和材质资源均可加载。
- 每项资源具有稳定 ID、阶段、来源、提示词/参考、根节点、接地和哈希。
- 所有 `validation` 与 `final` 路径严格分离。


---

# 七、当前进度

- [x] 完成长期地图模式和工具链方向设计。
- [x] 建立 `docs/MAP_ASSET_PIPELINE.md` 初稿。
- [ ] 生成首批地形 validation 候选。
- [ ] 生成首批结构件 validation 候选。
- [ ] 生成首栋分层民居 validation 候选。
- [ ] 建立 Godot 素材目录场景。
- [ ] 完成用户实机组装与比例确认。


---

# 八、风险

- 生成式 AI 对严格无缝拼接、固定透视和同系列一致性仍可能漂移，必须通过母资产、参考资产和确定性后处理控制。
- 纯地形网格不适合大型建筑；纯自由摆放又不利于道路和地形铺设，因此必须维持“地形组件 + 结构件 + 建筑 PackedScene + 道具”的混合结构。
- 任何图像或建模连接器不可用时，首轮可以使用当前可用工具与本地脚本，不得把未验证的连接器设为唯一依赖。
- 网格尺寸、角色高度和镜头缩放仍需通过一屏实机验证确定。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
