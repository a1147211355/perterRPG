# TASK_107：第一版固定服装玩家角色母版 A

任务编号：`TASK_107`  
任务状态：`completed`  
负责人：用户交接后的 OpenCode / 开发 AI  
唯一写入者：开发 AI（接收用户指令后独占；其他 AI/工具只读）  
前置任务：`TASK_105`、`TASK_106` 已通过用户视觉门禁  
用户验收人：用户  
创建时间：2026-08-03  
范围重设时间：2026-08-04

## 【需求分析】

第一版优先跑通探索、回合制战斗、任务、奖励和装备数值闭环，不承担模块化换装成本。人物使用一套完整固定服装模型；武器/法器在后续任务中作为独立资产挂接；胸甲、裤装、鞋靴、手套和饰品只改变数值，不改变人物外观。

此前 TASK_107 的 8 个独立服装/护甲部件路线停止。源 GLB、参考图、合同、上衣处理报告和截图全部保留为 `cancelled/archived` 历史资料，不删除、不继续验收、不进入运行时，也不阻塞本任务。

## 【当前唯一资产】

- 稳定 ID：`art.validation.chapter01.fixed_outfit_player_a`
- 内容 ID：`character.player_avatar`
- 合同：`res://Assets_RAW/TASK_107/contracts/art.validation.chapter01.fixed_outfit_player_a/asset_request.json`
- 参考图：`res://Assets_RAW/TASK_107/art.validation.chapter01.shared_armor_set_a/references/shared_armor_set_a_outfit_concept_reference.png`
- 新源目录：`res://Assets_RAW/TASK_107/art.validation.chapter01.fixed_outfit_player_a/`
- 用户源文件：`fixed_outfit_player_a_source.glb`
- Game Asset 输出：`res://Assets_Game\character\art.validation.chapter01.fixed_outfit_player_a/`

旧参考图现在正式改作完整固定服装人物的 Image-to-3D 输入。路径中的历史名称不改变其新合同语义；不得再次把它解释为需要拆分的护甲。

## 【用户需要提供的文件与交接方式】

AI 必须先提供并登记一张适合单体 Image-to-3D 的建模参考图，再请用户生成模型。本任务使用的参考图、合同和投放路径已经固定：

- 参考图：`res://Assets_RAW/TASK_107/art.validation.chapter01.shared_armor_set_a/references/shared_armor_set_a_outfit_concept_reference.png`
- 合同：`res://Assets_RAW/TASK_107/contracts/art.validation.chapter01.fixed_outfit_player_a/asset_request.json`
- 用户生成文件名：`fixed_outfit_player_a_source.glb`
- 用户放置目录：`res://Assets_RAW/TASK_107/art.validation.chapter01.fixed_outfit_player_a/`
- 在线生成选择：Hunyuan `5万` 面档、`GLB + PBR`

参考图必须是正面、完整无遮挡、正常成人比例、标准 T-Pose、双手空置、简洁背景的整装人物图；不得把三分之四宣传图当作唯一建模输入。用户只负责根据参考图生成/旋转检查并把未编辑的 GLB 放入指定源目录，不负责编辑 GLB、骨骼、动作、LOD、碰撞、JSON 或 Godot 节点。AI 负责只读预检、Asset Processor、Godot 导入、报告和截图。

## 【模型生成要求】

- Hunyuan 选择 `5万` 面档，输出 `GLB + PBR`。
- 完整成年人物，固定服装、固定鞋靴和固定肩饰可以与人物作为一个整装模型。
- 标准正面 T-Pose，完整无遮挡，双手和手指清楚，双脚自然分开并接地。
- 双手空置；不得内嵌剑、刀、枪、盾、法器或其他武器。
- 允许包含固定头部、脸、头发、皮肤和服装；不要求裸体、基础内衣版或服装拆件。
- 风格符合中国元素东方幻想、非 Q 版、固定斜俯视下轮廓清晰；布料、皮革、金属材质语义正确。
- 下载前旋转一周检查背面、脚底、手指、衣摆、黑点、破洞、漂浮碎片和异常融合；用户不编辑 GLB、骨骼、LOD、碰撞、JSON 或 Godot 节点。

## 【技术合同】

- `outfit_strategy=merged_fixed_outfit`
- `equipment_visual_policy=stats_only_except_weapon`
- `weapons_embedded=false`
- `action_model=true`
- `reference_pose=t_pose`
- `rig_rest_pose=t_pose`
- `target_skeleton_id=rig.humanoid.chapter01.v1`
- `height_m=1.70`，身高、肩宽和完整宽深分开检查，禁止非等比压扁。
- 源面数预算约 `50,000 faces`；角色安全 LOD 目标由合同读取。无法安全简化时保持 `review_required`，不得破坏轮廓、UV、材质或未来骨骼权重。
- 人物只有一个角色移动碰撞。固定服装不生成独立穿戴碰撞，也不建立服装槽、身体显隐或运行时换装节点。
- 若源 GLB 没有骨骼/动作，只完成模型、材质、尺寸和 Godot 导入门禁，并把骨骼/动作明确留给 `TASK_110`；不得伪报动作已经完成。

## 【执行步骤】

1. 读取本任务、新合同、`PROJECT_STATUS.md`、`docs/ART_GUIDE.md` 和 `docs/ART_RESOURCE_HANDOFF.md`。
2. 确认旧 8 部件合同全部为 `cancelled`，停止旧上衣的 `waiting_user_acceptance`，不得继续处理其他部件。
3. 文件到位后只处理这一件完整人物：只读预检 → Asset Processor → Game Asset/LOD/report → Godot 导入。
4. 提交固定斜俯视 Exploration/Battle 截图，检查人物比例、接地、材质、轮廓和是否空手。
5. 停在 `waiting_user_acceptance` 等待用户确认；不得启动 `TASK_108` 或任何服装变体。

## 【最小充分测试】

风险等级：`medium`。

- 检查所有 TASK_107 合同 JSON 可解析且只有新固定人物合同可执行。
- 运行一次新人物单资产 Asset Processor 门禁。
- 运行一次 Godot 导入/场景启动直接检查。
- 提交固定斜俯视截图供用户视觉验收。

不新增同类永久测试，不运行全项目完整回归。

## 【验收标准】

- 新人物是完整固定服装、空手、标准 T-Pose，不要求拆衣服。
- 模型比例、接地、正背面、手脚、衣摆和材质在 Godot 中正常。
- Asset Processor 与 Godot 导入报告真实记录 LOD、贴图、骨骼/动作是否存在和 `review_required` 风险。
- 旧 8 部件没有进入运行时，旧上衣不再等待用户验收。
- 第一版没有新增自由换装、身体显隐、多体型适配或非武器装备外观系统。
- 用户确认画面后才可将 TASK_107 标记为 `completed`。

## 【风险】

- Hunyuan 可能生成手指、衣摆、背面或材质异常，必须通过旋转检查和 Godot 截图发现。
- 完整整装模型不能自由换衣；这是第一版明确接受的范围，不是缺陷。
- 当前源已包含 1 个蒙皮和 21 个动作条目；这只证明本任务的动作存在性与别名映射，不提前启动或替代后续动作库任务 `TASK_110`～`TASK_112`。

## 【当前状态】

用户已将 `fixed_outfit_player_a_source.glb` 放入指定源目录。只读预检确认 1 个网格、49,976 三角面、1 个蒙皮、21 个动画条目；`idle/walk/run/attack/skill/hit/down` 已分别解析到 `idle_Slot/walk_Slot/run_Slot/attack_Slot/cast_Slot/hit_Slot/death_Slot`。源文件保持只读。

Asset Processor 已完成单资产处理并输出 LOD0/LOD1/LOD2、唯一角色胶囊碰撞和报告；由于骨骼动作安全优先，三档输出保留源几何，拓扑 LOD 状态如实为 `review_required`。Godot 4.7.1 已成功加载 Game Asset 场景并生成固定斜俯视 Exploration/Battle 证据图。用户已确认完整整装、T-Pose、空手、比例、接地、材质和背面质量，TASK_107 现标记为 `completed`。旧部件仍不得处理，后续任务必须重新登记唯一写入者和范围。

证据：

- 预检：`res://data/world_editor/asset_processor/TASK_107_fixed_outfit_preflight.json`
- Asset Processor 门禁：`res://data/world_editor/asset_processor/TASK_107_fixed_outfit_player_gate.json`
- Godot 导入：`res://data/world_editor/asset_processor/TASK_107_fixed_outfit_godot_import_check.json`
- 视觉报告：`res://data/world_editor/asset_processor/visual/TASK_107/fixed_outfit_player_a/visual_acceptance_report.json`

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
