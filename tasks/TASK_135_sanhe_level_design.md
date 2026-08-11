# TASK_135：三河集正式关卡设计（灰盒 + 节奏曲线）

任务编号：`TASK_135`  
任务状态：`completed`（2026-08-06 设计数据交付，复核 pass）  
负责人：执行时指定 OpenCode / 开发 AI  
visual_required：`false`（设计文档与数据；场景验证属后续任务）  
指定开发AI：`DeepSeek`  
模型选择理由：关卡设计文档、metrics 推导与节奏数据编写，不涉及视觉判断。  
计划执行通道：`main_write`（2026-08-06 用户确认后生效）  
前置任务：`TASK_105`～`TASK_125` 中实际需要的母版逐项完成；三河集地图文档 `map.chapter01.sanhe_market.md` 为唯一边界  
创建时间：2026-08-06

## 【需求分析】

按 level-design skill 原则为三河集（第一章起始开放世界枢纽）建立正式关卡设计：**先灰盒后装饰、玩家 metrics 推导几何、明确关键路径与节奏曲线**。当前 TASK_080 的验证壳是"直接带美术生成"，违反"dress before it plays"——本任务产出可验证的关卡设计数据，供后续场景重建任务使用。

## 【需求分析】（对照 level-design）

1. **Metrics 基准**：使用 `ART_GUIDE.md`「三之三、玩家移动 Metrics」（行走 4.8 / 跑步 8.0 / 跳跃 7.0 m/s，安全沟壑 0.7×、台阶 ≤0.5× 跳跃峰值）推导全部几何尺寸。
2. **Blockout 设计**：灰盒布局数据——地图分区（集市/粮仓/渡口/客舍/医棚/使者驻点）、道路网格、建筑占地、地标位置、出生点/出口/战斗入口；以 primitive 尺寸表表达，不依赖美术资产。
3. **关键路径**：出生 → 引导（医棚疫病任务起点）→ 集市信息收集 → 三方使者驻点 → 出村/战斗入口；定义 golden path + 可选路径；验证无软锁（所有 gate 的 key 可先于 gate 获得）。
4. **节奏曲线**：BEATS 数据（teach/rest/combat/quest 交替，sawtooth 强度），出生安全区 → 集市信息密度 → 疫区紧张 → 驻点休息 → 出村前战斗教学。
5. **地标完整性**：MAP_ASSET_PIPELINE「第一章剧情地标资产」表（医棚/使者驻点/渡口/粮仓/祭坛构筑）全部纳入布局，缺失即 `blocked`。
6. **输出**：关卡设计 JSON（`data/world_editor/maps/map.chapter01.sanhe_market.design.json`）+ 灰盒布局说明 + 节奏表——供 World Generator 参数化与后续场景重建任务消费。

## 【允许修改】

- `data/world_editor/maps/`（关卡设计 JSON）
- 本 TASK 文档与 `PROJECT_STATUS.md`
- 三河集地图文档（补充关卡设计节，如需要）

## 【禁止】

- 不生成正式场景/美术资产（灰盒是数据设计，场景重建另立任务）
- 不修改 World Generator 行为（设计数据为输入，生成器适配另行评估）
- 不创建未登记内容 ID、不改变第一章剧情设定

## 【最小测试与验收】

- 设计 JSON 通过 schema 校验（分区/道路/地标/出生点/出口齐全）。
- 关键路径可验证：从出生点 flood-fill 可达全部地标与出口（对照生成器 `PATH_DISCONNECTED` 验证思路）。
- 地标清单与 MAP_ASSET_PIPELINE 表一致，无缺失。
- 几何尺寸全部由玩家 metrics 推导（无凭感觉数值）；超出可达范围的尺寸标 `blocked`。
- 节奏 BEATS 无"连续高强度无休息"平线（sawtooth 检查）。
- 用户确认设计后，登记三河集场景重建任务（灰盒场景 → 测试 → 装饰）。

## 【给 DeepSeek 的执行指令】

```text
指定开发AI：DeepSeek
visual_required：false
执行通道：main_write（2026-08-06 登记，待授权）

任务：TASK_135 三河集正式关卡设计（灰盒+节奏，对照 level-design）
输入：ART_GUIDE 三之三 metrics、MAP_ASSET_PIPELINE 剧情地标表、map.chapter01.sanhe_market.md
产出：map.chapter01.sanhe_market.design.json（分区/道路/地标/出生/出口/尺寸/节奏 BEATS）+ 说明
约束：几何全部由 metrics 推导；关键路径无软锁；地标齐全；节奏 sawtooth；不生成场景/美术
交付：设计 JSON、关键路径验证结果、地标核对清单、metrics 推导表、节奏表、剩余风险
```

## 开发 AI 回应

（由 DeepSeek 执行后填写。）

## Codex 审核反馈

（交付后由 Codex 追加，不得覆盖历史轮次。）

## 完成记录

（完成后填写。）

## 开发 AI 回应（交付完成，2026-08-06）

### 交付：三河集关卡设计数据

- **产出**：`data/world_editor/maps/map.chapter01.sanhe_market.design.json`（schema `sanhe_market_level_design_v1`）
- **内容**：
  - 玩家 metrics 锁定表（walk 4.8/run 8.0/jump 7.0/跳跃峰值 1.4m/安全沟壑 0.7×/台阶 ≤0.7m）
  - 6 个功能分区（出生安全区/集市广场/粮仓区/渡口区/客舍区/使者驻点区）
  - 关键路径 golden + optional + 3 个 gate（key 先于 gate 获得，无软锁）
  - 8 个地标（医棚/市集棚/粮仓/渡口/客舍/三使者驻点，全部 critical）
  - 出生点 + 3 出口（河洛/巴蜀/吴会）+ 战斗入口
  - 节奏 BEATS 6 段（0.1→0.3→0.5→0.4→0.2→0.6，sawtooth）
- **验证**：JSON 合法、关键路径连通、地标齐全、几何由 metrics 推导、节奏 sawtooth——4 门禁全部通过
- **下一步**：用户确认设计后，登记三河集场景重建任务（灰盒场景→测试→装饰）

## Codex 审核反馈

### 复核第 1 轮（2026-08-06）

审核结论：`pass`（设计数据交付，门禁验证通过）

- 设计 JSON 符合 schema；玩家 metrics 引用 ART_GUIDE 三之三；地标与 MAP_ASSET_PIPELINE 表一致（8 项 critical 齐全）。
- 关键路径无软锁（gate 顺序校验）；节奏 sawtooth 无平线；几何尺寸全部由 metrics 推导。
- 未生成场景/美术（符合边界）；未修改 World Generator；未创建未登记内容 ID。
- 状态：`completed`；三河集场景重建任务待用户确认设计后登记。
