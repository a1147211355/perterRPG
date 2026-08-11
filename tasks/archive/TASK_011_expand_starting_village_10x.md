# TASK 011

任务编号：

TASK_011

任务名称：

扩展起始村镇至 10 倍以上面积并建立模块化水系与建筑变体

状态：

[ ] 未开始
[x] 开发中
[ ] 待审核
[ ] 已完成

计划日期：

2026-07-29

---

# 一、需求分析

用户要求在现有 3D 起始村镇基础上继续扩展，目标面积至少达到当前村镇的 10 倍，并加入：

- 更大范围的地形与草地。
- 可重复使用的流水、池塘、岸线和桥梁资产。
- 更多中国建筑风格，避免村镇只有一种住宅外观。
- 新模型继续作为独立 Blender/GLB 固定资产保存，不能合并成不可拆分的大场景。
- 在 Godot 中复用现有住宅、树木、竹丛、灯笼和基础道具，完成扩展村镇组装。

当前基线地形约为 `30m × 22m = 660m²`；本任务的扩展地形目标不小于 `100m × 70m = 7000m²`，达到约 10.6 倍。

---

# 二、设计合同

## 视觉方向

- 3D WOW 风格体积感、材质层次、强轮廓和史诗氛围。
- 仅使用中国建筑、山水、植被、器物、纹样和色彩元素。
- 非 Q 版，保留中等写实比例和可读的建筑尺度。
- 固定约 45° `Camera3D`，不把村镇扩展成自由旋转镜头。

## 资产拆分

本任务新增资产必须按单独集合、单独 `.blend`/`.glb` 和 manifest 登记：

- `terrain/`：扩展地形、草地、路径、流水、池塘。
- `structures/`：木桥和水岸结构。
- `houses/`：茶馆、仓房、祠堂、住宅变体。
- `nature/`：芦苇/湿地植被等水系配套自然资产。

现有住宅、树木、竹丛、灯笼和水井继续复用原独立文件，不合并覆盖。

---

# 三、Godot 组装范围

新建扩展村镇主场景，继续保留旧 `starting_village.tscn` 作为小型验证场景。

扩展场景至少包含：

- 100m × 70m 以上的基础地形。
- 中央村镇核心区、南北主路、东西支路和草地边缘。
- 至少两段流水、一个池塘和一座木桥。
- 现有住宅、树木、竹丛、灯笼的多实例复用。
- 茶馆、仓房、祠堂和住宅 B 四种新增建筑风格。
- 玩家出生点、村镇核心区、农田/水岸占位点和战斗入口占位点。
- 可审计的地面、建筑、桥梁和水井碰撞代理。

---

# 四、验收标准

## 资产验收

- 每个新增模型都有独立 `.blend` 或 GLB 文件。
- 新增资产均有稳定名称、资源 ID、尺寸和 `validation` 状态。
- Blender 扩展资产库保留所有源集合，原 starter 资产库不被覆盖。

## 场景验收

- 扩展地形面积至少为 7000m²。
- Godot 能加载扩展主场景并通过无界面启动检查。
- 水系、池塘、岸线、草地和建筑在固定约 45° 镜头下具有清晰层次。
- 现有住宅、树木、竹丛和灯笼确实以独立 PackedScene 实例复用。

## 状态验收

- 资产保持 `validation`，不因本任务直接升级为 `final` 或 `confirmed`。
- 用户前台确认前，不批量制作更大规模的最终资产族。

---

# 五、当前进度

- [x] 确认现有住宅、树木、竹丛、灯笼和水井均以独立 Blender/GLB 文件保存。
- [x] 生成扩展地形、水系、草地、桥梁、芦苇和建筑变体。
- [x] 建立扩展资产 manifest。
- [x] 组装 Godot 扩展村镇场景并切换为当前主入口。
- [x] 完成 Blender 布局预览、Godot 导入、面积、引用、碰撞和固定镜头静态 QA。
- [ ] 用户前台确认后决定是否继续扩大资产族。

---

# 六、本次执行记录

2026-07-29 已通过 Blender MCP 完成扩展资产生产与固定：

- 扩展 Blender 资产库：`tmp/test_assets/3d/village/CN_Village_Extended_Asset_Library.blend`
- 可复现建模脚本：`scripts/3d/blender_build_extended_village.py`
- 扩展资产 manifest：`tmp/test_assets/3d/village/expanded_village_asset_manifest.json`
- 扩展面积：`100m × 70m = 7000m²`，原 `660m²` 基线的约 `10.6×`
- 新增独立资产：扩展地形、草地、流水、池塘、木桥、住宅 B、茶馆、仓房、祠堂、芦苇，共 10 项
- 新资产分别导出到 `tmp/test_assets/3d/village/terrain/`、`structures/`、`houses/` 和 `nature/`，没有把模型合并为单一不可拆分场景。
- 已补存本次新增资产与原有基础资产的独立 Blender 源文件；manifest 的 `individual_source_blends` 共登记 18 个可单独打开的 `.blend` 文件，原 starter/extended 总资产库仍保留。

2026-07-29 已完成 Godot 组装与后台 QA：

- 当前主场景：`scenes/3d/expanded_starting_village.tscn`
- 场景脚本：`scripts/3d/expanded_starting_village.gd`
- 原 `scenes/3d/starting_village.tscn` 保留为小型基线验证场景。
- 扩展场景复用了原有房屋 A、树木、竹丛、灯笼、水井、牌坊和石桥的独立 GLB/PackedScene 实例，并加入两段流水、两处池塘、草地片区、木桥、芦苇和四种新增建筑。
- Godot 编辑器导入、扩展主场景无界面启动和资源引用检查通过；资产状态仍为 `validation`，尚未升级为 `final` 或 `confirmed`。
- Blender 布局预览：`tmp/test_assets/3d/village/CN_Village_Extended_Layout_Preview_A.png`。该图用于布局 QA，不替代用户在 Godot 前台进行的镜头、比例、水岸关系、可读性和碰撞确认。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
