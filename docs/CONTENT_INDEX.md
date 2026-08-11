# 内容文档索引

版本：v1.1
范围：第一章《枯蝗之年》当前设计与验证内容

本文件只负责导航、ID 和状态概览。完整设定以对应目录中的单体文档为准；稳定 ID、状态和运行时来源以 `docs/GAME_CONTENT_DATABASE.md` 为登记依据。项目所有主文档的阅读路线见 [docs/README.md](README.md)。

## 使用方式

1. 先按任务类别找到对应目录。
2. 通过稳定 ID 打开单体文档。
3. 开发前检查单体文档的 `status`、运行时边界和关联专项文档。
4. 如果索引、单体文档和内容数据库不一致，先修正文档，不要直接改代码。

## 角色与关键实体

| ID | 显示名称 | 状态 | 文档 |
|---|---|---|---|
| `character.player_avatar` | 玩家角色身份规则 | `confirmed` | [player_avatar.md](characters/character.player_avatar.md) |
| `npc.chapter01.cao_cao` | 曹操 | `confirmed` | [npc.chapter01.cao_cao.md](characters/npc.chapter01.cao_cao.md) |
| `npc.chapter01.liu_bei` | 刘备 | `confirmed` | [npc.chapter01.liu_bei.md](characters/npc.chapter01.liu_bei.md) |
| `npc.chapter01.sun_jian` | 孙坚 | `confirmed` | [npc.chapter01.sun_jian.md](characters/npc.chapter01.sun_jian.md) |
| `npc.chapter01.gao_ning` | 高宁 | `planned` | [npc.chapter01.gao_ning.md](characters/npc.chapter01.gao_ning.md) |
| `npc.chapter01.bai_he` | 白河 | `planned` | [npc.chapter01.bai_he.md](characters/npc.chapter01.bai_he.md) |
| `npc.chapter01.liang_si` | 梁祀 | `planned` | [npc.chapter01.liang_si.md](characters/npc.chapter01.liang_si.md) |
| `entity.chapter01.unannounced_lord` | 无告君 | `confirmed` | [entity.chapter01.unannounced_lord.md](characters/entity.chapter01.unannounced_lord.md) |
| `enemy.chapter01.yellow_scarf.common_a` | 黄巾步卒（普通敌人母版） | `planned` | [enemy.chapter01.yellow_scarf.common_a.md](characters/enemy.chapter01.yellow_scarf.common_a.md) |
| `monster.chapter01.locust_swarm` | 枯蝗实体（怪物母版） | `planned` | [monster.chapter01.locust_swarm.md](monsters/monster.chapter01.locust_swarm.md) |
| `monster.chapter01.corrupted_wildlife_a` | 腐化野兽（怪物母版） | `planned` | [monster.chapter01.corrupted_wildlife_a.md](monsters/monster.chapter01.corrupted_wildlife_a.md) |
| `npc.chapter01.sanhe_market.merchant_a` | 三河集商贩（支援 NPC） | `planned` | [npc.chapter01.sanhe_market.merchant_a.md](characters/npc.chapter01.sanhe_market.merchant_a.md) |
| `npc.chapter01.sanhe_market.guard_a` | 三河集守卫（支援 NPC） | `planned` | [npc.chapter01.sanhe_market.guard_a.md](characters/npc.chapter01.sanhe_market.guard_a.md) |
| `npc.chapter01.sanhe_market.refugee_a` | 三河集难民病患（支援 NPC） | `planned` | [npc.chapter01.sanhe_market.refugee_a.md](characters/npc.chapter01.sanhe_market.refugee_a.md) |

## 种族

| ID | 显示名称 | 状态 | 文档 |
|---|---|---|---|
| `race.human` | 人类 | `confirmed` | [race.human.md](races/race.human.md) |
| `race.xuanzhou` | 玄胄族 | `confirmed` | [race.xuanzhou.md](races/race.xuanzhou.md) |
| `race.yushi` | 羽祀族 | `confirmed` | [race.yushi.md](races/race.yushi.md) |
| `race.canglin` | 沧鳞族 | `confirmed` | [race.canglin.md](races/race.canglin.md) |

## 职业

| ID | 显示名称 | 状态 | 文档 |
|---|---|---|---|
| `class.xuange` | 玄戈 | `confirmed` | [class.xuange.md](classes/class.xuange.md) |
| `class.tianlu` | 天箓 | `confirmed` | [class.tianlu.md](classes/class.tianlu.md) |
| `class.lingqi` | 灵契 | `confirmed` | [class.lingqi.md](classes/class.lingqi.md) |

## 专精

| ID | 显示名称 | 职责 | 状态 | 文档 |
|---|---|---|---|---|
| `spec.xuange.zhenyue` | 镇岳 | 坦克 | `confirmed` | [spec.xuange.zhenyue.md](classes/specs/spec.xuange.zhenyue.md) |
| `spec.xuange.pojun` | 破军 | DPS | `confirmed` | [spec.xuange.pojun.md](classes/specs/spec.xuange.pojun.md) |
| `spec.tianlu.wulei` | 五雷 | DPS | `confirmed` | [spec.tianlu.wulei.md](classes/specs/spec.tianlu.wulei.md) |
| `spec.tianlu.xuanzhao` | 玄诏 | DPS | `confirmed` | [spec.tianlu.xuanzhao.md](classes/specs/spec.tianlu.xuanzhao.md) |
| `spec.lingqi.ciyou` | 慈佑 | 治疗 | `confirmed` | [spec.lingqi.ciyou.md](classes/specs/spec.lingqi.ciyou.md) |
| `spec.lingqi.zhenjie` | 镇劫 | 坦克 | `confirmed` | [spec.lingqi.zhenjie.md](classes/specs/spec.lingqi.zhenjie.md) |

## 副本

| ID | 显示名称 | 状态 | 文档 |
|---|---|---|---|
| `instance.chapter01.withered_locust_altar` | 枯蝗祭坛 | `planned` | [instance.chapter01.withered_locust_altar.md](dungeons/instance.chapter01.withered_locust_altar.md) |

## 地图

| ID | 显示名称 | 状态 | 文档 |
|---|---|---|---|
| `map.chapter01.sanhe_market` | 三河集 | `planned` | [map.chapter01.sanhe_market.md](maps/map.chapter01.sanhe_market.md) |
| `map.chapter01.he_luo_front` | 河洛疫线 | `planned` | [map.chapter01.he_luo_front.md](maps/map.chapter01.he_luo_front.md) |
| `map.chapter01.ba_shu_north_gate` | 巴蜀北门 | `planned` | [map.chapter01.ba_shu_north_gate.md](maps/map.chapter01.ba_shu_north_gate.md) |
| `map.chapter01.wuhui_waterways` | 吴会水网 | `planned` | [map.chapter01.wuhui_waterways.md](maps/map.chapter01.wuhui_waterways.md) |
| `map.chapter01.withered_locust_waste` | 枯蝗荒原 | `planned` | [map.chapter01.withered_locust_waste.md](maps/map.chapter01.withered_locust_waste.md) |
| `map.chapter01.withered_locust_altar_arena` | 枯蝗祭坛战斗区 | `validation` | [map.chapter01.withered_locust_altar_arena.md](maps/map.chapter01.withered_locust_altar_arena.md) |

## 交叉文档

- [项目文档入口](README.md)：主文档、专项文档、单体文档和登记文档的阅读路线。
- [内容设定规范](CONTENT_DOCUMENTATION_STANDARD.md)：内容层级、命名、状态、权威关系和 AI 读取流程。
- [第一章设计](FIRST_CHAPTER_DESIGN.md)：章节边界、剧情顺序、阵营关系和副本任务边界。
- [游戏内容数据库](GAME_CONTENT_DATABASE.md)：所有稳定 ID、状态、运行时来源和登记关系。
- [战斗设计](BATTLE_DESIGN.md)：回合制、职业、专精和副本战斗规则。
- [美术指南](ART_GUIDE.md)：角色比例、阵营/种族外观、地图和资源规范。
- [资源交接规范](ART_RESOURCE_HANDOFF.md)：参考图、3D 模型、角色动作、资源 manifest 和验证场景生成目录合同。
- [数值设计](NUMERICAL_DESIGN.md)：属性、装备和强度边界。
- [系统架构](SYSTEM_ARCHITECTURE.md)：内容如何进入运行时系统。
