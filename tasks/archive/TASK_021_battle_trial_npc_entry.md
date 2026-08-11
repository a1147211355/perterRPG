# TASK 021

任务编号：

TASK_021


任务名称：

青溪村战斗试炼 NPC 与独立战斗入口


状态：

[ ] 未开始

[ ] 开发中

[x] 待审核

[ ] 已完成


阶段：

Pre-Alpha（村庄到战斗的最小入口验证）


负责人：

Codex 技术负责人 / Godot 探索表现切片


参与 AI 角色：

游戏制作人、游戏设计师、系统架构师、程序开发工程师、QA 测试工程师


创建时间：

2026-07-29


---

# 一、任务目标

## 背景

青溪村已经预留 `BattleEntry` 位置，也已经具备可复用的 NPC、右键射线交互和底部对话框，但村庄还没有可操作的战斗入口。现有独立战斗场景可以单独运行，却不能从主场景进入。


## 功能目标

- 在 `BattleEntry` 附近放置一个名为“战斗试炼使”的 NPC。
- 复用现有右键 NPC 交互，不新增第二套交互系统。
- 对话窗口显示“进入试炼”按钮。
- 点击按钮后进入现有独立 `5 对 3` 调试战斗场景。
- 不修改战斗规则、主场景启动入口和现有村庄任务。


## 范围边界

本任务只实现最小原型入口，不实现战斗结束返回村庄、奖励结算、`GameFlow`、存档或正式战斗入口。场景切换由村庄表现脚本暂时承接，后续正式流程接入 `GameFlow` 时再迁移。


---

# 二、参与角色

- 游戏制作人：确认入口符合当前单机验证范围。
- 游戏设计师：确认试炼 NPC 文案和入口行为。
- 系统架构师：确认复用既有 NPC/对话边界，避免新增全局管理器。
- 程序开发工程师：实现场景实例、按钮和原型场景切换。
- QA：验证 NPC 可见、右键交互和战斗场景加载。
- Codex：审核代码范围、数据边界和测试结果。


---

# 三、设计方案

## NPC 配置

```text
npc_id: npc.qingxi.battle_trial_master
display_name: 战斗试炼使
position: BattleEntry 附近（基线 x=0, z=-2）
```

NPC 继续使用现有 `village_npc.tscn` 和 `validation` 角色模型，只通过稳定 ID、名称、朝向和对话文本表达用途。


## 交互流程

```text
玩家右键战斗试炼使
        ↓
显示对话窗口
        ↓
点击“进入试炼”
        ↓
加载 res://scenes/battle/debug_5v3_battle_3d.tscn
```

“进入试炼”按钮只对试炼 NPC 显示，其他 NPC 的对话和任务交互保持原样。


---

# 四、技术方案

## 修改文件

```text
scenes/3d/expanded_starting_village.tscn
scripts/3d/expanded_starting_village.gd
scripts/3d/village_interaction.gd
scripts/3d/village_dialogue.gd
tasks/TASK_021_battle_trial_npc_entry.md
PROJECT_STATUS.md
```


## 实现边界

- `expanded_starting_village.tscn` 只新增一个 NPC 实例。
- `village_interaction.gd` 对试炼 NPC 跳过普通任务推进，避免误推进“田边的求助”。
- `village_dialogue.gd` 增加试炼按钮和 `battle_trial_requested` 信号。
- `expanded_starting_village.gd` 监听信号并切换到新的独立 3D 真人模型战斗场景。
- 不在 NPC、对话框或村庄脚本中计算伤害、修改 HP/MP 或创建战斗会话。


---

# 五、开发与验收

## OpenCode 开发指令

1. 复用 `village_npc.tscn`，在 `NPCs` 下新增 `BattleTrialMaster`，绑定 `npc.qingxi.battle_trial_master`。
2. 将 NPC 放在 `BattleEntry` 的 x/z 位置附近，确保玩家可以接近且不阻挡主路。
3. 在对话框中增加只针对试炼 NPC 的“进入试炼”按钮。
4. 通过信号由村庄根脚本执行 `get_tree().change_scene_to_file()`，目标为 `res://scenes/battle/debug_5v3_battle_3d.tscn`。
5. 保持其他 NPC、任务系统和项目主入口不变。
6. 运行脚本检查、村庄场景加载检查和独立战斗场景加载检查。


## 验收标准

- 青溪村主场景可以正常启动。
- 画面中可以看到“战斗试炼使”及其名牌。
- 右键 NPC 可以打开对话窗口。
- 试炼 NPC 对话中出现“进入试炼”按钮。
- 点击按钮后可以加载独立真人模型 `5 对 3` 3D 战斗场景；旧 2D 调试场景不作为试炼入口。
- 右键村长、田地管事和茶馆掌柜的原有对话/任务行为不受影响。
- 试炼 NPC 不会推进或完成现有村庄任务。
- 规则层测试和原有战斗场景不受影响。


## 风险

- 当前没有正式 `GameFlow`，本任务使用村庄根脚本承接临时切换；后续需要迁移到流程层。
- 当前独立战斗场景结束后尚无返回村庄按钮，暂时保留为入口验证范围。
- 前台可见性、NPC 比例和位置仍属于 `validation`，需要用户实机确认。


---

# 六、测试记录

测试结果：

2026-07-29：Godot 4.7.1 无界面加载 `expanded_starting_village.tscn` 和 `debug_5v3_battle_3d.tscn` 均通过；`battle_3d_scene_headless_test.gd` 通过，确认 8 个真人模型视图和敌左我右屏幕关系；`battle_headless_test.gd`、`battle_edge_cases_test.gd`、`character_quest_headless_test.gd`、`inventory_quest_headless_test.gd` 通过；`player_headless_test.gd` 进程退出码为 0，并检查了第四个战斗试炼 NPC、试炼按钮可见、请求信号存在和 3D 目标场景资源。


发现问题：

战斗结束后暂时没有返回青溪村的流程；战斗试炼 NPC 的实际屏幕位置、模型比例和按钮点击需要用户进行 Godot 前台确认。


---

# 七、审核结果

Codex 架构审核：

通过，允许实现。该任务复用现有 NPC/对话接口，仅增加一个原型场景入口，不扩大到正式流程层和战斗规则层。


---

# 八、完成记录

完成时间：

2026-07-29（进入待用户前台审核）


修改文件：

- `scenes/3d/expanded_starting_village.tscn`
- `scripts/3d/expanded_starting_village.gd`
- `scripts/3d/village_interaction.gd`
- `scripts/3d/village_dialogue.gd`
- `scripts/tests/player_headless_test.gd`
- `tasks/TASK_021_battle_trial_npc_entry.md`
- `PROJECT_STATUS.md`


最终结果：

已在青溪村 `BattleEntry` 附近加入“战斗试炼使”，右键后可显示“进入试炼”按钮并请求加载独立真人模型 5 对 3 战斗场景。当前等待用户前台确认 NPC 可见性、交互位置、按钮操作和 3D 阵型表现；正式 `GameFlow`、战斗返回和正式敌方模型仍属于后续任务。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
