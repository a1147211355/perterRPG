# TASK_129：第一章美术综合整合与总门禁

任务编号：`TASK_129`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`～`TASK_128` 中实际需要的母版均已逐项完成并获用户确认；`TASK_095`～`TASK_104` 仍按原环境路线验收  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

把已经逐项通过的第一章人物、职业装备、动作、NPC、敌人、怪物、Boss、特色种族、VFX 和 UI 组合到最小可运行验证闭环：三河集固定斜俯视探索 → 枯蝗祭坛固定战斗镜头 → 五人同步指令与奖励返回。此任务不生产新类别母版，不替未通过资产兜底。

## 【资产清单、稳定 ID 与源目录】

整合清单只允许引用已确认的母版 ID：`character.player_avatar`、`race.xuanzhou`、`race.yushi`、`race.canglin`、`npc.chapter01.cao_cao`、`npc.chapter01.liu_bei`、`npc.chapter01.sun_jian`、`npc.chapter01.gao_ning`、`npc.chapter01.bai_he`、`npc.chapter01.liang_si`、已登记普通敌人/怪物 ID、六专精、`map.chapter01.sanhe_market`、`map.chapter01.withered_locust_altar_arena`、`instance.chapter01.withered_locust_altar` 及对应 `art.validation`/`vfx`/`ui` 资产。整合源目录只读引用各任务 `Assets_Game/TASK_XXX`，不把 Raw 复制到运行时。

### `asset_request` 合同与资源规格

本任务合同：`res://Assets_RAW/TASK_129/contracts/art.validation.chapter01.integration.sanhe_to_altar/asset_request.json`，必须列出所有输入 ID、来源报告、`hunyuan_option=5万`（本任务不生成模型）、`chapter01_integration` Profile、每类 `LOD0/LOD1/LOD2` 与尺寸、骨骼/动作清单、贴图语义、Exploration/Battle Camera、截图清单、性能预算和验收问题；任何输入状态不是用户确认的 `validation/accepted`/`confirmed`，合同必须 `blocked`。源模型面数沿用各母版预算；整合场景不得为方便而复制高模。

## 【Asset Processor、Godot 与执行指令】

不重新批处理全库；只对本任务引用的 GameReady 输出执行一致性扫描，确认 `asset_metadata`、LOD、碰撞、骨骼/动作、贴图语义和稳定 ID 可追踪。Godot 4.7.1 生成一个明确入口的 validation 场景/报告，不覆盖正式地图或 Catalog；固定 `fixed_45_degree_oblique` Exploration 与 Battle Camera 提交：三河集单 Chunk 比例/接地/遮挡、5v3 战斗可读性、VFX/UI 叠加和近远景性能截图。

## 【用户验收、风险与恢复】

用户只打开运行入口、观察截图/实机画面，确认角色与建筑比例、脚底接地、武器跟手、动作过渡、NPC/敌人/怪物轮廓、Boss 读条、VFX 不遮挡、UI 可读和镜头固定；不编辑 GLB、JSON、碰撞、LOD、骨骼、节点或资源注册。测试风险 `high`，复用各母版已有门禁，只做受影响场景的最小集成检查；完整回归仅在公共接口或数据迁移实际触发时运行。用户确认前保持 `waiting_user_acceptance`，不得自动把路线标记完成或开启第二章。恢复点为每个任务独立 GameReady 包、整合 manifest 和不覆盖旧场景的 validation 输出。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
