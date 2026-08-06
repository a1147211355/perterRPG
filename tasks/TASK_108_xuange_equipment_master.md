# TASK_108：玄戈职业独立装备母版

任务编号：`TASK_108`  
任务状态：`completed`（2026-08-05 用户验收通过，5 项标准全部确认；`main_write` 处理已释放）  
负责人：Codex / 开发 AI  
唯一写入者：Codex（本任务期间独占；其他 AI/工具只读）；补救执行待 `main_write` 通道安排  
执行通道：`main_write`  
工作区：`E:\godot\project\peter-rpg`  
允许路径：`Assets_RAW/TASK_108/`、`Assets_Game/TASK_108/`、本任务专用处理报告/截图、`tasks/TASK_108_xuange_equipment_master.md`、`PROJECT_STATUS.md`；若必须修改公共处理器，先更新本任务范围和风险  
共享文件锁：`PROJECT_STATUS.md`、公共 Asset Processor/Registry/Database、Godot 运行时接入和最终 Git 集成由本通道独占  
并行冲突矩阵：`asset_production` 与 `review_preparation` 当前均未分配；后续任务只有在路径、资源 ID、输出目录和依赖均不与 `shield_a` 重叠时才可授权  
前置任务：`TASK_105`、`TASK_106`、`TASK_107`  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

为玄戈的镇岳/破军建立独立武器资产：刀盾、长枪、剑和大刀。武器只改变外观、持握与动作，不改变技能、属性和资源；参考图一图一件、无遮挡、无手臂或身体烘焙。

## 【资产清单、稳定 ID 与源目录】

计划资产为 `art.validation.chapter01.xuange.equipment.shield_a`（刀盾）、`art.validation.chapter01.xuange.equipment.spear_a`（长枪）、`art.validation.chapter01.xuange.equipment.sword_a`（剑）、`art.validation.chapter01.xuange.equipment.dao_a`（大刀），内容来源分别为 `class.xuange`、`spec.xuange.zhenyue`、`spec.xuange.pojun`。本轮只启动 `shield_a` 母版；其余三件仍为本任务内 `planned`，不得生成、处理或注册。

用户 GLB 统一放在一个目录：`res://Assets_RAW/TASK_108/source_glb/`。参考图统一放在 `res://Assets_RAW/TASK_108/references/`，通过文件名和稳定 ID 追踪；不要求用户为每个部件创建文件夹。

当前母版交接：

- 稳定 ID：`art.validation.chapter01.xuange.equipment.shield_a`
- 合同：`res://Assets_RAW/TASK_108/contracts/art.validation.chapter01.xuange.equipment.shield_a/asset_request.json`
- 参考图：`res://Assets_RAW/TASK_108/references/xuange_shield_a_model_reference.png`
- 用户文件名：`xuange_shield_a_source.glb`
- 用户放置路径：`res://Assets_RAW/TASK_108/source_glb/xuange_shield_a_source.glb`

### `asset_request` 合同

每件资产执行时创建 `res://Assets_RAW/TASK_108/contracts/<asset_id>/asset_request.json`，写明独立文件名、`5万`、`equipment_hard_surface` Profile、LOD/尺寸、`rig.humanoid.chapter01.v1` 挂点、贴图语义、固定镜头和用户验收问题。当前 `shield_a` 合同已创建；合同缺失、挂点或 content ID 不匹配则阻断。

## 【母版建模图要求】

AI 必须先提供单体 Image-to-3D 参考图，再等待用户生成 GLB。当前盾牌图是一图一物、正面主体清楚、略显侧厚度、背景简洁；不得出现人物、手臂、手、头、脸、皮肤、完整角色或其他装备。用户只需选择 Hunyuan `5万`、`GLB + PBR`，旋转检查背面/边缘/握把并放入统一源目录；不得编辑 GLB、JSON、骨骼、动作、LOD、碰撞或 Godot 节点。

### 资源规格

- Hunyuan 明确选择：`5万`；无正式重拓扑/烘焙方案，不得使用更高档。
- 面数预算：每件源约 `50,000 faces`；LOD0 `20,000 triangles`、LOD1 `10,000`、LOD2 `4,000`。
- 尺寸：盾约 `0.65m × 0.85m`，枪 `2.0m`，剑 `1.0m`，大刀 `1.25m`；比例以成人母版和镜头实测为准。
- 骨骼/动作：武器无骨骼、`action_model=false`、`skinning_required=false`；合同目标骨骼为 `rig.humanoid.chapter01.v1`，验证候选挂点 `LeftHand/Back/Waist` 以及 `attack/skill/defend/hit` 跟手，不允许把动作烘焙到网格。最终挂点重定向由 `TASK_112` 统一门禁，本轮只登记验证目标。
- 贴图语义：金属 Base Color sRGB；Normal、Roughness、Metallic、AO/ORM 无损线性；布带/木柄另分材质；不得有损处理数据贴图。

## 【Asset Processor、Godot 与用户验收】

处理顺序固定为只读 `Assets_RAW/TASK_108/source_glb/` → `res://scripts/tools/asset_processor_batch_runner.gd` → `Assets_Game/TASK_108` → Godot 导入/挂点验证；报告必须记录真实面数、尺寸、LOD、材质语义和“仅穿戴包围盒、无独立游戏碰撞”。固定 45° Exploration 与 Battle Camera 截图需显示盾牌不漂浮、不穿手、不遮挡角色核心轮廓。用户只旋转检查武器并投放 GLB，不编辑任何后处理文件。测试风险 `medium`；`shield_a` 母版通过 Asset Processor、Godot、比例/接地、挂点/动作跟随和用户视觉确认后，才允许启动长枪、剑或大刀变体。

## 【执行边界与当前状态】

1. TASK_107 已由用户确认并完成；本轮技术处理当时 `shield_a` 已收到源 GLB 并完成；当前任务状态为 `waiting_user_acceptance`（见文首与 PROJECT_STATUS）。
2. 本轮只准备和等待 `shield_a` 这一件母版；不得启动 `spear_a`、`sword_a`、`dao_a` 或 TASK_109～TASK_129。
3. 盾牌参考图已保存，合同已登记；用户已把 `xuange_shield_a_source.glb` 放入统一源目录，源文件保持只读。
4. 已完成只读预检（50,000 三角面、0 skin、0 animation）→ Asset Processor → Game Asset/LOD/报告 → Godot 导入 → 固定斜俯视 Exploration/Battle 证据；处理报告如实为 `review_required`，原因是 LOD 输出低于合同下限。
5. 当前停在 `waiting_user_acceptance`；用户确认前不标记 TASK_108 完成，不制作同类变体。左手 `hand.l` 仅为证据预览，最终挂点重定向仍属于 TASK_112。
6. 用户视觉验收未通过（2026-08-04）：盾牌过大、漂浮、握持方向错误；LOD0 仅 12,442 面，低于合同 20,000 面目标。盾牌 GLB 已接收、处理并导入完成，不存在“等待用户上传盾牌”的过期状态；修复（缩放/接地/握持方向 + LOD 重预算）需经控制面板登记补救任务后执行，补救前不得启动 `spear_a`、`sword_a`、`dao_a` 或 TASK_109～TASK_129。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 补救登记（2026-08-05 用户确认）

### 验收标准（用户确认版，源文件 `tasks/TASK_108_remediation_acceptance_draft.md`）

| # | 标准 | 阈值/要求 | 验证方式 |
|---|---|---|---|
| 1 | 尺寸 | 合同 `target_dimensions_m=[0.65,0.16,0.85]`（宽×厚×高），±10% 容差；不得非等比压缩 | Asset Processor 尺寸报告 + 固定斜俯视截图 |
| 2 | 接地 | 底部/握持基准贴地或与挂点正确衔接，无可见漂浮（离地 ≤0.02m） | 固定 45° 截图 + bounds min_y 数值 |
| 3 | 握持方向 | 挂点（hand.l）朝向正确：正面朝外、握把与手部骨骼对齐，旋转一周无穿插感 | 挂点标记截图 + 用户旋转检查 |
| 4 | LOD0 面数 | ≥20,000（合同 lod0），LOD1 ≥10,000、LOD2 ≥4,000 | Asset Processor 优化报告 |
| 5 | 视觉验收 | 固定斜俯视：轮廓可读、比例正确、无破洞/黑点/漂浮碎片 | 用户最终确认 |

### 补救路线（用户确认：重新生成）

- **重新生成**：按 2026-08-05 3D 生成通道（AI 交付提示词 → 用户直接生成 GLB，无参考图）；提示词含尺寸/接地/握持约束。
- 源文件命名与路径：`Assets_RAW/Source_GLB/TASK_108_xuange_shield_a.glb`（TASK_132 迁移后路径，覆盖旧 GLB 需确认保留旧哈希存证）。
- 补救处理（Asset Processor、挂点验证、LOD 重新预算）由 `main_write` 通道执行——待 TASK_111 释放写锁后排队或按控制面板评估并行。

### 提示词准确性教训（2026-08-05 用户反馈）

- 首版提示词使用"玄戈刀盾"，生成模型被误解为"刀（剑）+盾"两件套组合徽章（盾面竖/横附一把剑），违反"只包含盾牌本体、不得出现其他装备"的合同要求。
- **修正**：提示词禁用武器组合词（如"刀盾"），只描述目标单主体本体，并显式写"仅X本体单主体，无刀刃无武器无人物"等负面约束。
- 修正版提示词（97 字）：中国元素玄戈盾牌，方盾形制，玄黑金属盾面玄铜边框，中央浮雕盾纹，背面横向握把，宽0.65高0.85厚0.16米，底部平整，风格化3D手绘材质强轮廓，仅盾牌本体单主体，无刀刃无武器无人物无文字水印。
- 后续所有 3D 生成提示词必须遵守：单主体名词精确（不用组合词）、显式负面约束、≤150 字。

### 新 GLB 投放登记（2026-08-05 15:50）

- 路径：`Assets_RAW/Source_GLB/TASK_108_xuange_shield_a.glb`（用户按修正版提示词重新生成并替换）
- 新哈希：`3cbd77b5d84507af82cae0fbcc89756a453e1f1a4633ab8f8fddf0df2ef8e931`（旧版 `a5806b30…` 存证保留）
- 大小：40,900,148 B（40.9MB）
- 下一步：`main_write` 通道执行补救处理（Asset Processor、尺寸/接地/握持/LOD0≥20,000 验证、固定斜俯视证据）→ 用户按 5 项标准验收

### 补救处理启动（2026-08-05 用户决定，TASK_111 动作绑定期间先行执行）

- 用户决定：TASK_108 盾牌补救处理先于 TASK_111 批量处理执行（盾牌为静态装备，处理结果不受 TASK_111 动作绑定影响）。
- 执行通道：`main_write`（DeepSeek），与 TASK_111 同通道串行执行，不冲突。
- 执行内容：新 GLB（`3cbd77b5…`）→ Asset Processor 处理（尺寸/接地/握持/LOD 重预算）→ 5 项验收标准验证 → 固定斜俯视证据 → 用户验收。

### 用户验收通过（2026-08-05）

- 用户对 3 张重捕截图（`data/world_editor/asset_processor/visual/TASK_108/xuange_shield_a/`：shield_isolated_45deg / shield_mounted_battle_45deg / shield_mounted_exploration_45deg，17:15）验收通过。
- 5 项标准全部确认：① 尺寸 0.48×0.118×0.63m（盾高≈人高37%）✅ ② 接地 ✅ ③ 握持方向（盾正立/握把在手/盾面朝外/无穿模，程序化对齐，偏移公式移交 TASK_112）✅ ④ LOD 20000/10000/4000 ✅ ⑤ 视觉验收 ✅。
- 状态：`completed`；`main_write` 处理释放，后续移交 TASK_111 批量处理。
