# 枯蝗荒原

## 元数据

- `content_id`：`map.chapter01.withered_locust_waste`
- `status`：`planned`
- `chapter`：第一章《枯蝗之年》
- `map_type`：三方交界开放世界区域 / 副本前置区域
- `region`：中原、巴蜀与江东商路交界
- `primary_factions`：河洛镇军 / 益州义盟 / 吴会水盟 / 黄巾地方力量
- `level_range`：第一章后段

## 地图背景

枯蝗荒原是三方路线和灾害痕迹交汇的荒地。蝗灾留下的空田、疫病遗民和被破坏的粮道使它成为三方冲突最集中的开放世界区域，也是枯蝗祭坛的地表入口。

## 空间用途与地标

包含枯死农田、废弃粮仓、祭坛山口、难民临时营地、黄巾哨站和三方侦察点。地标按照任务线逐步开放，不在地图上提前展示完整祭坛本体。

## NPC、任务与副本关系

承载三方各自的最终准备任务、护送和救援收束、幸存者证词矛盾汇总、祭坛失踪者追查和副本解锁。副本入口位于地图深处，但进入后切换为独立战斗实例。

## 阵营、种族与野外 PvP

这是第一章野外三方冲突的主要区域。玩家需要主动开启或关闭 PvP 状态；开启后可参与争夺侦察点、粮道和入口路线。跨阵营聊天、公会和组队仍然可用，副本内允许临时合作。

## 进入、离开与边界

从河洛疫线、巴蜀北门和吴会水网进入。地图边界只服务第一章灾害和祭坛线索，不提前连接第二章区域。

## 地形与美术表现

主色为枯黄、灰褐、污染红和夜色蓝。需要同时表现灾害的现实后果与高奇幻不安感：蝗群、祭痕、梦雾和异常风声逐步增加，但不展示无告君本体。

## 运行时场景与资源

- 正式 Godot 场景：`planned`。
- 当前枯蝗祭坛战斗环境是独立验证资源，不等于荒原开放世界地图完成。

## 资源验证包

- 空间参考图：`art.validation.environment.map.chapter01.withered_locust_waste.overview_01`。
- 参考图只用于枯田、灌渠、难民营地、哨站和祭坛山口的 3D 资源拆分，不改变地图 `planned` 状态。
- 归档入口：[`assets/source/environment/validation/task_075/`](../../assets/source/environment/validation/task_075/)。

## 来源文档

- [枯蝗祭坛副本](../dungeons/instance.chapter01.withered_locust_altar.md)
- [无告君](../characters/entity.chapter01.unannounced_lord.md)
- [第一章设计](../FIRST_CHAPTER_DESIGN.md)
- [美术指南](../ART_GUIDE.md)

## 变更记录

| 日期 | 变更 | 原因/影响 |
|---|---|---|
| 2026-08-02 | 创建地图独立文档 | 固化三方交界和副本前置区域定位 |
