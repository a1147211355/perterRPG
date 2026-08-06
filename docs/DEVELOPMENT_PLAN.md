# DEVELOPMENT PLAN DOCUMENT

## TASK_107 current execution note (2026-08-04)

`TASK_106` is completed and retained as historical scale/rig/action evidence. `TASK_107` is completed after user visual acceptance of the complete empty-handed T-Pose fixed-outfit player master. The first version now uses complete fixed-outfit characters, separate weapons/focuses, and stats-only non-weapon equipment. `TASK_108` currently occupies the `main_write` channel and prepares one isolated shield master, `art.validation.chapter01.xuange.equipment.shield_a`; the other three Xuange weapons remain blocked behind this master gate. The `asset_production` and `review_preparation` channels are not yet assigned. The former eight isolated clothing/armor component contracts, sources and reports are `cancelled/archived`; none may continue to validation or runtime. TASK_109-TASK_129 remain `planned` until explicitly assigned to a non-conflicting channel.

The TASK_107 handoff image must be supplied by AI before asking the user for a model: `Assets_RAW/Source_Images/TASK_107_fixed_outfit_player_a.png`. The user only generates one Hunyuan `5万` `GLB + PBR`, rotates it for a visual check, and places the untouched file at `Assets_RAW/Source_GLB/TASK_107_fixed_outfit_player_a.glb`; AI performs preflight, Asset Processor, Godot import and evidence.

The historical `cloth_top` processor/import result remains archived with its original `review_required` evidence, but it no longer waits for user acceptance and is not a runtime candidate. No archived component may be processed further. TASK_108 has now started only its isolated `shield_a` master; no other weapon or variant is authorized.

开发路线与任务入口

版本：v1.8
更新时间：2026-08-04
当前阶段：Pre-Alpha，第一章基础闭环与文档整理

## 一、本文档职责

本文只维护开发顺序、当前切片、任务依赖和阶段边界。产品定位、第一章内容、战斗规则、美术规则和系统边界分别见对应主文档；单体内容不在此展开。

## 二、开发入口

- [项目文档入口](README.md)
- [游戏设计总览](GAME_DESIGN.md)
- [第一章总览](FIRST_CHAPTER_DESIGN.md)
- [战斗设计](BATTLE_DESIGN.md)
- [美术指南](ART_GUIDE.md)
- [数值设计](NUMERICAL_DESIGN.md)
- [系统架构](SYSTEM_ARCHITECTURE.md)
- [内容索引](CONTENT_INDEX.md)
- [项目状态](../PROJECT_STATUS.md)

## 三、当前执行顺序

### 世界生成器资源重建专项

普通环境资产已从“默认生成百万面高模再强降面”调整为“从 Hunyuan 的 `5万`、`50万`、`100万`、`150万` 四档中按用途明确选择，再执行 Asset Processor、LOD、碰撞和 Godot 实机门禁”。普通世界资产默认选择 `5万`。完整缺口、系统元素/GLB 边界和严格串行的 `TASK_094`～`TASK_104` 顺序见 [TASK_094：世界生成器资源重建计划与首个母版门禁](../tasks/TASK_094_world_asset_regeneration_program.md)。

该专项首先只验证一个悬崖直段母版。大面积地形、道路主体和动态水面由程序系统生成，不制作整张地图或整条河流高模；旧高模在替代资源全部验收前只标记为待退役，不得直接删除。

本阶段的完整依赖排程见 [TASK_073：第一章垂直切片后续工作安排](../tasks/TASK_073_first_chapter_next_work_roadmap.md)。当前第一个目标不是扩大内容数量，而是跑通以下最小闭环：

```text
创建角色/选择阵营
→ 开放世界任务
→ 枯蝗祭坛五人纯战斗副本
→ 战斗结算与基础奖励
→ 返回开放世界
```

`TASK_069` 与 `TASK_070` 属于当前 P0 基线，可以并行推进；只有基础战斗和美术 validation 通过第一轮验收后，才进入角色入口、开放世界和副本整合。

### 第一章美术资源扩展路线（TASK_105～TASK_129）

本路线只登记任务，不代表模型、贴图、动作、VFX 或 UI 已完成。TASK_095～TASK_104 的环境资源路线、任务含义和严格顺序保持不变；本轮不修改其任务文档，也不启动其中任何一项。`TASK_105`、`TASK_106`、`TASK_107`、`TASK_130` 已完成用户门禁；当前 `main_write` 只处理 `TASK_110`（人形骨骼与基础动作母版）。其他两个通道只有在控制面板登记冲突矩阵后才可授权，不因规则更新自动启动。

`TASK_105`、`TASK_106`、`TASK_107`、`TASK_130` 状态为 `completed`；`TASK_108` 状态为 `waiting_user_acceptance`（盾牌 GLB 已接收并处理，视觉验收未通过：过大、漂浮、握持方向错误，LOD0 12,442 面低于 20,000 目标，不再处于等待上传阶段）；`TASK_110` 状态为 `in_progress`（唯一公共写入任务）；`TASK_109`、`TASK_111`～`TASK_129` 状态仍为 `planned`。第一版角色统一使用完整固定服装人物，武器/法器保持独立，非武器装备只改变数值；不再把服装拆成独立资产。普通人物、NPC、敌人和怪物首轮统一选择 Hunyuan `5万`；没有经批准的重拓扑与高模烘焙方案，不得选择 `50万`、`100万` 或 `150万`。需要配置骨骼动作/动画的人物、人形 NPC、敌人和怪物一律使用标准 T-Pose；无动作静态模型才可使用轻微 A-Pose。三分之四只能作为补充图，人物双手空置，武器和法器独立。

| 任务 | 类别 | 计划切片 | 状态 |
|---|---|---|---|
| [TASK_105](../tasks/TASK_105_asset_processor_texture_semantics.md) | 处理器门禁 | 按贴图语义修复 Asset Processor | `completed`（用户已验收） |
| [TASK_106](../tasks/TASK_106_human_character_base_master.md) | 人物母版 | 人类/玩家空手身体母版 | `completed`（视觉门禁已通过） |
| [TASK_107](../tasks/TASK_107_shared_character_armor_master.md) | 固定人物外观 | 完整固定服装玩家角色母版 A，空手 T-Pose | `completed`（用户已确认） |
| [TASK_108](../tasks/TASK_108_xuange_equipment_master.md) | 职业装备 | 玄戈独立武器母版；当前只处理 shield_a | `waiting_user_acceptance`（视觉验收未通过，待补救） |
| [TASK_109](../tasks/TASK_109_tianlu_lingqi_equipment_master.md) | 职业装备 | 天箓、灵契法器与载体 | `planned` |
| [TASK_110](../tasks/TASK_110_humanoid_skeleton_action_base.md) | 动作 | 人形骨骼与基础动作母版 | `in_progress` |
| [TASK_111](../tasks/TASK_111_specialization_action_library.md) | 动作 | 六专精战斗动作库 | `planned` |
| [TASK_112](../tasks/TASK_112_weapon_mount_and_action_retarget_gate.md) | 动作 | 武器挂点、重定向与跟手门禁 | `planned` |
| [TASK_113](../tasks/TASK_113_sanhe_documented_npc_master.md) | NPC | 已登记三方使者 NPC 母版 | `planned` |
| [TASK_114](../tasks/TASK_114_sanhe_supporting_npc_archetypes.md) | NPC | 三河集通用 NPC 原型（先补单体文档） | `planned` |
| [TASK_115](../tasks/TASK_115_yellow_scarf_enemy_master.md) | 敌人 | 黄巾普通敌人母版（先补单体文档） | `planned` |
| [TASK_116](../tasks/TASK_116_first_chapter_enemy_variants.md) | 敌人 | 黄巾侦察/护粮/祭司变体 | `planned` |
| [TASK_117](../tasks/TASK_117_gao_ning_boss_master.md) | Boss | 高宁首领母版 | `planned` |
| [TASK_118](../tasks/TASK_118_bai_he_boss_master.md) | Boss | 白河首领母版 | `planned` |
| [TASK_119](../tasks/TASK_119_liang_si_boss_master.md) | Boss | 梁祀首领母版 | `planned` |
| [TASK_120](../tasks/TASK_120_boss_encounter_visual_kit.md) | Boss | 首领战共用装备、读条和污染道具 | `planned` |
| [TASK_121](../tasks/TASK_121_locust_swarm_monster_master.md) | 怪物 | 蝗群怪物母版（先补单体文档） | `planned` |
| [TASK_122](../tasks/TASK_122_corrupted_wildlife_monster_master.md) | 怪物 | 枯蝗污染野兽母版（先补单体文档） | `planned` |
| [TASK_123](../tasks/TASK_123_xuanzhou_race_master.md) | 特色种族 | 玄胄族轮廓母版 | `planned` |
| [TASK_124](../tasks/TASK_124_yushi_race_master.md) | 特色种族 | 羽祀族轮廓母版 | `planned` |
| [TASK_125](../tasks/TASK_125_canglin_race_master.md) | 特色种族 | 沧鳞族轮廓母版 | `planned` |
| [TASK_126](../tasks/TASK_126_environmental_vfx_master.md) | VFX | 蝗灾、黑水、符文环境 VFX | `planned` |
| [TASK_127](../tasks/TASK_127_class_vfx_master.md) | VFX | 六专精技能 VFX 可读性母版 | `planned` |
| [TASK_128](../tasks/TASK_128_chapter01_ui_visuals.md) | UI | 第一章战斗/角色/装备 UI 视觉 | `planned` |
| [TASK_129](../tasks/TASK_129_first_chapter_art_integration.md) | 综合整合 | 三河集—枯蝗祭坛美术整合与总门禁 | `planned` |

执行边界：一次只授权一个任务；TASK_107 已完成并保留其历史证据。当前 TASK_108 只处理 `art.validation.chapter01.xuange.equipment.shield_a`，等待用户把 `TASK_108_xuange_shield_a.glb` 放入统一 `Assets_RAW/Source_GLB/`；其他武器、变体和 TASK_109～TASK_129 不启动。旧 8 个服装/护甲部件及上衣处理结果全部 `cancelled/archived`，不得继续验收、处理或注册。TASK_095～TASK_104 的环境路线不修改、不启动。三河集通用 NPC、第一章普通敌人和怪物若无单体 Markdown、稳定 ID、`GAME_CONTENT_DATABASE.md` 和 `CONTENT_INDEX.md` 登记，相关任务保持阻塞，不得把任务表中的拟议 ID 当成正式内容。

### 0. 文档与内容层级

状态：已完成第一轮；主文档/单体文档重构由 `TASK_072` 收尾。

- 保持 `docs/README.md` 作为阅读入口。
- 保持角色、种族、职业、专精、副本和地图单体文档独立。
- 主文档只保留脉络、共同规则和入口链接。
- ID、状态和运行时来源统一登记到 `GAME_CONTENT_DATABASE.md`。

### 1. 基础战斗

状态：进行中，由 `TASK_069_first_chapter_battle_foundation.md` 管理。

- 同步指令、倒计时锁定、速度顺序和同速随机。
- 敌方攻击意图、明确读条和反应窗口。
- 独立回合打断冷却与重复打断消耗。
- 单体/群体保护、5 格承伤资源和延迟技能。
- 六专精正式数据、状态反馈和最终表现。

具体规则见 [BATTLE_DESIGN.md](BATTLE_DESIGN.md)，专精差异见 [CONTENT_INDEX.md](CONTENT_INDEX.md#专精)。

### 2. 第一批美术 validation

状态：进行中，由 `TASK_070_first_chapter_art_validation_resources.md` 管理。

- 人类角色本体和三种特色种族轮廓。
- 黄巾普通敌人、主要 Boss 方向和独立武器。
- 枯蝗祭坛战斗环境、蝗灾、黑水和符文效果。
- 分别在 Exploration/Battle Camera Profile 下验证比例、接地、碰撞、遮挡、动作和战斗可读性。

具体资源规则见 [ART_GUIDE.md](ART_GUIDE.md) 和 [MAP_ASSET_PIPELINE.md](MAP_ASSET_PIPELINE.md)。

### 3. 第一章开放世界

状态：待执行。

- 三河集起始区域。
- 特色种族序章和阵营锁定。
- 疫病调查、粮食护送、村镇救援、失踪者调查和幸存者证词。
- 河洛疫线、巴蜀北门和吴会水网任务区域。

内容入口见 [FIRST_CHAPTER_DESIGN.md](FIRST_CHAPTER_DESIGN.md) 和 [地图索引](CONTENT_INDEX.md#地图)。

### 4. 第一章副本整合

状态：待执行。

- 枯蝗荒原野外前置和三方冲突。
- 枯蝗祭坛共享五人纯战斗副本。
- 高宁、白河、梁祀和无告君影响的正式内容接入。
- 副本结束后的阵营任务收束。

副本入口见 [副本索引](CONTENT_INDEX.md#副本)。

## 四、任务规则

每个开发任务必须包含目标、背景、修改范围、技术要求、测试方式、验收标准和风险。代码/场景任务必须先完成文档和架构检查，再交给实现 AI。

任务生命周期：

```text
需求
→ 读取上下文
→ 判断文档层级
→ 创建/更新单体或专项文档
→ 创建 TASK
→ 实现
→ 测试
→ Codex 审核
→ 更新 PROJECT_STATUS.md
```

## 五、当前明确不做

- 第二章及后续资料片。
- 正式魏、蜀、吴国家系统。
- 完整联网、匹配、服务器权威和社交系统。
- 大量正式装备、高层大秘境和 PvP 装备平衡。
- 第一章之外的新地图和主线。

## 六、后续执行入口

1. 收口 `TASK_069`：正式六专精数据、战斗反馈和边界回归。
2. 收口 `TASK_070`：四种族轮廓、敌人方向、武器/法器和技能可读性 validation。
3. 创建并执行角色创建与阵营入口任务。
4. 创建开放世界任务框架和第一章地图壳任务。
5. 整合枯蝗祭坛共享五人纯战斗副本，再接入最小成长与奖励闭环。

每个后续工作包开始前必须单独创建 TASK 文件；具体目标、范围、依赖和验收标准以 [TASK_073](../tasks/TASK_073_first_chapter_next_work_roadmap.md) 为共同基线。

## 七、阶段推进原则

- 先完成可玩的垂直切片，再扩展内容数量。
- 先验证共同规则，再接入大量单体内容。
- 新内容必须有独立文档、稳定 ID、状态和任务入口。
- 不为了未来联网提前加入没有当前需求的网络实现。
- 每完成重要切片，更新 [PROJECT_STATUS.md](../PROJECT_STATUS.md)。
