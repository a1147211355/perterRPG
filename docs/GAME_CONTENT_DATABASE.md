# GAME CONTENT DATABASE DOCUMENT

游戏内容登记与索引

版本：v1.7
更新时间：2026-08-02
状态：第一章 ID、状态、路径和运行时来源登记基线

## 一、本文档职责

本文只负责：

- 稳定 `content_id`。
- 内容状态、文档路径和运行时来源。
- 内容之间的登记关系。
- 创建、修改、废弃和运行时接入流程。

本文不保存角色背景、职业循环、地图长篇描述、副本完整机制或剧情段落。具体设定通过 [内容索引 CONTENT_INDEX.md](CONTENT_INDEX.md) 进入对应单体文档。

## 二、权威关系

| 内容 | 权威文档 | 本文负责 |
|---|---|---|
| 产品定位与玩家体验 | [GAME_DESIGN.md](GAME_DESIGN.md) | 登记相关 ID 和范围状态 |
| 第一章范围与剧情脉络 | [FIRST_CHAPTER_DESIGN.md](FIRST_CHAPTER_DESIGN.md) | 登记章节、任务和关联内容 |
| 角色、种族、职业、专精、副本、地图具体设定 | [CONTENT_DOCUMENTATION_STANDARD.md](CONTENT_DOCUMENTATION_STANDARD.md) 与对应单体文档 | 登记 ID、状态、路径和来源 |
| 战斗共同规则 | [BATTLE_DESIGN.md](BATTLE_DESIGN.md) | 登记技能、战斗配置和调试内容 |
| 数值共同规则 | [NUMERICAL_DESIGN.md](NUMERICAL_DESIGN.md) | 登记数值来源和验证状态 |
| 美术共同规则 | [ART_GUIDE.md](ART_GUIDE.md) | 登记资源和验证包引用 |
| 运行时系统边界 | [SYSTEM_ARCHITECTURE.md](SYSTEM_ARCHITECTURE.md) | 登记数据进入系统的来源 |

发生冲突时，先按 [内容设定规范](CONTENT_DOCUMENTATION_STANDARD.md) 的权威层级解决，不在本数据库中复制一份新设定。

## 三、状态

| 状态 | 含义 | 运行时使用 |
|---|---|---|
| `debug` | 只用于调试的临时内容 | 仅限调试场景 |
| `prototype` | 技术原型，设计尚未确认 | 仅限原型场景 |
| `validation` | 正在验证美术、地图、镜头、交互或运行时接口/数值表现 | 仅限验证内容 |
| `confirmed` | 用户已确认的设计基线 | 可作为正式设计基线 |
| `planned` | 已规划但尚未接入运行时 | 不可作为运行时基线 |
| `deprecated` | 已废弃的历史记录 | 不可使用 |

状态变化必须记录日期、原因、影响、涉及文件和验证结果。

## 四、ID 规则

- 使用小写英文、数字、下划线和点号。
- ID 创建后不因显示名称、本地化或美术变体变化而修改。
- 废弃 ID 不得重新分配。
- 同一内容只能有一个正式 ID；运行时实例可以重复引用同一个定义 ID。
- 调试内容必须在 ID 中体现 `debug`。
- 不使用 `test1`、`new`、`final2` 等无法表达用途的名称。
- 第一章世界内容优先使用 `chapter01` 命名空间。

## 五、第一章内容登记

### 5.1 世界、阵营与种族

| ID | 状态 | 文档/来源 |
|---|---|---|
| `chapter.chapter01.withered_locust_year` | `confirmed` | [第一章总览](FIRST_CHAPTER_DESIGN.md) |
| `faction.heluo_town_guard` | `confirmed` | [第一章总览](FIRST_CHAPTER_DESIGN.md#地方势力脉络) |
| `faction.yizhou_justice_league` | `confirmed` | [第一章总览](FIRST_CHAPTER_DESIGN.md#地方势力脉络) |
| `faction.wuhui_water_alliance` | `confirmed` | [第一章总览](FIRST_CHAPTER_DESIGN.md#地方势力脉络) |
| `race.human` | `confirmed` | [人类](races/race.human.md) |
| `race.xuanzhou` | `confirmed` | [玄胄族](races/race.xuanzhou.md) |
| `race.yushi` | `confirmed` | [羽祀族](races/race.yushi.md) |
| `race.canglin` | `confirmed` | [沧鳞族](races/race.canglin.md) |

### 5.2 职业与专精

| ID | 状态 | 文档 |
|---|---|---|
| `class.xuange` | `confirmed` | [玄戈](classes/class.xuange.md) |
| `class.tianlu` | `confirmed` | [天箓](classes/class.tianlu.md) |
| `class.lingqi` | `confirmed` | [灵契](classes/class.lingqi.md) |
| `spec.xuange.zhenyue` | `confirmed` | [镇岳](classes/specs/spec.xuange.zhenyue.md) |
| `spec.xuange.pojun` | `confirmed` | [破军](classes/specs/spec.xuange.pojun.md) |
| `spec.tianlu.wulei` | `confirmed` | [五雷](classes/specs/spec.tianlu.wulei.md) |
| `spec.tianlu.xuanzhao` | `confirmed` | [玄诏](classes/specs/spec.tianlu.xuanzhao.md) |
| `spec.lingqi.ciyou` | `confirmed` | [慈佑](classes/specs/spec.lingqi.ciyou.md) |
| `spec.lingqi.zhenjie` | `confirmed` | [镇劫](classes/specs/spec.lingqi.zhenjie.md) |

### 5.3 角色与关键实体

| ID | 状态 | 文档 |
|---|---|---|
| `character.player_avatar` | `confirmed` | [玩家角色身份规则](characters/character.player_avatar.md) |
| `npc.chapter01.cao_cao` | `confirmed` | [曹操](characters/npc.chapter01.cao_cao.md) |
| `npc.chapter01.liu_bei` | `confirmed` | [刘备](characters/npc.chapter01.liu_bei.md) |
| `npc.chapter01.sun_jian` | `confirmed` | [孙坚](characters/npc.chapter01.sun_jian.md) |
| `npc.chapter01.gao_ning` | `planned` | [高宁](characters/npc.chapter01.gao_ning.md) |
| `npc.chapter01.bai_he` | `planned` | [白河](characters/npc.chapter01.bai_he.md) |
| `npc.chapter01.liang_si` | `planned` | [梁祀](characters/npc.chapter01.liang_si.md) |
| `entity.chapter01.unannounced_lord` | `confirmed` | [无告君](characters/entity.chapter01.unannounced_lord.md) |
| `encounter.chapter01.withered_locust_altar` | `planned` | [枯蝗祭坛副本](dungeons/instance.chapter01.withered_locust_altar.md) |

### 5.4 地图与副本

| ID | 状态 | 文档 |
|---|---|---|
| `map.chapter01.sanhe_market` | `planned` | [三河集](maps/map.chapter01.sanhe_market.md) |
| `map.chapter01.he_luo_front` | `planned` | [河洛疫线](maps/map.chapter01.he_luo_front.md) |
| `map.chapter01.ba_shu_north_gate` | `planned` | [巴蜀北门](maps/map.chapter01.ba_shu_north_gate.md) |
| `map.chapter01.wuhui_waterways` | `planned` | [吴会水网](maps/map.chapter01.wuhui_waterways.md) |
| `map.chapter01.withered_locust_waste` | `planned` | [枯蝗荒原](maps/map.chapter01.withered_locust_waste.md) |
| `map.chapter01.withered_locust_altar_arena` | `validation` | [枯蝗祭坛战斗区](maps/map.chapter01.withered_locust_altar_arena.md) |
| `instance.chapter01.withered_locust_altar` | `planned` | [枯蝗祭坛](dungeons/instance.chapter01.withered_locust_altar.md) |

### 5.5 第一章任务登记

任务详细顺序见 [第一章开放世界任务脉络](FIRST_CHAPTER_DESIGN.md#开放世界任务脉络)，本数据库只登记 ID 和状态：

| ID | 状态 | 任务线 |
|---|---|---|
| `quest.chapter01.plague_investigation` | `planned` | 疫病调查 |
| `quest.chapter01.grain_route` | `planned` | 粮道与赈粮 |
| `quest.chapter01.village_rescue` | `planned` | 村镇救援 |
| `quest.chapter01.missing_altar_people` | `planned` | 失踪者与祭坛 |
| `quest.chapter01.survivor_testimony` | `planned` | 幸存者证词 |
| `quest.chapter01.dungeon_unlock` | `planned` | 枯蝗祭坛入口 |
| `quest.chapter01.aftermath` | `planned` | 祭后余火 |

### 5.6 验证技能与美术内容

| ID | 状态 | 来源 |
|---|---|---|
| `skill.tank_single_guard` | `debug` | [战斗设计](BATTLE_DESIGN.md) |
| `skill.tank_group_guard` | `debug` | [战斗设计](BATTLE_DESIGN.md) |
| `skill.warrior_delayed_strike` | `debug` | [战斗设计](BATTLE_DESIGN.md) |
| `skill.enemy_heavy_strike` | `debug` | [战斗设计](BATTLE_DESIGN.md) |
| `art.validation.chapter01.human_body_base` | `planned` | [美术指南](ART_GUIDE.md) |
| `art.validation.chapter01.xuanzhou_silhouette` | `planned` | [玄胄族](races/race.xuanzhou.md) |
| `art.validation.chapter01.yushi_silhouette` | `planned` | [羽祀族](races/race.yushi.md) |
| `art.validation.chapter01.canglin_silhouette` | `planned` | [沧鳞族](races/race.canglin.md) |
| `art.validation.chapter01.yellow_scarf_common_enemy` | `planned` | [美术指南](ART_GUIDE.md)；内容 ID `enemy.chapter01.yellow_scarf.common_a` [黄巾步卒](characters/enemy.chapter01.yellow_scarf.common_a.md) |
| `art.validation.chapter01.monster.locust_swarm_a` | `planned` | 内容 ID `monster.chapter01.locust_swarm` [枯蝗实体](monsters/monster.chapter01.locust_swarm.md) |
| `art.validation.chapter01.monster.corrupted_wildlife_a` | `planned` | 内容 ID `monster.chapter01.corrupted_wildlife_a` [腐化野兽](monsters/monster.chapter01.corrupted_wildlife_a.md) |
| `art.validation.chapter01.withered_locust_arena` | `deprecated` | [枯蝗祭坛战斗区](maps/map.chapter01.withered_locust_altar_arena.md)，旧资源已由 TASK_074 清理 |
| `art.validation.environment.map.chapter01.sanhe_market.overview_01` | `validation` | [三河集](maps/map.chapter01.sanhe_market.md)，`assets/source/environment/validation/task_075/` |
| `art.validation.environment.map.chapter01.withered_locust_waste.overview_01` | `validation` | [枯蝗荒原](maps/map.chapter01.withered_locust_waste.md)，`assets/source/environment/validation/task_075/` |
| `art.validation.environment.map.chapter01.withered_locust_altar_arena.overview_01` | `validation` | [枯蝗祭坛战斗区](maps/map.chapter01.withered_locust_altar_arena.md)，`assets/source/environment/validation/task_075/` |
| `art.validation.environment.kit.terrain_01` | `validation` | `assets/source/environment/validation/task_075/resource_catalog.json` |
| `art.validation.environment.kit.village_props_01` | `validation` | `assets/source/environment/validation/task_075/resource_catalog.json` |
| `art.validation.character.player_avatar.reference_01` | `validation` | [玩家角色资源包](../assets/source/characters/character.player_avatar/README.md) |
| `art.validation.environment.chapter01.world_overview_01` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.building.residence_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.building.tea_house_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.building.grain_warehouse_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.building.waystation_guesthouse_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.vegetation.broadleaf_tree_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.vegetation.willow_tree_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.vegetation.bamboo_cluster_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.vegetation.withered_tree_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.water.stream_segment_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.water.stream_bend_bank_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.water.waterfall_edge_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.bridge.wood_small_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.bridge.stone_arch_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.prop.lantern_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.prop.well_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.prop.market_stall_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.prop.grain_basket_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.prop.clay_jar_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.prop.handcart_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.prop.bamboo_fence_segment_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.prop.dock_mooring_post_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |
| `art.validation.environment.prop.talisman_brazier_a` | `validation` | `assets/source/environment/validation/task_076/resource_catalog.json` |

### 5.7 第一章六专精战斗 validation 数据

以下运行时数据用于验证专精 ID、资源上限、单体/群体能力、保护和延迟技能接口；数值仍属于 `validation`，不代表最终职业平衡或 confirmed 技能表。

| ID | 状态 | 运行时来源 |
|---|---|---|
| `encounter.chapter01.validation.specializations_5v3` | `validation` | `data/encounters/chapter01_specialization_validation_5v3.json` |
| `actor.chapter01.validation.zhenyue_01` | `validation` | `data/actors/chapter01_validation_zhenyue.tres` |
| `actor.chapter01.validation.pojun_01` | `validation` | `data/actors/chapter01_validation_pojun.tres` |
| `actor.chapter01.validation.wulei_01` | `validation` | `data/actors/chapter01_validation_wulei.tres` |
| `actor.chapter01.validation.xuanzhao_01` | `validation` | `data/actors/chapter01_validation_xuanzhao.tres` |
| `actor.chapter01.validation.ciyou_01` | `validation` | `data/actors/chapter01_validation_ciyou.tres` |
| `actor.chapter01.validation.zhenjie_01` | `validation` | `data/actors/chapter01_validation_zhenjie.tres` |
| `skill.chapter01.zhenyue.single_guard` | `validation` | `data/skills/chapter01_validation_zhenyue_single_guard.tres` |
| `skill.chapter01.zhenyue.group_guard` | `validation` | `data/skills/chapter01_validation_zhenyue_group_guard.tres` |
| `skill.chapter01.zhenyue.counter` | `validation` | `data/skills/chapter01_validation_zhenyue_counter.tres` |
| `skill.chapter01.pojun.pressure_strike` | `validation` | `data/skills/chapter01_validation_pojun_pressure_strike.tres` |
| `skill.chapter01.pojun.sweeping_slash` | `validation` | `data/skills/chapter01_validation_pojun_sweeping_slash.tres` |
| `skill.chapter01.pojun.mountain_break` | `validation` | `data/skills/chapter01_validation_pojun_mountain_break.tres` |
| `skill.chapter01.wulei.thunder_mark` | `validation` | `data/skills/chapter01_validation_wulei_thunder_mark.tres` |
| `skill.chapter01.wulei.thunder_array` | `validation` | `data/skills/chapter01_validation_wulei_thunder_array.tres` |
| `skill.chapter01.wulei.sky_thunder` | `validation` | `data/skills/chapter01_validation_wulei_sky_thunder.tres` |
| `skill.chapter01.xuanzhao.omen_strike` | `validation` | `data/skills/chapter01_validation_xuanzhao_omen_strike.tres` |
| `skill.chapter01.xuanzhao.edict_array` | `validation` | `data/skills/chapter01_validation_xuanzhao_edict_array.tres` |
| `skill.chapter01.ciyou.renewal` | `validation` | `data/skills/chapter01_validation_ciyou_renewal.tres` |
| `skill.chapter01.ciyou.team_covenant` | `validation` | `data/skills/chapter01_validation_ciyou_team_covenant.tres` |
| `skill.chapter01.zhenjie.contract_guard` | `validation` | `data/skills/chapter01_validation_zhenjie_contract_guard.tres` |
| `skill.chapter01.zhenjie.shared_guard` | `validation` | `data/skills/chapter01_validation_zhenjie_shared_guard.tres` |
| `skill.chapter01.zhenjie.contract_reversal` | `validation` | `data/skills/chapter01_validation_zhenjie_contract_reversal.tres` |

## 六、运行时来源

| 内容 | 当前来源 | 状态说明 |
|---|---|---|
| 旧调试角色与敌人 | `data/actors/*.tres` | 兼容调试数据，不代表正式六专精 |
| 旧调试技能 | `data/skills/*.tres` | `debug`，由战斗切片使用 |
| 当前 3D 世界场景 | 暂无，等待 TASK_074 新美术资源与场景任务 | `planned`，不代表旧场景仍存在 |
| 枯蝗祭坛战斗表现 | 暂无，保留战斗数据与规则接口 | `planned`，等待新环境资源 |
| 环境参考图与资源交接包 | `assets/source/environment/validation/task_075/` | `validation`，只用于 3D 建模和验证场景输入 |
| 玩家角色图片与模型动作交接 | `assets/source/characters/character.player_avatar/`、`assets/3d/characters/<content_id>/` | `validation`，模型和动作待用户提供并通过导入检查 |
| 六专精战斗逻辑 | `encounter.chapter01.validation.specializations_5v3` 与 `scripts/battle/` | `validation`，3D 表现层已清空，等待新场景注入 |
| 骨骼与动作源 | `assets/animation_sources/` | `legacy`/`validation`，仅用于新模型绑定参考，不作为运行时角色模型 |
| 内容文档 | `docs/` 对应单体 Markdown | 设计和背景来源 |

运行时数据不能反向成为未登记设定的来源；如果代码或场景出现新的正式内容 ID，必须先补充文档和数据库登记。

## 七、内容创建与变更流程

1. 阅读 [项目文档入口](README.md)、内容规范、索引、项目状态和相关任务。
2. 判断内容属于单体设定、跨内容规则、章节总览、登记信息还是流程规范。
3. 新增单体内容时先创建对应 Markdown，并分配稳定 ID 和状态。
4. 更新本数据库和 `CONTENT_INDEX.md` 的 ID、状态、路径和来源。
5. 如果改变章节路线或跨内容关系，更新 `FIRST_CHAPTER_DESIGN.md` 的链接和脉络。
6. 如果改变共同规则，更新对应专项文档，不把规则复制到所有单体文档。
7. 创建/更新任务并在完成后更新 `PROJECT_STATUS.md`。

## 八、AI 使用规则

- AI 不得只根据显示名称、代码文件名或旧文档推断正式内容。
- AI 不得把 `planned`、`validation` 或 `debug` 内容当成正式运行时基线。
- AI 修改单体设定时，先修改单体文档，再同步数据库、索引和主文档链接。
- AI 修改主文档时，优先补充链接和脉络，不复制子文档全文。
- 发现主文档与单体文档冲突时，暂停实现并按规范解决权威关系。

## 九、历史与兼容内容

旧版四职业、旧 5 对 3 调试队伍和旧技能资源可以为了项目运行保留，但必须标记为 `debug`、`prototype` 或 `legacy`。它们不覆盖第一章的三职业六专精设计，也不应被新文档继续扩写为正式内容。
