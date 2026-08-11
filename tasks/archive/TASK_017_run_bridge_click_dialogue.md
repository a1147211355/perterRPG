# TASK_017

任务名称：跑步切换、桥梁通行、地图边界与鼠标交互对话

状态：

[ ] 未开始
[ ] 开发中
[ ] 待审核
[x] 已完成

负责人：Codex 技术负责人 / Godot 探索表现切片

参与 AI 角色：游戏制作人、游戏设计师、系统架构师、程序开发工程师、技术美术、QA 测试工程师

创建时间：2026-07-29

---

# 一、需求分析

## 背景

扩展青溪村已经接入 WASD 移动、固定 45° 镜头、跳跃、丘陵/田地/NPC 验证表现，但探索仍缺少可感知的移动速度切换、可靠的桥梁通路、地图边缘防跌落和鼠标交互闭环。现有水系碰撞使用整段长方体，会覆盖桥梁区域；现有 NPC 只有静态表现，没有右键交互和对话 UI。

## 用户需求

- 默认人物通过 Z 键在走路与奔跑之间切换。
- 桥梁可以正常走过去。
- 地图边界不能让人物掉下去。
- 左键点击地图空白位置，人物移动到点击处。
- 右键点击 NPC 进行交互，默认弹出包含 NPC 立绘和对话内容的对话框。

## 范围判断

- 本任务属于 3D 探索表现层和最小交互验证，符合当前“先完成一个可玩的村庄切片”的优先级。
- 对话只做本地静态验证文本和 UI，不接任务、奖励、存档、网络或完整 NPCSystem。
- 跑步沿用当前验证角色的 `walk` 动画作为 `run` 动画兼容回退，并提高播放速度；如果后续导入正式 `run` 动画，控制器会优先播放该动作。

---

# 二、系统设计

## 功能边界

1. `PlayerController`：维护走路/跑步状态、Z 键切换、相对镜头的移动和左键点地目标。
2. 扩展村庄场景：拆分水系碰撞，给桥梁留下真实通路；新增四面不可见边界墙，阻止玩家离开地图。
3. `VillageInteraction`：只负责右键射线拾取 NPC 并请求打开对话框。
4. `VillageDialogue`：只负责对话框表现、NPC 名称、静态对话内容、验证立绘和关闭操作。
5. `VillageNPC`：增加可拾取碰撞体和验证文本，不实现 NPC 移动、任务或持久化。

## 玩家体验

- Z 键是状态切换，不要求持续按住；画面提示显示当前操作。
- 点击空地后角色朝目标移动，WASD 输入优先并会取消点地目标。
- 点击建筑、河水或 NPC 本体不会误设置空地点目标；桥面和普通地面可作为移动目标。
- 右键 NPC 立即打开底部对话框，显示复用的角色正面验证图、NPC 名称和村庄语境文本；Esc 或关闭按钮关闭。

---

# 三、技术方案

## 修改文件

- `project.godot`
- `scripts/3d/player_controller.gd`
- `scripts/3d/village_npc.gd`
- `scripts/3d/village_interaction.gd`
- `scripts/3d/village_dialogue.gd`
- `scenes/3d/village_npc.tscn`
- `scenes/3d/village_dialogue.tscn`
- `scenes/3d/expanded_starting_village.tscn`
- `scripts/tests/player_headless_test.gd`
- `tasks/TASK_016_jump_occlusion_terrain_npcs.md`（仅在前置回归通过后更新状态）
- `PROJECT_STATUS.md`

## 实现要求

1. 新增 `toggle_run`（Z）输入；跑步使用独立速度参数，动画优先查找 `run`，没有时由现有 `walk` 动画加速兼容。
2. 左键通过 `Camera3D.project_ray_origin/project_ray_normal` 射线命中可行走的地面或桥面；忽略建筑、河水、NPC 和 UI；点击目标以水平向量驱动现有 CharacterBody3D。
3. 将两段长水流的整块碰撞拆为避开西侧石桥和中央木桥的水域片段；桥梁碰撞代理调整到可从地面接近的高度。
4. 地图四边新增不可见 StaticBody3D 墙体，保持玩家碰撞层可见，不影响相机跟随。
5. NPC 增加 layer 4 的 Area3D 交互体；右键使用 layer 4 射线命中后向 `VillageDialogue` 传递 NPC。
6. 对话框采用 CanvasLayer 底部 PanelContainer，包含验证立绘、名称、静态内容和关闭入口。

## 开发限制

- 不修改战斗规则、队伍、技能或存档。
- 不用全局事件总线；交互脚本只与同一村庄场景中的对话表现节点通信。
- 不删除当前跳跃、建筑遮挡透视、丘陵、田地、杂物和 3 个 NPC；先修复其回归测试。
- 不把复用的玩家图片或玩家 GLB 当作正式 NPC 最终美术资源，继续标记为 `validation`。

---

# 四、验收标准

## 功能测试

- Godot 4.7.1 无界面加载主场景不出现脚本解析错误。
- `toggle_run` 存在；Z 键切换后速度和动画状态改变，再按一次恢复走路。
- 左键点地后玩家向目标移动；WASD 输入能取消点地移动；点击建筑/水域/NPC 不会设置错误目标。
- 玩家可以从两侧通过石桥和中央木桥；走到地图四边会被边界墙挡住，不会掉落。
- 右键 NPC 能打开对话框，Esc/关闭按钮可关闭；对话框能显示立绘、NPC 名称和内容。
- 空格跳跃回归通过。

## 视觉测试

- 固定 45° 镜头、角色比例、建筑遮挡渐隐和村庄环境细节保持不变。
- 对话框在 1280×720 下不遮住全部场景，立绘与文本可读。

## 数据测试

- 玩家场景仍只依赖表现层资源；对话文本属于验证场景数据，不写入战斗/存档数据。
- 既有 `player_headless_test.gd` 扩展为输入、桥梁/边界节点、点地/右键交互节点和对话节点的 smoke test。

---

# 五、完成记录

完成时间：2026-07-29

- 已完成 Z 键走/跑切换、`run` 动画兼容回退、左键点地目标移动、桥梁坡面碰撞、四边不可见边界墙、右键 NPC 射线和默认对话框。
- `scenes/3d/village_dialogue.tscn` 使用现有角色正面验证图作为临时 NPC 立绘；对话内容为本地验证文本，不进入战斗或存档数据。
- Godot 4.7.1 无界面运行 `scripts/tests/player_headless_test.gd` 通过，包含实际石桥目标移动验证；未执行前台输入/视觉确认，等待用户授权和审核。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
