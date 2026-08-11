# TASK 019

任务名称：背包系统与任务管理系统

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

TASK_018 已接入探索人物和一条简单任务，但任务状态仍由单条村庄脚本维护，任务奖励也没有进入背包；玩家缺少查看物品和统一管理任务的入口。

## 用户需求

- 加入背包系统。
- 加入任务管理系统。

## 本次切片假设

- 背包先实现物品定义、数量、堆叠、容量、增加/移除和查看 UI，不实现物品使用、装备槽、商店或存档。
- 任务管理器支持注册多条任务、统一维护状态/步骤/奖励和任务日志；当前运行时注册一条“田边的求助”验证任务。
- `B` 键打开背包，`J` 键打开任务日志；现有 `C` 人物面板和右键 NPC 对话继续保留。
- 任务完成奖励增加 2 个“小还丹”，并保留已有经验和铜钱奖励。

---

# 二、系统设计

## 背包模块

- `ItemData`：物品静态数据 Resource，保存稳定 ID、名称、分类、描述和堆叠上限。
- `InventoryState`：运行时物品数量和容量状态，提供增减物品与快照接口。
- `InventorySystem`：接入玩家场景，作为人物和任务系统使用的流程接口。
- `InventoryPanel`：`B` 键切换的背包 UI，只读取背包快照。

## 任务模块

- `QuestManager`：通用任务注册、步骤推进、状态查询、奖励发放和任务日志接口。
- `VillageQuestSystem`：兼容现有场景节点名的村庄任务注册适配层。
- `QuestLogPanel`：`J` 键切换任务日志 UI。
- 右键 NPC 交互同时传入人物系统和背包系统，任务完成时统一发放经验、铜钱和物品。

---

# 三、修改范围

- `project.godot`
- `scenes/3d/player.tscn`
- `scenes/3d/expanded_starting_village.tscn`
- `scripts/data/item_data.gd`
- `scripts/3d/inventory_state.gd`
- `scripts/3d/inventory_system.gd`
- `scripts/3d/inventory_panel.gd`
- `scripts/3d/quest_manager.gd`
- `scripts/3d/village_quest_system.gd`
- `scripts/3d/quest_log_panel.gd`
- `scripts/3d/village_interaction.gd`
- `scripts/3d/village_dialogue.gd`
- `data/items/small_tonic.tres`
- `data/items/rice_seed.tres`
- `scenes/3d/inventory_panel.tscn`
- `scenes/3d/quest_log_panel.tscn`
- `scripts/tests/inventory_quest_headless_test.gd`
- `docs/GAME_CONTENT_DATABASE.md`
- `PROJECT_STATUS.md`

---

# 四、验收标准

- [x] Godot 可加载背包、任务管理器、物品 Resource 和 UI 场景。
- [x] 背包默认显示初始物品，并显示容量与数量。
- [x] `B` 键可以打开/关闭背包面板。
- [x] 任务管理器能够返回任务列表、状态、当前目标和奖励。
- [x] `J` 键可以打开/关闭任务日志。
- [x] 旧任务流程仍能接取、推进和完成。
- [x] 任务完成后经验、铜钱和小还丹均进入对应运行时系统。
- [x] 既有玩家、桥梁、边界、NPC 对话、人物和战斗无界面回归测试继续通过。

实现与回归已完成：

- 新增 `ItemData`、`InventoryState`、`InventorySystem` 和 2 个验证物品 Resource。
- 任务逻辑抽取为通用 `QuestManager`，保留 `VillageQuestSystem` 作为当前村庄任务注册适配层。
- 新增 B 键背包面板、J 键任务日志，任务奖励可同时写入人物和背包运行时状态。
- `inventory_quest_headless_test.gd`、人物/玩家/战斗回归和 Godot 编辑器无界面加载检查通过。

完成日期：2026-07-29

前台确认：尚待用户在 Godot 窗口中确认背包、任务日志、对话布局和实际操作手感；本任务不以无界面测试替代用户最终视觉确认。

---

# 五、风险与后续

- 当前背包和任务状态均为运行时状态，尚未持久化。
- 当前物品尚未接入使用、装备、商店或战斗消耗。
- 当前只注册一条村庄任务，但管理器接口已按多任务扩展设计。
- UI 与临时物品图标仍属于验证级表现，等待用户前台确认后再做美术升级。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
