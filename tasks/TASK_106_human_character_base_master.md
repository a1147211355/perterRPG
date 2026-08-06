# TASK_106：人类/玩家空手身体母版

任务编号：`TASK_106`  
任务状态：`completed`  
负责人：Codex（任务启动、合同门禁与用户交接）  
唯一写入者：Codex；其他 AI/工具只读  
前置任务：`TASK_105`；`TASK_070` 美术 validation 边界  
用户验收人：用户  
创建时间：2026-08-03
开始时间：2026-08-03

当前执行边界：已完成一个人类空手身体母版的合同、源文件预检、Asset Processor、Godot 导入和固定斜俯视门禁；不生成模型或动作，不制作种族/职业变体，不修改角色运行时系统。该母版在 TASK_107 中只作为服装试穿、比例、接地和动作检查的人体基准，禁止导出或焊接进任何装备 GLB；装备输出必须是纯服装网格。用户已明确授权继续 TASK_107，视为本任务视觉门禁通过；LOD 拓扑仍保留为独立 `review_required` 风险，不宣称性能 LOD 已完成。

## 【需求分析】

目标是为 `character.player_avatar` 建立可被三职业、三种族和 NPC 复用的人类成人身体母版。它是角色运行时人体与服装试穿的比例基准，不是装备导出容器。建模参考图必须为单体严格正面、完整无遮挡、正常成人比例、轻微 A-Pose（绑定优先时可明确使用 T-Pose）、简洁背景；三分之四只能作为补充图，武器、护甲和法器不得焊在身体图上。

## 【资产清单、稳定 ID 与源目录】

| 稳定 ID | 内容 ID | 资产清单 | 源目录 |
|---|---|---|---|
| `art.validation.chapter01.human_body_base` | `character.player_avatar` | 空手身体、头发/脸部基础、脚底基准 | `res://Assets_RAW/TASK_106/art.validation.chapter01.human_body_base/` |
| `art.validation.chapter01.human_body_base.reference_01` | `character.player_avatar` | 一图一资产参考图与设置截图 | `res://assets/source/characters/character.player_avatar/references/` |

### `asset_request` 合同

执行时创建 `res://Assets_RAW/TASK_106/contracts/art.validation.chapter01.human_body_base/asset_request.json`，必须写明上述 ID、源 GLB 文件名、只读源目录、Hunyuan 选项、`character_humanoid` Profile、LOD、`1.70m` 身高、`rig.humanoid.chapter01.v1`、动作清单、贴图语义、固定镜头和用户问题；合同缺失或 ID 不匹配则阻断。

### 资源规格

- Hunyuan 明确选择：`5万`；普通人物首轮禁止 `50万/100万/150万`。
- 面数预算：源约 `50,000 faces`；GameReady LOD0 `35,000 triangles`、LOD1 `18,000`、LOD2 `7,000`。
- 尺寸：成人身高 `1.70m ± 0.05m`，脚底 Y=0，肩宽约 `0.45m`，不得做 Q 版比例。
- 骨骼/动作：`rig.humanoid.chapter01.v1`；至少 `idle/walk/run/attack/hit`，`cast` 作为 `skill` 别名、`death`/`die` 作为 `down` 别名；挂点按用户确认从 TASK_106 取消，不进入当前门禁。
- 参考图门禁：`reference_view=front`、`reference_projection=orthographic_like_minimal_perspective`、`reference_pose=light_a_pose`；允许的替代姿态只有合同明确的 `t_pose`，三分之四单图不得通过。
- 贴图语义：Base Color sRGB；Normal 无损法线；Roughness/Metallic/AO/ORM 线性无损；Mask/Opacity 无损；2K 身体、1K 小配件，mipmap 与 VRAM Compressed 由 Godot 导入。

## 【Asset Processor、Godot 与 OpenCode 指令】

用户 GLB 只放入 `res://Assets_RAW/TASK_106/...`，执行 `res://scripts/tools/asset_processor_batch_runner.gd` 输出到 `res://Assets_Game/TASK_106/...`，生成 LOD、碰撞、骨骼/动作报告、metadata 和优化报告；不得直接复制到 `assets/3d/`。OpenCode 只接入一个母版，不制作变体，不改角色规则。对 TASK_107 而言，`art.validation.chapter01.human_body_base` 只读用于服装贴合/试穿和固定斜俯视证据，`export_body_mesh=false`，任何装备源 GLB 都不得包含人体、头部、手脚、脸部或皮肤网格。

## 【固定斜俯视证据与用户验收】

在 `fixed_45_degree_oblique` Exploration Camera 下提交正面、侧后方、脚底接地和 1.55m 比例参照截图；另用 Battle Camera 检查轮廓和遮挡。用户只需根据参考图生成/选择模型、旋转检查完整性并放入源目录，禁止用户编辑 GLB、JSON、碰撞、LOD、骨骼或节点。验收：比例成人、空手、无穿插、脚底接地、轮廓可读、导入动作无错；用户确认后才可制作同类种族/职业变体。

测试风险等级：`medium`；复用角色导入/动作扫描检查和最少 1 个 Godot 验证场景，不新增同类永久测试。恢复点为 `Assets_RAW/TASK_106` 只读源和独立 `Assets_Game/TASK_106` 输出；用户视觉门禁已通过，任务状态为 `completed`，LOD 拓扑风险另行保留。

## 执行记录（2026-08-03）

- 用户已验收 `TASK_105`，本任务按授权成为唯一 `waiting_user_acceptance` 任务；该门禁随后由用户明确授权继续 TASK_107 而通过。
- 已建立 `asset_request` 合同、只读源目录 README 和交接记录；旧测试人物图已移出项目。该人物母版只作为运行时人体与 TASK_107 服装试穿基准，不能作为独立护甲的 Image-to-3D 输入。
- 本轮没有批量生成或下载模型、动作、贴图或变体；按用户请求生成并保存了一张新的背景人物参考图，单体 GLB 已通过一次正式 Asset Processor 处理并写入独立的 `Assets_Game/TASK_106` 输出。
- 用户已替换 `human_body_base_source.glb`；预检确认源 `50,000` 三角面、68 根骨骼和 21 个动画条目，`idle/walk/run/attack/hit` 已存在，`cast` 解析为 `skill`、`death` 解析为 `down`；挂点按用户确认从 TASK_106 取消。预检记录见 `data/world_editor/asset_processor/task_106_human_body_master_inspection.json`。
- 2026-08-03 update: the `character_humanoid` profile and rig-safe document-preserving backend are registered. The formal Asset Processor gate ran once without errors; LOD0/LOD1/LOD2 preserve the 50,000-triangle skinned source and remain `review_required` for topology reduction. Godot imported the LOD scenes and fixed-oblique evidence was accepted by the user's explicit instruction to continue TASK_107. Mount points are cancelled for TASK_106 and no variants were started.

## Current authoritative gate

The latest status supersedes the earlier pre-backend notes above: contract validation passed, the single TASK_106 Asset Processor run completed without errors, Godot imported the generated LOD scenes, fixed-oblique Exploration/Battle evidence was captured and accepted by the user's explicit instruction to continue TASK_107, and the task status is now `completed`. LOD topology reduction is explicitly `review_required`, not completed; source GLB remains untouched, mount points remain cancelled for TASK_106, and no variants were started. This task started under the former light A-Pose rule; the new global T-Pose rule applies to new action-capable character and monster tasks and does not trigger a TASK_106 regeneration.

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
