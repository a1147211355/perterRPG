# 腐化野兽（怪物母版）

## 元数据

- `content_id`：`monster.chapter01.corrupted_wildlife_a`
- `status`：`planned`
- `type`：怪物（污染野兽母版）
- `chapter`：第一章《枯蝗之年》
- `faction`：无阵营（受祭坛污染）
- `region`：河洛疫线、枯蝗荒原
- `race_or_identity`：受祭坛方术与疫病影响的野兽（不把所有野生动物做成同一邪恶模板）

## 背景与存在方式

腐化野兽是河洛疫线/枯蝗荒原中受祭坛影响而行为异常的野生动物。污染通过独立配件（骨刺、眼部发光、污痕）表现，与野兽本体分离；本体仍是可辨识的野生动物，不是笼统的"邪恶怪物"。

## 第一章剧情作用

开放世界与枯蝗祭坛外围的可重复怪物母版：疫线、荒原野外遭遇。用于验证固定斜俯视下中型野兽（约 1.1m×0.6m×0.9m）与五人队的战斗可读性。

## 核心冲突与道德立场

- 野兽是灾害受害者而非邪恶个体：污染表现集中于个体与祭坛影响，不把全部野生动物写成邪恶模板。
- 与激进祭司核心区分：野兽无意识、无信仰，只是被灾害扭曲。

## 与其他内容的关系

- 阵营：无阵营（污染生物）
- 玩家：野外战斗遭遇敌人
- 地图：河洛疫线、枯蝗荒原
- 副本：[枯蝗祭坛](../dungeons/instance.chapter01.withered_locust_altar.md) 外围
- 其他：污染配件 `art.validation.chapter01.monster.corrupted_wildlife_mark_a` 独立登记

## 出现方式与对话边界

- 出现：疫线、荒原野外遭遇
- 对话：无对话；击退/消灭为战斗结算

## 外观与表现边界

- 污染野兽本体：可辨识的野生动物结构（四肢、躯干、头部），约 1.1m×0.6m×0.9m
- 独立污染表现：骨刺、眼部发光、污痕为独立配件（Emission 单独通道，不把 Mask 转有损）
- 动作：`idle/walk/run/attack/skill/hit/down`
- 仅中国元素风格化 3D、非 Q 版；WOW 风格化写实

## 运行时与美术资源

- 运行时场景/数据：野外遭遇战斗实体，`planned`
- 美术资源状态：`art.validation.chapter01.monster.corrupted_wildlife_a`（`planned`，待 TASK_122）
- 尚未实现：污染变体、掉落、行为差异

## 来源文档

- 第一章灾年设定：[FIRST_CHAPTER_DESIGN](../FIRST_CHAPTER_DESIGN.md)
- 怪物母版任务：[TASK_122](../../tasks/TASK_122_corrupted_wildlife_monster_master.md)

## 变更记录

| 日期 | 变更 | 原因/影响 |
|---|---|---|
| 2026-08-06 | 创建文档 | 补全 TASK_122 前置：正式怪物单体文档与稳定 ID |
