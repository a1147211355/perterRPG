# 枯蝗祭坛战斗区

## 元数据

- `content_id`：`map.chapter01.withered_locust_altar_arena`
- `status`：`validation`
- `chapter`：第一章《枯蝗之年》
- `map_type`：副本内部战斗区域 / 3D 验证地图
- `region`：枯蝗荒原深处
- `primary_factions`：副本临时合作的三方玩家与黄巾敌人
- `level_range`：第一章最终副本

## 地图背景

这是枯蝗祭坛内部用于战斗结算的空间，不是独立开放世界地图。祭坛由禁忌仪式、方术符箓和古老神灵影响共同形成，玩家在这里面对高宁、白河和梁祀。

## 空间用途与地标

场景以祭坛中心、外围石柱、仪式火盆、符箓节点和敌我分散站位组成。空间服务于固定斜俯视 Battle Camera Profile 下的攻击意图、读条、保护和动作表现，不引入自由移动或位置战术。

## NPC、任务与副本关系

只承载 [枯蝗祭坛](../dungeons/instance.chapter01.withered_locust_altar.md) 的战斗节点。所有调查、证词、救援和解锁任务在开放世界完成；本地图不添加独立任务交互。

## 阵营、种族与野外 PvP

副本内允许跨阵营组队和临时合作，野外 PvP 状态不影响副本战斗。种族外观、体型和装备表现按统一战斗场景规则处理。

## 进入、离开与边界

由枯蝗荒原的副本入口切换进入，战斗结束返回入口或开放世界任务收束点。第一章只暂时压制无告君影响，不通往第二章区域。

## 地形与美术表现

保留已建立的 5 对 3 3D 战斗构图和固定对角线斜俯视方向，并按独立 Battle Camera Profile 重新验证距离、目标偏移和 FOV。视觉重点是东汉末年祭坛、方术符箓、黄蝗灾害和梦境污染的叠加；当前验证场景中的占位模型不等于最终美术资源。

## 运行时场景与资源

- 当前状态：已接入枯蝗祭坛战斗环境验证，整体仍为 `validation`。
- 相关验证：敌方攻击意图、反应窗口、打断、延迟技能、保护视觉和 3D 动作。
- 正式副本场景、首领模型、特效和音效：`planned`。

## 资源验证包

- 空间参考图：`art.validation.environment.map.chapter01.withered_locust_altar_arena.overview_01`。
- 参考图只用于祭坛战斗空间、石柱、火盆、符箓节点和固定镜头可读性验证，不代表正式副本场景完成。
- 归档入口：[`assets/source/environment/validation/task_075/`](../../assets/source/environment/validation/task_075/)。

## 来源文档

- [枯蝗祭坛副本](../dungeons/instance.chapter01.withered_locust_altar.md)
- [无告君](../characters/entity.chapter01.unannounced_lord.md)
- [第一章设计](../FIRST_CHAPTER_DESIGN.md)
- [美术指南](../ART_GUIDE.md)

## 变更记录

| 日期 | 变更 | 原因/影响 |
|---|---|---|
| 2026-08-02 | 创建战斗区域独立文档 | 区分副本设定与当前 3D 验证场景 |
