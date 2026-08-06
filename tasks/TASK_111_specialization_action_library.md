# TASK_111：六专精战斗动作库

任务编号：`TASK_111`  
任务状态：`completed`（2026-08-05 用户视觉验收通过，8 项视觉问题接受为已知问题；`main_write` 已释放）  
负责人：执行时指定 OpenCode / 开发 AI  
visual_required：`true`（视觉验收）  
指定开发AI：`DeepSeek`（合同/处理/验证）+ `gpt-5.6-luna / max`（视觉验收）；3D 模型由用户按 AI 提示词直接生成  
唯一写入者：`DeepSeek`（sole public writer，2026-08-05 用户授权后生效；任务已完成，写锁已释放）  
前置任务：`TASK_105`、`TASK_106`、`TASK_110`  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

为 `spec.xuange.zhenyue`、`spec.xuange.pojun`、`spec.tianlu.wulei`、`spec.tianlu.xuanzhao`、`spec.lingqi.ciyou`、`spec.lingqi.zhenjie` 各建立一个动作母版，优先保证回合制读条、攻击意图和职业职责可读，不制作整套批量变体。

## 【资产清单、稳定 ID 与源目录】

稳定 ID：`art.validation.chapter01.action.zhenyue_a`、`...pojun_a`、`...wulei_a`、`...xuanzhao_a`、`...ciyou_a`、`...zhenjie_a`；内容 ID 使用现有六个专精单体文档。源目录统一为 `res://Assets_RAW/TASK_111/<asset_id>/`，动作 GLB/参考姿态/设置截图只读归档。

### `asset_request` 合同与资源规格

每个动作合同位于 `res://Assets_RAW/TASK_111/contracts/<asset_id>/asset_request.json`，必须写稳定 ID、`rig.humanoid.chapter01.v1`、源动作文件、`hunyuan_option=5万`、`character_action` Profile、LOD/角色尺寸、动作名、贴图语义、镜头和验收问题。Hunyuan 明确选择 `5万`（首轮普通角色/动作不升档）；源身体约 `50,000 faces`，LOD0 `35,000`、LOD1 `18,000`、LOD2 `7,000`。每个专精至少含 `idle/attack/skill/hit/down`，并按专精加入 `defend`、`cast`、`charge` 或 `heal`；同一动作不能混用另一专精语义。贴图遵守 sRGB Base Color、无损 Normal/Roughness/Metallic/AO/Mask。

## 【Asset Processor、Godot 与验收】

动作源先放 `Assets_RAW/TASK_111`，由 Asset Processor 输出 `Assets_Game/TASK_111` 的动作索引、LOD、碰撞与报告；未识别动作必须列为 `pending_review`，不得随机选取。固定对角线斜俯视 Exploration/Battle 镜头分别提交待机/移动与技能/受击/倒地关键帧，检查脚底、武器跟手、读条方向、遮挡和角色比例。用户只生成/选择、旋转检查并投放源文件，不编辑骨骼/动作/JSON/Godot 节点。风险 `high`；只有六专精母版用户确认后才可扩展同专精变体。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 3D 生成通道修订（2026-08-05 用户确认，最终版：直接文生3D + T-Pose 参考图辅助）

- **用户直接文生3D（无图生3D 参考图环节）**，但文生3D 对姿态约束弱（实测生成模型常非 T-Pose），须以 T-Pose 参考图辅助。
- AI 交付：① 可执行 3D 生成提示词（≤150 字，单主体名词精确禁组合词，含稳定 `asset_id`、模型规格/姿态/风格、面数档 `5万`、输出 `GLB + PBR`、文件名 `TASK_111_<content_slug>.glb`、投放目录 `Assets_RAW/Source_GLB/`）；② 用 `imagegen` skill 生成建模友好 T-Pose 参考图（标准 T-Pose、简洁无特效、无突兀饰牌、纯色背景）存入 `Assets_RAW/Source_Images/TASK_111_<slug>_tpose_reference.png`。
- 用户按"参考图 + 提示词"生成 GLB 放入 `Assets_RAW/Source_GLB/`，输出须核对 T-Pose，不符重新生成。
- 本合同与处理流程（Asset Processor、动作索引、LOD、Godot 验证、固定斜俯视证据）不变。

## 合同预登记（2026-08-05，GLB 生成期间并行准备）

- 6 份 `asset_request.json` 已预登记于 `data/asset_pipeline/contracts/TASK_111/<asset_id>/`（schema `mmorpg_asset_request_skeleton_action_base_v1`，状态 `planned`）：
  - `art.validation.chapter01.action.zhenyue_a`：idle/walk/run/attack/skill/hit/down + defend/charge（护阵坦克）
  - `art.validation.chapter01.action.pojun_a`：+ charge（近战压制）
  - `art.validation.chapter01.action.wulei_a`：+ cast（雷法爆发）
  - `art.validation.chapter01.action.xuanzhao_a`：+ cast（符诏窗口）
  - `art.validation.chapter01.action.ciyou_a`：+ heal/cast（契约救护）
  - `art.validation.chapter01.action.zhenjie_a`：+ defend（契约守护）
- 3D 生成通道字段：`reference_image_path=""`、`reference_image_status=no_reference_image_3d_prompt_channel_20260805`；`source_glb_path` 指向 `Assets_RAW/Source_GLB/TASK_111_<slug>_a.glb`。
- 合同校验：TASK_110 合同测试复跑 `failures=0`（模板同 schema）；GLB 到位后由 DeepSeek 走正式门禁。

## T-Pose 参考图存放登记（2026-08-05）

- 因文生3D 对姿态约束弱（生成模型多非 T-Pose），AI 用 imagegen 生成 6 张标准 T-Pose 参考图（WOW 风格模板，已确认）并归档 `Assets_RAW/Source_Images/`：
  - `TASK_111_zhenyue_a_tpose_reference.png`、`TASK_111_pojun_a_tpose_reference.png`、`TASK_111_wulei_a_tpose_reference.png`、`TASK_111_xuanzhao_a_tpose_reference.png`、`TASK_111_ciyou_a_tpose_reference.png`、`TASK_111_zhenjie_a_tpose_reference.png`
- 用途：生成模型时作为姿态/风格参考（参考图+提示词模式）或人工对照基准；文生3D 输出必须经 T-Pose 核对，不符则重新生成。
- 规则（用户确认）：图片产物统一存放 `Assets_RAW/Source_Images/`（canonical 命名 `TASK_###_<content_slug>_<suffix>.png`），后续任务沿用。

## 源 GLB 投放与动作边界调整（2026-08-05）

### 投放登记（6 个专精静态外观母版）

用户已生成并投放 6 个 GLB 至 `Assets_RAW/Source_GLB/`（2026-08-05 16:16-16:20，只读预检）：

| 模型 | 面数 | 骨骼 | 动画 | 判定 |
|---|---|---|---|---|
| TASK_111_zhenyue_a.glb | 49,990 | 0 | 0 | 静态外观母版 |
| TASK_111_pojun_a.glb | 49,984 | 0 | 0 | 静态外观母版 |
| TASK_111_wulei_a.glb | 49,984 | 0 | 0 | 静态外观母版 |
| TASK_111_xuanzhao_a.glb | 50,000 | 0 | 0 | 静态外观母版 |
| TASK_111_ciyou_a.glb | 50,230 | 0 | 0 | 静态外观母版 |
| TASK_111_zhenjie_a.glb | 49,998 | 0 | 0 | 静态外观母版 |

面数均 ≈50,000（符合 `5万` 档合同）✅；**无骨骼、无动画**（文生3D 输出为静态网格）。

### 动作边界调整（用户确认 2026-08-05）

- **源 GLB 为静态外观母版**：本任务不再要求用户交付带动作的 GLB（原合同"源动作文件"表述按本登记修订）。
- **动作由用户后续添加**（重定向绑定）：六专精动作（idle/attack/skill/hit/down + defend/cast/charge/heal）将在用户为模型绑定骨骼/动作后接入，衔接 TASK_112（`weapon_mount_and_action_retarget_gate`）动作重定向门禁。
- 本任务当前阶段：外观母版处理（Asset Processor 输出 LOD/碰撞/metadata、固定斜俯视外观证据）；动作验证阶段待骨骼/动作绑定后再执行。
- 合同 `actions` 字段保留（动作清单为最终目标），处理门禁在动作未就位时如实记录 `pending_review`，不虚构动作。

### 处理顺序调整（2026-08-05 用户决定）

- **Asset Processor 处理延后至动作绑定完成后统一执行**：用户将先为 6 个专精模型绑定骨骼/动作，再一次性跑处理（外观 LOD/碰撞/metadata + 动作索引/验证），避免静态外观处理后再因动作绑定二次重跑。
- 等待期间：源 GLB 保持只读投放状态；合同保持 `planned`；不启动 Asset Processor。
- TASK_108 盾牌为静态装备（挂点预览不依赖动作绑定），其补救处理可与 TASK_111 处理阶段一并执行或按控制面板单独安排。

### 带动作 GLB 投放登记（2026-08-05 17:21）

用户已完成 6 个专精模型的骨骼/动作绑定并更新投放（只读预检）：

| 模型 | 面数 | 骨骼 | 动画数 | 动作示例 |
|---|---|---|---|---|
| TASK_111_zhenyue_a.glb | 49,990 | 1 | 33 | attack/cast/charge_attack… |
| TASK_111_pojun_a.glb | 49,984 | 1 | 33 | 同上 |
| TASK_111_wulei_a.glb | 49,984 | 1 | 33 | 同上 |
| TASK_111_xuanzhao_a.glb | 50,000 | 1 | 65 | 同上（更多） |
| TASK_111_ciyou_a.glb | 50,230 | 1 | 65 | 同上（更多） |
| TASK_111_zhenjie_a.glb | 49,998 | 1 | 33 | 同上 |

面数 ≈50,000 ✅、骨骼 1 ✅、动画 33/65 个（含 attack/cast/charge_attack 等专精动作）✅。动作绑定完成，Asset Processor 处理可启动。

## 开发 AI 回应（2026-08-05 处理交付，待用户视觉验收）

- **合同与校验器**：6 份合同 `planned → in_progress`；`asset_request_contract.gd` skeleton_action 分支扩展接受 TASK_111（task_id ∈ {TASK_110, TASK_111}、TASK_111 asset_id 前缀 `art.validation.chapter01.action.`），TASK_110 行为不变（合同测试复跑通过）。
- **Asset Processor 批处理**：6 资产单次门禁/资产，输出 `Assets_Game/TASK_111/<asset_id>/`（game/lod1/lod2 GLB、backend 报告、metadata、optimization report、碰撞、wrapper）；LOD 预算 35000/18000/7000，蒙皮保留如实记录（49,984–50,230 面，`review_required`）。报告：`data/world_editor/asset_processor/TASK_111/batch_report.json`。
- **动作索引**（每资产 `action_index.json`）：canonical 映射按 TASK_110 先例（skill→cast_Slot、down→death_Slot、charge→charge_attack_Slot、defend/cast 按专精）；50/50 canonical 动作 resolved；**ciyou heal 无源动画列 `pending_review`**；未识别动作（escape/jump/heavy_attack/shield_*/shoot/charge_cast/rigAction_rig/mixamo.com.* 等）全部列出不猜测。
- **Godot 4.7.1 验证**：50/50 playable；根位移全 `0.0000m`（≤0.05m 门限通过，源 Mixamo 原地策略，无需 TASK_131 式派生）；接地/挂点如实记录（`action_verification.json`）；idle 各资产 min_bone_y 为 -0.106~-0.192m（待视觉确认）。
- **固定斜俯视截图 48 张**（6×8：Exploration idle/walk/run + Battle attack/skill/hit/down + mount_points；真实渲染器，headless dummy 无法截图）：`data/world_editor/asset_processor/visual/TASK_111/<asset_id>/`。
- **vision 判读（qwen3.8-max，24 张关键帧）**：16 通过；8 项问题——idle 姿态异常 5/6 资产（pojun 跪姿 idle、wulei/xuanzhao/ciyou/zhenjie 扭曲+穿模）、wulei down 法器穿模、xuanzhao down 裙摆悬浮感+衣袖穿模。与任务文档"文生3D 姿态约束弱"风险一致。
- **交付**：`delivery_report.json`（清单/命令/退出码/索引摘要/验证摘要/截图路径/风险）；**不宣称 completed、不启动 TASK_112**；待用户对 48 张截图视觉验收。

## 用户验收通过（2026-08-05）

- 用户对 48 张固定斜俯视截图验收通过；**8 项视觉问题全部接受为已知问题**：
  1. idle 姿态异常（5/6 资产：pojun 跪姿、wulei/xuanzhao/ciyou/zhenjie 扭曲）→ 接受，后续动作表现层处理
  2. down 穿模（wulei 黑环法器夹臂、xuanzhao 裙摆遮挡脚+袖扭曲）→ 接受
  3. ciyou `heal` 无源动画（`pending_review`）→ 接受，heal 绑定留待后续动作任务
  4. 32 个多余 raw Mixamo 动画（xuanzhao/ciyou）→ `pending_review` 保留
- 数据门禁：50/50 playable、根位移 0.0000m、canonical 映射 50 resolved / 1 pending_review。
- 状态：`completed`；`main_write` 释放；**TASK_112（武器挂点+动作重定向门禁）前置满足，可启动**。

## 人物参考图风格重制（2026-08-05 用户确认 WOW 风格化写实）

- **画风定稿**：WOW 风格化写实（Stylized Realism）——真实成人比例（约 7 头身）、手绘贴图质感（美术化笔触、明快饱和色彩）、清晰强轮廓；非夸张、非 Q 版、非照片写实。
- **T-Pose 硬性要求**：双臂水平与肩同高完全伸直、**掌心朝下五指并拢**（建模绑定骨骼必需）、双腿直立分开平稳接地。
- 10 张参考图已按此标准重制并归档 `Assets_RAW/Source_Images/`（6 专精 + 3 NPC + 黄巾步卒），vision 核验全部通过（掌心朝下/双臂水平/真实比例）。
- 旧 GLB（6 个 TASK_111，哈希已存证）与旧风格参考图已清理；TASK_111 旧处理输出 `Assets_Game/TASK_111/` 保留待新 GLB 处理覆盖。
- 后续所有人物参考图与 3D 生成提示词统一使用本模板（含"掌心朝下五指并拢"约束）。
