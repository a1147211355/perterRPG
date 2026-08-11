# TASK_110：人形骨骼与基础动作母版

任务编号：`TASK_110`  
任务状态：`completed`（2026-08-05 用户视觉验收通过；`main_write` 已释放）  
负责人：执行时指定 OpenCode / 开发 AI  
visual_required：`true`  
指定开发AI：`gpt-5.6-luna`（推理强度 `max`；恢复执行由 DeepSeek 在用户授权下代执行，视觉判读使用项目视觉 skill）  
模型选择理由：本任务同时涉及骨骼动作实现、固定斜俯视截图、接地、动作轮廓与挂点视觉判断；按2026-08-05视觉路由规则由Luna负责本轮返修和视觉证据。  
唯一写入者：`gpt-5.6-luna`（sole public writer，2026-08-05 用户授权恢复后生效；任务已完成，写锁已释放）  
执行通道：`main_write`（已交回 TASK_110；完成后移交 TASK_132）  
前置任务：`TASK_105`、`TASK_106`；新增恢复依赖：`TASK_131`（已完成，派生库已入公共合同保护）  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

统一玩家、NPC、敌人和 Boss 的人形骨骼接口，避免不同来源动作无法重定向。只做一个空手身体/骨骼母版和最小动作闭环，不批量绑定历史动作源。

## 【输入路线（2026-08-04 用户确认）】

复用已验收的 TASK_107 玩家母版源 `res://Assets_RAW/TASK_107/art.validation.chapter01.fixed_outfit_player_a/fixed_outfit_player_a_source.glb`（T-Pose、空手、49,976 面 ≈ 5 万预算、21 动画、action_resolution 完整）作为骨骼与动作基座：

- 不重新生成模型、不复制 33MB 源文件；TASK_110 只读目录放置合同、规格与引用说明，`source_glb_path` 直接引用 TASK_107 只读源。
- 产出 `rig.humanoid.chapter01.v1` 骨骼合同（骨骼/权重/根节点/脚底/武器挂点规格）与 `art.validation.chapter01.humanoid_action_base` 动作基库资产（动作索引 + 验证场景 + 固定斜俯视证据）。
- 新增合同 schema `mmorpg_asset_request_skeleton_action_base_v1`（允许挂点声明与跨任务源引用，与 TASK_106/107 的硬编码 schema 分离）。

## 【资产清单、稳定 ID 与源目录】

| 稳定 ID | 内容来源 | 资产清单 | 源目录 |
|---|---|---|---|
| `rig.humanoid.chapter01.v1` | `character.player_avatar` | 人形骨骼、权重、根节点、脚底标记、武器挂点 | `res://Assets_RAW/TASK_110/rig.humanoid.chapter01.v1/`（规格登记，引用 TASK_107 源） |
| `art.validation.chapter01.humanoid_action_base` | `character.player_avatar` | idle/walk/run/attack/skill/hit/down | `res://Assets_RAW/TASK_110/art.validation.chapter01.humanoid_action_base/`（规格登记，引用 TASK_107 源） |

### `asset_request` 合同与规格

合同：`res://Assets_RAW/TASK_110/contracts/<asset_id>/asset_request.json`；schema `mmorpg_asset_request_skeleton_action_base_v1`。字段含稳定 ID、源 GLB（跨任务引用 TASK_107 只读源）、`5万`、`character_humanoid`、LOD、`1.70m`、骨骼/动作清单、贴图语义、镜头和验收问题。源约 `50,000 faces`，LOD0 `35,000`、LOD1 `18,000`、LOD2 `7,000`；骨骼根为 `Root/Hips`，动作名固定为 `idle/walk/run/attack/skill/hit/down`（源解析到 `idle_Slot/walk_Slot/run_Slot/attack_Slot/cast_Slot/hit_Slot/death_Slot`），可选 `defend/jump/escape`；武器挂点候选 `LeftHand`（主）、`Back`/`Waist`（备选）；贴图遵守 Base Color sRGB、数据贴图无损线性、Normal 无损法线语义。

## 【Asset Processor、Godot 与执行指令】

- 动作/GLB 来源为 TASK_107 只读源（不复制、不修改）；运行 `res://scripts/tools/asset_processor_batch_runner.gd` 输出 `Assets_Game/TASK_110` 的模型、动作索引、LOD、碰撞和报告；骨骼、权重、根运动、脚底偏移和挂点不得被静默删除。
- 动作索引：从源 GLB 提取骨骼节点清单（Root/Hips、挂点 LeftHand/Back/Waist）、21 动画清单、7 动作 action_resolution 与时长，写入 `Assets_Game/TASK_110/<asset>/action_index.json`。
- Godot 加载独立验证场景，并记录缺失动作而非猜测绑定。

## 【固定斜俯视证据与用户验收】

提交 Exploration 的 idle/walk/run 接地截图、Battle 的 attack/skill/hit/down 播放截图和骨骼挂点标记。用户只投放模型/动作并做旋转检查，不编辑动作、骨骼、JSON、碰撞、LOD 或节点。验收：动作可播放、脚不滑地、根节点稳定、武器挂点明确、镜头下轮廓可读；通过后才能开始 TASK_111。风险 `high`（公共骨骼合同），复用既有动作扫描，不自动扩大全项目回归。

## 允许路径

- `Assets_RAW/TASK_110/`（合同与只读规格登记）
- `Assets_Game/TASK_110/`（处理输出）
- `addons/mmorpg_world_editor/asset_processor/asset_request_contract.gd`（新增 schema 校验）
- `scripts/tools/`（动作/骨骼索引辅助脚本，仅新增只读检查脚本）
- `scripts/tests/`（验证与证据捕获脚本）
- `data/world_editor/asset_processor/`（门禁报告）
- `tasks/TASK_110_*.md`、`PROJECT_STATUS.md`

## 禁止

- 修改 TASK_107/106/108 合同、源与正式输出
- 复制或改动 TASK_107 源 GLB
- 重建既有 Asset Processor 管线（TASK_130 成果直接复用）

# 七、测试记录

（2026-08-05 开发 AI 交付记录：验证闭环已全部完成，failures=0；本区与八区 Codex 审核反馈并存，审核反馈优先。）

### 恢复执行复跑记录（2026-08-05，接入 TASK_131 派生库后）

- 命令：`E:/godot/Godot_v4.7.1-stable_win64.exe --path . --script res://scripts/tests/task_110_action_validation_capture.gd`（真实渲染器；--headless 下 dummy renderer 的 `get_image()` 为空，无法产出截图）。
- 退出：`TASK_110_VALIDATION status=passed failures=0 actions=7 derived_root_drift=0.000 derived_inter_offset=0.000`，退出码 0。
- `action_validation.json`（`data/world_editor/asset_processor/TASK_110/`）：failures=[]；派生片段根位移 0.0000m ≤ 0.05m；动作间派生根基准差 0.0000m；raw 源根运动 0.2168m 上下文记录；foot.l/foot.r 接地（min_y 0.007/0.000，含 `float_check_m`）；姿态恢复 4/4 recovers；挂点 hand.l 0.686m/hand.r 0.970m/spine_02.x 0.151m 全部 follows；down 终态 min_bone_world_y 0.662m（悬浮，见风险）。
- 截图 8 张（`data/world_editor/asset_processor/visual/TASK_110/`，1280×720 非空），视觉 skill（qwen3.8-max）逐张判读：exploration idle/walk/run 完整入画、脚底接触（接触圆盘+阴影）、构图居中、姿态可读；battle attack（相机收紧后）/skill/hit 完整入画、轮廓可读、构图集中；battle_down 完整入画但终态悬浮约 0.66m（阴影与身体分离）；mount_points 红/绿标记位于手部、蓝色背部标记被躯干遮挡。
- TASK_131 合同测试在 action_index 更新后复跑通过（canonical digest `e2d2ff00…` 不变）。

## 合同校验（新增 schema `mmorpg_asset_request_skeleton_action_base_v1`）

- 两个合同（`rig.humanoid.chapter01.v1`、`art.validation.chapter01.humanoid_action_base`）均 `valid`（`scripts/tests/task_110_contract_test.gd`）。
- Validator 读取源 GLB 的 skin joints（68 关节）验证：`canonical_bone_aliases` 每个 target（root.x、hand.l、hand.r、spine_02.x、spine_01.x、head.x、neck.x）均为真实关节；`game_mount_points` 的 bone 均为真实关节且挂载方式为 `BoneAttachment3D`；字段非空不等于验证通过。
- 负面测试：虚构 alias（Hips→Hips，源中不存在）被拒绝。

## 资产处理（一次处理，两登记共享同一份输出）

- `asset_processor_batch_runner.gd` 单次门禁输出 `Assets_Game\character\fixed_outfit_player_a_source/`（3 档 GLB + 碰撞 + `optimization_report.json` + `action_index.json`），1 次后端调用，状态 `review_required`（蒙皮保留几何，如实记录）。
- 输出与 TASK_107 正式资产字节级一致（TASK_130 验证的同一处理路径）。

## 动作/骨骼索引（`action_index.json`）

- 68 关节、21 动画、7 动作全部解析；`*_Slot` 记录为 static reference（源单帧参考），`*_remap_Slot 1` 记录为真实动作 clip（证据式选择，非猜测）。

## Godot 动作验证（`data/world_editor/asset_processor/TASK_110/action_validation.json`，最新轮 failures=0）

| 验收项 | 结果 |
|---|---|
| 7 动作可播放 | 7/7 `playable`（播放 remap 真实 clip，姿态变化 0.01–0.69m） |
| 根节点稳定性（root 锁定/in-place 归一化后） | 全部 `stable`，`max_normalized_root_displacement_m=0.0`（阈值 0.05m） |
| 根节点原始数据（如实记录） | Mixamo 固有根运动：attack 0.214m、skill 0.217m、hit 0.195m、run 0.127m、walk 0.076m、idle 0.013m |
| 脚部接地 | `grounded`（foot.l/foot.r） |
| 动作切换后姿态恢复 | 4/4 `recovers`（平均骨骼误差 0.0m） |
| 挂点跟随 | hand.l 0.304m、hand.r 0.229m、spine_02.x 0.087m，全部 `follows` |
| 截图 | 8 张（Exploration idle/walk/run + Battle attack/skill/hit/down + 挂点标记），`data/world_editor/asset_processor/visual/TASK_110/` |

## 引擎级限制（如实记录，已纳入审核轮 2 的 TASK_131 架构决定）

- Godot 4.7.1 导入 Mixamo GLB 时，`*_Slot` 动画（含 `arp_remap: true` extras 标记的原版 clip）被压成单帧（每轨道 1 key）；`*_remap_Slot 1` 导入正常。对照实验确认与动画数据、文件结构（去共享 accessor）、导入参数（optimizer/remove_immutable/fps）均无关；Blender 生成的最小动画 GLB 导入正常。属引擎导入行为，建议独立跟踪（引擎升级验证或导入预处理）。
- Godot 播放验证使用 `*_remap_Slot 1` 真实 clip（同动作内容的重映射版，索引证据式选择）；`*_Slot` 的 GLB 层数据完整性由 Python 采样验证（73/251/36 等帧数与通道数完整）。
- 根运动：Mixamo 动画含烘焙根运动（raw 位移如实记录），运行时原地归一化（root 锁定）由 TASK_131 交付（DeepSeek），本任务验证脚本保留内存内归一化验证（`root_normalization` 记录在验证报告）。

## 数据测试

- TASK_107 源与正式输出未被修改（只读引用）；`Assets_Game/TASK_110/` 为新输出；测试探测文件已清理。

# 八、Codex 审核反馈

## 审核第 1 轮（2026-08-05）

审核人：Codex  
审核结论：`needs_changes`  
任务状态：继续保持 `in_progress`  
visual_required：`true`  
指定开发AI：`gpt-5.6-luna`（推理强度 `max`）

### 已通过项

- 两份 TASK_110 合同可以通过现有合同校验；伪造骨骼别名的负例能够被拒绝。
- 处理输出已生成；动作索引登记68根真实骨骼、21个动画和 `idle/walk/run/attack/skill/hit/down` 七个必需动作。
- `data/world_editor/asset_processor/TASK_110/action_validation.json` 已生成；七个动作均记录为 `playable`，姿态恢复记录为 `recovers`。
- `hand.l`、`hand.r`、`spine_02.x` 挂点均记录为 `follows`；八张固定斜俯视证据文件已经生成。
- TASK_107只读源未被要求重新生成；蒙皮几何保留与LOD未降面风险已如实记录为 `review_required`，本轮不扩大为角色重拓扑任务。

### 问题与证据

1. `P1` 根节点稳定门禁失败。
   - `action_validation.json` 的 `failures` 含 `root.x displaced 0.217 m during an action cycle (worst skill@55%)`。
   - `root_stability.max_root_displacement_m=0.2168`，超过合同阈值 `0.05m`；walk/run/attack/skill/hit均为 `drift_suspect`。
   - `max_inter_action_root_offset_m=0.7432`，若运行时直接切换动作还会产生明显位置跳变风险。
2. `P1` 当前截图不能证明接地和战斗可读性。
   - 八张截图均没有地面或脚底接触参照；`exploration_run_45deg.png`、战斗攻击/技能/受击/倒地画面呈明显悬空观感。
   - `battle_down_45deg.png` 捕获的是空中翻倒中间帧，不是倒地后的最终贴地状态。
   - `exploration_walk_45deg.png` 人物靠近画面边缘且构图裁切感明显；部分战斗截图空白区域过大，角色轮廓不够集中。
3. `P2` 处理门禁仍为 `review_required`。
   - LOD0/1/2均保留约49,976面，没有达到35k/18k/7k预算；本轮允许作为已知蒙皮安全风险保留，但任务文档和交付不得宣称性能LOD已经完成。

### 给 `gpt-5.6-luna` 开发 AI 的返修指令

```text
指定开发AI：gpt-5.6-luna
visual_required：true

目标：
在不修改TASK_107只读源、不启动TASK_111、不扩大到角色重拓扑的前提下，让TASK_110七动作基础库通过根节点稳定、接地和固定斜俯视视觉门禁。

允许修改：
- Assets_RAW/TASK_110/合同与任务专用规格
- Assets_Game/TASK_110/任务输出
- scripts/tests/task_110_action_validation_capture.gd
- TASK_110专用动作索引/归一化辅助脚本
- data/world_editor/asset_processor/TASK_110/及visual/TASK_110/
- 本TASK文档的“开发AI回应”、测试记录和交付记录

禁止修改：
- TASK_107/106/108的源、合同和正式输出
- 公共战斗玩法、TASK_111及后续任务
- 为通过测试而放宽0.05m阈值
- 把49,976面三档输出宣称为已完成性能LOD
- 修改或删除本轮Codex审核正文

步骤：
1. 保留原始动作来源和动作索引；为运行时验证建立in-place/根节点归一化方案，去除不需要的root.x水平漂移并统一动作切换的基准高度。不得只在报告中忽略位移。
2. 重新验证idle/walk/run/attack/skill/hit/down；每个动作周期root.x位移必须≤0.05m，动作间切换不得出现可见位置跳变。
3. 验证场景增加清晰地面和脚底接触参照；角色始终完整入画并保持固定对角线斜俯视构图。
4. 为不同动作选择能证明动作语义的关键帧：walk/run显示脚底关系；attack/skill/hit显示完整轮廓；down捕获最终倒地贴地状态而不是空中中间帧。
5. 保留挂点标记证据，确保标记仍跟随真实骨骼。
6. 重跑现有TASK_110合同测试和动作验证，不新增验证同一结论的重复测试。

最小测试：
- Godot 4.7.1解析并运行scripts/tests/task_110_contract_test.gd。
- 实际运行scripts/tests/task_110_action_validation_capture.gd，进程成功退出且action_validation.json的failures为空。
- 人工检查重新生成的八张截图；确认地面、接地、构图、动作语义和挂点标记。

验收标准：
- 七个动作均为playable。
- root_stability.max_root_displacement_m≤0.05。
- 动作切换无明显跳位；脚底接地可由数值和截图共同证明。
- down为最终贴地姿态；所有截图角色完整、构图集中、轮廓可读。
- LOD风险继续如实标记review_required。

再次交付必须包含：
- 逐项回应本轮三个问题。
- 修改文件清单。
- 实际运行命令和退出结果。
- 新action_validation.json摘要。
- 八张新截图路径。
- 未解决风险；不得自行标记completed或启动TASK_111。
```

### 开发 AI 回应

（由 `gpt-5.6-luna` 开发 AI 完成返修后逐项填写；不得修改以上Codex审核正文。）

## 审核第 2 轮（2026-08-05）

审核人：Codex  
审核结论：`needs_changes`  
任务状态：`paused`，等待非视觉子任务 `TASK_131` 通过  
visual_required：`true`  
恢复后指定开发AI：`gpt-5.6-luna`（推理强度 `max`）

### 本轮接受的证据

- 七个 canonical 动作均已解析到真实的 `*_remap_Slot 1` 片段并可播放；静态 `_Slot` 与真实动作片段的区别已有证据，不再要求重新猜测映射。
- 两脚接地数值、姿态恢复和 `hand.r`、`hand.l`、`spine_02.x` 三挂点跟随记录可以作为后续复验基线。
- 当前唯一硬性数据失败仍是根稳定：idle `0.013m` 通过；walk `0.078m`、run `0.122m`、hit `0.195m`、attack `0.216m`、skill `0.218m` 未通过；动作间根高度基准差约 `0.74m`。

### 架构决策

不接受“源动画只读，所以 TASK_110 范围内无法修复”作为豁免理由。只读约束禁止改写 TASK_107 源，但允许并且应当生成可追溯的运行时派生动画资源。因此作出以下决定：

1. 不修改 TASK_107 源 GLB，不要求用户重新生成动作。
2. 不放宽 `0.05m` 门限，不通过修改验证报告掩盖漂移。
3. 把纯数据/代码的原地化处理拆为 `TASK_131_humanoid_in_place_root_motion_normalization.md`，指定给 `DeepSeek`，由其暂时占用唯一 `main_write` 通道。
4. TASK_110 在 TASK_131 通过前暂停；Luna 不得与 TASK_131 同时修改公共文件或 TASK_110 输出。
5. TASK_131 通过后，TASK_110 恢复并由 Luna 接入派生动画库，重新完成地面参照、接地、动作轮廓、挂点和最终倒地姿态的固定斜俯视视觉证据。

### 给 `gpt-5.6-luna` 的恢复后指令

```text
指定开发AI：gpt-5.6-luna
visual_required：true

启动条件：
Codex已审核TASK_131通过，PROJECT_STATUS明确把main_write从TASK_131交回TASK_110。条件未满足前保持只读等待。

恢复后的目标：
让TASK_110验证场景加载TASK_131生成的运行时原地化派生动画库，重新捕获七动作和挂点证据；不得回写TASK_107源，也不得在TASK_110中重新实现第二套归一化算法。

步骤：
1. 按TASK_131清单接入派生AnimationLibrary，并保留canonical动作映射。
2. 重跑动作验证；action_validation.json的failures必须为空，max_root_displacement_m≤0.05，动作切换不得出现明显根跳变。
3. 验证场景加入清晰地面和脚底接触参照，角色完整入画、构图集中。
4. walk/run证明脚底关系；attack/skill/hit证明动作轮廓；down捕获最终贴地姿态而非空中帧。
5. 复验hand.r、hand.l、spine_02.x挂点仍跟随真实骨骼。
6. LOD未降面继续如实记录为review_required，不扩大到重拓扑。

再次交付：
逐项回应本轮决策，列出修改文件、实际命令与退出结果、最新验证摘要、八张新截图路径和剩余风险；不得自行标记completed或启动TASK_111。
```

### 开发 AI 回应（恢复执行交付，2026-08-05）

执行通道说明：本轮恢复由 DeepSeek 在用户显式授权下代执行；截图判读使用项目视觉 skill（通义千问 qwen3.8-max，符合 2026-08-05 视觉判读路由修订"任务登记须注明使用视觉 skill 判读"）。视觉合格性最终结论仍由用户与 gpt-5.6-luna / Codex 复核。

1. 接入派生 AnimationLibrary（保留 canonical 动作映射）：
   - `scripts/tests/task_110_action_validation_capture.gd` 改为加载 `res://Assets_Game\character\art.validation.chapter01.humanoid_action_base/task131_derived_actions.tres`（库名 `TASK131`，播放名 `TASK131/TASK131_<action>`）；删除脚本内自建并导出归一化片段的第二套实现及其对 `action_base_in_place_animation_library.tres` 的引用。
   - 并行原地化库 `action_base_in_place_animation_library.tres`（TASK_110 暂停期生成）已移入 `fixed_outfit_player_a_source/legacy_retired/`（2026-08-05 处置，未直接沿用）；`action_index.json` 的 `root_motion_normalization.runtime_library` 已改指向 TASK_131 派生库并登记处置说明。TASK_131 canonical 摘要门禁在索引变化后复跑仍通过（`canonical_digest=true`，无关 metadata 不产生假失败）。
2. 重跑动作验证：`action_validation.json` `failures=[]`；派生片段 `max_normalized_root_displacement_m=0.0000`（阈值 0.05m）；动作间派生根基准差 `max_inter_action_root_offset_m=0.0000m`；raw 源根运动 `0.2168m` 仅作上下文记录（walk 0.076/run 0.127/hit 0.195/attack 0.214/skill 0.217）。
3. 地面参照：验证场景加入 8×8m 深青地面（y=0）+ 定向光阴影 + 双脚接触圆盘标记；共享模型根地板偏移 `model_offset_y_m=-0.1224`（策略 `shared_model_root_floor_offset`，登记于报告 `grounding`）；角色完整入画、构图居中。
4. 关键帧：idle 0.05；walk/run 使用最小脚底离地关键帧（`_find_grounded_capture_fraction`，capture_frames 登记）；attack/skill 0.45、hit 0.5；down 终态帧 0.98（非空中中间帧）。
5. down 终态数值与判读：`min_bone_world_y_m=0.662`、foot.l 0.76m、foot.r 0.71m；视觉 skill 复核确认角色悬浮（阴影与身体明显分离）。**TASK_131 统一根基准策略未保留 down 的下降位移，终态离地约 0.66m**；该现象如实登记于 `down_final_pose_grounding` 与本文档，是否需要派生策略修订由用户 / gpt-5.6-luna / Codex 视觉复核决策，TASK_110 内不重写归一化算法。
6. 挂点复验（派生片段）：hand.l 0.686m、hand.r 0.970m、spine_02.x 0.151m 全部 `follows`；挂点标记图红（hand.l）/绿（hand.r）可见且位于手部骨骼，蓝（spine_02.x 背部）被躯干遮挡不可见（数值跟随证据有效）。
7. LOD：三档保留源几何（约 49,976 面），未降面，继续如实 `review_required`，未扩大重拓扑。
8. 修改文件：`scripts/tests/task_110_action_validation_capture.gd`（接入派生库+地面+相机收紧+标记放大）、`Assets_Game\character\fixed_outfit_player_a_source/action_index.json`（运行时库引用与并行库处置说明）、`Assets_Game\character\fixed_outfit_player_a_source/legacy_retired/`（并行库归档）、`data/world_editor/asset_processor/TASK_110/action_validation.json`（重写）、`data/world_editor/asset_processor/visual/TASK_110/`（8 张截图重捕）、本 TASK 文档记录区。未修改 TASK_107 源、未放宽 0.05m 门限、未启动 TASK_111。
9. 实际命令与退出：`E:/godot/Godot_v4.7.1-stable_win64.exe --path . --script res://scripts/tests/task_110_action_validation_capture.gd`（真实渲染器，非 --headless；--headless 下 dummy renderer 的 get_image() 为空）→ `TASK_110_VALIDATION status=passed failures=0 actions=7 derived_root_drift=0.000 derived_inter_offset=0.000`，退出码 0；8 张截图 1280×720 非空。视觉判读：8/8 通过（完整入画、接地或姿态可读、构图居中），其中 battle_attack 首轮判读"空白过大"经相机收紧（`(-2.2,2.95,2.2)→(-1.8,2.5,1.8)`）后复判通过。
10. 剩余风险：down 终态悬浮约 0.66m（第 5 点，需用户/Codex 决策）；mount 背部标记视觉遮挡（数值证据有效）；执行通道为 DeepSeek，视觉验收结论待用户与 gpt-5.6-luna / Codex 确认；不自行标记 completed。

# 九、完成记录

（2026-08-05 用户视觉验收通过，任务状态 `completed`；`main_write` 已释放，下一 `main_write` 为 TASK_132 阶段 B/C。）

### 用户验收记录（2026-08-05）

- 用户对 8 张固定斜俯视截图（Exploration idle/walk/run + Battle attack/skill/hit/down + 挂点标记）验收通过；接地、动作轮廓、构图与挂点证据确认有效。
- down 终态悬浮约 0.66m 作为**已知风险接受**（用户验收时确认不修订 TASK_131 派生策略）；交由后续动作表现层/动作库任务处理，TASK_110 不重写归一化算法。
- mount 蓝色背部标记视觉遮挡（spine_02.x 数值跟随 0.151m 有效）作为已知限制保留。
- LOD 三档保留源几何（约 49,976 面）`review_required` 如实保留，不扩大到重拓扑。
- TASK_110 完成后 TASK_111 前置条件满足（不得由本任务自动启动）；下一 `main_write` 为 TASK_132 阶段 B/C（迁移 + 1M 面 GLB 清理）。

### 恢复执行完成记录（2026-08-05 追加）

- TASK_131 通过并释放 `main_write` 后，TASK_110 恢复执行：加载 TASK_131 派生库（`task131_derived_actions.tres`）重跑验证并重捕 8 张固定斜俯视证据；并行原地化库已归档至 `legacy_retired/`；`action_index.json` 运行时库引用已更新。
- 数据门禁全部通过（派生根位移 0.0000m、切换差 0.0000m、failures=[]）；视觉 skill 判读 8/8 通过（构图/接地/轮廓），battle_attack 经相机收紧后复判通过。
- 未解决风险：down 终态悬浮约 0.66m（TASK_131 统一根基准策略的已知后果，需用户/Codex 决策是否修订派生策略；TASK_110 内不重写归一化）；mount 蓝色背部标记视觉遮挡；视觉验收最终结论待用户与 gpt-5.6-luna / Codex 确认。
- 执行通道：DeepSeek（用户授权代执行 + 视觉 skill 判读）；不自行标记 completed，不启动 TASK_111。

- 完成内容：
  1. 合同 schema `mmorpg_asset_request_skeleton_action_base_v1` + validator（读取源 GLB skin joints 验证 alias/挂点目标真实存在，字段非空不等于验证通过）。
  2. 两个合同（骨骼规范 + 动作基库）通过校验；canonical alias（Root→root.x、LeftHand→hand.l、RightHand→hand.r、Back→spine_02.x、Waist→spine_01.x 等）与游戏挂点（BoneAttachment3D 映射）登记；未虚构 Hips。
  3. 一次 Asset Processor 门禁输出 `Assets_Game/TASK_110/`；动作/骨骼索引 `action_index.json`。
  4. 验证脚本 `task_110_action_validation_capture.gd`：7 动作播放、root 稳定性（raw + in-place 归一化双指标）、脚部接地、姿态恢复、挂点跟随、固定斜俯视截图 8 张。
  5. 最终验证 failures=0（root 锁定后 max 位移 0.0m；raw 根运动如实记录）。
- 遗留问题：Godot 4.7.1 对 `*_Slot` 动画的单帧导入限制（引擎级，建议独立跟踪）；运行时原地归一化由 TASK_131 交付；LOD 保留几何 `review_required` 如实记录，未谎报为重拓扑完成。
- 下一步：TASK_131 通过 → 恢复 TASK_110（Luna）补充视觉证据 → 用户验收 → 才可启动 TASK_111。


## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
