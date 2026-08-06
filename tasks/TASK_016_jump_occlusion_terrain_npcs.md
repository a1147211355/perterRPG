# TASK_016

任务名称：玩家跳跃、建筑遮挡透视与村庄环境扩展

状态：

[ ] 未开始
[ ] 开发中
[ ] 待审核
[x] 已完成

负责人：Codex 技术负责人 / Godot 表现层切片

参与 AI 角色：游戏制作人、游戏设计师、系统架构师、程序开发工程师、技术美术、QA 测试工程师

创建时间：2026-07-29

---

# 一、任务目标

## 背景

当前扩展起始村庄已经具备平面基础地形、建筑、水域、桥梁、植被、固定约 45° 镜头和可移动玩家，但玩家尚不能跳跃；建筑会在镜头与玩家之间形成完全不透明的遮挡；环境层次仍偏平整，缺少田地、小山、零散杂物和可识别的村民活动点。

## 用户需求

- 玩家按空格可以跳跃，并在落地后恢复正常移动。
- 玩家被建筑遮挡时，建筑需要淡出/透视，使角色保持可见；建筑碰撞不能因此关闭。
- 村庄增加不平地形、小山、田地和小型环境杂物。
- 村庄中放置几个 NPC，先满足可见的验证实体，不提前引入完整对话/任务系统。

## 功能目标

1. 为项目注册 `jump` 输入动作并接入现有 `CharacterBody3D`。
2. 在扩展村庄脚本中实现相机到玩家的建筑遮挡检测和渐隐恢复。
3. 新增独立的村庄环境细节脚本，生成可见且有碰撞的低矮丘陵/田地，以及不阻挡主路的小型杂物。
4. 新增可复用的静态 NPC 验证场景，并在扩展村庄中放置至少 3 个 NPC。

---

# 二、设计方案

## 功能描述

- 跳跃采用现有重力模型和固定的向上初速度，不改变 WASD 的 camera-relative 映射、移动速度或玩家碰撞体。
- 遮挡系统只扫描 `$Buildings` 下的建筑碰撞代理；命中时对对应建筑视觉子树的 `GeometryInstance3D.transparency` 做平滑过渡，恢复时回到完全不透明。建筑 StaticBody3D 与碰撞形状始终保留。
- 环境细节脚本只负责表现层节点和静态碰撞：主道路/出生点保持平坦，地图边缘布置低矮丘陵；田地使用低台地、田埂和作物行；杂物使用低成本验证几何体。
- NPC 使用现有项目角色验证 GLB 作为临时外观，单独封装 idle 播放和名牌；NPC 不读取输入、不修改战斗规则，后续可替换为正式 NPC 资源或 NPCSystem 数据实例。

## 系统影响

- 影响：`project.godot` 输入配置、玩家表现层控制器、扩展村庄表现脚本/场景、村庄环境细节脚本、NPC 验证场景和玩家无界面测试。
- 不影响：战斗规则、队伍数据、技能数据、存档边界和旧小型 `starting_village.tscn` 基线场景。
- 资源状态：不生成 `final` 美术资源；新增程序化几何和复用角色 GLB 继续视为 `validation` 表现。

---

# 三、技术方案

## 修改文件

- `project.godot`
- `scripts/3d/player_controller.gd`
- `scripts/3d/expanded_starting_village.gd`
- `scripts/3d/village_environment_details.gd`
- `scripts/3d/village_npc.gd`
- `scenes/3d/expanded_starting_village.tscn`
- `scenes/3d/village_npc.tscn`
- `scripts/tests/player_headless_test.gd`
- `PROJECT_STATUS.md`

## 开发限制

- 保留现有固定 45° 摄像机、WASD/方向键映射、移动速度、角色 GLB、碰撞边界和战斗模块。
- 不关闭建筑碰撞，不用全局透明覆盖替代按建筑检测，不新增鼠标点地移动或自由旋转镜头。
- 不把 NPC 临时实体误标为正式内容，不实现超出本切片的对话、任务、奖励或联网逻辑。
- 程序化地形应避开玩家出生区、主路、水域和主要建筑碰撞代理；新增碰撞只用于低矮台地与丘陵。

---

# 四、OpenCode 开发指令

## 开发目标

完成上述表现层功能切片，并确保扩展村庄仍能在 Godot 4.7.1 下加载、运行和进行无界面检查。

## 验收标准

### 功能测试

- `jump` 输入动作存在，按空格时玩家从地面获得向上速度并最终回到地面。
- WASD camera-relative 移动和 idle/walk 动画回归不受影响。
- 相机到玩家的射线命中建筑时，建筑逐渐透明；离开遮挡后恢复；建筑碰撞仍存在。

### 视觉测试

- 主路和出生区保持可走；至少可见 2 处小山/起伏、3 处田地、若干杂物和至少 3 个 NPC。
- 田地/丘陵与已有中国村镇资产保持同一验证级材质语言，NPC 能播放 idle 且名牌可辨认。
- 固定 45° 镜头仍跟随玩家平移，不随输入旋转。

### 数据/场景测试

- `scripts/tests/player_headless_test.gd` 验证输入、跳跃、场景节点、NPC 数量、环境细节节点和相机偏移。
- 运行 Godot 4.7.1 无界面项目启动或等价场景加载检查，不能出现脚本解析错误。

---

# 五、风险与后续

- 程序化丘陵使用低成本验证几何体，正式版本仍可替换为 Blender 地形/田地资产；若用户前台确认需要更强材质细节，再单独开资源任务。
- 当前 NPC 仅为静态 idle 验证实体，没有对话和交互；后续接入 NPCSystem 时保持场景表现与数据定义分离。
- 遮挡透明度依赖建筑碰撞代理能被射线命中；新增建筑必须同时维护可见实例和对应碰撞代理命名关系。

---

# 六、完成记录

完成时间：2026-07-29

- 已完成空格跳跃、建筑遮挡渐隐、丘陵/田地/杂物程序化验证层和 3 个 NPC 静态验证实例。
- Godot 4.7.1 无界面运行 `scripts/tests/player_headless_test.gd` 通过；本次后续 `TASK_017` 又覆盖了跳跃回归。
- 资产与新增程序化几何均保持 `validation`，待用户前台确认后再决定是否生产正式资源。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
