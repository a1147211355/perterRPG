# TASK 012

任务编号：

TASK_012

任务名称：

创建东方 WOW 风格蛮力型玩家、骨骼动作与 WASD 3D 移动切片

状态：

[ ] 未开始
[ ] 开发中
[x] 待审核
[ ] 已完成

计划日期：

2026-07-29

---

# 一、需求分析

用户要求在当前 3D 扩展青溪村中创建一个可操作玩家：

- 使用 WASD 键盘移动。
- 具有待机和移动动作，移动时切换骨骼动画。
- 角色由本项目自行建模，采用东方元素、WOW 风格、非 Q 版方向。
- 角色定位暂按“蛮力型东方战士”处理：宽肩、厚重护具、长柄重兵器/护臂、沉稳有重量感。
- 可以复用网上的骨骼/动画资源，但必须记录来源和授权；本任务优先使用 CC0 或明确允许商业项目使用的资源。

“蛮力”在本任务中作为外观和动作表达假设，不冻结正式职业数值与战斗技能；如用户后续希望改成具体职业，再单独调整。

---

# 二、技术方案

## Godot

- 使用 `CharacterBody3D` 作为玩家根节点。
- 使用 `move_and_slide()` 完成地面移动与静态碰撞。
- 新增 `move_forward`、`move_back`、`move_left`、`move_right` 输入动作，兼容 WASD 与方向键。
- 使用 `AnimationPlayer` 播放 `idle` 和 `walk`；速度为零时待机，有水平速度时循环移动。
- 玩家移动方向按世界 X/Z 轴处理，不开放摄像机旋转；扩展村镇镜头保持约 45° 斜俯视，可跟随玩家平移但不改变角度。

## Blender

- 通过 Blender MCP 创建独立东方风格 3D 角色验证资产。
- 创建可导出的骨架、蒙皮网格、待机和行走动画。
- 角色和动画源文件独立保存为 `.blend`，运行时使用带动画的 `.glb`。
- 资产状态保持 `validation`，不直接标记为 `final`。

## 外部动画资源

- 调研 Quaternius Universal Animation Library Standard，作为可选的 CC0 许可骨骼/动画参考和后续扩展来源。
- 当前切片至少保证项目自有待机/行走动画可以独立运行；若外部动画下载或重定向不稳定，不阻塞本任务。

---

# 三、修改范围

预计新增或修改：

- `tmp/test_assets/3d/characters/player/`：角色 `.blend`、`.glb`、manifest 和预览。
- `scripts/3d/player_controller.gd`：玩家移动、重力和动画切换。
- `scenes/3d/player.tscn`：`CharacterBody3D`、碰撞体、角色实例和动画节点。
- `scenes/3d/expanded_starting_village.tscn`：实例化玩家并连接 `PlayerSpawn`。
- `scripts/3d/expanded_starting_village.gd`：保持固定角度并跟随玩家平移（如不影响现有布局）。
- `project.godot`：登记 WASD/方向键输入动作。
- `PROJECT_STATUS.md`：记录玩家切片、资源来源和验证状态。
- `scripts/tests/player_headless_test.gd`：玩家场景、动画、输入动作和实际位移烟雾测试。

不修改：

- 五人战斗规则、战斗数据和战斗 UI。
- 村镇已有建筑、水系和碰撞代理。
- 旧 2D 内容；其运行时内容已清除。

---

# 四、验收标准

## 功能

- Godot 主场景可以加载并显示玩家。
- WASD 和方向键可以控制玩家在地面移动。
- 玩家受到地面、建筑、桥梁和水系碰撞约束。
- 玩家不因输入移动摄像机旋转；摄像机保持约 45° 方向。

## 动画

- 玩家静止时播放 `idle`。
- 玩家有水平移动速度时循环播放 `walk`。
- 玩家停止后返回 `idle`，切换不报错、不出现明显 T-pose。
- 骨骼动作脚底基本贴地，角色不会持续漂浮或下沉。

## 资产

- 本项目自建角色有独立 `.blend`/`.glb` 和稳定 manifest 记录。
- 外部动画资源若实际接入，记录来源、版本和许可证；不把外部模型误登记为本项目原创模型。

## QA

- Godot 编辑器导入检查通过。
- 主场景无界面启动检查通过。
- 资源引用和输入动作静态检查通过。
- 用户前台确认前，资源状态保持 `validation`。

---

# 五、执行记录

## 已完成

- 使用项目 Blender 脚本生成 `CN_Player_Warrior_Brute_A`：19 根骨骼、模块化护甲/武器网格、`idle` 与 `walk` 动画；角色为宽肩、重甲、锤类重武器的东方蛮力型战士，保持 WOW 风格体积感与非 Q 版比例。
- 已独立保存 `.blend`、带动画 `.glb`、正面预览、行走姿态预览和 `player_character_asset_manifest.json`；资产状态保持 `validation`。
- Blender MCP 的现场 bridge 在导入动作时因上下文重置失联；已改用同一项目脚本通过本机 Blender 5.2 后台导出，导出结果经 Blender 再导入检查通过。后续 MCP bridge 恢复后可继续用于非破坏性资产迭代。
- 已接入 `CharacterBody3D`、Capsule 碰撞体、重力、`move_and_slide()`、WASD/方向键输入、玩家朝向和 `idle`/`walk` 切换；固定 45° 摄像机只跟随平移，不随输入旋转。
- Quaternius Universal Animation Library Standard 已下载到项目外部资源归档目录，许可证记录为 CC0；当前切片使用项目自有 `idle`/`walk`，外部库仅作为后续重定向参考。

## QA 结果

- Godot 4.7.1 编辑器导入检查：通过。
- 主场景无界面启动：通过。
- `scripts/tests/player_headless_test.gd`：通过；检测到 `idle`/`walk`，四个移动动作存在，模拟 `move_forward` 后玩家 Z 轴发生位移，松开后回到 `idle`。
- 待用户前台确认：模型比例、动作脚底贴地、摄像机跟随观感，以及村镇碰撞是否符合预期。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
