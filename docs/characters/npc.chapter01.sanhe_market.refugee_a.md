# 三河集难民病患（支援 NPC 原型）

## 元数据

- `content_id`：`npc.chapter01.sanhe_market.refugee_a`
- `status`：`planned`
- `type`：NPC（通用难民/病患原型）
- `chapter`：第一章《枯蝗之年》
- `faction`：中立（灾民，不属任何阵营）
- `region`：三河集医棚与难民安置点
- `race_or_identity`：人类（疫病与饥荒中的难民）

## 背景与动机

因疫病、饥荒与蝗灾逃难至三河集的普通百姓。他们聚集在医棚与安置点，等待救治与救援；是第一章"黄巾百姓与灾民需被区分对待"设定的直接呈现。

## 第一章剧情作用

疫病调查与村镇救援任务的触发与见证节点：提供疫病症状、逃难经历、村镇受灾信息；让玩家理解灾年人祸与黄巾裹挟的背景。

## 核心冲突与道德立场

- 难民是灾害受害者，不是敌人也不是工具；可求助、可提供线索，不参与战斗。
- 与黄巾步卒（武装者）区分：难民是非战斗单位，不应被当作敌人处理。

## 与其他内容的关系

- 阵营：中立（灾民）
- 玩家：疫病调查、村镇救援任务触发
- 地图：[三河集](../maps/map.chapter01.sanhe_market.md) 医棚/安置点
- 其他：与黄巾步卒（[enemy.chapter01.yellow_scarf.common_a](enemy.chapter01.yellow_scarf.common_a.md)）区分

## 出现方式与对话边界

- 出现：三河集医棚、难民安置点
- 对话：疫病症状/逃难经历/村镇受灾线索；不展开阵营或副本剧情

## 外观与表现边界

- 难民病患：粗麻破衣、面色疲惫、或倚坐或搀扶、缠旧布巾，困苦脆弱感
- 仅中国元素、WOW 风格化写实、标准 T-Pose 绑定，动作 `idle/walk/talk/gesture/hit/down`
- 与商贩（市井）和守卫（武装）外观层级区分

## 运行时与美术资源

- 运行时场景/数据：三河集难民 NPC，`planned`
- 美术资源状态：`art.validation.chapter01.sanhe_npc.refugee_a`（`planned`，待 TASK_114）
- 尚未实现：任务绑定、安置点行为

## 来源文档

- 三河集设定：[map.chapter01.sanhe_market](../maps/map.chapter01.sanhe_market.md)
- 第一章灾民设定：[FIRST_CHAPTER_DESIGN](../FIRST_CHAPTER_DESIGN.md)
- 支援 NPC 任务：[TASK_114](../../tasks/TASK_114_sanhe_supporting_npc_archetypes.md)

## 变更记录

| 日期 | 变更 | 原因/影响 |
|---|---|---|
| 2026-08-06 | 创建文档 | 补全 TASK_114 前置：支援 NPC 单体文档与稳定 ID |
