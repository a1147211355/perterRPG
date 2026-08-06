# TASK_079：退役青溪验证内容并对齐第一章起始地图

任务编号：TASK_079

任务名称：退役青溪（旧验证原型），将第一章起始地图统一到三河集

状态：已完成（活动内容已退役；历史任务保留 legacy 追溯）

创建时间：2026-08-02

前置任务：`TASK_074_visual_resource_reset.md`、`TASK_073_first_chapter_next_work_roadmap.md`、`TASK_075_environment_reference_auto_scene_pipeline.md`

## 一、需求分析

青溪村在当前内容体系中明确是旧的 `validation` 技术地图，不是《枯蝗之年》第一章的正式起始区域；第一章设计已经把人类玩家起点固定为中立的三河集。继续保留青溪的正式地图 ID、专属参考图和运行时默认路径，会让自动生成器误选旧原型，也会让后续模型资源出现错误归档。

本任务只清理“当前可被读取为正式内容”的青溪登记、专属验证图和默认引用；历史任务说明保留并标记为 legacy 语义，避免丢失已有工程经验。

## 二、参与角色

- 游戏制作人：确认起始区域不再使用青溪，统一采用三河集。
- 游戏设计师：确认三河集承担中立起始、三方信息汇聚和第一章开放世界入口。
- 架构师/Codex：清理稳定 ID、内容数据库、资源 catalog 和生成默认路径。
- 程序/OpenCode：把规则测试和生成器默认样例切换到三河集。
- QA：确认不存在活动地图登记仍指向青溪，三河集验证场景可重建。

## 三、清理范围

### 删除或移除登记

- `docs/maps/map.misty_valley_village_v2.md`。
- `map.misty_valley_village_v2` 在 `docs/CONTENT_INDEX.md`、`docs/GAME_CONTENT_DATABASE.md` 的地图登记。
- `art.validation.environment.map.misty_valley_village_v2.overview_01` 在内容数据库、TASK_075 catalog、TASK_075 清单和 Prompt 归档中的登记。
- 专属图片 `assets/source/environment/validation/task_075/map_misty_valley_village_v2_overview_validation_01.png`。
- 世界编辑器测试/默认示例中仍使用 `qingxi_village` 的活动引用，改为三河集验证 ID或通用测试 ID。

### 保留但按 legacy 解释

旧 TASK 文件中的开发背景、历史截图描述和技术决策不作为当前内容来源；它们保留用于追溯，并在本任务中声明“历史原型，不得作为正式地图或新资源路径”。不删除通用 `village` 逻辑文件，避免把可复用的 NPC/交互代码与已经退役的内容名称混为一谈。

## 四、目标状态

- 起始地图唯一稳定 ID：`map.chapter01.sanhe_market`。
- 三河集状态仍为 `planned`；本轮生成结果只能是独立 `validation` 地图壳。
- 不恢复 TASK_074 清理的旧 3D 资源、旧场景或旧世界编辑器数据库。
- 新环境 GLB 仍按 TASK_078 目录合同管理，不把青溪目录名复用于三河集。

## 五、验收标准

1. 活动内容索引和游戏内容数据库不再登记 `map.misty_valley_village_v2`。
2. TASK_075 环境 catalog 不再包含青溪专属图片记录，剩余资源仍可解析。
3. 三河集单体地图文档不再把青溪作为运行时前置。
4. `rg` 审计结果中剩余青溪文本只允许出现在 legacy 历史任务或明确的兼容说明中。
5. 项目状态记录删除范围、保留范围和三河集替代方案。

## 六、执行记录

- 2026-08-02：审计确认青溪为 validation 原型，不符合第一章正式起始地图定位。
- 2026-08-02：移除青溪地图单体文档、活动内容索引与数据库登记，清理 TASK_075 活动资源登记；旧图片及 `.import` 旁车文件移入 `legacy_retired/`，保留可追溯历史。
- 2026-08-02：将世界编辑器默认规则、验证测试、NPC/任务/道具文本中的活动起始地图引用迁移至 `map.chapter01.sanhe_market`。
- 2026-08-02：主动内容审计通过；剩余青溪文本仅存在于历史任务或明确的退役说明中，验收完成。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
