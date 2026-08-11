# TASK 018

任务名称：人物系统与青溪村简单任务

状态：

[ ] 未开始
[ ] 开发中
[ ] 待审核
[x] 已完成

负责人：Codex 技术负责人 / Godot 系统切片

参与 AI 角色：游戏制作人、游戏设计师、系统架构师、程序开发工程师、技术美术、QA 测试工程师

创建时间：2026-07-29

---

# 一、任务目标

## 背景

当前玩家已经可以在青溪村探索并与 NPC 对话，但还没有可查看的人物状态，也没有探索到任务和成长奖励的最小闭环。

## 用户需求

- 加入人物系统。
- 制作一个简单的村庄任务。

## 本次切片假设

- 人物系统先实现单个玩家角色的运行时资料：姓名、职业、等级、经验、铜钱和基础战斗属性。
- 使用 `C` 键打开/关闭人物面板；不改变现有移动、跳跃和战斗输入。
- 简单任务采用对话链验证：右键村长接取任务，右键田地管事推进，回到村长完成。
- 任务奖励为经验和铜钱；经验达到阈值时演示一次等级提升。
- 本次不实现存档、背包、掉落、完整 NPC 数据库、多任务并行或战斗奖励接入。

---

# 二、系统设计

## 人物模块

- `PlayerCharacterData`：数据层资源，保存玩家初始资料和升级成长参数。
- `PlayerCharacterState`：运行时可变状态，负责经验、等级、属性和奖励计算。
- `PlayerCharacterSystem`：场景节点接口，供任务和 UI 读取/修改运行时资料。
- `PlayerCharacterPanel`：表现层 UI，只读取人物系统快照。

## 任务模块

- `VillageQuestSystem`：只维护一个稳定 ID 的村庄任务状态：未接取、进行中、待回报、已完成。
- `VillageQuestTracker`：右上角任务追踪 UI。
- 右键 NPC 的既有交互桥接到任务系统；任务系统返回本次对话覆盖文本和任务摘要，对话框负责显示。

---

# 三、修改范围

- `project.godot`
- `scenes/3d/player.tscn`
- `scenes/3d/expanded_starting_village.tscn`
- `scripts/3d/village_npc.gd`
- `scripts/3d/village_interaction.gd`
- `scripts/3d/village_dialogue.gd`
- `scripts/data/player_character_data.gd`
- `scripts/3d/player_character_state.gd`
- `scripts/3d/player_character_system.gd`
- `scripts/3d/player_character_panel.gd`
- `scripts/3d/village_quest_system.gd`
- `scripts/3d/village_quest_tracker.gd`
- `data/characters/player_character.tres`
- `scenes/3d/player_character_panel.tscn`
- `scenes/3d/village_quest_tracker.tscn`
- `scripts/tests/character_quest_headless_test.gd`
- `PROJECT_STATUS.md`

---

# 四、验收标准

- [x] Godot 可加载新增脚本、资源和主场景。
- [x] 玩家默认人物资料可读取，C 键可切换人物面板。
- [x] 人物面板显示等级、经验、铜钱、生命、法力、攻击、防御、速度。
- [x] 右键村长可接取“田边的求助”。
- [x] 右键田地管事后任务进入待回报状态。
- [x] 再次右键村长后任务完成，玩家获得经验和铜钱。
- [x] 经验超过阈值时玩家等级提升且属性增加。
- [x] 既有玩家、桥梁、边界、NPC 对话和战斗无界面回归测试继续通过。

实现与回归已完成：

- 新增 `PlayerCharacterData`、`PlayerCharacterState`、`PlayerCharacterSystem`，并接入玩家场景。
- 新增 C 键人物面板和右上角任务追踪器。
- 右键村长接取任务，右键田地管事推进，再次右键村长完成任务。
- 经验奖励触发等级 1 到 2 的成长，铜钱奖励进入运行时人物状态。
- `character_quest_headless_test.gd`、`player_headless_test.gd`、战斗回归和 Godot 编辑器无界面加载检查通过。

完成日期：2026-07-29

前台确认：尚待用户在 Godot 窗口中确认人物面板、任务追踪器、对话布局与实际操作手感；本任务不以无界面测试替代用户最终视觉确认。

---

# 五、风险与后续

- 当前奖励只进入探索人物运行时状态，尚未同步到 `ActorState` 或战斗结算。
- 任务状态暂不持久化，重新启动场景后会恢复未接取状态。
- 任务流程使用现有三个验证 NPC，后续应迁移到正式 NPC/任务数据表。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
