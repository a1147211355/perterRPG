# TASK_068：第一章设计与内容登记同步

状态：已完成（2026-08-02，已通过文档一致性检查）

类型：设计文档 / 内容登记 / 范围控制

---

# 一、目标

将目前已确认的第一章世界观、阵营、种族、职业、任务、副本、美术规则和基础战斗目标落到项目文档中，并明确第二章暂不进入开发范围。

# 二、背景

此前项目文档仍以旧四职业、旧 5 对 3 回合原型和临时村庄验证为主，无法完整承载当前已经讨论确认的：

- 平行世界东汉末年和黄巾起义前后背景。
- 河洛镇军、益州义盟、吴会水盟三方地方势力。
- 人类与玄胄、羽祀、沧鳞三种族。
- 玄戈、天箓、灵契三职业六专精。
- 第一章《枯蝗之年》的开放世界任务和枯蝗祭坛副本。
- 阵营/种族通过角色本体区分、装备全阵营统一的美术规则。

# 三、参与角色

- 游戏制作人：确认当前只推进第一章。
- 游戏设计师：整理世界观、任务和人物关系。
- 战斗设计师：登记第一章战斗目标。
- 美术资源开发师：登记角色本体、装备统一和 validation 资源范围。
- 内容与数据库策划：登记稳定 ID 和内容状态。
- 系统架构师：确认文档与现有 Godot 原型的边界。
- Codex：执行同步、审查冲突并更新项目状态。

# 四、修改文件

- `docs/FIRST_CHAPTER_DESIGN.md`
- `docs/GAME_DESIGN.md`
- `docs/ART_GUIDE.md`
- `docs/BATTLE_DESIGN.md`
- `docs/SYSTEM_ARCHITECTURE.md`
- `docs/GAME_CONTENT_DATABASE.md`
- `docs/NUMERICAL_DESIGN.md`
- `docs/DEVELOPMENT_PLAN.md`
- `PROJECT_STATUS.md`

# 五、完成内容

1. 新增第一章权威设计文档。
2. 明确第二章和后续资料片不属于当前开发范围。
3. 将三方阵营、种族、职业、Boss、任务和副本边界登记到内容数据库。
4. 将阵营/种族角色本体差异和统一装备规则写入美术规范。
5. 将同步指令、攻击意图、反应窗口、打断、延迟技能和保护机制写入战斗目标。
6. 将基础战斗和第一批美术 validation 资源拆分为后续任务。
7. 将旧原型明确标记为兼容基线，避免误认为第一章正式实现。

# 六、验收标准

- 第一章世界观、任务、副本和结尾可以在 `docs/FIRST_CHAPTER_DESIGN.md` 独立阅读。
- `GAME_DESIGN.md` 不再把旧四职业摘要误标记为当前第一章正式职业。
- `ART_GUIDE.md` 明确不制作阵营专属装备版本。
- `BATTLE_DESIGN.md` 明确当前目标规则与现有旧原型的差异。
- `GAME_CONTENT_DATABASE.md` 拥有第一章稳定 ID 和 `confirmed`/`planned` 状态。
- `PROJECT_STATUS.md` 记录本次范围变化和后续任务。

# 七、测试与审核记录

- 使用 `rg` 检查第一章名称、三方阵营、三职业六专精、统一装备和第二章范围是否在权威文档中出现。
- 使用 Git 工作区检查，未覆盖用户已有的 ComfyUI 和美术管线修改。
- 本任务只修改设计、索引和状态文档，不修改 Godot 代码和运行时资源。

---

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
