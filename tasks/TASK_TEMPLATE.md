# TASK TEMPLATE

任务编号：

TASK_XXX


任务名称：




任务状态：`planned`

允许值仅限：`planned`、`in_progress`、`waiting_user_acceptance`、`completed`、`paused`、`cancelled`



负责人：

AI角色：

visual_required：`true` / `false`

指定开发AI：`gpt-5.6-luna` / `DeepSeek`

模型选择理由：

给开发AI的指令首行：`指定开发AI：gpt-5.6-luna` / `指定开发AI：DeepSeek`

唯一写入者：

执行通道：`main_write` / `asset_production` / `review_preparation`

工作区/Worktree：

允许路径：

源图片路径（如适用）：`Assets_RAW/Source_Images/<category>/TASK_###_<content_slug>.<ext>`（`<category>`：`character`/`env`，定稿后移入 `<category>_done/`）

源GLB路径（如适用）：`Assets_RAW/Source_GLB/<category>/TASK_###_<content_slug>.glb`（`character`/`ENV`）

加工副本路径（如适用）：`Assets_PROCESSING/GLB/TASK_###/<content_slug>/`

合同/manifest路径（如适用）：`data/asset_pipeline/`

源资产同basename与SHA-256登记：

共享文件锁：

并行冲突矩阵：列出其他活动任务、路径/资源 ID/输出目录/依赖是否重叠

三任务工作包 ID：

同包 `main_write` 任务：

同包 `asset_production` 任务：

同包 `review_preparation` 任务：

共同里程碑：

本通道完成后的候选补位任务：

若工作包少于三个活动任务，阻塞原因、解除条件与候选补位：

前置任务：

用户验收人：用户




创建时间：




---

# 一、任务目标


## 背景

说明为什么需要这个功能。



## 用户需求

描述玩家最终体验。

用非技术语言说明用户完成后在哪里点击、看到什么、能做什么。



## 功能目标

明确需要实现什么。



---

# 二、参与角色


本任务涉及：


## 游戏制作人

负责：

确认优先级。



## 游戏设计师

负责：

确认玩法。



## 系统架构师

负责：

设计技术方案。



## 程序开发工程师

负责：

实际实现。



## 美术资源开发师

负责：

资源需求。



## QA测试工程师

负责：

验收测试。



---

# 三、设计方案


## 功能描述



## 玩家体验



## 系统影响



---

# 四、技术方案


## 涉及模块


例如：


PlayerSystem

BattleSystem

InventorySystem



---

## 修改范围


允许修改：


scripts/
scenes/
assets/
data/


禁止修改：

- 与目标无关的系统
- 来源不明的用户或其他 AI 修改
- 未在本任务登记的目录


开始前工作区状态：

- 当前分支：
- 已有未提交修改：
- 与本任务重叠情况：



---

## 数据变化


新增：

修改：

删除：

---

## 角色 Image-to-3D 参考图门禁（适用角色/人形资产时）

- 单图主体：只能有一个角色，完整全身、无遮挡、头顶和脚底可见。
- 参考视角：`front`（严格正面、近似正交弱透视）；三分之四/侧面/背面只能作为补充图。
- 参考姿态：需要配置骨骼动作/动画的人物、人形 NPC、敌人和怪物必须使用 `t_pose`；只有无动作静态模型或明确登记的历史兼容例外才可使用 `light_a_pose`。必须在 `asset_request.json` 写入 `reference_pose`、`rig_rest_pose` 和 `action_model`。
- 双手/手指：空手、手掌和手指可见，不得抱臂、持物或交叉遮挡。
- 背景与比例：简洁背景、正常成人比例、脚底边界清楚；不得用宣传概念图替代建模图。
- 不满足正面或 A/T-Pose 门禁时，任务状态保持 `blocked/review_required`，不得进入 Image-to-3D 或同类变体制作。
- 比例门禁：分别记录身高、肩宽、整体包围盒宽度和深度；不得把肩宽直接当成完整模型宽度并进行非等比压缩。侧面过薄、肩臂被压窄或宽深比例异常时，任务保持 `review_required`。



---

# 五、指定开发 AI 指令

指令首行必须填写：

`指定开发AI：gpt-5.6-luna` 或 `指定开发AI：DeepSeek`


## 开发目标


明确告诉开发AI：

需要完成什么。



---

## 实现要求


步骤：


1.


2.


3.



---

## 开发限制


禁止：

- 重构无关代码
- 删除已有功能
- 修改其他系统
- 未经更新 TASK 擅自扩大修改范围
- 与另一个开发 AI 同时写入同一工作区
- 未登记执行通道、允许路径和共享文件锁就开始并行
- `asset_production` 修改公共代码、共享数据库、运行时场景或 `PROJECT_STATUS.md`
- `review_preparation` 在同一工作区写文件
- 自动开始下一任务



---

# 六、验收标准

## 测试范围与预算

测试风险等级：`low` / `medium` / `high`

直接影响范围：

计划复用的已有测试：

最小测试清单：

默认预算：

- `low`：人工复核或 1 个直接检查。
- `medium`：1～3 项最相关自动检查；涉及画面时增加实际入口和最少关键截图。
- `high`：受影响模块的集成/回归检查；是否扩大为完整回归必须单独说明。

是否触发完整回归：否 / 是

触发理由：

是否新增永久测试：否 / 是

如果新增，说明现有测试为什么不够、该测试今后保护什么合同：

禁止为了增加测试数量而重复验证同一结论；已有测试足够时必须复用，不得新建同类测试。


功能完成必须满足：


## 功能测试


例如：

玩家可以移动。



## 视觉测试


涉及画面或操作时必须提供：

- 可直接打开/运行的验证入口
- 关键截图或前后对比
- 需要用户确认的 1～3 个问题

后台/headless 测试不能替代视觉验收。



## 数据测试


例如：

存档正常。


## 用户验收

用户操作步骤：

预期看到的结果：

需要用户确认：

验收前任务状态必须为 `waiting_user_acceptance`。


## 恢复点

安全 checkpoint/备份：

恢复方法：

禁止使用破坏性整库回滚。



---

# 七、测试记录


测试人员：




测试结果：


实际运行的最小测试：


未运行的全量测试及原因：


未覆盖风险与扩大测试的触发条件：




发现问题：



---

# 八、Codex 审核反馈

> 每轮审核只追加、不覆盖。开发 AI 交付后停止修改本TASK；Codex写完反馈再交还执行权。

## 审核第 N 轮

审核日期：

审核人：Codex

审核结论：`pass` / `needs_changes`

visual_required：`true` / `false`

指定开发AI：`gpt-5.6-luna` / `DeepSeek`

### 已通过项

-

### 问题与证据

1. 优先级：`P0` / `P1` / `P2`
   - 问题：
   - 证据文件/行号/报告字段/截图：

### 给指定开发 AI 的返修指令

首行：`指定开发AI：gpt-5.6-luna` / `指定开发AI：DeepSeek`

目标：

允许修改：

禁止修改：

步骤：

最小测试：

验收标准：

再次交付必须包含：

未覆盖风险：

### 开发 AI 回应

- 已修复：
- 未修复及原因：
- 修改文件：
- 测试与证据：



---

# 九、完成记录


完成时间：


修改文件：


最终结果：


用户确认时间：


交付报告必须包含：

1. 解决了什么。
2. 用户如何使用。
3. 修改/新增/删除文件摘要。
4. 测试结果。
5. 截图或运行入口。
6. 已知问题。
7. 恢复点。
8. 最多三个用户确认问题。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
