# PROJECT STATUS

## Codex 审核反馈写回 TASK 规则（2026-08-05 用户确认）

- Codex 每轮审核后必须把完整反馈追加到当前 `tasks/TASK_*.md` 的“Codex 审核反馈”区；聊天和外部报告只作摘要，不能代替TASK内的返修指令。
- 开发 AI 交付后先停止修改当前TASK文档；Codex审核阶段只写TASK审核区，不修改实现文件。反馈完成后，执行权按控制面板交还指定开发AI。
- 审核不通过时原任务保持 `in_progress`，结论写 `needs_changes`；每轮必须保留问题证据、必改项、范围、步骤、最小测试、验收标准和再提交清单，旧轮次不得覆盖。
- 用户可以把当前TASK文档直接交给开发AI执行，不需要再从Codex聊天记录中整理反馈。

## 代码审阅与修复登记（2026-08-06）

- 对照 godot-gdscript / godot-nodes-scenes / performance-optimization skills 审阅项目代码，已修复：
  - `battle_3d_scene.gd:58` 3.x 遗留字符串 connect → Callable（4.x）
  - `mmorpg_world_editor_dock.gd` 6 处编辑器直接 `free()` → `queue_free()`（Godot 4 编辑器安全）
  - `mmorpg_world_editor_asset_import_headless_test.gd` 扫描路径更新（TASK_133 清理后 source_glb 已删 → game_ready_glb）
  - 7 个过期测试标记 `PAUSED`（引用 TASK_074 已删场景：battle_3d ×3、character_quest、inventory_quest、player_headless；保留恢复路径）
- 回归：战斗 4 项 + 专精数据 + world_editor pipeline/generator/asset_import 全部通过。
- 遗留：`mmorpg_world_editor_dock.gd` 巨型脚本 → **TASK_134** `completed`（2026-08-06）：抽出 10 个纯工具函数至 `mmorpg_world_editor_dock_utils.gd`（54 处调用改薄转发），dock 加 6 个分区注释；剩余 UI 耦合函数经评估保持单体（物理拆分收益/风险不划算）；回归全部通过、编辑器加载 0 错误。

## 开发方向/资源/世界编辑器审阅修复（2026-08-06，对照 procedural-gen + level-design）

- 审阅结论：生成器确定性（seeded RNG/可复现快照/连通验证/AI 白名单）✅ 符合标准；发现问题已修复：
  - `world_generator.gd`：建筑资产缺失时**显式失败**（`NO_BUILDING_ASSETS`），禁止静默用 Props 回退充当建筑（语义错误）
  - `ART_GUIDE.md` 新增「三之三、玩家移动 Metrics」：速度/跳跃/几何推导规则锁定表
  - `MAP_ASSET_PIPELINE.md` 新增「第一章剧情地标资产」：医棚/使者驻点/渡口/粮仓/祭坛构筑，`landmark=true` 标记
  - 连带：1 个测试标记 PAUSED（单建筑 fixture 茶馆被 TASK_133 清理）
- 遗留设计工作流（非文档可替代）：**TASK_135**（三河集正式关卡设计，`completed`，2026-08-06 交付 `map.chapter01.sanhe_market.design.json`，复核 pass）；**TASK_136**（三河集灰盒场景重建，`completed`，2026-08-06 交付 `map.chapter01.sanhe_market.greybox.tscn`——6 分区/8 地标/3 出口/出生/相机，未装饰，复核 pass）
- **TASK_137**（环境资产参考图包，`in_progress`，2026-08-06）：19 张参考图已生成归档 `Assets_RAW/Source_Images/env/`（建筑 4/植被 4/水体 3/桥梁 2/道具 9/灾年 3），衔接 TASK_095-104 环境路线；待用户转 3D 投放后 Asset Processor 处理
- 验证：world_editor 5 个插件测试全部通过。

## 世界生成器完善（2026-08-06，generator v0.6.0 → v0.7.0）

- **设计 JSON 驱动生成**：`world_generator.gd` 新增分发（`parameters.design` 内联字典或 `design_path`）→ 新文件 `generator/design_mode_generator.gd`（子类化复用全部 helper）消费 TASK_135 三河集设计（`map.chapter01.sanhe_market.design.json`）：分区布局（左下角→中心原点平移，position_m 缺失回退 3x2 网格）、critical_path.golden 连路网（road_graph 7 节点/6 边）、地标按 `asset_key_hints` 匹配资产（未命中生成橙色占位 + 警告，**零资产也出完整地图结构**，区别于通用模式建筑缺失显式失败）、建筑按 zone intensity 加权分配（沿路取样限定在道路∩分区矩形交集段内，min_gap 膨胀 clearance）、spawn/exit/zone 标记、`_slice_world` 打包 + validator 校验（散布类资产 registry 副本 allow_overlap 放宽）
- **Rocks/Effects 放置**：通用模式新增 `_place_rocks/_place_effects` + `rock_density`(0.15)/`effect_density`(0.1) 参数与 counts；修复 `_normalize_category` 显式 category 优先于路径推断（复数类别 `rocks/effects/trees/vegetation` 补全，修掉 Effects 资产被 lantern 路径关键词误判为 Props）；修复 `_place_props/_place_npcs/_place_effects` 偏移未计入锚点建筑膨胀 clearance 导致全部被拒的缺陷
- Dock：生成器分区新增「设计JSON」路径输入 + 「按设计生成」按钮；`_create_procedural_preview_wrapper` 扩展 zone/landmark/spawn/exit primitive 类型（半透明分区块/橙色地标/绿出生/蓝出口）
- 设计 JSON 增补：6 zone `position_m`（与 TASK_136 灰盒一致的 3x2 网格）、8 landmark `asset_key_hints`
- 测试：新增 `mmorpg_world_editor_design_mode_headless_test.gd`（四场景：真 JSON+合成资产 / 零资产容错 / 设计变体回退与引用校验 / 通用模式 rocks-effects），全绿；既有 generator/validation/pipeline 回归通过；vertical_slice 测试保持 PAUSED（茶馆 fixture 待重建）
- **ground snap 修复**：通用/设计模式 6 个放置函数此前丢弃 `snap_to_ground` 结果、y 写死 0.0（资产登记的 `ground_offset_m` 失效，有底座偏移的资产会陷地/悬空）；新增 `_snapped_y` helper，全部放置（建筑/树/岩石/道具/NPC/特效/设计模式地标）改用 snap 后的 y；测试新增场景 E + 场景 A ground offset 断言（建筑 0.35/0.4、树 0.25、岩石 0.4、道具 0.15、NPC 0.0 贴地），全绿

## 资产处理器自动 ground_offset（2026-08-07，processor v1.4.0 → v1.5.0）

- **ground_offset_m 自动推导**：从 GLB 几何 AABB 最低点计算贴地偏移，写入 asset_metadata.json，人工登记值仍优先（authored_fields 覆盖 + `ground_offset_source` 标签：auto_bounds_min / authored / default，重入处理不误标）
- 链路：`audit_asset_folder.py` 检查器补输出 `bounds_min_m/bounds_max_m`（此前只输出尺寸丢弃最低点）→ `asset_external_inspector.gd` 填真实 bounds（min 不再写死 0，size=max-min 语义保持）→ `asset_processor_pipeline.gd` `_auto_ground_offset`（放置轴：默认 Y-up 取 min[1]；`source_z_up_to_godot_y_up_node_rotation` 取 min[2]，与 runtime_bounds 交换同契约值；无效/退化 bounds 回退 0）
- 语义锁定：offset 为源米、**不随 standard_scale/contract_scale 缩放**（全库实例化不应用缩放）；`task_110` 已有 `-min_foot_y` 先例
- 测试：新增 `asset_processor_ground_offset_test.gd`（纯逻辑十用例：Y-up/Z-up 轴选择/人工覆盖/bounds 缺失非法/退化哨兵/重入稳定/合法零偏移/不随缩放），全绿；真实 GLB 端到端验证（人体模型 y_min≈0 → offset≈0）；design_mode/generator/smoke 回归通过
- 注意：`asset_processor_headless_test.gd` 为既有失败（task_076 `source_glb` 目录已被 TASK_133 清空，期望 22 模型得 0），与本次改动无关，待 fixture 恢复

## 资产初次处理体积正确化：世界空间 bounds（2026-08-07，processor v1.5.0 → v1.6.0）

- **根因**：外部 Python 检查器只聚合 POSITION accessor 局部空间 min/max，**未计 GLB node transform**。实测石拱桥单节点带 X 轴旋转（Z-up→Y-up），accessor 尺寸与 Godot 渲染尺寸不符；node scale（厘米建模）/translation 同样被忽略 → `dimensions_m`/`bounds.min` 失真 → 生成器 footprint/占地/ground_offset 错误
- **修复**：`audit_asset_folder.py` 新增 node 树遍历（scenes 根去重 + DFS 累积 `M=parent·local`，matrix 列主或 TRS 组合，四元数→3x3 旋转），对每个 mesh 节点的 POSITION accessor 8 角点做变换聚合 → **bounds_min_m/bounds_max_m 统一为世界空间**，与内置分析器（scene_analyzer）语义一致
- **实测纠正**：桥旋转 +90°（y'=-z），源 z∈[-0.361,-0.0003] → 世界 y∈[0.0003,0.361]，最低点 ≈0；上轮 Z-up 公式 `-min[2]`=0.36 **符号相反是错的**，世界空间公式 `-min[1]`≈0 正确
- **pipeline 简化**：删 AXIS 常量与 runtime_bounds y/z 交换块（世界尺寸已含旋转）；`_auto_ground_offset` 统一 `-bounds.min[1]`（世界 Y 即放置轴）；`axis_conversion` 仍透传 metadata 供审计
- **验证**：纯逻辑测试重构（世界空间语义 + 负 offset 用例 + 版本 1.6.0）全绿；真实石拱桥 E2E——3 个 LOD ground_offset ≈ 0（旧逻辑 0.36 错误值对比）、runtime_bounds==世界尺寸；人体模型（无变换）结果与旧逻辑一致无回归；smoke/design_mode/generator/asset_import 回归全过
- 注意：旧 scan 数据（局部空间 bounds）需重扫才生效；无契约资产的 `scale_suggestion` 放大（桥 1m→15m 报告值）为既有行为，正式资产走 contract target_dimensions_m 约束

## 生成器健壮性四项修复（2026-08-07）

1. **资产 status 门禁**：通用/设计模式默认只消费 `status == "confirmed"` 资产（`_usable_assets`），未验收资产排除并警告；`allow_validation_preview` 参数放行预览（与 vertical_slice 命名对齐）；设计模式地标 hints 匹配同样走门禁
2. **禁用无契约缩放**：processor 1.6.0 起 `scale_suggestion` 不再自动应用到 runtime_bounds（无契约资产尺寸保持源米），字段保留输出供审计；合同 `target_dimensions_m` 锁定仍生效——生成器 footprint 不再被类别高度建议放大
3. **类别规范化统一**：`world_generator._normalize_category` 改 static（category-first + 复数 + editor_category 兜底 + 路径推断），`dock_utils.normalize_category` 复用同一实现——修复 dock 原版 editor_category 优先导致 Rocks/Effects 资产分类丢失（registry 的 editor_category 仅粗粒度四类）的缺陷
4. **PAUSED 标记**：`asset_processor_headless_test.gd` 加 PAUSED 头注释（task_076 source_glb fixture 已被 TASK_133 清空，保留恢复路径）
- 测试：design_mode 新增场景 F（门禁过滤 + allow_validation_preview 放行）；合成资产统一加 `status: confirmed`；全量回归（ground_offset/smoke/generator/import/validation/metadata/design_mode）全绿；dock_utils 分类输出验证通过

## 生成链路打通（2026-08-07）

- **门禁连锁修复**：status 门禁引入后，dock 两个生成入口（规则/设计）默认资产库全为未验收 → 直接失败；改为传 `allow_validation_preview: true`（编辑器生成是预览/摆位流程），状态消息标注"预览模式，含未验收资产"
- **import 合并 processor metadata**：`asset_import_pipeline.scan` 构建记录时若同目录存在 `asset_metadata.json`（Assets_Game 扫描路径）→ 合并 `ground_offset_m`（写入 world_editor.placement，_normalize 保留）、`runtime_bounds_m`、`status`——dock 生成路径拿到 processor 的自动放置数据；旧 processor（1.4.0 前）产物无 ground_offset 字段回退 0，新版重跑后自动生效
- 验证：Assets_Game/TASK_094 扫描合并成功（status=review_required、runtime_bounds=[8,4,2.5] 从 metadata 来）；全量回归全绿

## 初始场景生成（2026-08-07，TASK_139 工具）

- **交付物**：`scenes/generated/initial/map.chapter01.sanhe_market.generated.tscn`（2247 节点）+ `map.chapter01.sanhe_market.world.json`（242 对象）
- **工具**：`scripts/tools/task139_initial_scene_builder.gd`——用世界生成器设计模式 + `Assets_Game/env/` 正式 GameReady 资产生成三河集初始场景（2026-08-07 已从 task_076 旧 19 验证资产切换为 17 个新正式资产）
- **尺寸标定**：builder 自动读取每个资产的 `asset_metadata.json`（源尺寸 dimensions_m × runtime_scale_xyz 放大倍率，生成器 footprint = 源尺寸 × standard_scale）；修复双倍缩放（误用真实米 runtime_bounds 再乘 scale 导致树 footprint 49m 全被拒）
- **产出**：5 道路 / 6 分区 / 8 地标（1 真：渡口 ferry_dock_htej 已从占位升级；7 占位：医棚·市集棚·粮仓·客舍·使者×3 等对应 GLB）/ 36 建筑 / 179 树 / 5 道具 / 1 出生 / 3 出口；headless 加载验证通过
- **修复**：headless 下 `PackedScene.pack` 只保存 owner 链节点——需显式递归设置 owner（task139 已处理，task136 灰盒如重跑需同样修复）
- 资产状态：17 个新 env GLB 已走 contract + processor 正式管线（`data/asset_pipeline/contracts/TASK_ENV/`，schema `mmorpg_asset_request_environment_v1`）输出 `Assets_Game/env/art.validation.environment.*/`（LOD/碰撞/tscn/metadata），Godot 导入 0 错误；碰撞 headless 下 bounds fallback（review_required），编辑器导入完成后重跑可精确化
- 剩余 7 个地标占位待对应 GLB（TASK_ENV 参考图转 3D 后自动升级）

## Dock 中面板 Tab 化（2026-08-07）

- **问题**：低分辨率屏幕下 Dock 中面板（WorldViewport）垂直堆叠大量功能且无法滚动——旧 `_organize_viewport_workflow_tabs` 用固定索引分组，生成器新增「设计JSON」行后索引偏移导致分组错乱（地形塞进 Chunk tab、规则集塞进植被 tab、部分控件留在原位垂直堆）
- **修复**：语义化分组——`_begin_section(tabs, name)` + `_current_section` 成员，`_build_viewport_panel` 改为 7 个 tab（场景编辑 / 地图保存 / 生成器 / 地形 / 规则集 / Chunk / 植被），每个 tab 包 ScrollContainer 垂直滚动；删除旧固定索引重组函数；对象列表恢复可见
- **验证**：编译 0 错误；编辑器冒烟 0 错误；结构验证 7 tab 内容分布正确；design_mode/generator 回归通过

## 生成链路修复（2026-08-07 续）

- **生成器资产标准缩放**：`_standard_scale_of` 三层回退（记录 `standard_scale` → 分析 `scale_suggestion` → **类别语义推断**：建筑目标 5m / 树 8m / 道具 2m / NPC 1.8m），6 个放置函数 + 地标统一应用——1m validation 资产放大到真实比例（建筑 0.49m → 10.2×）
- **注册容错**：registry 部分记录无效（尺寸缺失）时跳过坏记录 + 警告，不再整体失败（headless/编辑器均生效）
- **GLB uri 残留清理**：早期恢复流程残留的 sidecar uri 引用（`..._base_color.png` 外部引用）导致 Godot 加载失败、建筑显示占位立方体——embed 脚本升级：删除所有无 bufferView 的 uri image + textures 重映射；清理孤儿 sidecar png/.import/旧缓存
- **image name 清理**：GLB 内嵌 image 的嵌套 name（多次处理累积）导致 Godot 导入时 sidecar 提取名字冲突报错——全部置空（Godot 按索引命名提取，孤儿但无害）
- **dock 诊断增强**：生成消息显示「实例化 X，跳过 Y」+ 实例化失败输出具体路径警告
- 验证：编辑器导入连续两次 0 错误；design_mode/generator 回归通过

## 游戏开发 Skill 调用规则（2026-08-06 登记）

- 已安装游戏开发 skills（Godot 引擎 12 项、玩法/系统 14 项、图像/视觉 3 项），开发 AI 任务开始前按类型查 `AGENTS.md`「游戏开发 Skill 调用规则」表，命中则先加载对应 skill 再动手；同类 skill 不重复加载。
- Godot 核心：`godot-gdscript/3d-essentials/nodes-scenes/resources/physics/shaders/signals-groups/animation/audio/ui-control`；导出用 `godot-export`。
- 玩法系统：`rpg/game-ai/dialogue-systems/save-systems/game-ui-ux/camera-systems/input-systems/physics-tuning/level-design/procedural-gen/game-feel/audio-design/shader-programming/performance-optimization`。
- 图像视觉：`imagegen`（生成图片）/ `vision`（判读）/ `image-reader`（看图）。
- 禁止误用：`godot-csharp/multiplayer`（本项目不用）、`phaser/pixijs/threejs/unity/unreal` 系列（非本项目引擎）、`platformer/roguelike/tower-defense/card-game/fps-shooter/survival-crafting/visual-novel`（玩法不符）、安全渗透类（仅授权安全测试）。

## 开发 AI 视觉路由规则（2026-08-05 用户确认；2026-08-05 修订：DeepSeek 接入视觉 skill；2026-08-05 再修订：3D 生成 = 提示词 + T-Pose 参考图辅助）

- 3D 模型生成通道（2026-08-05 最终确认）：**用户直接文生3D（无图生3D 参考图环节），但文生3D 对姿态约束弱（实测生成模型常非 T-Pose），须以 T-Pose 参考图辅助**。开发 AI 交付：① 可执行 3D 生成提示词（≤150 字，单主体名词精确禁组合词，含稳定 `asset_id`、模型规格/姿态/风格、面数档如 `5万`、输出 `GLB + PBR`、文件名 `TASK_###_<content_slug>.glb`、投放目录 `Assets_RAW/Source_GLB/<category>/`）；② 用 `imagegen` skill 生成建模友好 T-Pose 参考图（标准 T-Pose、简洁无特效、无突兀饰牌、纯色背景）存入 `Assets_RAW/Source_Images/<category>/TASK_###_<slug>_tpose_reference.png`（`<category>` 为 `character`/`env`，定稿后移入 `<category>_done/`）。用户按"参考图 + 提示词"生成 GLB 并放入 `Assets_RAW/Source_GLB/<category>/`，输出须核对 T-Pose，不符重新生成。
- 图片生成能力（2026-08-05 已接入并实测通过）：`imagegen` skill 调用千问 AI 平台 token-plan 多模态生成端点（模型 `wan2.7-image-pro`，sk-sp key 与 vision 共用）。概念图、UI 视觉、VFX 贴图、海报等图片产物任务，开发 AI 可直接调用 `imagegen` skill 生成（实测出图 1.19MB、vision 复核内容正确）；仍可指定 `gpt-5.6-luna / max` 负责复杂视觉生成或提示词规划。
- 视觉判读类任务（截图判读、视觉QA、接地/构图/动作轮廓/挂点判断、场景镜头检查、视觉证据审查等只需“看图判断”的任务），DeepSeek 已接入视觉 skill（识图端点，通义千问 qwen3.8-max），可由 DeepSeek 执行；任务登记须注明使用视觉 skill 判读，视觉证据仍按项目证据规范提交。
- 纯代码、数据、架构、文档、后台工具、无界面测试、日志与性能数据分析等不依赖视觉判断的任务，统一指定给 `DeepSeek`，使用用户当前配置的 DeepSeek 开发模型。
- 混合需求必须拆成独立 TASK（3D 生成提示词交付 / 图片类生成 / 判读 / 纯非视觉）。每份任务、冲突矩阵、控制面板和交接指令都必须明确写 `visual_required`、生成通道与 `指定开发AI`；OpenCode/Qoder仅是执行界面名称，不能代替模型登记。
- 指定模型或生成通道不可用或无法验证时不得静默回退；对应任务保持 `planned` 或 `paused`，记录解除条件和补位候选。
- 本规则从2026-08-05起适用于新建任务和后续返修交接；已经开始的任务在下一次交接或恢复前补齐模型登记，不因本规则自动覆盖活动写入者的未完成文件。

## 滚动三任务制管理规则（2026-08-04 用户确认）

- 后续创建任何新的主任务时，必须同时创建或选定 `main_write`、`asset_production`、`review_preparation` 三个独立任务，登记共同里程碑、冲突矩阵、依赖、允许路径、启动条件和最终合入顺序。
- 三任务并行不改变“唯一公共写入者”：只有 `main_write` 可以修改公共代码、场景、数据库、`PROJECT_STATUS.md` 和最终运行时集成；`asset_production` 只写登记的独立资产目录；`review_preparation` 在当前工作区保持只读。
- 任一通道完成、暂停或进入等待后，Codex/技术负责人必须评估并登记补位任务。无法安全补位时，必须记录阻塞原因、解除条件和候选任务，禁止静默退回长期单任务模式，也禁止为凑数制造伪任务。
- `TASK_110`（本规则生效前启动的主任务）已由 `TASK_131` 派生库解决根运动依赖、于 2026-08-05 用户验收通过完成；当前 `main_write` 待交接给 `TASK_132` 阶段 B/C（历史记录，见下方 handoff）。其余通道仍须有真实独立产出和安全写入边界才能启动；本规则不授权制造伪任务，也不追溯授权 `TASK_111`～`TASK_129` 绕过前置条件。

## TASK_110 current handoff（2026-08-05，用户验收通过后更新）

### TASK_110 已完成（2026-08-05 用户视觉验收通过）

- 执行通道：DeepSeek 在用户显式授权下代执行（2026-08-05）；截图判读使用项目视觉 skill（qwen3.8-max），符合 2026-08-05 视觉判读路由修订；**用户已于 2026-08-05 验收通过**，`main_write` 已释放。完整交付见 `tasks/TASK_110_humanoid_skeleton_action_base.md` 开发 AI 回应、测试记录与用户验收记录。
- 数据门禁：`action_validation.json` failures=[]；派生片段根位移 `0.0000m ≤ 0.05m`；动作间派生根基准差 `0.0000m`；姿态恢复 4/4；挂点 hand.l 0.686m / hand.r 0.970m / spine_02.x 0.151m 全部 `follows`；LOD 三档保留源几何（约 49,976 面）继续如实 `review_required`。
- 视觉判读（qwen3.8-max）：8/8 截图通过（完整入画、接地或轮廓可读、构图居中）；battle_attack 首轮"空白过大"经相机收紧 `(-2.2,2.95,2.2)→(-1.8,2.5,1.8)` 后复判通过；mount 红/绿标记位于手部，蓝色背部标记被躯干遮挡（数值跟随证据有效）。
- 已登记风险（用户验收时接受）：down 终态悬浮约 0.66m（数值 `min_bone_world_y=0.662m` 与视觉复核一致）——TASK_131 统一根基准策略未保留 down 下降位移；**用户验收时确认不修订 TASK_131 派生策略**，交由后续动作表现层/动作库任务处理，TASK_110 内不重写归一化。
- 并行原地化库 `action_base_in_place_animation_library.tres` 已归档至 `fixed_outfit_player_a_source/legacy_retired/`；`action_index.json` 的 `root_motion_normalization.runtime_library` 已指向 TASK_131 派生库；TASK_131 canonical 门禁在索引变化后复跑仍通过（`canonical_digest=true`）。
- TASK_110 完成后 TASK_111 前置条件满足（不自动启动）；**下一 `main_write` 为 TASK_132 阶段 B/C**（统一源资产目录迁移 + 1M 面源 GLB 清理，dry-run 计划与用户决策已就绪）。

### TASK_110 已恢复（2026-08-05 用户授权）

- `main_write` 已交回 TASK_110：唯一写入者为指定开发 AI `gpt-5.6-luna / max`（visual_required=`true`）；加载 `Assets_Game\character\art.validation.chapter01.humanoid_action_base/task131_derived_actions.tres` 派生库，重捕有地面参照、down 贴地姿态与挂点跟随的固定斜俯视证据；处置 TASK_110 暂停期自行生成的并行原地化库 `action_base_in_place_animation_library.tres`（禁止直接沿用，由 TASK_110 恢复审核处置）。
- TASK_110 执行边界与恢复指令以 `tasks/TASK_110_humanoid_skeleton_action_base.md`“审核第 2 轮”为准：不修改 TASK_107 只读源、不放宽 0.05m 门限、不重新实现第二套归一化算法、不自行标记 completed、不启动 TASK_111。
- TASK_131 已完成（Codex 第 3 轮审核 `pass`）：独立哈希核验三个只读输入、独立复跑永久合同测试（`passed failures=0`、七动作根漂移与切换差均 `0.0000m`）、交付物存在性与防作弊核查全部通过。完整证据见 `tasks/TASK_131_humanoid_in_place_root_motion_normalization.md` “Codex 审核反馈第 3 轮”。
- 派生库 `Assets_Game\character\art.validation.chapter01.humanoid_action_base/task131_derived_actions.tres` 与永久合同测试进入公共合同保护。TASK_110 暂停期自行生成的并行原地化库禁止直接沿用，由 TASK_110 恢复审核处置。

### Controlled parallel lanes

| Execution lane | Current task | Actor and permission | Allowed scope | State |
|---|---|---|---|---|
| `main_write` | `TASK_112`武器挂点+动作重定向门禁（下一主写入任务） | 指定 `DeepSeek`（sole public writer，待启动授权）+ `gpt-5.6-luna / max`（视觉验收） | 武器挂点（hand.l/Back/Waist）验证与动作重定向门禁；接收 TASK_108 偏移公式与 TASK_111 六专精动作库 | `planned`（TASK_111 已完成并释放写锁；前置 TASK_108/109/110/111 全满足，待用户授权启动） |
| `asset_production` | unassigned | no active writer | 新源图片/GLB 按 TASK_132 新规则投放：`Assets_RAW/Source_Images/<category>/`（定稿移入 `<category>_done/`）、`Assets_RAW/Source_GLB/<category>/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`） | `idle`（目录迁移已完成，可恢复接收） |
| `review_preparation` | `TASK_132`阶段 A | 指定 `DeepSeek`（已完成） | 阶段 A 只读交付已并入 TASK_132 执行；dry-run 映射、8 项冲突、用户决策（① legacy 归档、⑦ PBR→Assets_PROCESSING、⑧ TASK_131 路径更新、`_material_*` 命名）全部执行 | `completed`（并入 TASK_132，2026-08-05 复核 `pass`） |

- `TASK_111` 状态 `completed`（2026-08-05 用户视觉验收通过，8 项视觉问题接受为已知问题；`main_write` 已释放）：6 份合同 `planned→in_progress`；Asset Processor 批处理完成（输出 `Assets_Game/TASK_111/<asset_id>/`，LOD 预算 35000/18000/7000，蒙皮保留如实记录）；动作索引 50/50 canonical resolved、ciyou heal 无源动画列 `pending_review`；Godot 验证 50/50 playable、根位移全 `0.0000m`（≤0.05m 门限）；48 张截图经 vision 判读 16/24 通过、8 项问题全部由用户接受（idle 姿态异常 5/6、wulei/xuanzhao down 穿模、ciyou heal 缺失、32 个多余 raw Mixamo 动画）。完整交付见 `data/world_editor/asset_processor/TASK_111/delivery_report.json` 与 `tasks/TASK_111_specialization_action_library.md`。**TASK_112 前置满足（不自动启动）。**
- `TASK_110` 已 `completed`（2026-08-05 用户视觉验收通过，`main_write` 已释放）：加载 TASK_131 派生库完成七动作复验（派生根位移 `0.0000m`、切换差 `0.0000m`、failures=[]），8 张固定斜俯视截图重捕并经视觉 skill 判读 8/8 通过；down 终态悬浮约 0.66m 作为已知风险由用户验收时接受（不修订 TASK_131 派生策略，交由后续动作表现层任务处理）。TASK_111 前置条件已满足（不自动启动）。
- `TASK_132` 状态 `completed`（2026-08-05 Codex 阶段 B/C 复核 `pass`，`main_write` 已释放）：阶段 B/C 已执行——80 文件按 dry-run 映射迁移（11 GLB→`Source_GLB/`、13 参考图→`Source_Images/`、33 PBR→`Assets_PROCESSING/Textures/`、16 合同→`data/asset_pipeline/contracts/`、7 MD→`data/asset_pipeline/handoffs/`），57 源资产 SHA-256 迁移前后完全一致（0 失配）；TASK_106 重复参考图归档 `Assets_RAW/legacy/` 并登记 `duplicate_of`；task_076/source_glb 22 个 1M 面源 GLB+import 已删（哈希存证）；旧 TASK 混合目录与 56 个 `.import` 已清理；全部活动机器引用更新，旧路径引用清零；7 项最小测试全通过（含 TASK_131 永久合同测试 `passed failures=0`）；`asset_scan_database.json` 已按新布局重扫（11 模型 0 错误）。完整清单与哈希见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`，交付细节见 `tasks/TASK_132_centralized_source_asset_directory_migration.md`。已知事件：链测试缓存命中机制曾重写 TASK_108 正式 metadata/report（未纳入 git），已用正式源路径重新生成并登记于 manifest，LOD 二进制与门禁证据未受影响。
- `TASK_131` 已 `completed`（Codex 第 3 轮审核通过，2026-08-05），`visual_required=false`；七动作根漂移与切换差均 `0.0000m`，action_index 改用 canonical 语义子集摘要门禁（`e2d2ff00…`），TASK107源与TASK110 LOD0 继续完整字节门禁。
- `TASK_110` 历史基线：第 2 轮审核 `needs_changes`（walk 0.078m、run 0.122m、hit 0.195m、attack 0.216m、skill 0.218m，动作间根高度差约 0.74m）；该失败基线已由 TASK_131 派生库在数据层解决并经本轮复验与用户验收确认（历史记录）。
- `TASK_109`符箓册准备包已完成第2轮复核并由用户于2026-08-05确认，状态 `completed`，`asset_production`已释放。完成边界不包含GLB、Asset Processor、Godot、挂点或运行时接入；现有图片将在TASK_132中迁移到统一源图片目录。
- `TASK_108` 状态 `completed`（2026-08-05 用户验收通过）：盾牌补救完成——合同尺寸两轮等比缩小至 0.48×0.118×0.63m（盾高≈人高37%），gate passed；挂点预览程序化对齐修正（盾正立/握把在手/盾面朝外/无穿模，偏移公式移交 TASK_112）；LOD 20000/10000/4000；5 项验收标准全部确认（3 张重捕截图用户确认）。详见 `tasks/TASK_108_xuange_equipment_master.md` 与 `tasks/TASK_108_remediation_acceptance_draft.md`。
- `TASK_130` is `completed` (user accepted 2026-08-04). The Asset Processor pipeline now uses one backend call per asset (single Blender session for static QEM LODs, single-pass copies for skinned/preserved assets, source-hash cache, timing). Evidence: `data/world_editor/asset_processor/TASK_130_timing_evidence.json`.
- Formal accepted outputs under `Assets_Game/TASK_*` must not be rewritten；当前只允许TASK_131新增 `Assets_Game/TASK_131/`，不得覆盖TASK_110原始输出和证据。
- Workspace baseline: branch `main`, HEAD `2a2b9d2`; pre-existing uncommitted cross-task changes are recorded and are not counted as TASK_110 results.
- TASK_131已完成；TASK_110恢复审核期间仍禁止TASK_111～TASK_129的公共实现、批量资产生产和运行时/WorldData改动。TASK_109已完成；TASK_132启动前暂停新的源资产投放，避免迁移过程中出现双目录写入。

This handoff block is authoritative for the current task; earlier handoff blocks below are historical records.

## TASK_108 current handoff (2026-08-04)

Public shared-file lock: `PROJECT_STATUS.md`, `project.godot`, shared code/scenes, shared Registry/Database, Asset Processor runtime outputs and final Git integration are owned only by `main_write`. No additional task is authorized merely because a lane is idle; each lane assignment requires an explicit task entry, path/resource-ID/dependency conflict matrix and user/CTO authorization.

- `TASK_108` status is now `waiting_user_acceptance`. The shield source `xuange_shield_a_source.glb` has been received, processed and Godot-imported; there is no "waiting for user upload" step anymore. The outdated upload-waiting wording from earlier handoff blocks is superseded.
- Current visual acceptance is NOT passed. User findings on the shield master `art.validation.chapter01.xuange.equipment.shield_a`: the shield is too large, it floats, and the grip orientation is wrong; additionally LOD0 has only 12,442 triangles, below the 20,000 contract target (its LOD budgets must be reviewed/re-processed).
- Gate evidence: `data/world_editor/asset_processor/TASK_108_shield_gate.json`, `TASK_108_shield_godot_import_check.json`, `TASK_108_shield_source_preflight.json`; outputs under `Assets_Game\prop\art.validation.chapter01.xuange.equipment.shield_a/`; contract at `Assets_RAW/TASK_108/contracts/art.validation.chapter01.xuange.equipment.shield_a/asset_request.json`.
- Remedy path: resume TASK_108 through the control panel with a registered remediation task (scale/grounding/grip + LOD re-budget) after the user confirms the exact acceptance criteria; no weapon variants, `spear_a`, `sword_a`, `dao_a` or TASK_109～TASK_129 work may start while TASK_108 is unresolved.
- `TASK_095`～`TASK_104` retain their environment-resource meaning and are unchanged. This is a historical TASK_108 block；当前唯一 `in_progress` main_write task is TASK_131，TASK_110 is paused.

This handoff block is authoritative for the current task; earlier handoff blocks below are historical records.

## TASK_107 current handoff (2026-08-04)

- `TASK_106` remains completed and retained only as a historical scale/rig/action reference; it is not a required runtime underwear body or clothing-fitting dependency for the first version.
- The first-version character policy is now authoritative: complete fixed-outfit characters, separate weapon/focus assets, and stats-only non-weapon equipment. No free outfit swapping, clothing component pipeline, body-region visibility system, or multi-body clothing fit is in current scope.
- `TASK_107` was the prior active task and is now `completed` after processing and user visual acceptance of one complete fixed-outfit player character master: `art.validation.chapter01.fixed_outfit_player_a`. Its contract is `Assets_RAW/TASK_107/contracts/art.validation.chapter01.fixed_outfit_player_a/asset_request.json`.
- The approved full-character T-Pose reference remains at `Assets_RAW/TASK_107/art.validation.chapter01.shared_armor_set_a/references/shared_armor_set_a_outfit_concept_reference.png` and is now the formal Image-to-3D input for the new fixed-outfit contract. The user should generate Hunyuan `5万`, GLB/PBR, complete clothed character, empty hands, no embedded weapon.
- Image handoff rule: AI must provide and register the single-asset front/T-Pose modeling image before requesting a user-generated GLB; the user only rotates/checks the generated model and places the untouched file in the registered source directory. AI performs all later processing and reporting.
- Source received: `Assets_RAW/TASK_107/art.validation.chapter01.fixed_outfit_player_a/fixed_outfit_player_a_source.glb` is present and remains read-only. Read-only preflight found 49,976 triangles, 1 skin and 21 animation entries; the source action set resolves `idle/walk/run/attack/skill/hit/down` to `idle_Slot/walk_Slot/run_Slot/attack_Slot/cast_Slot/hit_Slot/death_Slot`.
- Asset Processor and Godot import are complete for this single asset. LOD0/LOD1/LOD2, the single CharacterBody3D capsule collision, the gate report and fixed oblique Exploration/Battle evidence are recorded. Skinned geometry is preserved in all three LOD outputs, so topology LOD remains `review_required`; no false completion is claimed.
- Prior gate result: the user accepted the complete outfit, T-Pose, empty hands, proportions, grounding, materials and back/feet quality. This block is historical; the current TASK_108 handoff above controls the next write.
- The previous eight component contracts are `cancelled`; their source GLBs, reference images, reports, Game Asset outputs and screenshots are retained as archived history. `cloth_top` no longer waits for user acceptance, no component may be processed or registered, and archived files do not block the fixed-outfit task.
- Weapon/focus visuals are now governed by the current TASK_108 shield handoff above; `TASK_109` and mount/action validation in `TASK_112` remain planned. Non-weapon equipment changes only stats in the first version. Whole-outfit visual replacement is future work and requires a separate task.
- `TASK_095`-`TASK_104` retain their environment-resource meaning and are unchanged. This historical TASK_107 block was superseded after user acceptance; the current TASK_108 handoff above controls the next write.
- New action-model rule remains authoritative: new animated characters, NPCs, enemies and monsters use T-Pose; A-Pose is only static or explicitly legacy. Future contracts must separate height, shoulder width and full bounds and preserve source width/depth ratio.

This handoff block is authoritative for the current task; earlier historical notes below do not override the current control panel.

## TASK_106 current handoff (2026-08-04)

- `TASK_106` is completed; its `art.validation.chapter01.human_body_base` is retained as the non-exported clothing-fitting body for TASK_107. `TASK_095`-`TASK_104` retain their existing environment-resource meaning and are unchanged.
- The user-supplied `human_body_base_source.glb` passed the character contract and read-only preflight: 50,000 triangles, 68-bone skin, 21 animation entries; `cast` resolves to `skill`, `death`/`die` resolves to `down`. Mount points are cancelled and are not a TASK_106 gate.
- The `character_humanoid` profile and rig-safe document-preserving backend are registered. The formal single-asset gate is recorded at `data/world_editor/asset_processor/task_106_human_body_gate.json`; it completed without errors and produced Godot-importable LOD scenes. The source mesh is preserved at 50,000 triangles for all three outputs, so topology LOD remains `review_required` rather than falsely complete.
- Runtime contract scale maps the raw bounds to 0.45m × 1.70m × 0.35m; Godot headless import evidence exists at `.godot/imported/human_body_base_source_game.glb-...scn`. Fixed oblique Exploration/Battle screenshots are recorded under `data/world_editor/asset_processor/visual/TASK_106/`; user visual acceptance passed. No variants or later tasks may start from TASK_106.
- New management rule: any new character, NPC, enemy or monster model that needs configured skeleton actions must use standard T-Pose for the reference image, Image-to-3D generation and rig rest pose; A-Pose is limited to static assets or explicitly registered legacy exceptions. TASK_106 keeps its already-started A-Pose contract and is not regenerated automatically.
- TASK_106 proportion risk: the source depth is about 0.211m and the current contract applies non-uniform scale `[0.667849, 1.480772, 1.657873]` to reach `[0.45m, 1.70m, 0.35m]`; this can make the side volume and shoulder span look thin. Future character contracts must separate height, shoulder width and full bounds, prefer height-first normalization, and preserve source width/depth ratio.

This handoff block is authoritative for TASK_106; earlier historical notes below that still describe the pre-backend block are retained as history and do not override the current control panel.

## TASK_090 最新执行状态（2026-08-03）

- 用户已确认新增项目级贴图规则：禁止把全部模型贴图统一转为有损 WebP；Base Color/Emission 可经视觉验证选择高质量 WebP，Normal/Roughness/Metallic/AO/Mask 等数据贴图保持无损，Godot 运行时以 mipmap、合理尺寸与 `VRAM Compressed` 为主要性能手段。规则已写入 `docs/ART_RESOURCE_HANDOFF.md` 和 `docs/ART_GUIDE.md`；这次只更新文档，不改变 TASK_094 的返工和验收状态。
- TASK_094 Codex 验收再次退回的问题已修复：上一版抽取三角形造成的黑点与孔洞已由正式 QEM 拓扑保持简化替代；用户已确认返修画面，任务状态为 `completed`，不要求用户重新生成模型。
- Godot 4.7.1 已完成原茶馆 Game Asset 的强制重新导入；Base Color、Normal、Roughness 在源 GLB、LOD0/1/2 和 Runtime PackedScene 中均有有效贴图绑定，固定 45°证据中未出现默认白模。
- TASK_086/TASK_089 的技术链路已通过，但用户固定 45°视觉验收退回：验证人物仍偏大，建筑模型和材质观感不合格。
- Asset Import 和 Vegetation 两项原有回归测试的历史路径已迁移到当前资产根目录并恢复通过；其余 World Editor 回归保持通过。
- `tea_house_b` 已因模型精细度明显低于原模型而判定失败，不进入 Catalog、WorldData 或运行时资产池；当前 active validation 资产恢复为原 `tea_house_a`，LOD0/1/2 均暂时保留源几何，等待质量简化器通过独立视觉门禁。
- 当前茶馆按语义尺寸运行：约宽 9.27m、深 5.16m、屋脊高 7.61m，人物 validation proxy 参考高 1.55m、碰撞半径 0.28m；资产仍为 `validation/review_required`，未自动晋级。
- Codex 已完成 TASK_090 最小充分复核：两项最相关 Godot 4.7.1 headless 测试和五份关键 JSON 解析通过；固定 45°源模型、LOD0 与运行时截图的比例和清晰度达到本轮返工目标。LOD0/1/2 当前均保留约 999,522 三角面与 4096 贴图，因此正式性能 LOD 仍是后续独立任务，不能宣称完成。
- `TASK_091` 已将风险分级、最小充分测试、完整回归触发条件和禁止重复建设测试写入项目执行规范、任务模板、AI 管理规范和 AGENTS 规则。
- 用户已确认 TASK_090 新画面可以接受，TASK_090 状态更新为 `completed`；同时确认当前三档高模保真方案存在明显性能风险，资产继续保持 `validation/review_required`。
- `TASK_093` 已固化模型参考图与 Hunyuan3D/Image-to-3D 交接逻辑：以后 AI 必须先选择普通批量、高模母版或专项结构路线，再交付建模图、在线设置建议、肉眼检查和源目录说明。
- 先前已建立第一章美术资源扩展路线图 `TASK_105`～`TASK_129`；路线图阶段没有批量生成正式模型、贴图、动作、VFX 或 UI 资源。当前 `TASK_105`、`TASK_106` 已完成，`TASK_107` 为唯一 `in_progress`，`TASK_108`～`TASK_129` 仍为 `planned`；TASK_107 当前只完成 `cloth_top` 单体验证，其他部件未处理。
- 用户已验收 `TASK_105`；本轮只处理 `TASK_106`，唯一写入者为 Codex，当前仅执行人类身体母版合同、单体处理门禁和视觉验收；按用户请求生成一张严格正面、轻微 A-Pose 的普通背景人物参考图，不生成模型、动作或批量变体。
- 当前不启动批量村庄、完整 AI World Designer、完整大地图 Streaming 或第二套 Loader/Registry/Database。

## 当前控制面板

更新时间：2026-08-05（TASK_111 用户验收通过已完成，main_write 释放；TASK_112 待授权）

### 当前产品目标

用户提供或选择模型，AI 自动完成 Asset Processor、注册、Prefab、World Generator、WorldData 和 Runtime 接入；用户通过截图和直接运行入口确认最终画面。游戏采用固定对角线斜俯视探索、五人同步指令回合制核心，以及中国元素风格化 3D 画面和部分 MMORPG 任务/副本/装备成长结构。

### 当前任务与写入状态

- `TASK_086`：单建筑正式资产闭环与 WorldData v2 运行时接通；技术证据保留，视觉验收受 TASK_090 影响。
- `TASK_089`：WorldData v2 单 Chunk 可运行入口与固定 45°交互验收；技术测试通过，旧视觉结果被用户退回并由 TASK_090 接管，任务状态：`paused`。
- `TASK_090`：单 Chunk 视觉比例与建筑资产质量返工；用户已确认画面，任务状态：`completed`。性能 LOD 不属于本任务完成结论。
- `TASK_092`：用户已接受自动强降面路线失败的结论并结束该路线，任务状态：`completed`；不转入茶馆人工重拓扑。
- `TASK_094`：世界生成器资源重建计划与首个悬崖母版门禁，任务状态：`completed`；LOD0 保留 50k 源几何，LOD1/2 使用 Blender QEM 拓扑保持简化，用户已确认返修画面。
- TASK_094 合同尺寸已由 Asset Processor 写入 GameReady 包装场景；runtime bounds 复核为 `8m × 4m × 2.5m`，metadata 标记 `contract_dimensions_applied=true`。
- `TASK_105`：按贴图语义修复 Asset Processor，状态 `completed`（用户已验收）；唯一写入者为 Codex，范围仅限处理器、最小测试/夹具和本任务报告。
- `TASK_106`：人类身体基础母版，状态 `completed`（用户已明确授权继续 TASK_107）；唯一写入者为 Codex，LOD 拓扑风险另行保留。
- TASK_094 完成边界：未要求用户重生成，未覆盖源 GLB，只修复 Asset Processor 必要门禁并重新处理同一个悬崖母版。
- `TASK_095`～`TASK_104`：环境资源路线继续按 TASK_094 中既有含义和顺序保留，本轮未修改、未启动。
- `TASK_105` 已从唯一下一项待执行任务转为 `completed`；其后仅按用户授权启动 `TASK_106`，不得把后续任务视为已自动启动。
- `TASK_106` 已由用户明确授权继续 TASK_107，状态转为 `completed`；当前不得启动 `TASK_108`～`TASK_129` 或修改 `TASK_095`～`TASK_104` 环境路线。
- `TASK_107`：第一版完整固定服装玩家角色母版 A，状态 `completed`；`TASK_108`：玄戈独立武器母版，状态 `waiting_user_acceptance`；`TASK_109`：符箓册母版准备包，状态 `completed`（用户确认，尚无GLB/处理/运行时接入）；`TASK_130`：Asset Processor处理速度优化，状态 `completed`；`TASK_131`：运行时原地化派生动画库，状态 `completed`（Codex 第 3 轮审核通过，`main_write` 已释放）；`TASK_110`：人形骨骼与基础动作母版，状态 `completed`（2026-08-05 用户视觉验收通过；接入 TASK_131 派生库，派生根位移 0.0000m、failures=[]、8 张截图 8/8 通过；down 悬浮 0.66m 作为已知风险接受；`main_write` 已释放）；`TASK_132`：统一源资产目录迁移，状态 `completed`（2026-08-05 Codex 阶段 B/C 复核 `pass`，`main_write` 已释放；80 文件迁移、57 哈希一致、TASK_131 永久合同测试复跑 `passed failures=0`）；`TASK_133`：项目臃肿清理与目录整理，状态 `completed`（2026-08-05 用户授权启动并确认清理结果，DeepSeek/main_write；677 文件 1.69GiB SHA-256 存证于 `tasks/TASK_133_cleanup_manifest.txt`；TASK_092_candidates/cloth_top_binding/_processor_validation/_task132_chain_test/midscene_run 先移 `backup/`（1.1G）后经用户确认物理删除；用户确认的 681M 待确认项+tmp+日志已物理删除，`archive/.gdignore` 已 `git rm`；pipeline_smoke `models=11 lods=3 collision=true failures=0`、退出码 0；`main_write` 已释放）；`TASK_111`～`TASK_129` 仍仅登记为 `planned`（TASK_111 前置条件已满足，不自动启动；TASK_111 图片生成可并行投放）。

### 当前管理状态

- `TASK_087`：产品、镜头、美术和回合制方向文档已完成同步。
- `TASK_088`：单任务、单写入者、统一状态、用户验收、交付和恢复门禁已完成同步。
- `TASK_091`：风险分级与最小充分测试约束已完成；后续任务不得默认全量回归或重复新建同类测试。
- `TASK_093`：模型参考图与 Hunyuan3D 交接逻辑已完成文档同步；用户以后只负责生成/选择模型并放入源文件。
- 第一章扩展路线的统一门禁已记录：每类先做一个母版，必须通过 Asset Processor、Godot 导入、比例/接地/动作/挂点、固定对角线斜俯视证据和用户确认后，才能制作同类变体。
- 普通人物、NPC、敌人和怪物首轮统一锁定 Hunyuan `5万`；没有正式重拓扑和烘焙方案，不得改选 `50万`、`100万` 或 `150万`。
- `TASK_106` 当前只登记一个人类身体基础母版；必须先通过 Asset Processor、Godot 导入、比例/接地/动作、固定斜俯视证据和用户确认，才能制作同类变体。武器、服装和法器保持独立资产路线。
- 三河集通用 NPC、第一章普通敌人和怪物缺少可直接使用的单体文档/正式 ID 时，相关任务必须先补 Markdown、数据库和索引；不得由开发 AI 临时创造正式人物或运行时敌人。
- 当前工作区包含大量跨历史任务的修改、删除和未跟踪文件；`TASK_086` 交付时必须区分本任务变化与既有变化，不能笼统归入本任务。

### 等待用户验收

- `TASK_094`：用户已确认返修画面，已从本区移除并更新为 `completed`；悬崖资源自身继续保持 `validation/review_required`，等待后续实际地形组合验证接缝与碰撞。
- `TASK_086` 的技术报告和固定 45°截图已经提交；用户仍需确认比例、接地、朝向、材质和布局观感。确认前茶馆保持 `validation/review_required`。
- `TASK_090` 的新截图已由用户确认；当前不再等待其视觉验收。用户已批准准备独立的质量保持型 LOD 与性能预算任务，但开发 AI 尚未接手并登记写入权。
- `TASK_105`：语义回归测试、既有 Asset Processor headless 扫描、Godot 4.7.1 编辑器导入检查和既有 pipeline smoke 已通过；报告位于 `data/world_editor/asset_processor/task_105_texture_semantics_regression_report.json`，并已获用户验收，状态为 `completed`。
- `TASK_106`：用户已替换源 GLB；交接记录位于 `data/world_editor/asset_processor/task_106_human_body_master_handoff.json`，预检记录位于 `data/world_editor/asset_processor/task_106_human_body_master_inspection.json`。源模型已达到 50,000 三角面、68 根骨骼和动作别名门禁；挂点已从 TASK_106 取消。角色 Profile、rig-safe Asset Processor、Godot 导入和固定斜俯视证据均已完成，用户已明确授权继续 TASK_107，状态为 `completed`。
- `TASK_107`：用户已确认固定斜俯视证据，状态已更新为 `completed`；证据报告仍如实记录 49,976 三角面、1 个蒙皮、21 个动作条目、空手/无内嵌武器、唯一角色胶囊碰撞和 LOD `review_required`。
- `TASK_108`：盾牌源 GLB 已接收、处理并导入，源文件现位于 `Assets_RAW\Source_GLB\prop\xuange_shield_a_nsbq.glb`（TASK_132 迁移后路径，2026-08-07 随类别子目录调整更新）；视觉验收未通过（过大、漂浮、握持方向错误、LOD0 12,442 面低于 20,000 目标），补救需经控制面板登记任务。只处理这一件盾牌母版，其他武器和后续任务保持暂停。
- 历史 `TASK_081`～`TASK_085` 的部分视觉 validation 不作为新的并行开发任务；优先由 `TASK_086` 的单建筑闭环统一验证。

### 当前阻塞与风险

- `TASK_105` 已修复 blanket WebP 缺陷：默认按语义输出 PNG；Normal、Roughness、Metallic、AO、ORM、Mask、Height、Opacity/透明裁切保持无损；Base Color/Emission 只有显式请求高质量 WebP 时输出并标记 `review_required`。未知角色输出无损 PNG 但不能晋级完成；用户已验收并完成该任务。
- `TASK_106` 已收到更新后的源 GLB 并完成只读预检；源为 50,000 三角面、68 根骨骼和 21 个动画条目，`idle/walk/run/attack/hit` 已存在，`cast` 可作为 `skill`、`death` 可作为 `down` 别名；挂点按用户确认从 TASK_106 取消，不进入本任务当前门禁。角色 `character_humanoid` Profile、rig-safe Asset Processor、Godot 导入和固定斜俯视证据已完成，用户已明确授权继续 TASK_107，当前状态为 `completed`。旧测试人物图已从项目移出；TASK_106 保留其已启动的 legacy A-Pose 记录，不作为新人物姿态范例。
- 用户只负责生成/选择模型、旋转检查并放入指定源目录；不得要求用户手工编辑 GLB、JSON、碰撞、LOD、骨骼或 Godot 节点。用户源文件进入只读目录后，处理结果必须进入独立 Game Asset 目录。
- 在 TASK_107 母版完成前，不得启动 `TASK_108`～`TASK_129`；`TASK_095`～`TASK_104` 环境路线继续保持原顺序与稳定含义。
- 当前英雄资产的 LOD0/1/2 暂时保持源几何，避免已证明的顶点聚类破坏 UV 和瓦面；三档均约 999,522 三角面，性能成本偏高，不能据此宣称最终 LOD 优化完成。后台测试不能替代用户视觉验收。
- TASK_092 的 Blender quadric 候选虽然能命中 60k～120k，但均出现屋瓦/立面黑点与破面；用户已决定停止该茶馆的人工重拓扑路线，后续用直接生成中等面数源模型的 TASK_094 路线替代。旧证据和 TASK_090 回滚资产继续保留。
- 工作区变化规模较大；若恢复 TASK_089/TASK_090 开发，只能修改对应任务文件登记的入口、测试、报告和状态文档，并重新登记唯一写入者。
- 用户不会维护代码、JSON 或复杂 Godot 节点；如果交付仍要求这些操作，不能宣称达到用户可用。

### 明确禁止启动

- 完整自然语言 AI World Designer。
- 批量村庄或批量角色生产。
- 完整 Terrain/3×3 Streaming/联网系统扩展。
- 与 `TASK_086` 无关的战斗、职业、剧情或大规模架构重写。
- 任何第二个会写入同一工作区的开发 AI 任务。
- 本轮禁止批量生成或下载 TASK_105～TASK_129 的正式模型、GLB、贴图、动作、VFX 或 UI；TASK_107 仅允许准备独立部件参考图和合同，不得把参考图清单当成已完成资产。
- `TASK_106` 期间禁止修改 WorldData、Catalog、Loader、角色/战斗系统或既有 TASK_095～TASK_104 文档；禁止生成同类变体。

### 当前验收任务

- `TASK_110` 已 `completed`（2026-08-05 用户视觉验收通过，`main_write` 已释放）：接入 TASK_131 派生库重捕 8 张固定斜俯视证据，failures=[]、派生根位移 0.0000m、挂点全部 `follows`；down 悬浮 0.66m 作为已知风险接受。TASK_111 前置条件已满足（不自动启动）。`TASK_132` 阶段 B/C 为当前 `main_write`（2026-08-05 用户确认启动，执行中）：迁移 + 1M 面源 GLB 清理，按已复核 dry-run 计划与用户决策执行。TASK_109已由用户确认完成并释放资产通道；迁移期间暂停新源资产投放。
- `TASK_108` 状态为 `waiting_user_acceptance`：盾牌 GLB 已接收并处理完成，但视觉验收未通过（盾牌过大、漂浮、握持方向错误；LOD0 仅 12,442 面，低于 20,000 目标）；已删除"等待用户上传盾牌"的过期说明，修复需经控制面板登记补救任务。

项目执行门禁见 `docs/PROJECT_EXECUTION_STANDARD.md`。以下内容为历史状态和详细记录，不替代本控制面板。

## 2026-08-02 TASK_086 单建筑资产闭环实施进展

已在不创建平行 Registry/Database/Loader 的前提下，升级现有 World Editor 数据链路：

- per-asset `asset_metadata.json` 作为茶馆验证资产唯一权威记录，稳定 ID 为 `art.validation.environment.building.tea_house_a`；状态保持 `validation/review_required`。
- 新增只读 `Asset Catalog Builder`，`data/world_editor/asset_database.json` 作为其生成索引，并接入现有 Registry、Asset Browser、Generator、Validator 和 WorldStreamRuntime。
- 单建筑切片已使用真实 `runtime_bounds_m`、`footprint`、`clearance_m`、Terrain/Zone 规则、ground snap、入口 connector 和道路节点—边图；新增 WorldData v2 单 Chunk manifest/sidecar 夹具。
- WorldData v2 现支持 bundle 原子 JSON 写入、重载、generated/authored/locked 分层和单 Chunk 局部重新生成保护。
- 旧 Asset Import 写入已隔离到 `legacy_*` 路径，正式 Catalog 为 Builder 只读输出，Asset Browser 不再允许旧入口回写正式索引。
- 新增 `mmorpg_world_editor_single_building_vertical_slice_headless_test.gd`，覆盖 Catalog、稳定 ID、确定性、Validator、bundle 重载、局部重新生成和 Runtime PackedScene/碰撞检查。

当前仍未完成：

- 本机命令行没有可调用的 Godot 4.7.1，尚未执行本轮 headless 回归和 Godot 实际导入。
- 固定 45° 单资产、单 Chunk 总览、运行时碰撞三张截图尚未生成；材质 Base Color/Normal/Roughness、白模排除、实际接地和玩家绕行碰撞仍待 Godot 前台确认。
- 在上述证据完成前，茶馆不得提升为 `confirmed`，不得进入正式 Generator 资产池。

## 2026-08-02 TASK_088 项目执行与用户验收门禁已建立

已新增 `docs/PROJECT_EXECUTION_STANDARD.md`，统一单一当前任务、单一工作区写入者、任务状态、开始/完成门禁、视觉验收、交付报告、恢复点和 WIP 上限。`PROJECT_STATUS.md` 顶部新增当前控制面板，`TASK_TEMPLATE.md` 已补充允许/禁止修改范围、用户操作、视觉证据、恢复点和交付清单。

- 2026-08-02 时点唯一主要开发任务为 `TASK_086`（当时 `in_progress`，该任务现已完成，不再标记 in_progress）；其他历史 `进行中`/`validation` 文字不再自动授权并行写入。
- 涉及画面或操作体验的任务必须进入 `waiting_user_acceptance`，后台测试不能替代用户确认。
- 开发 AI 完成任务边界后必须停止，不得自动开始下一任务。
- 本轮只修改流程和文档，没有修改游戏代码、场景、资产或运行时数据。

具体记录见 `tasks/TASK_088_project_execution_governance.md`。

## 2026-08-02 TASK_087 固定斜俯视、风格化 3D 与五人回合制产品方向已统一

用户确认项目核心为类似经典固定斜俯视回合制网游的探索视角、地图阅读模式和五人回合制玩法，并吸收 WOW 式风格化 3D 画面、职业职责、任务、副本、装备和长期成长结构；不改为 WOW 式自由第三人称镜头或实时战斗。

- 探索镜头统一为透视 `Camera3D` 固定对角线斜俯视：水平朝向约 45°，向下俯角首轮 validation 范围为 35°～40°，FOV 为 32°～38°；不是数学等距或正交投影。
- 首轮不开放自由旋转但允许有限缩放；探索 Camera Rig 负责平滑跟随、前向留白、遮挡淡出、地形高度适配和防穿透。
- 战斗使用独立 Battle Camera Rig，继承斜俯视视觉语言但独立配置距离、目标点、FOV 和固定构图；短促表现镜头不得改变回合规则。
- 美术方向统一为中国元素风格化 3D、手绘材质、强轮廓、区域色彩和适度夸张比例；低多边形是性能优化手段，不是暴露尖锐切面的目标画风。
- 建模参考视角与游戏验收视角分离；用户主要负责模型与最终视觉确认，AI/工具链负责处理、注册、Prefab、自动布局、验证和局部重新生成。

本轮只同步权威文档和 AI 协作合同，没有修改 Camera3D 代码、场景参数、战斗规则实现或资产。具体记录见 `tasks/TASK_087_camera_visual_gameplay_direction_sync.md`；后续需要分别建立 Exploration/Battle Camera Profile 的 Godot 前台 validation 任务。

## 2026-08-02 TASK_085 新生成 GLB 已固化为 Asset Processor 强制门禁

后续所有 AI、Blender、Python、MCP 或人工工具生成的 GLB，必须先进入只读源目录，再执行 `scripts/tools/asset_processor_batch_runner.gd`，生成独立的 Game Asset、LOD、碰撞、贴图处理结果和规格统计报告。未经门禁和 Godot 导入检查，不得直接把原始 GLB 登记到正式运行时目录。

- 新增通用门禁入口，支持源目录、输出目录、报告路径、质量、LOD、碰撞、贴图和材质处理参数。
- 门禁报告使用 `asset_processor_post_glb_gate_v1`，成功为 `passed`，不支持或失败为 `blocked`，不允许绕过原始资产直接交付。
- 规则已同步到 `AGENTS.md`、AI 团队管理、系统架构、资源交接、Prompt 标准和 TASK_077；具体任务登记见 `tasks/TASK_085_generated_glb_asset_processor_gate.md`。
- 当前 TASK_085 保持 `validation`：通用入口已通过 Godot 4.7.1 headless 检查和空源目录真实执行，报告见 `data/world_editor/asset_processor/TASK_085_gate_smoke.json`；后续新增资源还需使用该入口完成真实批处理和视觉验收。

## 2026-08-02 TASK_084 TASK_076 GameReady 目录整理完成

已用 Asset Processor 重新批处理 `tmp/test_assets/task_076/source_glb/` 的 22 个源 GLB，生成普通资产的 LOD0/LOD1/LOD2、纹理 WebP、碰撞和元数据，并替换旧的普通 GameReady 导出。

- `source_glb/` 保留 22 个源 GLB；Godot 必需的 `.glb.import` 导入索引保留。
- `game_ready_glb/` 现在保留 66 个新 Asset Processor LOD GLB 和 21 个树木/流水结构化验证 GLB，共 87 个 GLB；旧普通导出、重复纹理和旧单资产测试输出已清理。
- 普通 LOD0 合计约 21.2 MB，最大纹理为 Building 2048、Tree/Prop/Water 1024，格式为 WebP；前后统计见 `TASK_084_final_game_ready_audit.json`。
- 源 GLB 哈希未变化；重复的内嵌纹理导出已移入 `tmp/test_assets/task_076/legacy_retired/task084_source_texture_exports/`，保留恢复路径。
- Godot 4.7.1 headless 资产扫描和三河集市验证场景回归通过；相关资产保持 `validation`，历史任务尚未完成当时要求的前台视觉验收。恢复该任务前必须先按当前任务状态规范重新登记，不得与 `TASK_086` 并行写入。

相关任务：`tasks/TASK_084_task076_asset_processor_rebuild.md`。

## 2026-08-02 TASK_083 Asset Processor 已完成首轮闭环并进入 validation

已在 `addons/mmorpg_world_editor/asset_processor/` 接入 Asset Processor Dock、原始资产扫描、模型规格分析、嵌入贴图 WebP 优化、LOD、碰撞、批处理、metadata 和优化报告。扫描器使用轻量 GLB 结构解析，不会为了展示统计而先导入 4K/8K 原始贴图。

- 输入 `res://Assets_RAW/`，输出 `res://Assets_Game/`；原始文件只读，不覆盖现有 `assets/source/` 或 `game_ready_glb/`。
- 已验证 TASK_076 的 22 个 source GLB：约 2,887 万三角面、最大贴图 4096×4096；扫描结果写入 `data/world_editor/asset_processor/asset_scan_database.json`。
- 已验证单资产闭环：76.1 MB/1,000,000 triangles → LOD0 1.89 MB/34,868 triangles，贴图 4096 PNG → 2048 WebP，并生成 LOD1/LOD2、碰撞和 `asset_metadata.json`。
- 现有 `game_ready_glb/` 已生成只读审计：`tmp/test_assets/task_076/reports/conversion/TASK_083_existing_game_ready_asset_audit.json`；确认旧输出体积偏大的主要原因是嵌入 4096 PNG。
- 仍为 `validation`：骨骼/动画、多网格和 GLTF/FBX 写出需要专用后端；Atlas 在 UV 重写适配器完成前只生成阻断计划。

相关任务：`tasks/TASK_083_asset_processor_pipeline.md`。

## 2026-08-02 TASK_082 树木与流水结构化 GameReady/LOD 已生成并接入验证场景

已完成树木与流水的结构审计、结构化输出和三河集验证场景接入。旧树木 GameReady 几何接近球形团块、旧流水几何为薄片状结构，因此本轮使用 Blender 5.2 生成语义清晰的验证版模块，而不是继续对旧网格单纯降面。

- 生成 21 个同目录结构化 GLB：4 种树木变体 × LOD0/1/2，3 种流水变体 × LOD0/1/2；原始 `source_glb/` 未覆盖，全部保持 `review_required`。
- 三河集输入已改用结构化 LOD0；场景现在引用 30 个外部 GLB PackedScene 实例，不把 GLB 网格复制进 `.tscn`，场景内嵌 `ArrayMesh` 数量为 0。
- 树木使用树干专用碰撞，流水使用不可行走 `WaterNonWalkableArea`；Godot 后台回归通过：`external_instances=30 placeholders=0 structured_trees=16 structured_water=1 static_bodies=29 tree_trunk_collisions=16 water_areas=1`。
- 仍待 Godot 前端固定 45 度镜头进行树冠轮廓、接地、河岸衔接、水面材质和遮挡验收；在用户确认前不得登记为正式 `final` 运行时资源。

相关任务：`tasks/TASK_082_tree_water_structured_game_ready.md`、`tasks/TASK_081_sanhe_market_game_ready_ingest_and_tree_water_runtime.md`。

## 2026-08-02 TASK_080 三河集初始地图壳已生成；TASK_079 青溪验证内容已退役

已确认青溪村只是旧技术验证原型，不属于第一章正式地图；正式起始区域统一为 `map.chapter01.sanhe_market`。已移除青溪地图单体文档、活动内容登记、TASK_075 专属活动参考图记录，并将专属旧图移入 TASK_075 的 `legacy_retired/` 目录。历史任务中的青溪文本仅作为 legacy 追溯，不作为新的内容、资源或生成器来源。

TASK_080 已使用现有 `WorldGenerator` 生成三河集验证输入和轻量场景壳：

- 输入：`data/world_editor/maps/map.chapter01.sanhe_market.validation.input.json`。
- 生成布局：`data/world_editor/maps/map.chapter01.sanhe_market.validation.generated.json`。
- 生成场景：`scenes/generated/validation/maps/map.chapter01.sanhe_market.tscn`，保存地面、道路、河道、桥位、区域、出口和外部 GameReady GLB 实例，不内嵌高模网格；树木与流水已切换为结构化 LOD0 外部实例。
- 固定 seed：`20260802`；本次生成 33 个对象记录（3 条道路、8 个建筑、16 个树木挂点、4 个道具、1 个水体模块、1 个桥梁模块）。
- 三河集仍是 `planned` 内容；本场景保持 `validation`，不得视为正式运行时地图。

## 2026-08-02 TASK_081 下一阶段资源接入任务已登记

已登记 `tasks/TASK_081_sanhe_market_game_ready_ingest_and_tree_water_runtime.md`，当前已完成静态 GameReady 接入和树木/流水结构化后台接入，下一阶段转入 Godot 前台视觉验收，再接入人物 manifest/动作。当前仍保持 `validation`，不把三河集验证壳或结构化输出标记为正式运行时资源。

TASK_081 已完成后台接入：30 个外部 GameReady 实例、29 个静态验证碰撞体；16 个结构化树木实例具有树干碰撞，1 个结构化流水实例具有河床/岸缘/水面/泡沫模块和不可行走 Area3D。新增场景实例化回归测试，报告为 `TASK_081_scene_runtime_test.txt`；下一步是 Godot 前台材质、比例、接地、河岸衔接和遮挡验收。

## 2026-08-02 TASK_078 同目录 GLB 交接与树木/流水专项修复已执行

用户已补充 TASK_076 图片资源同目录的环境源 GLB。当前实际文件位于 `source_glb/`，共 22 个；`source_1m_glb/` 当前为空，按实际路径登记，不移动或覆盖用户文件。本轮正式确定后续 GLB 管理方式：

- source_1m_glb/：约 1M 面高质量源 GLB，只读，实际面数以扫描报告为准。
- source_glb/：后续用户提供的其他原始 GLB 或人工修正版源文件，只读。
- game_ready_glb/：后续优化后的 GameReady、LOD1、LOD2 validation GLB，仍与图片资源同目录归档。
- reports/：源模型扫描、转换和 Godot 导入/实机验证报告。
- 源文件不覆盖、不静默改写；同一个 asset_id 通过参考图、源 GLB、GameReady GLB 和报告互相追踪。

已扫描 22 个 source_glb：4 个建筑、4 个植被、3 个水体模块、2 座桥梁和 9 个场景道具。所有源文件均为单网格/单 primitive 的烘焙视觉模型；实际三角形和顶点数已登记。TASK_082 已生成 4 类树木与 3 类流水的结构化 LOD0/1/2 validation 输出，全部保持 `review_required`，等待固定 45° 镜头专项质量检查后再进入正式游戏版转换。

本轮没有修改用户源 GLB；已生成 22 个同目录 `game_ready_glb/*_game_ready_lod0.glb`。建筑/桥梁/普通道具已完成后台外部实例接入，仍待 Godot 前台材质、比例、接地和碰撞验收；树木/流水为专项几何降面预览，不自动登记到 `tmp/test_assets/3d/`。

## 2026-08-02 TASK_076 第一章大地图与单图单资产环境参考图已完成

已按用户要求先列清单、再逐步生成，并将“一项场景资产一张独立图片”正式记录到 docs/ART_RESOURCE_HANDOFF.md、docs/AI_PROMPT_STANDARD.md 和 TASK_076：

- 生成并归档 1 张第一章大地图总览，作为河洛、巴蜀、吴伐水系、枯蝗荒原与祭坛区域的 foundation/reference。
- 生成并归档 4 张建筑、4 张树木/植被、3 张河流/水体模块、2 张桥梁和 9 张场景道具，共 23 张 validation 图片。
- B/C/D/E/F 每张图片只包含一个独立建模主体；不使用多物体拼板、道具合集、九宫格或混合资源图。
- 归档目录：tmp/test_assets/task_076/；提示词、稳定 ID、文件大小与 SHA-256 见 PROMPTS.md 和 resource_catalog.json。
- 本轮只生成建模参考图，没有把 PNG 当作运行时地图，也没有修改或恢复 TASK_074 正在清理的旧资源。

当前限制：

- 3D 材质、碰撞、导航、LOD1/LOD2 和 Godot 前台接地/遮挡验收仍待执行。
- TASK_080 已生成验证地图壳；本轮没有生成正式运行时场景。

## 2026-08-02 TASK_077 高模源到 GameReady/LOD 游戏版的批量优化规范登记

已根据用户确认，将“资源可按约 `1m` 面高质量生成，再由程序批量转换为适合游戏运行的版本”登记为项目统一资源生产流程：

- 新增 `tasks/TASK_077_high_poly_source_game_ready_batch_pipeline.md`，规定高模源、GameReady、LOD、贴图预算、骨骼/动作保护、报告和验收边界。
- 更新 `AI_GAME_STUDIO_MANAGER.md`、`docs/ART_GUIDE.md`、`docs/ART_RESOURCE_HANDOFF.md` 和 `docs/AI_PROMPT_STANDARD.md`，后续 AI 必须先保留高模源，再创建不可覆盖的游戏版转换副本。
- 高模源默认可按生成工具约 `1m` 面档位生成，但实际面数必须记录 `source_faces`/`source_triangles`；高模源不直接进入 Godot 运行时。
- GameReady/LOD 初始预算按资源类别区分：场景/模块 80,000、建筑/硬表面 60,000、地形/岩石 40,000、主角/重要角色 60,000（验证上限 90,000）、普通 NPC 40,000、道具/武器 30,000 三角形；LOD1/LOD2 默认保留 50%/20%。
- 该流程已接收到 TASK_076 `source_glb/` 的 22 个环境源 GLB；TASK_078 已生成扫描/转换报告和同目录 GameReady LOD0 validation 副本。

当前限制和风险：

- 自动降面不能保证 AI 生成网格的拓扑、权重、动作脚底和武器跟手质量；异常资源必须转 Blender 人工修正并保持 `validation`。
- 高模源文件若放在项目内，必须与 `tmp/test_assets/3d/` 运行时目录分离，避免 Godot 和最终导出误加载高模资源。

## 2026-08-02 已清理废弃的旧单图转 3D 工作流

- 已删除项目内废弃的旧工作流 JSON、交接说明、专属任务记录、契约测试和动作视觉 QA 脚本。
- 已从项目状态、任务记录和通用转模任务中移除旧工作流名称、节点名、路径和运行时约定。
- 独立的 SPAR3D 对比流程及其第三方运行环境未删除；它不属于本次清理范围。
- ComfyUI 安装目录中的外部节点、模型和运行环境未改动；如需卸载本机外部环境，应另行确认范围。

## 2026-08-02 TASK_075 环境参考资源归档与自动验证场景管线登记

已根据用户需求创建下一轮 3D 资源生产与自动场景生成任务：

- 新增 `tasks/TASK_075_environment_reference_auto_scene_pipeline.md`，登记环境参考图、角色模型/动作自动发现、验证场景生成、测试和 OpenCode 交接边界。
- 新增 `docs/ART_RESOURCE_HANDOFF.md`，规定参考图、角色描述、模型、动作、manifest、Asset Import Pipeline 和 `scenes/generated/validation/` 的目录合同。
- 归档 5 张当前活动环境参考图到 `tmp/test_assets/task_075/`：三河集、枯蝗荒原、枯蝗祭坛战斗区、模块化地形板、村镇道具板；青溪村旧验证图已由 TASK_079 退役并移入 `legacy_retired/`。
- 新增 `tmp/test_assets/character.player_avatar/` 角色资源包，包含角色资源摘要、1 张中性空手 validation 参考图和 `character_manifest.json`；权威设定仍以 `docs/characters/character.player_avatar.md` 为准。
- 已在 `GAME_CONTENT_DATABASE.md` 和相关地图/角色单体文档中登记资源 ID、状态和归档路径；所有新图片均为 `validation`，不作为正式运行时资源。

当前限制和冲突记录：

- `tasks/TASK_074_visual_resource_reset.md` 仍标记为进行中，但当前 `PROJECT_STATUS.md` 的历史段落已记录过清理结果；本轮没有删除或恢复任何旧资源，避免覆盖用户正在进行的清理操作。
- 当前文件系统扫描仍能看到部分旧 `tmp/test_assets/3d/`、旧场景和旧导入文件，它们不被 TASK_075 作为输入；待 TASK_074 最终验收后再运行新管线。
- Godot 自动绑定器、验证场景生成器和 headless 测试尚未实现；等待用户提供至少一个可导入角色模型和动作后执行。

下一步：

1. 完成 TASK_074 的清理验收。
2. 用户将转换后的模型和动作放入 `tmp/test_assets/3d/characters/<content_id>/`。
3. 执行 TASK_075 的 OpenCode 代码切片，先实现角色扫描/动作绑定，再接入环境 catalog 验证场景生成。

## 2026-08-02 TASK_074 旧 2D/3D 美术与场景基线重置

用户已确认当前 3D 场景和人物资源过时，要求保留 Godot 逻辑代码并从头制作 3D 美术资源。本轮已将旧活动资源移出项目至项目目录外的恢复备份：

- 清理旧 `tmp/test_assets/3d/`、`assets/generated/`、`assets/manifests/`、`concept_art/`、运行时 `scenes/`、`data/world_editor/`、`.godot/` 和 `midscene_run/`。
- 移除旧项目图标、根目录旧图片、旧主场景引用和旧肖像默认路径。
- 从清理备份恢复 38 个骨骼/动作源到 `tmp/test_assets/animation_sources/`，包括旧玩家 `idle`/`walk`、Mixamo 动作片段和通用 AnimationLibrary；这些资源不作为当前运行时模型。
- 保留 `scripts/`、`addons/`、战斗/角色/技能/遭遇/道具数据、文档、工作流和 `third_party/` 外部候选工程。
- `TASK_069` 的战斗规则与六专精数据保留；旧 3D 表现层和 3D headless 场景测试暂停，等待新的表现层接入；骨骼动作源可用于后续新模型绑定。

当前活动项目没有默认主场景和旧美术资源；下一步应先创建新的 3D 资源生产任务，再按导入规范接入新场景。

## 2026-08-02 TASK_069 六专精 validation 数据首轮接入

在不替换默认 debug 入口的前提下，完成第一章六专精的首轮运行时 validation 数据切片：

- `ActorData`/`SkillData` 增加内容状态、职业 ID 和专精 ID；`ActorState` 支持通用专精资源，旧坦克资源接口保持兼容。
- 新增镇岳、破军、五雷、玄诏、慈佑、镇劫 6 个 validation 角色、16 个 validation 技能和 `encounter.chapter01.validation.specializations_5v3`。
- 当时新增独立 `scenes/battle/chapter01_specialization_validation_5v3_3d.tscn`，复用固定约 45° 3D 战斗表现层；该旧验证场景已由 TASK_074 移出活动项目。
- 规则层加入专精技能归属校验、通用资源消耗/积累和战斗结束资源清空；旧 5 对 3 debug 规则数据保留，运行时场景已由 TASK_074 移出活动项目。
- 六专精数据、旧独立 3D 场景以及原有战斗/保护/延迟/3D 回归曾通过 Godot 4.7.1 headless 测试；资源重置后 3D 场景回归暂停，等待新场景重建。

当前限制：专精单体文档已确认职责和资源上限，但最终倍率、完整技能表和角色创建入口尚未确认；新增数据保持 `validation`，不代表正式 confirmed 职业数据。

## 2026-08-02 第一章后续工作排程

本轮已完成后续工作的依赖排程，形成第一章“创建角色 → 开放世界任务 → 枯蝗祭坛副本 → 结算奖励 → 返回世界”的最小垂直切片目标。

- 新增 `tasks/TASK_073_first_chapter_next_work_roadmap.md`，登记 P0/P1/P2 工作包、依赖图、阶段验收门和范围边界。
- 当前优先收口 `TASK_069` 的战斗逻辑与数据；`TASK_070` 已暂停，新的 3D 美术资源与场景需另建任务。开放世界和副本整合必须等待基础战斗接口、美术比例和战斗可读性稳定。
- `TASK_069` 完成后再创建角色创建/阵营入口任务；随后依次接入开放世界任务框架、第一章地图壳、枯蝗祭坛副本和最小成长奖励。
- 本轮排程文档更新后，已按 `TASK_069` 开始首个 validation 数据切片；未新增第二章内容。

排程完成状态：

- `TASK_073_first_chapter_next_work_roadmap.md`：已完成（仅完成工作安排，不代表工作包已经实现）。
- `TASK_069` 保留为战斗逻辑与 validation 数据任务；`TASK_070` 已暂停，等待新的 3D 美术资源任务。

## 2026-08-02 主文档与子文档层级整理

本轮正在执行 `TASK_072_main_document_hierarchy_refactor.md`，目标是让主文档只保留产品/章节脉络、跨内容规则、开发边界和子文档入口。

已完成：

- 新增 `docs/README.md`，作为项目文档阅读入口和层级说明。
- 更新 `docs/CONTENT_DOCUMENTATION_STANDARD.md`，增加主文档、专项文档、单体文档、登记文档和流程文档的职责边界。
- 新增 `docs/races/`，将人类、玄胄族、羽祀族和沧鳞族从章节总览拆成独立文档。
- 精简重排 `GAME_DESIGN.md`、`FIRST_CHAPTER_DESIGN.md`、`BATTLE_DESIGN.md`、`ART_GUIDE.md`、`NUMERICAL_DESIGN.md`、`SYSTEM_ARCHITECTURE.md`、`GAME_CONTENT_DATABASE.md` 和 `DEVELOPMENT_PLAN.md`。
- 更新 `AI_PROMPT_STANDARD.md`、`CODING_STANDARD.md`、`MAP_ASSET_PIPELINE.md`、`WORLD_EDITOR_ARCHITECTURE.md` 和 `VERSION_CONTROL.md`，要求未来文档按层级维护。

当前任务状态：

- `TASK_072_main_document_hierarchy_refactor.md`：已完成；主文档重排、链接、内容数据库、ID 和层级一致性检查均通过。
- 未新增第二章内容，未修改 Godot 代码、场景、资源和运行时数据。

一致性检查结果：

- 主文档已收敛为产品/章节脉络、跨内容规则、开发边界和子文档入口。
- 角色、种族、职业、专精、副本和地图单体文档的 ID、文件名、状态、内容索引和内容数据库登记一致。
- 所有 Markdown 相对路径可解析，主文档层级必需章节检查通过。
- 旧四职业和旧战斗内容只保留为 `debug`/`legacy` 兼容说明，不再作为当前第一章基线。

## 2026-08-02 内容设定独立文档体系

本次已完成内容设定的工程规范落地：

- 新增 `docs/CONTENT_DOCUMENTATION_STANDARD.md`，规定角色、职业、专精、副本和单个地图的目录、文件命名、稳定 ID、状态、权威关系、AI 读取流程和变更流程。
- 新增 `docs/CONTENT_INDEX.md`，登记第一章单体内容的 ID、状态和文档路径。
- 新增 `docs/characters/`、`docs/classes/`、`docs/classes/specs/`、`docs/dungeons/` 和 `docs/maps/` 的 README、模板及第一章单体文档。
- 已将玩家角色规则、三位核心精神导师、三名黄巾首领、无告君、三职业六专精、枯蝗祭坛副本和第一章地图分别落到独立 Markdown 文件。
- 更新 `AGENTS.md`、`AI_GAME_STUDIO_MANAGER.md`、`docs/GAME_DESIGN.md`、`docs/FIRST_CHAPTER_DESIGN.md` 和 `docs/GAME_CONTENT_DATABASE.md`，要求后续 AI 开发先读取内容规范、索引和相关单体文档。

当前任务状态：

- `TASK_071_content_setting_documentation_standard.md`：已完成；文档目录、模板、第一章单体内容、链接、ID 和状态一致性检查均通过。
- 未新增第二章内容，未修改第一章战斗代码和美术资源实现。

一致性检查结果：

- 角色、职业、专精、副本和地图单体文档的文件名与 `content_id` 一致。
- `CONTENT_INDEX.md` 与单体文档 ID 一致，关键新 ID 已登记到 `GAME_CONTENT_DATABASE.md`。
- 所有单体 Markdown 相对链接可解析，状态值符合 `debug`、`prototype`、`validation`、`confirmed`、`planned`、`deprecated` 枚举。
- 各类单体文档均包含元数据、背景、表现/运行时边界、来源和变更记录。

## 2026-08-02 当前范围重置与文档同步

用户已确认当前先停止第二章讨论，开发范围收窄为第一章《枯蝗之年》、基础战斗和第一批美术 validation 资源。

本次已完成：

- 新增 `docs/FIRST_CHAPTER_DESIGN.md`，记录第一章世界观、三方地方势力、种族、职业、开放世界任务、副本边界、Boss 铺垫和第一章结尾。
- 更新 `docs/GAME_DESIGN.md`，明确第一章文档为当前内容权威来源，并标记旧四职业原型摘要不再覆盖当前设计。
- 更新 `docs/ART_GUIDE.md`，明确阵营和种族主要通过角色本体、体态和体型区分，装备模型和装备表现全阵营通用。
- 更新 `docs/BATTLE_DESIGN.md`，补充同步指令、攻击意图、反应窗口、打断、延迟技能和坦克保护的第一章目标规则。
- 更新 `docs/SYSTEM_ARCHITECTURE.md`，登记敌方意图、反应窗口、延迟行动、保护状态和资源状态的架构边界。
- 更新 `docs/GAME_CONTENT_DATABASE.md` 和 `docs/DEVELOPMENT_PLAN.md`，登记第一章内容 ID 和基础实现顺序。
- 更新 `docs/NUMERICAL_DESIGN.md`，区分第一章数值边界和旧四职业调试数值。
- 创建 `TASK_068`、`TASK_069`、`TASK_070`，分别管理文档同步、基础战斗升级和第一批美术 validation 资源。

当前任务状态：

- `TASK_068_first_chapter_design_and_content_sync.md`：已完成文档同步和本轮一致性检查。
- `TASK_069_first_chapter_battle_foundation.md`：进行中；战斗逻辑和六专精 validation 数据保留，旧 3D 表现层已由 TASK_074 清理，正式数值、新场景和新表现仍待补齐。
- `TASK_070_first_chapter_art_validation_resources.md`：已暂停；旧 validation 美术与场景已由 TASK_074 清理，等待新的 3D 美术资源任务。

2026-08-02 战斗基础首轮验证：

- 已接入敌方攻击意图、反应窗口、打断独立冷却和 3D 战斗界面逻辑接口；旧 3D 表现资源已清理。
- `battle_headless_test.gd`、`battle_edge_cases_test.gd`、`battle_reaction_window_headless_test.gd`、`battle_protection_delayed_headless_test.gd` 的规则回归保留；`battle_3d_*` 场景回归记录属于旧场景历史，待新场景重建后恢复。
- `chapter01_specialization_data_headless_test.gd` 与 6 个专精角色、16 个技能的数据接口保留；`chapter01_specialization_3d_headless_test.gd` 随旧场景清理暂缓。
- 当前战斗实现仍属于第一章基础切片，不能视为完整六专精或最终职业系统。

2026-08-02 美术 validation 首轮（已由 TASK_074 重置）：

- 旧 `CN_Battle_Altar_WitheredLocust_Validation.tscn`、旧场景和旧资源登记已移出活动项目，不再作为当前美术基线。
- 旧资源不恢复；从备份独立恢复 38 个骨骼/动作源到 `tmp/test_assets/animation_sources/`，仅供新模型绑定参考。

第二章及后续资料片没有进入当前开发计划。现有 Godot 逻辑、战斗数据和 3D 表现脚本保留为技术基线；旧 5 对 3 运行时场景仅保留在项目外恢复备份中，不能把旧四职业和旧确定性规则误当作第一章正式实现。

2026-08-01 用户确认后续建筑、地形、植被、装饰和交互道具素材也默认采用“建模优先”规则：遵守 C 方案模块化手绘低多边形中国环境风格，以单体或清晰分离的模块套件生成，保持主体轮廓、底部接地、连接接口、可行走面、碰撞和遮挡边界可读；除非明确要求风格板，不生成用复杂场景遮挡结构的概念图。

2026-08-01 用户确认后续人物素材默认采用“建模优先、双手空置、无武器”规则：人物基础建模/`validation` 参考图使用正常比例、正面或近正交、轻微 A-Pose、完整全身和清晰关节分件；剑、刀、枪、弓、盾、法杖等武器改为独立资源，只有用户明确要求战斗或装备展示时才合成。此次仅更新美术与提示词规范，不替换已有角色素材。

2026-08-01 `TASK_065_hy20_mini_turbo_high_quality.md` completed: the stored Gen Mesh Only with Hy20 workflow now uses the installed Hunyuan3D 2 Mini Turbo loader with a 50-step, Guidance 8.0, octree-512, one-million-face, offload-safe quality profile.

2026-08-01 `TASK_064_hy20_turbo_steps_20.md` completed: the stored Hunyuan3D 2.0 standard Turbo workflow now uses 20 steps with Guidance 7.5; the currently running TRELLIS2 task was left untouched.

2026-08-01 `TASK_063_hy20_turbo_safe_quality_profile.md` completed: Hunyuan3D 2.0 standard Turbo now uses 100 steps and guidance 7.5 while retaining the RTX 3060 12 GB tested offload, octree, and decode chunking safeguards; stored workflow persistence was verified against the 3D Gen Studio startup path.

2026-08-01 `TASK_062_hy20_turbo_max_steps.md` completed: local 3D Gen Studio workflow `Gen Mesh Only with Hy20` now uses 100 generation steps for Hunyuan3D 2.0 Turbo quality comparison; model, seed, guidance, scheduler, preprocessing, and mesh decode settings were preserved.




2026-08-01 已初始化项目 Git 仓库并推送到 `https://github.com/a1147211355/perterRPG.git`：默认分支为 `main`，初始项目快照 commit 为 `1b74a8c`，当前本地 `main` 与 `origin/main` 同步。根目录 `.gitignore` 排除了 Godot 导入缓存、本地 Python/ComfyUI 虚拟环境、运行输出、临时目录和第三方嵌套仓库元数据；项目源码、Godot 场景、文档、任务记录、美术资源和 Mixamo 动作绑定资源已纳入首个远程快照。


2026-08-01 `TASK_056_mixamo_ranged_shield_charge_actions.md` 已完成：在 TASK_054 基础上从已登录 Mixamo 下载男性 Peasant Man 与女性 Peasant Girl 各 6 个 action-only 动作，新增 `shoot`、`shield_attack`、`shield_defend`、`charge_attack`、`charge_cast`、`heavy_attack`；来源分别为 `Shooting Arrow`、`Sword And Shield Attack (High Attack)`、`Sword And Shield Block Idle`、`Standing Aim Overdraw`、`Standing 2H Magic Attack 03`、`Heavy Weapon Swing`。所有新增文件为 FBX Binary、Without Skin、30 FPS，扩展库 `mixamo_action_library_expanded.blend` 在 Blender 5.2.0 LTS 中重载校验通过，男女各 16 个动作、共 32 个唯一 Action 数据块，Mixamo Rig 1.2.2 控制绑定约束/驱动校验通过。该资源仍为 validation，未接入当前项目 19 骨骼角色，也未覆盖 TASK_054、Godot 场景或现有角色文件；后续需用户确认盾牌挂点、武器穿插、根骨位移、动作过渡和重定向质量后，才进入 Godot 接入或 final 资源生产。

2026-08-01 `TASK_054_mixamo_male_female_action_library.md` 已完成：Blender 5.2.0 LTS 已安装并启用 Mixamo Rig 1.2.2；在独立 `tmp/test_assets/3d/characters/external/mixamo_validation/TASK_054/` 建立男性 Peasant Man 与女性 Peasant Girl 两套 action-only 动作库，各含 `idle`、`walk`、`run`、`attack`、`defend`、`cast`、`hit`、`death`、`escape`、`jump`，下载格式为 FBX Binary、Without Skin、30 FPS。`mixamo_action_library.blend` 已保存两套 Mixamo 标准骨架和控制绑定，重载校验通过，共 20 个唯一 Action 数据块；`walk`/`run`/`jump` 使用原地策略。该资源仍为 validation，未接入当前项目 19 骨骼角色，也未覆盖现有 Godot 场景或角色文件；后续需用户确认动作姿态、脚底、比例和当前角色重定向质量后，才进入 Godot 接入或 final 资源生产。









2026-07-31 `TASK_047_spar3d_local_comfyui_workflow.md` 已完成 SPAR3D 独立流程：创建 `third_party/comfyui_spar3d/` 隔离 ComfyUI/Python 环境，使用 RTX 3060 12GB 的 `SPAR3D_LOW_VRAM=1`，独立服务端口为 8189。官方 `SPAR3DLoader`、`SPAR3DSampler`、`SPAR3DSave`、`LoadImage` 节点已通过服务注册检查；官方工作流副本和 12GB 预设分别位于 `workflow/spar3d_example_official.json`、`workflow/spar3d_3060_12gb.json`，启动脚本和授权说明位于 `workflow/start_spar3d_comfyui.ps1`、`workflow/SPAR3D_LOCAL_SETUP.md`。Hugging Face 账户 `linlane` 已获授权并完成 7.33GB 模型下载。原生 Windows `uv_unwrapper` 和 `texture_baker` 在实际网格上触发访问冲突，已分别改用 `xatlas` 和 NumPy/PyTorch 兼容路径。512 纹理分辨率低显存真实推理成功，约 36 秒输出 526KB GLB：`C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output\SPAR3D_validation_512_00001_.glb`，后续仍需 Blender/Godot 前台查看资产观感。




2026-07-31 `TASK_042` 追加验证：攻击准备/命中/回收姿势已降低过大的侧向翻转并增加右臂前伸，走路/跑步关键姿势的画面抽查通过；最新自动包与手动绑定包均通过 Godot 4.7.1 GLB 动画轨道回归和 World Editor 资产导入回归。当前不再继续扩大程序动作设计，最终武器跟手、服装穿插和动作观感以用户在 Preview3D/Godot 前台确认及手动权重修正为准。






项目当前状态记录

更新时间：2026-08-02

当前阶段：Pre-Alpha（设计初始化与技术原型阶段）

当前结论：

项目已经具备基础的 Godot 运行环境、3D 起始村镇技术原型、Blender 固定资产库和独立五人战斗 UI/规则原型，但尚未形成正式的 Alpha 可玩版本。当前正式产品方向为：3D、固定约 45° 摄像机、WOW 风格、仅使用中国元素的东方五人组队回合制 RPG；用户已确认“A 的东方 WOW 风格人物 + C 的模块化手绘低多边形建筑与地形”混合美术基调，非 Q 版比例、体积感、材质层次和强轮廓继续作为共同基线。核心设计、架构、内容数据库和编码规范已完成首轮基线确认；ART_GUIDE、AI_PROMPT_STANDARD、SYSTEM_ARCHITECTURE、CODING_STANDARD、AI_GAME_STUDIO_MANAGER 和地图管线均已同步 3D 目标。旧 2D 表现、地图数据、资源生产脚本、验证包及对应任务文档已按用户要求删除，后续不再作为任何参考。

2026-07-30 已完成 `TASK_037_confirm_hybrid_art_direction.md`：用户确认 A 方案人物与 C 方案建筑/地形的混合美术基调。混合参考图已保存至 `assets/generated/concept/qingxi_village_style_baseline_a_character_c_environment_01.png`，并记录 Prompt；`docs/ART_GUIDE.md` 已更新至 v2.4，`docs/AI_PROMPT_STANDARD.md` 已更新至 v1.5。该图为 `confirmed_style_baseline`，只用于风格与资源拆分参考，不是运行时最终资源。下一步仍需制作低成本角色、建筑和地形 `validation` 资源，在固定约 45° 镜头下验证比例、接地、材质尺度、碰撞、遮挡、导航和战斗可读性。

2026-07-30 已完成 `TASK_038_character_model_conversion_validation.md`：生成单角色 A-Pose 图生 3D 验证参考图 `assets/generated/validation/characters/qingxi_warrior_a_pose_validation_01.png`，并记录 Prompt。该图用于单图转 3D 的首轮形体测试，尚未转模、导出 GLB 或接入 Godot，资源状态保持 `validation`。


2026-07-30 已登记 MMORPG World Editor 平台扩展架构提案 `TASK_027_world_editor_platform_expansion.md`，新增 `docs/WORLD_EDITOR_ARCHITECTURE.md`。本提案将 WorldData v2 底座、Terrain、Asset Metadata、Prefab/Blueprint、Gameplay Layer、外部规则生成、AI World Designer、World Streaming 和地图验证拆为 `TASK_028`～`TASK_035`，并规定 `WorldData v1` 兼容读取、WorldData v2 分层契约、256m Chunk 复用、PackedScene 引用和 AI JSON 白名单边界。后续已按子任务开始实现数据基础；正式村庄场景仍未被修改，完整编辑器闭环也尚未完成。

2026-07-30 已完成 `TASK_028_world_data_v2_foundation.md`：新增 WorldData v2 schema 校验、v1/v2 兼容读取、v1 对象迁移 ID 和 v2 嵌套对象到现有编辑器扁平记录的适配；`WorldDataStore.load_world_json()` 已接入兼容层，新增显式 `save_world_v2_json()`，旧 `save_world()` 仍保持 v1 输出。新增 WorldData v2 无界面回归测试；Godot 4.7.1 编辑器加载、World Editor 原有四项回归和本任务测试通过。后续 Terrain、Prefab、Gameplay、Streaming、AI 规则和验证已分别完成第一轮数据基础，正式 v2 场景保存仍待后续。

2026-07-30 已完成 `TASK_029_terrain_editing_foundation.md`：新增单 Chunk 高度场、Raise/Lower/Flatten/Smooth/Terrace 高度笔刷、四层材质权重 Paint/Erase/Replace、FastNoiseLite 确定性地貌生成、河流中心线/水体多边形特征、Terrain JSON sidecar 和基础高度 `ArrayMesh` 构建。Terrain 无界面回归通过；Dock 已提供数据原型控件和视口连续高度笔刷/中心河流特征入口，材质 Shader、碰撞/导航生成、运行时水面和正式地图接入仍未实现。

2026-07-30 已完成 `TASK_030_asset_metadata_placement.md`：新增 Asset Metadata 注册表和 Placement Solver，兼容旧资源记录并规范化 kind、尺寸、适用区域、地面吸附、最大坡度、占地间距、连接点、LOD 和成本字段；非法尺寸、坡度规则、重复 ID、区域不匹配、占地重叠和连接点缺失可返回稳定错误码。无界面测试通过；Dock 拖放规则接入、metadata 编辑面板、连接点 Gizmo 和运行时 LOD 资源接入仍未实现。

2026-07-30 已完成 `TASK_031_prefab_gameplay_layer.md`：新增 Prefab/Blueprint 注册表、组件规范化、Prefab 实例记录和无 Mesh 复制的展开描述；建筑可描述模型、collision、navigation、NPC 出生点、交互点、装饰插槽、逻辑模板和连接点。新增统一 Gameplay Layer，支持 NPC 出生点、交互点、传送点、刷怪区域、触发区域、导航区域和水域，并支持按类型/Chunk 索引及跨记录引用检查。无界面测试通过；编辑器 Gizmo、运行时 Node 构建、当前青溪村接入仍未实现。

2026-07-30 已完成 `TASK_032_external_rules_ai_world_designer.md`：新增外部 JSON Rule Set schema、禁止脚本/命令字段扫描、白名单规则执行器和 AI World Designer 预览接口。规则支持 Prefab/资产线性布局、网格、确定性散布、Gameplay 输出和 Terrain 请求；同 seed 输出稳定，缺失引用被拒绝，AI 方案在用户确认前不会写正式地图。新增 `data/world_editor/rules/qingxi_village.json` 示例和无界面测试；Dock 已提供本地 Rule Set/AI JSON 校验预览入口，正式保存提交和外部服务调用仍未实现。

2026-07-30 已完成 `TASK_033_world_streaming_lod_visibility.md`：新增运行时独立 `scripts/map/world_stream_manager.gd` 和同步 `world_stream_runtime.gd`，支持 Chunk LOADING/PRELOADING/LOADED/UNLOADING/FAILED 状态、加载失败重试、预加载/卸载滞回、基础 PackedScene/primitive 实例化、LOD 距离选择、Chunk 和对象视距过滤。两个无界面测试通过；异步加载、节点池、遮挡查询和正式运行时场景接入仍未实现。

2026-07-30 已完成 `TASK_034_world_validation.md`：新增统一 World Validator，输出包含 code、severity、object_id、chunk_key、message 和 fix_hint 的报告，覆盖资源/Prefab/collision、悬空/埋入、占地重叠、连接点、Gameplay 引用、路径连通、Chunk 边界和性能预算。多故障无界面测试通过；真实物理、导航烘焙和实机性能采样仍未实现。

2026-07-30 已完成 `TASK_035_world_editor_pipeline_integration.md` 第一轮：新增 Pipeline Facade 串联 Terrain、资产注册、Prefab、Gameplay、外部规则/AI、WorldData v2、Validator 和 WorldStreamManager；Dock 已接入 Terrain 数据原型的高度/材质中心笔刷、seed 地貌生成、中心河流特征、预览网格、本地 Rule Set/AI JSON 校验预览和新验证器入口；WorldDataStore 新增显式 v2 JSON 写入。端到端无界面测试、编辑器脚本检查和编辑器无界面加载通过；Dock Prefab/Gameplay 专用编辑面板、Terrain 材质 Shader、碰撞/导航生成、运行时水面、异步运行时加载、正式运行时场景接入和前台地图 QA 仍未完成。

2026-07-30 已完成 `TASK_036_asset_import_pipeline.md` 第一轮：新增 Asset Import Pipeline，严格优先扫描 `res://Assets/`，兼容当前项目的 `res://tmp/test_assets/3d/`，递归识别 `.glb`、`.gltf`、`.tscn`；自动分析 Mesh、三角面、Bounds、Pivot、材质/贴图、骨骼、动画、LOD 和碰撞信息，并生成 `data/world_editor/asset_metadata/` 单资产 Metadata 与 `data/world_editor/asset_database.json` 统一索引。Dock 已接入扫描与分析、缩略图、AI 分类建议、Metadata 字段编辑和人工确认；确认后的字段在源文件未变化时不会被重复分析覆盖。`AssetAIClassifier` 当前使用可替换适配器和本地确定性回退，已生成结构化 AI 输入，但尚未接入外部视觉模型。Asset Import 无界面测试、编辑器无界面扫描/加载、Asset Metadata 与 World Editor Pipeline 回归通过；当前资产数据库包含 20 条扫描记录，均处于待确认状态，前台缩略图质量和外部 AI 服务仍待后续确认。

2026-07-30 已创建并完成 `TASK_025_godot_scene_generation_plugin.md` 第一阶段：建立 `addons/mmorpg_world_editor/` Godot 4 `EditorPlugin` 框架、内置工具菜单入口、可停靠编辑器面板、资源分类占位树、原生 `SubViewport` 3D 预览和 Node3D 选择属性占位面板。当前只完成 UI 框架，资源扫描、拖拽实例化、摆放工具、JSON 保存、程序化生成、Chunk 和植被刷子均保持待开发；旧实验性 `addons/scene_generator/` 保留但已不再作为启用入口。Godot 4.7.1 无界面插件加载检查通过，待用户前台确认 Dock 布局。

2026-07-30 已完成 `TASK_025` 第二阶段：MMORPG World Editor 现在优先扫描 `res://Assets/`，并兼容当前项目的 `res://tmp/test_assets/3d/`；支持 `.glb`、`.gltf`、`.tscn` PackedScene 资源读取、manifest 元数据、Buildings/Trees/Rocks/Props/NPC/Effects 分类、3D 缩略图、点击预览和拖入插件预览视口实例化。实例对象保留 PackedScene 引用并记录 asset metadata，不复制 Mesh。第三阶段的主编辑器视口摆放工具、快捷键、吸附、复制、删除和撤销尚未实现；本阶段无界面编辑器检查和现有回归测试通过，待用户前台验证资源库与拖拽观感。

2026-07-30 已完成 `TASK_025` 第三阶段：MMORPG World Editor 插件预览场景现在支持对象列表选择、3D 预览对象点击选择、W/E/R 移动/旋转/缩放工具、鼠标拖动变换、Position/Rotation/Scale 数值编辑、0.5m/1m/5m 网格吸附、Ctrl+D 复制、Delete 删除和 Godot EditorUndoRedoManager 撤销。当前操作范围仍是插件预览场景，不直接修改正式游戏场景；第四阶段将负责 Godot 场景与 JSON 双重保存和重建。Godot 4.7.1 无界面编辑器检查、项目启动和现有回归测试通过，待用户前台确认操作手感。
2026-07-30 已完成 `TASK_025` 第四阶段：MMORPG World Editor 现在可将当前预览对象同时保存为独立 Godot 场景和 `WorldData/<map_name>.json`，并可从 JSON 重建 PackedScene 实例、变换和对象 metadata；保存场景保留原始 PackedScene `ExtResource` 引用，不自动覆盖正式主场景。已加入保存路径输入、JSON 重建和打开保存场景入口；新增保存回归测试。Godot 4.7.1 保存测试与编辑器加载烟雾检查通过，待用户前台确认保存/重建流程。

2026-07-30 已完成 `TASK_025` 第五阶段：MMORPG World Editor 新增确定性程序化地图生成器，支持 Chinese Village、Forest、Mountain、City 四种地图类型，以及地图尺寸、建筑数量、树木密度和随机种子参数。生成规则包含道路、靠路建筑、避开道路与建筑的树木、建筑周边装饰和 NPC 出生点；道路以程序化 Node3D 对象保存，资产对象继续保留 PackedScene 实例引用。Dock 已接入生成参数面板，结果可继续使用摆放工具编辑，并可通过第四阶段的 Godot 场景 + JSON 流程保存和重建。新增生成器无界面回归测试；脚本检查、生成测试、保存测试、项目启动、编辑器加载烟雾检查和既有回归测试均通过。当前待用户统一前台确认，第六阶段 World Map/Chunk 尚未开发。

2026-07-30 已完成 `TASK_025` 第六阶段：MMORPG World Editor 新增 `world_map/world_map_manager.gd`，以 256m × 256m 为 Chunk 边界，支持负坐标、按对象位置划分、创建空 Chunk、加载、卸载、active Chunk 和编辑状态。Dock 已加入 Chunk 坐标、对象划分、Chunk 列表、创建/加载/卸载/编辑入口；卸载只移除当前预览节点，Chunk 对象记录仍保留，加载时恢复普通 Node3D、PackedScene 引用和程序化道路。保存前会同步已加载 Chunk 的编辑，并把所有 Chunk 对象一起纳入 JSON 保存，避免卸载数据丢失。新增 Chunk 无界面测试；Chunk、生成器、保存、编辑器加载烟雾、项目启动和既有回归测试均通过。当前待用户统一前台确认，第七阶段植被散布尚未开发。

2026-07-30 已完成 `TASK_025` 第七阶段：MMORPG World Editor 新增 `vegetation/vegetation_painter.gd`，支持选择 Trees 资源、按当前 Chunk 生成植被、密度、随机旋转、随机缩放、缩放变化幅度和随机种子；植被以 `MultiMeshInstance3D` 保存和预览，单个 Chunk 最多 10000 棵树。道路附近通过降低接受率减少树木，河流对象通过提高接受率增加植物；植被对象保留源树木 `asset_path`、Chunk metadata 和实例变换，JSON 重建会重新生成 MultiMesh。新增植被无界面测试，已通过 10000 实例、确定性、道路规则和保存/重建验证；插件脚本检查、编辑器加载烟雾、项目启动、Chunk/生成器/保存及既有回归测试均通过。TASK_025 七个阶段的代码切片已完成，待用户统一前台验收。

2026-07-30 已创建并完成 `TASK_026_map_editor_workflow_upgrade.md` 的第一轮工作流升级：MMORPG World Editor 版本提升至 0.8.0，增加固定顶部工具栏（撤销、重做、保存、验证、聚焦和视图切换）、场景编辑/地图数据/Chunk/植被标签页、资源搜索与结果计数、按类别分组的场景对象树与搜索、持续视口相机（中键平移、Alt+左键旋转、滚轮缩放、F/Home 聚焦、透视/正交顶视）、可见网格/坐标轴、选中地面环和未保存状态摘要；新增轻量资产引用、变换、Chunk 和植被数量验证。改造只作用于插件内部预览场景，不修改 WorldData 字段或正式村庄场景。当前已完成静态 API 核对，待 Godot 4.7.1 环境执行插件加载、现有回归和前台手感验收；本次命令行环境未发现可调用的 Godot 可执行文件。

2026-07-28 曾短暂建立外部 2D 玩法验证路线；该路线及其原型工作目录、说明文档和任务文档已于 2026-07-29 按用户要求删除，不再作为项目参考。

2026-07-29 用户再次修正美术与产品定位：正式方向不采用 Q 版，也不再以《梦幻西游》式画面作为主要参考，改为 WOW 风格的 3D 东方 RPG；探索和战斗继续使用固定约 45° 摄像机，文化元素限定为中国元素。WOW 风格仅借鉴体积感、材质层次、强轮廓和史诗氛围，不复制《魔兽世界》或其他作品的具体资产。已新增 `TASK_007_wow_chinese_art_direction_document_sync.md`，并同步更新权威设计、架构、美术、Prompt、地图管线和任务文档；旧 2D/2.5D 运行时内容已清除，第三方仓库仅保留为不接入的许可证存档。

2026-07-29 用户指定下一战斗表现切片：建立独立 3D 战斗场景，敌方位于画面左侧、玩家五人位于画面右侧，双方以固定约 45° 镜头斜向朝向战场中心。已创建 `TASK_020_3d_battle_formation_scene.md`，并同步更新 `BATTLE_DESIGN`、`SYSTEM_ARCHITECTURE` 和 `ART_GUIDE` 的表现层边界。该任务只借鉴传统国产回合制的敌我左右与斜向构图，不改变项目 WOW 风格纯中国元素方向，不引入位置战斗规则、地图传送或最终美术资源。

2026-07-29 已执行 `TASK_021_battle_trial_npc_entry.md`：在青溪村 `BattleEntry` 附近新增“战斗试炼使”，复用现有右键 NPC 对话，在对话框中增加“进入试炼”按钮，并通过村庄表现脚本加载新的独立真人模型 `5 对 3` 3D 战斗场景。已通过 Godot 4.7.1 场景加载、3D 场景结构/左右关系、规则/边界/人物/任务/背包后台回归；任务进入待用户前台确认，战斗结束返回村庄和正式 `GameFlow` 仍未实现。

2026-07-29 已执行 `TASK_022_battle_model_action_animation.md`：为 3D 战斗真人模型接入攻击前冲、防御姿态、受击闪动、倒地和逃跑后撤表现；攻击/防御由 `BattleCoordinator` 事件驱动，“逃跑演示”只播放表现不改变规则。`battle_3d_action_headless_test.gd` 已通过，正式骨骼动作资源和前台观感仍待用户确认。

2026-07-29 用户根据战斗截图进一步明确：当前优先保证敌我双方分散排列，不考虑阵法或前后排。已创建 `TASK_023_battle_wide_spread_layout.md`，将双方 3D 表现锚点调整为同一深度的宽间距横列，并提高屏幕间距回归阈值；不修改战斗规则和动作系统。

2026-07-29 `TASK_023` 后台验证通过：`battle_3d_scene_headless_test.gd`、`battle_3d_action_headless_test.gd`、`battle_headless_test.gd` 和 `battle_edge_cases_test.gd` 全部通过；当前仅剩用户批准的前台画面确认。

2026-07-29 用户进一步反馈实机画面仍像一条水平线，不符合目标构图。已创建 `TASK_024_battle_staggered_depth_layout.md`，将双方槽位改为宽间距、纵深交错的视觉列阵；纵深只用于表现，不引入阵法或位置战斗规则。后台场景、动作和战斗回归均通过。

设计评审进展：

2026-07-26 已确认 GAME_DESIGN 的核心产品方向：初始阶段以单机验证玩法，长期目标为多人在线 RPG；标准战斗队伍为五人，初始单机调试由玩家直接操作完整五人队伍；玩家需要创建姓名、职业和外观；初始验证只使用一个村庄打通整体玩法；战斗采用独立场景的传统回合制形式，并采用“全队先下指令、再统一结算”的回合结构，行动顺序以 SPD 从高到低执行，同速按固定队伍位置排序；初始行动集为普通攻击、职业技能、防御、治疗或辅助；基础职业方向增加坦克，形成战士、坦克、法师、辅助四类定位；首轮调试阵容固定为 1 坦克、1 战士、2 法师、1 辅助；坦克核心职责确定为承受伤害和保护队友，首个核心技能为“护卫”；战士定位确定为稳定近战输出，首个核心技能为“破甲”；法师首个核心技能确定为多目标范围法术；辅助首个核心技能确定为“治疗”；首轮敌方配置固定为 3 名普通敌人，采用 5 对 3 的简单 AI 测试战斗；敌方优先攻击当前生命值最低的角色，同生命值按固定队伍位置判断，不加入随机目标；初始基础属性确定为 HP、MP、ATK、DEF、SPD，暂不加入暴击、闪避和抗性等复杂属性；普通攻击基础伤害采用 max(1, ATK - DEF)，破甲通过降低有效 DEF 提升后续伤害；初始 MP 规则确定为普通攻击和防御免费，职业技能、范围法术、治疗和辅助技能消耗 MP，MP 不足时不能使用，初始版本不加入技能冷却；嘲讽不作为必要机制。剧情和复杂任务暂时后置。

当前优先级已从清理旧 2D 内容转为：完成 3D 扩展起始村镇、玩家操作、人物成长、背包、任务管理和最小 NPC 交互的 Godot 前台确认，再继续项目自有核心玩法闭环和 3D 目标架构拆解。旧 `TASK_002`/`TASK_003` 已删除，不再扩展；开发计划仍按约定暂缓更新。

2026-07-29 用户要求清除所有原有 2D 项目内容并开始制作 3D 初始村镇。已创建 `TASK_010_clear_2d_build_3d_starting_village.md`，完成旧 2D 内容盘点、删除清单、Blender 固定资产合同和 Godot 接入合同。旧 2D 场景、表现脚本、地图数据、资源生产脚本、验证包及 `TASK_002`/`TASK_003` 已删除；战斗规则、队伍、数据和测试模块保留。随后 Blender MCP 已完成第一栋中国木构民居和七项村镇基础固定资产，已导出 `.blend`、`.glb`、预览图/manifest；Godot 已建立 `scenes/3d/starting_village.tscn`，接入地形、牌坊、石桥、住宅、井、灯笼、竹丛、树木、碰撞和固定镜头，并通过 GLB 导入与主场景无界面启动检查。当前村镇资产仍为 `validation`，等待用户前台确认。

2026-07-29 已创建并执行 `TASK_011_expand_starting_village_10x.md`：在不覆盖原 starter 资产库的前提下，通过 Blender MCP 新增 10 项独立 `.blend`/`.glb` 固定资产，包括 100m × 70m 扩展地形、草地、流水、池塘、木桥、住宅 B、茶馆、仓房、祠堂和芦苇；扩展面积为 7000m²，约为原 660m² 基线的 10.6 倍。Godot 已组装 `scenes/3d/expanded_starting_village.tscn` 并设为当前主入口，复用原有房屋、树木、竹丛、灯笼、水井、牌坊和石桥。所有新增资产仍保持 `validation`，已通过 Blender 布局预览、Godot 导入和无界面启动检查，等待用户前台确认。

2026-07-29 已创建并执行 `TASK_012_player_3d_controller_and_character.md`：完成东方 WOW 风格、非 Q 版、蛮力型玩家验证资产 `CN_Player_Warrior_Brute_A`，独立保存 19 骨骼 `.blend`、带 `idle`/`walk` 动画的 `.glb`、预览图和 manifest；Godot 已新增 `scenes/3d/player.tscn` 与 `scripts/3d/player_controller.gd`，接入 `CharacterBody3D`、Capsule 碰撞、重力、WASD/方向键、移动朝向和动作切换，并实例化到扩展村镇主场景。固定角度摄像机跟随玩家平移但不随输入旋转。Quaternius Universal Animation Library Standard 已归档为 CC0 外部参考，当前运行时使用项目自有动画。Godot 导入、主场景无界面启动和玩家移动烟雾测试均通过，任务进入待用户前台审核，所有角色资产保持 `validation`。

2026-07-29 已创建并完成 `TASK_013_player_pose_and_camera_readability.md`：针对前台观察发现的玩家横躺和镜头过高问题，在 `scenes/3d/player.tscn` 的 `Visual` 实例层增加 90° 轴向旋转补偿；将扩展村镇固定镜头跟随偏移调整为 `Vector3(24, 32, -16)`，观察目标偏移调整为 `Vector3(0, 1.5, 4)`。Godot 4.7.1 前台画面确认角色恢复站立、人物结构和主要武器清晰可辨，镜头仍保持固定斜俯视；`scripts/tests/player_headless_test.gd` 回归通过。角色资产和 manifest 仍保持 `validation`。

2026-07-29 已创建并完成 `TASK_014_camera_zoom_and_direction_alignment.md`：将扩展村镇镜头进一步拉近并切换到左侧观察，跟随偏移调整为 `Vector3(-18, 24, -12)`，观察目标偏移调整为 `Vector3(0, 1.5, 3)`，保持约 45° 固定斜俯视；玩家视觉朝向增加 180° 补偿，移动方向断言通过。前台画面确认人物尺寸和可读性提升。当前项目仍没有鼠标点地移动逻辑，本任务未新增该系统。

2026-07-29 已创建并完成 `TASK_015_camera_relative_wasd_direction_fix.md`：修正固定镜头切换后 WASD 仍沿旧世界轴移动的问题。玩家控制器现在读取同级 `Camera3D` 的水平 forward/right basis，将 W/S 映射到镜头前后方向、A/D 映射到镜头左右方向，并使用 `atan2(-x, -z)` 统一角色 local `-Z` 朝向；无摄像机的独立测试场景保留世界轴回退。Godot 4.7.1 玩家无界面回归测试和主场景启动检查通过，人物移动切片可以收尾。

2026-07-29 已完成 `TASK_016_jump_occlusion_terrain_npcs.md`：玩家接入空格跳跃和按下沿兼容，扩展村庄加入建筑遮挡渐隐、程序化丘陵/田地/杂物和 3 个静态 NPC 验证实体；`player_headless_test.gd` 回归通过，所有新增内容仍保持 `validation`。

2026-07-29 已完成 `TASK_017_run_bridge_click_dialogue.md`：玩家接入 Z 键走路/跑步切换（正式 `run` 动画优先、现有 `walk` 动画加速回退）、左键点地移动；水系碰撞拆出石桥/木桥通路并用坡面碰撞保证实际可走；地图四边加入不可见边界墙；NPC 增加右键射线交互和底部对话框，复用角色正面验证图作为临时立绘。Godot 4.7.1 无界面回归已通过。

2026-07-27 已确认初始技能效果结构：每个技能拥有独立 Power 参数；直接攻击技能使用 max(1, ATK + Power - DEF)；范围技能对每个目标分别计算；治疗量不超过目标缺失的 HP；护卫和破甲初始只产生保护或减防效果，不额外造成伤害；初始版本不新增独立魔法攻击力或治疗力属性。

2026-07-27 已确认首轮核心技能参数：护卫 MP10、持续1回合；破甲 MP10、目标 DEF-5、持续2回合；范围法术 Power2、MP20、目标为全部敌人；治疗 Power25、MP15、目标为1名队友。护卫保护比例和伤害转移比例仍待战斗测试。

2026-07-27 已确认首轮测试数值基线：坦克 HP180/MP60/ATK16/DEF20/SPD6，战士 HP130/MP50/ATK24/DEF12/SPD8，法师 HP90/MP100/ATK26/DEF7/SPD10，辅助 HP110/MP90/ATK12/DEF9/SPD9，普通敌人 HP100/MP0/ATK18/DEF8/SPD7；玩家方 1 坦克、1 战士、2 法师、1 辅助，对战 3 名同基础数据的普通敌人，目标战斗时长为 3～5 回合。

2026-07-27 已确认首轮状态范围：初始战斗只启用护卫保护和破甲减防；攻击提升、防御提升、中毒、灼烧、减速、眩晕、沉默等状态后置。

2026-07-27（历史 2D/Q 版基线，已被 2026-07-29 方向替代）已确认首轮美术制作基线并更新 ART_GUIDE v1.3：探索和独立战斗场景统一采用 45° 斜俯视、具有等距感的 2D 视角，但不要求严格数学等距；整体风格暂定为清晰 HD 手绘的东方幻想和中国传统村镇方向，使用可读的 Q 版比例，排除西方城堡、现代建筑、科幻机械、强识别的日本文化符号、像素块状画风和写实 3D 概念图；当前运行时角色可见高度约 24～32 px、脚底占地宽度约 12～22 px、普通建筑可见高度约 120～200 px；探索角色采用八方向 Idle/Walk，战斗使用固定镜头和固定站位，优先制作固定方向的 Idle、Attack、Skill、Hit、Down；初始外观采用体型、发型、服装颜色和少量装饰的预设组合，不制作复杂捏脸；战斗场景与村庄保持同一材质语言，但优先保证目标、行动、伤害、治疗、护卫和破甲等信息清晰；新增最终资源生产前的简单 `validation` 资源验证门槛。上述画风、视角和比例仍需通过 Godot 实机测试，由实机可读性和用户确认结果决定是否调整。
2026-07-27 已确认最终美术资源生成前的动作验证规则，并更新 ART_GUIDE v1.4、AI_PROMPT_STANDARD v1.3、VERSION_CONTROL v1.3 和 AI_GAME_STUDIO_MANAGER v1.4：角色动作必须使用低成本 `validation` 资源逐项验证 Idle、Walk/Run、Attack、Skill、Hit、Down/Death 的关键姿态、动作过渡、播放速度、循环方式、结束状态、脚底锚点和游戏内可读性；如果某动作不适用，必须在验证记录中明确说明；全部必需动作和比例验证通过并经用户确认后，才允许生成 `final` 最终美术资源。

2026-07-27 已确认系统架构基线并更新 SYSTEM_ARCHITECTURE v1.1：架构划分为表现层、流程与会话层、规则与领域逻辑层、数据与持久化层；新增五人队伍、BattleSession、BattleCoordinator 和战斗规则/结算模块边界；战斗核心固定为“收集全队指令、敌方 AI 选指令、锁定、按 SPD 排序、逐个结算、回合结束、胜负判断”；静态 Resource、地图 JSON、运行时状态和存档数据分离；当前由本地控制器统一操作五人，未来通过可替换控制器接入多人在线和服务器权威结算；当前不实现网络代码，现有单人单敌人 BattleController 继续视为技术原型。

2026-07-27 已确认内容数据库基线并更新 GAME_CONTENT_DATABASE v1.2：本文定位为内容登记与索引规范，不重复维护战斗公式、完整数值或剧情；已确定 `debug`、`prototype`、`confirmed`、`planned`、`deprecated` 五种内容状态和稳定 ID 规则；首轮有效内容包括一个村庄地图、五人调试队伍、三名普通敌人、六项基础/核心技能和一个 5 对 3 调试战斗配置；角色定义、技能定义、队伍预设和战斗配置分离；已登记五人调试 Resource、技能 Resource 和 encounter JSON 的实际来源；玩家创建数据与首轮调试队伍暂时分离；正式 NPC、剧情、任务、装备、掉落、宠物和复杂内容后置；现有单人原型 Resource ID 保留兼容，不覆盖旧资源。

2026-07-27 已确认编码规范基线并更新 CODING_STANDARD v1.1：新增表现层、流程与会话层、规则与领域层、数据与持久化层的依赖约束；统一实际目录、命名、静态类型、Resource/JSON/运行时状态分离、信号和会话通信、Manager/Resolver 职责；补充五人战斗的指令、结算、确定性排序和无冷却编码边界；明确错误处理、数据校验、存档边界、无界面检查、Resource 检查、战斗可重复性测试和 AI 修改流程；允许旧原型保留，但新增代码不得继续扩大原型脚本职责。

2026-07-27 已完成首轮核心文档一致性同步：GAME_DESIGN 更新为 v1.2，BATTLE_DESIGN 更新为 v2.10，NUMERICAL_DESIGN 更新为 v0.4；已清理职业、外观、指令提交、技能冷却、破甲参数、范围法术、治疗参数和旧开发阶段等滞后表述；真正未决的护卫保护比例、正式奖励、成长曲线、职业扩展、UI 皮肤和长期地图生产流程仍保留为待讨论内容。
2026-07-28 已更新 GAME_DESIGN 为 v1.3：曾将“最小主线节点/对话/奖励连接”和“临时装备属性验证”加入单机玩法验证范围；该外部原型路线已于 2026-07-29 清理。

2026-07-27 已更新 AI_PROMPT_STANDARD v1.2：明确按任务类型读取项目文档、区分已确认与待验证内容、使用稳定内容 ID、遵守当前五人战斗边界；新增 `validation` 简单验证资源与 `final` 最终资源的两阶段生成流程，要求先验证动作、帧布局、锚点、比例、碰撞和可读性，并在用户确认后才进入最终资源生产。

2026-07-27 已更新 VERSION_CONTROL v1.2：记录当前工作区尚未初始化 Git；补充项目、文档、数据、资源和 Git 的版本层级；明确任务生命周期、`validation` 简单验证资源到 `final` 最终资源的版本追踪、用户确认节点、无 Git 时的替代追踪方式和安全回滚规则。

2026-07-27 已更新 AI_GAME_STUDIO_MANAGER v1.3：同步当前单机五人调试、未来多人在线、简单美术验证门槛、内容 ID 登记、任务文件、无 Git 交付和文档状态更新规则；明确最终美术资源必须在简单验证资源通过并经用户确认后才可生产，同时明确用户最终决策权、Codex 审核职责、OpenCode 实现职责以及制作人、设计、架构、美术、数值和 QA 角色边界；新增默认后台无界面调试，前台测试需用户明确批准的执行规则。

2026-07-27 已根据新增动作验证要求同步美术生产规范：ART_GUIDE 更新为 v1.4，AI_PROMPT_STANDARD 更新为 v1.3，VERSION_CONTROL 更新为 v1.3，AI_GAME_STUDIO_MANAGER 更新为 v1.4；今后必须在 `final` 最终美术资源生产前，使用 `validation` 资源逐项完成待机、Walk/Run、攻击、技能、受击、倒地/死亡的关键姿态和播放过渡验证，并记录动作矩阵、实机结论和用户确认结果。

2026-07-27 已完成首轮战斗原型实机验证准备审计：Godot 4.7.1 编辑器无界面加载和独立五人战斗原型运行检查通过；旧单人表现入口随后随 2D 清理删除，五人调试场景仍位于 `scenes/battle/debug_5v3_battle.tscn`，规则层、数据层和占位 UI 未被删除。当前 3D 主场景已切换为起始村镇，但尚未完成用户参与的镜头、比例、操作和碰撞确认。

2026-07-27 已登记 `tasks/TASK_001_five_member_battle_prototype.md`：任务目标为接入首轮五人组队对三名普通敌人的独立战斗原型，覆盖整队指令、敌方 AI、锁定、SPD 排序、逐个结算、胜负判断以及六项初始行动/技能；任务当前状态为“开发中 / 规则层、数据层与占位 UI 第一切片”，不包含联网、剧情、任务、背包、成长、奖励或大规模美术生产。

2026-07-27 已完成 `TASK_001` 架构审核：确认 `PartyState`、`BattleSession`、`BattleRules`、`BattleResolver`、`BattleAI`、`BattleCoordinator` 和战斗 UI 的文件映射与职责边界；确认旧版单人战斗原型保留、村庄主场景不切换、主规则不依赖 UI；防御减伤、护卫分配和状态计时以可配置的原型临时规则进入首轮测试，正式规则仍待战斗数据和用户后续确认。当前已完成规则层、数据层和占位 UI 第一切片，尚未接入最终美术资源。

2026-07-27 已完成 `TASK_001` 第一轮规则与数据回归：无界面测试通过未装备技能拒绝、首轮行动顺序（SPD 降序及同速固定位置）、护卫跨回合分担和第二回合结算；边界测试通过旧回合指令、未知行动类型、MP 不足、错误目标、胜利/失败和重开；同时保留最近一次行动顺序供调试 UI 和状态快照追溯；目标战斗场景、旧版单人战斗场景和项目主场景后台启动回归均通过。可视化检查确认 1280×720 下五人/三人列表、指令栏、阶段和日志可见，后续仍需用户实际操作确认。

2026-07-27 已获用户明确批准并完成一次 Godot 前台操作测试：在 `peterRPG (DEBUG)` 的 1280×720 五人战斗场景中，完成坦克护卫、战士破甲、法师范围法术、法师普通攻击和辅助治疗（指定战士目标）的一轮整队指令；提交计数、目标选择、MP 消耗、敌方 HP、破甲状态、坦克护卫状态、SPD 行动顺序和战斗日志均正常，进入第 2 回合；点击重新开始后恢复第 1 回合和初始 HP/MP。该测试确认的是战斗 UI 与操作闭环，不代表人物动作、最终比例或最终美术资源已通过验证。

2026-07-27 已完成用户批准的村庄场景前台初步观察：Godot 4.7.1、1280×720 下青溪村地图、建筑、道路、水域、桥梁和场景提示均能完整显示；已有角色 Idle/Run 资源可以显示，但运行时角色在当前镜头中尺寸较小，初始出生位置位于画面下方河道/水域附近，需要继续确认出生点与可行走区域的关系。通过自动化窗口注入 WASD/方向键后，未获得足以确认镜头或角色位置变化的视觉证据；这不能直接判定移动代码或碰撞代码失败，需用户在实际前台操作中复核移动、跑步连续性、脚底贴地和碰撞。此次观察只作为 `validation` 记录，不冻结画风、人物/建筑比例，也未进入最终美术资源生产。

2026-07-27 的旧 2D 镜头与布局验证记录已随 `TASK_002` 删除；当前不再维护其 `Camera2D`、Node2D 地图或旧布局数据，新的镜头合同由 `scenes/3d/expanded_starting_village.tscn` 的固定 `Camera3D` 承担，`starting_village.tscn` 仅保留为小型基线验证场景。
2026-07-27 的旧 2D 参考图复刻记录已随 `TASK_003`、旧地图数据和验证包删除；保留在 `assets/generated/concept/` 的概念图只作为非运行时的 3D 风格参考，不作为地图数据或运行时入口。

2026-07-28（历史地图管线决策，已被 2026-07-29 WOW 方向替代）用户提供《梦幻西游》实机截图并调整长期地图生产方向：目标不再是由 AI 生成或复刻完整地图，而是由 AI 生产可复用的基础地形、道路/水岸 TileSet、地台/台阶/围墙/桥梁结构件、分层建筑 PackedScene 和透明装饰/交互道具，再由用户在 Godot 中自行组装地图。已新增 `docs/MAP_ASSET_PIPELINE.md` v0.1 和 `TASK_004_modular_2_5d_map_asset_pipeline.md`，并将 ART_GUIDE 更新为 v1.7。长期运行时采用 `TileMapLayer + PackedScene + Y 排序 + 独立碰撞/入口/遮挡/场景钩子` 的混合模式；《梦幻西游》截图仅用于分析镜头、Q 版比例、空间层次和可读性，不复制具体资源，也不声称掌握网易未公开的私有制作流程。首批只制作最小 `validation` 素材包和素材目录场景，不制作完整村庄。
2026-07-28 的外部开源玩法验证尝试已在 2026-07-29 清理；`third_party/open_rpg_candidates/` 仅作为未接入项目的第三方源码/许可证存档保留，不属于当前开发路线。旧 2D/2.5D 地图验证包、地图数据和旧村庄运行时资源已删除；`TASK_004` 与 `docs/MAP_ASSET_PIPELINE.md` 仅保留并维护为当前 3D 模块化生产合同，不包含可运行的旧 2D 资源。

2026-07-29 已完成 `TASK_009` 首轮生成：按用户提供的英文 Prompt 生成青溪村 3D 正式方向初始场景概念参考图，保存至 `assets/generated/concept/misty_valley_village_start_concept_01.png`，内容 ID `art.concept.misty_valley_village_start_01` 已登记为 `prototype`。QA 对照结论：中国元素、江南水乡氛围、WOW 风格化方向、负面约束全部通过；已记录构图视角（低角度平视而非固定约 45° 斜俯视）、部分元素缺失（水车/稻田/瀑布/石井/集市广场/木码头）和材质偏影视级三项偏差。该图为非运行时风格参考，不能替代 Godot 实机 3D 验证，待用户确认后提升为 `confirmed` 风格基准或生成修正变体。

2026-07-29 已完成 `TASK_018_character_system_simple_quest.md`：新增 `character.player.qingxi_warrior` 单人探索人物验证资料、运行时人物状态、C 键人物面板、等级/经验/铜钱/基础属性成长和右上角任务追踪器；新增 `quest.qingxi.field_request_01` 简单任务，流程为村长接取 → 田地管事推进 → 村长回报，完成后奖励 120 经验和 20 铜钱并触发等级提升。任务状态暂不持久化，探索人物奖励尚未同步到战斗 `ActorState`；相关内容已登记为 `prototype`。

2026-07-29 已完成 `TASK_019_inventory_quest_management.md`：新增 `ItemData`、`InventoryState`、`InventorySystem` 和小还丹/稻种两个验证物品；任务逻辑抽取为通用 `QuestManager`，保留 `VillageQuestSystem` 作为村庄任务注册适配层；新增 B 键背包面板和 J 键任务日志。现有“田边的求助”完成后会发放经验、铜钱和 2 个小还丹，奖励进入人物与背包运行时状态；背包、任务和物品均暂不持久化。

---

## 一、项目基础

- 引擎：Godot 4.7.1。
- 项目类型：3D WOW 风格、固定约 45° 摄像机、仅使用中国元素的东方五人组队回合制 RPG（非 Q 版）。
- 当前主场景：`scenes/3d/expanded_starting_village.tscn`。
- 小型基线验证场景：`scenes/3d/starting_village.tscn`。
- 独立资产验证场景：`scenes/3d/starting_village_house_validation.tscn`。
- 当前窗口基准：1280×720。
- 项目可以被 Godot 编辑器加载，并已完成主场景和战斗场景的无界面启动检查。

---

## 二、已完成的技术原型

### 1. 项目与玩家

- Godot 项目结构已建立，当前主入口为 3D `Node3D` 扩展起始村镇。
- 起始村镇已建立 `PlayerSpawn`、`BattleEntry` 和 `VillageExit` 标记，并实例化 `CharacterBody3D` 玩家；玩家支持 WASD/方向键移动、地面碰撞和 `idle`/`walk` 动作切换。
- 旧 `CharacterBody2D` 玩家移动和动画原型已随 2D 内容清理，不再作为当前运行时实现。

相关文件：

- `scenes/3d/expanded_starting_village.tscn`
- `scripts/3d/expanded_starting_village.gd`
- `scenes/3d/player.tscn`
- `scripts/3d/player_controller.gd`
- `tmp/test_assets/3d/characters/player/player_character_asset_manifest.json`
- `scenes/3d/starting_village.tscn`（小型基线）

### 1.1 人物系统与任务

- `PlayerCharacterData` 保存玩家探索人物的稳定 ID、姓名、职业、初始属性和成长参数；`PlayerCharacterState` 保存本次运行的等级、经验、铜钱和属性。
- `PlayerCharacterSystem` 已作为 `Player/CharacterSystem` 接入主玩家场景；`C` 键打开人物面板，面板显示姓名、职业、等级、经验、铜钱、HP、MP、ATK、DEF、SPD。
- `VillageQuestSystem` 已接入扩展村镇；`VillageQuestTracker` 显示“田边的求助”任务状态，右键村长、田地管事和村长可以完成最小任务链。
- 任务奖励进入人物运行时状态，当前不写入存档、不修改战斗规则，也不替代正式玩家创建和成长设计。
- `InventorySystem` 已接入玩家场景；`B` 键显示容量、物品数量、分类和描述，任务奖励可以增加背包物品。
- `QuestManager` 已提供多任务注册、步骤推进、状态快照、任务日志和奖励发放接口；当前村庄只注册 1 条 `prototype` 任务。

### 2. 村庄地图

- 已通过 Blender MCP 建立并导出起始村镇基础资产与扩展资产：扩展地形、草地、流水、池塘、木桥、住宅 B、茶馆、仓房、祠堂、芦苇，以及原有主路、中央广场、牌坊、石桥、住宅 A、水井、灯笼、竹丛和树木。
- 当前 Godot 主场景为 `expanded_starting_village.tscn`，尺寸约 `100m × 70m = 7000m²`，包含中央村镇核心区、南北/东西道路、水系、两处池塘、草地边缘和多种建筑实例；面积约为原 `30m × 22m = 660m²` 小型基线的 10.6 倍。
- 所有新增模型按独立 Blender 集合、独立 `.blend`/`.glb` 和 manifest 登记；原有树木、房屋、灯笼等仍以独立资产复用，没有合并覆盖。
- 扩展场景的地面、建筑、桥梁、水系、水井和核心灯笼已建立可审计的 `StaticBody3D`/`CollisionShape3D` 代理；玩家已接入地面/静态碰撞、鼠标点地和 NPC 右键交互，导航仍未接入。
- 场景已保留玩家出生点、战斗入口点、出村点、水岸锚点和草地锚点。
- 旧 2D 地图、Node2D 道具层、地图 JSON、TileMap 合同和旧参考复刻数据已删除，不再作为运行时依赖。

相关文件：

- `scenes/3d/expanded_starting_village.tscn`
- `scripts/3d/expanded_starting_village.gd`
- `tmp/test_assets/3d/village/expanded_village_asset_manifest.json`
- `tmp/test_assets/3d/village/CN_Village_Extended_Asset_Library.blend`
- `tmp/test_assets/3d/village/CN_Village_Extended_Layout_Preview_A.png`
- `tmp/test_assets/3d/village/starting_village_asset_manifest.json`（原有资产）
- `tmp/test_assets/3d/village/CN_Village_Starter_Asset_Library.blend`（原有资产库）
- `scripts/3d/blender_build_extended_village.py`
- `tmp/test_assets/3d/village/terrain/`
- `tmp/test_assets/3d/village/structures/`
- `tmp/test_assets/3d/village/props/`
- `tmp/test_assets/3d/village/nature/`

### 3. 战斗原型

- 已有独立战斗场景和战斗控制器。
- 当前支持单名玩家对单名敌人。
- 已支持攻击、防御、治疗和重新开始。
- 已有回合号、阶段切换、生命值变化、战斗日志和胜负信号。
- 技能和角色使用 Godot Resource 数据文件。
- `TASK_001` 第一切片已接入独立 `5 对 3` 调试场景、五人运行时状态、全队指令、敌方最低 HP AI、SPD 排序、普通攻击、防御、护卫、破甲、范围法术、治疗、倒地和胜负处理。
- 已新增规则层/数据层无界面测试，验证五人/三人初始化、范围伤害、破甲 MP 消耗和回合推进；战斗 UI 已接入占位式调试界面，最终美术资源仍未接入。
- 当前已可通过青溪村“战斗试炼使”的原型按钮进入独立真人模型 `5 对 3` 3D 战斗场景；旧 2D `debug_5v3_battle.tscn` 仅保留为规则/UI 回归入口。正式 `GameFlow`、战斗结束后的奖励、战斗成长和返回地图流程仍未实现。

### 3.1 独立 3D 战斗表现任务

- `TASK_020` 已完成独立真人模型 3D 战斗表现首轮实现，新增 `scenes/battle/debug_5v3_battle_3d.tscn`；当前待用户前台视觉审核。
- 目标是复用现有 `BattleCoordinator` 和 5 对 3 encounter，在固定 45° `Camera3D` 下形成“敌左我右、双方分散且纵深错位、角色朝向中心”的可读战斗构图；阵法和位置规则后置。
- 新场景使用 `validation` 占位体和简化中国元素战场；旧 `debug_5v3_battle.tscn` 保留为规则/UI 回归入口，项目主场景不改变。

### 3.2 战斗试炼 NPC 入口任务

- `TASK_021` 已在 `BattleEntry` 附近新增 `BattleTrialMaster`，稳定 ID 为 `npc.qingxi.battle_trial_master`。
- 右键试炼 NPC 会打开专用对话操作；点击“进入试炼”后由青溪村原型表现脚本切换到 `scenes/battle/debug_5v3_battle_3d.tscn`，呈现 8 个真人 GLB 模型和敌左我右、纵深错位的分散列阵。
- 该入口只用于当前单机验证，不推进村庄任务，不修改战斗规则；任务当前待用户前台确认。

### 3.3 真人模型战斗动作任务

- `TASK_022` 已完成首轮表现实现：普通攻击/技能攻击触发前冲，防御触发下沉防守姿态，受击触发闪动，倒地保持倒地姿态。
- 3D 战斗 UI 新增“逃跑演示”，让所有存活真人模型沿阵营外侧后撤并回位；该按钮不提交战斗指令，不新增逃跑规则。
- 当前 GLB 资产只有 `idle`/`walk` 基础片段，攻击、防御和逃跑采用表现层 Tween 编排；正式骨骼动作资源后置，任务待用户前台动作观感审核。

相关文件：

- `scenes/battle/debug_5v3_battle_3d.tscn`
- `scenes/battle/debug_5v3_battle.tscn`（规则/UI 回归）
- `scripts/battle/`
- `scripts/data/`
- `scripts/ui/`
- `scripts/3d/battle_3d_scene.gd`
- `scripts/ui/battle_3d_screen.gd`
- `scripts/tests/battle_3d_action_headless_test.gd`
- `data/actors/`
- `data/skills/`
- `data/encounters/`

---

## 三、美术当前状态

- 已更新 ART_GUIDE v2.4 并确认混合制作基线：人物采用 A 方案的东方 WOW 风格 3D 角色语言；建筑和地形采用 C 方案的模块化手绘低多边形体块语言；两者共同遵守 3D 体积感、材质层次、强轮廓、仅中国元素、非 Q 版比例和固定约 45° 镜头要求。
- 已将动作姿态验证、模块化地图素材验证和敌左我右斜对战斗构图纳入最终资源生产前的强制门槛。
- 已确认探索和战斗统一使用 45° 斜俯视的等距感视觉语言，作为待实机验证的制作基准。
- 已记录当前运行时角色、建筑和脚底锚点的比例合同，最终比例仍需实机验证。
- 已确认探索八方向资源、战斗固定镜头资源和初始预设外观的制作边界。
- 旧 2D 地图基础图、精灵、Node2D 道具和旧碰撞参考资源已按用户要求删除；保留的概念图仅用于非运行时风格参考。
- 已通过 Blender MCP 完成第一栋 3D 中国木构民居验证资产：50 个模型部件、9 个材质、3 个碰撞代理；已在 Godot 独立 3D 场景中接入固定约 45° `Camera3D`、地面、碰撞和光照。
- 已继续通过 Blender MCP 完成起始村镇基础资产集：地形、牌坊、石桥、水井、灯笼、竹丛和树木，共 7 项独立 GLB；房屋 A 另有独立 `.blend`/`.glb` 与 manifest，已保存原有 Blender 总资产库。
- 已新增 10 项扩展固定资产：扩展地形、草地、流水、池塘、木桥、住宅 B、茶馆、仓房、祠堂和芦苇；每项均有独立 `.blend`/`.glb` 路径，并写入 `expanded_village_asset_manifest.json`。
- 已新增玩家验证资产：`CN_Player_Warrior_Brute_A.blend`、`CN_Player_Warrior_Brute_A.glb`、`player_character_asset_manifest.json` 和正面/行走预览；角色含 19 根骨骼、项目自有 `idle`/`walk` 动画，定位为东方重甲蛮力型战士，资产状态为 `validation`。
- 已新增单图转 3D 验证参考图：`assets/generated/validation/characters/qingxi_warrior_a_pose_validation_01.png`；该图采用全身 A-Pose、纯色背景和可分离轮廓，供首轮形体测试使用，尚未转模或替换现有玩家 GLB。
- 已归档 Quaternius Universal Animation Library Standard 的本地 CC0 包作为后续动作重定向参考；当前玩家不依赖外部动画运行。
- 已补齐村镇资产的独立 Blender 源文件索引：现有基础资产、扩展资产共 18 个独立 `.blend` 源文件，树木、竹丛、灯笼、房屋和水系模型均可单独打开、修改和重新导出。
- 已在 Godot 扩展主场景中实例化原有住宅、牌坊、石桥、水井、灯笼、竹丛和树木，以及新增建筑、水系、草地、池塘和木桥，并建立扩展场景的地面/建筑/桥梁/水系碰撞代理。
- `TASK_004` 与 `docs/MAP_ASSET_PIPELINE.md` 现在作为当前 3D 模块化地图生产合同保留；旧 2D/2.5D 验证包和运行时资源已删除。
- 资源制作和整理进度暂时领先于玩法闭环进度；正式资源不得沿用 Q 版或非中国元素方向。
- 已确认最终美术资源生产前必须先制作简单 `validation` 资源，逐项验证 Idle、Walk/Run、Attack、Skill、Hit、Down/Death 的关键姿态、动作过渡、帧布局、方向、脚底锚点、比例、碰撞、遮挡和游戏内可读性；只有全部必需动作通过并经用户确认验证结果后，才允许生成 `final` 最终资源。
- 已登记 TASK_077 高模源到 GameReady/LOD 的批量优化规则：高模源可按约 `1m` 面留档，游戏版按资源类别降面、压缩贴图并生成 LOD，源文件、游戏版、manifest、mesh report 和 export index 分层保存。
- 资源来源、生成记录和商业使用条款仍需在正式发布前单独确认。

当前混合美术基调已经由用户确认，但资源生产尚未最终定稿，仍需实机验证和进一步细化：

- 四类职业的最终服装、武器、轮廓和辅助配色。
- 战斗场景背景模板、站位构图和技能特效资源规范。
- UI 的最终字体、图标、组件皮肤和适配规则。
- 首批地形网格尺寸、建筑拆层、结构件接口和素材目录的实机确认。
- 前景遮挡、建筑淡出、角色排序和交互提示的运行时实现规则。

结论：

美术方向和模块化生产原则已经建立，且用户已确认“A 的东方 WOW 风格人物 + C 的模块化手绘低多边形建筑与地形”作为当前视觉语言；最终模型、材质、人物与建筑比例、网格尺寸、镜头值以及动作表现和资源结构，仍需要通过 Godot 实机测试和逐项 QA。在此之前不允许批量生产最终美术资源，只允许制作和迭代低成本验证资源。

当前开发切片 `TASK_020` 已完成首轮实现，`TASK_023`/`TASK_024` 已补充双方宽间距与纵深错位调整；下一步是用户前台确认真人模型比例、材质、遮挡、朝向和操作布局；之后继续接入战斗返回、正式 GameFlow 和正式敌方模型。

---

## 四、玩法与系统当前状态

### 系统架构基线

- `docs/SYSTEM_ARCHITECTURE.md` 已更新为 v1.1 核心架构确认稿。
- 已确认表现层、流程与会话层、规则与领域逻辑层、数据与持久化层的四层边界。
- 已确认 `GameFlow`、`PartySystem`、`MapSystem`、`BattleSession`、`BattleCoordinator`、`BattleRules`、`BattleResolver` 和 `BattleAI` 的职责边界。
- 已确认当前本地五人整队控制与未来多人在线控制器可以共享同一套战斗核心，当前不实现网络同步。
- 已确认静态 Resource、地图 JSON、运行时状态和存档数据分离，UI 不直接修改战斗数值。

### 内容数据库基线

- `docs/GAME_CONTENT_DATABASE.md` 已更新为 v1.2 内容登记与索引规范。
- 已确认文档只维护唯一 ID、内容状态、引用关系、来源和登记流程，不重复维护战斗公式与完整数值。
- 已确认首轮有效内容：一个正式村庄地图、五人调试队伍、三名普通敌人、六项基础/核心技能和一个 5 对 3 调试战斗配置。
- 已确认调试队伍、角色定义、技能定义和战斗配置分离；两个法师位置可以复用同一个角色定义并生成不同运行时实例。
- 已确认玩家创建数据与首轮调试队伍暂时分离，玩家创建角色是否固定占用某个战斗位置后续再定。
- 已确认正式 NPC、剧情、任务链、装备、掉落、宠物和复杂内容后置；当前登记 3 个村庄验证 NPC、1 条 prototype 任务、1 份探索人物验证资料和 2 个 prototype 物品，五人调试 Resource 与 encounter JSON 已登记实际来源。

### 编码规范基线

- `docs/CODING_STANDARD.md` 已更新为 v1.1，并与当前架构、内容数据库和战斗设计保持一致。
- 已确认表现层、流程与会话层、规则与领域层、数据与持久化层的依赖方向。
- 已确认 UI 只提交指令，战斗规则和结算模块负责修改运行时状态，静态 Resource 不保存临时 HP、MP 或状态。
- 已确认新增代码必须遵守实际目录和命名规范，旧单人战斗原型暂不强制重构。
- 已补充数据校验、错误处理、无界面检查、战斗可重复性检查和代码修改验收要求。
- 已确认进入代码实现前必须创建并审核 `tasks/` 任务文档，开发计划仍暂缓更新。

### 已有方向

- 游戏定位为探索、角色成长、任务、策略战斗和剧情冒险。
- 设计文档提出了新手村、NPC、任务、战斗和成长的基本方向。
- 战斗设计文档提出了行动、技能、状态效果、职业和敌人 AI 的扩展方向。
- 系统架构文档提出了玩家、战斗、背包、装备、技能、NPC、任务、地图和存档模块。

### 尚未实现

- NPC 实例、对话和交互输入。
- 任务接取、进行和完成状态。
- 正式 GameFlow 管理的地图到战斗入口和战斗返回；当前已具备战斗试炼 NPC 的原型入口。
- 经验、等级、金钱和基础奖励。
- 属性成长、装备、背包和经济系统。
- 正式多角色队伍系统、职业扩展、状态效果和正式敌人 AI；当前仅完成首轮五人调试队伍与基础 AI 原型。
- 存档、设置和完整的场景管理。

### 尚未定稿的核心设计问题

- 玩家最初 10 分钟应该经历什么完整体验。
- 战斗是随机遇敌、区域触发、NPC 任务触发，还是多种方式并存。
- 第一阶段是否坚持单角色，还是尽早引入伙伴。
- 回合制战斗的核心策略来自行动顺序、资源管理、属性克制还是位置/目标选择。
- 经验、装备、技能和任务奖励之间的成长节奏。
- 新手村的主要叙事目标、关键 NPC 和第一场战斗的教学目的。
- Alpha 阶段需要做到什么程度才算“真正可玩”。

结论：

当前玩法文档应视为讨论稿。正式开发前需要先完成核心循环、战斗规则、成长节奏和 Alpha 范围的设计确认。

### 原型清理状态

- 旧 2D 开源玩法原型及其项目工作目录已按用户要求删除。
- 旧 2D 场景、地图 JSON、Node2D 表现脚本、2D 资源生产脚本、旧验证包和 `TASK_002`/`TASK_003` 已删除，运行入口不再引用它们。
- 规则层、队伍层、数据层、五人战斗场景、测试和 UI 占位模块已保留，可由新的 3D 入口继续接入。
- `third_party/open_rpg_candidates/` 仅作为第三方源码/许可证存档保留，不接入项目运行、不参与设计决策，也不作为后续参考。
- 后续玩法闭环、3D 迁移和美术验证均以项目自有文档与任务为准。

---

## 五、工程与内容管理问题

- `PROJECT_STATUS.md` 此前为空，项目真实状态缺少集中记录；本次已补齐。
- `tasks/` 已登记 `TASK_001_five_member_battle_prototype.md`，当前状态为“开发中 / 规则层、数据层与占位 UI 第一切片”；后续实现不得扩大任务范围或破坏已保留的战斗核心。
- 当前工作区已初始化 Git 仓库，默认分支为 `main`，远程为 `https://github.com/a1147211355/perterRPG.git`；首个项目快照 commit 为 `1b74a8c`，后续修改必须继续通过任务、验证和 commit 追踪。
- `third_party/open_rpg_candidates/` 作为未接入项目的第三方源码/许可证存档保留；项目不加载、不引用，也不再以其作为后续设计输入。
- 主项目仍使用 Godot 4.7.1；已删除的外部原型不再参与版本兼容或迁移评估。
- 旧 2D/2.5D 地图验证包、历史地图数据和旧村庄运行时资源已删除；`TASK_004` 与 `docs/MAP_ASSET_PIPELINE.md` 仅保留当前 3D 模块化素材合同。
- `docs/NUMERICAL_DESIGN.md` 已建立并记录首轮测试基线，但正式成长曲线和战斗后奖励仍未确定。
- 当前存在一个正式 3D 扩展起始村镇入口、一个小型基线场景和一个独立房屋资产验证场景：主入口为 `scenes/3d/expanded_starting_village.tscn`，房屋验证场景不作为主入口。
- v2 地图的出口目前只发出 `external_map_requested` 信号，尚未接入实际场景切换。
- 扩展起始村镇已生成 3 个任务/场景 NPC 与 1 个战斗试炼入口 NPC、layer 4 右键交互体、本地对话框、QuestManager、1 条 prototype 任务和任务追踪器；完整 NPCSystem、对话数据表、任务持久化仍未接入。
- 玩家已接入 24 格运行时背包，默认拥有 1 个小还丹；任务完成可以追加 2 个小还丹，背包使用 B 键查看，物品使用/装备/商店仍未接入。
- 扩展起始村镇地面、住宅、桥梁、水系、水井、核心灯笼、四面边界墙和新增丘陵已启用可审计的 3D 碰撞代理；玩家 `CharacterBody3D` 已接入 WASD、Z 键走/跑、空格跳跃、左键点地移动、重力和 Capsule 碰撞，导航仍未接入。
- 当前可通过目标场景检查真人模型 3D 战斗构图和调试 UI，已完成无界面结构/左右关系回归，但尚未完成用户参与的动作、比例、材质和操作手感美术验证，也不能据此冻结最终画风或人物比例。
- `TASK_020` 的 3D 战斗构图首轮已实现：`debug_5v3_battle_3d.tscn` 使用真实 GLB 角色视图、固定 Camera3D、敌左我右和透明 UI 叠层；`TASK_023` 已扩大横向间距，`TASK_024` 已进一步加入纵深错位；`TASK_021` 已将青溪村试炼入口切换到该场景。

---

## 六、当前风险

### 高风险

- 在核心玩法未确定前继续实现系统，可能导致重复开发和架构反复。
- 职业视觉、战斗特效和 UI 细节尚未完成，若过早大量生产成套资源，仍可能产生局部返工。
- 战斗原型、地图探索、人物、背包和任务验证切片尚未连接成完整玩家循环；物品和任务状态暂不持久化，也未同步到战斗运行时。
- 临时基线目前只完成战斗第一切片，主线奖励和正式装备闭环尚未验证，不能把原型通过误认为 Alpha 完成。

### 中风险

- 长期地图目标已改为 `Node3D/地形网格 + PackedScene + Camera3D` 混合生产流程，但首批 3D 网格规格、结构件接口、建筑拆层、材质一致性和 AI 资源质量尚未通过实机验证。
- 当前角色、技能数据结构过于简单，暂时不适合直接扩展复杂职业和装备系统。
- 场景出口已预留未来服务器权威逻辑，但当前本地流程还没有离线回退实现。

---

## 七、下一阶段工作方向

下一阶段暂不扩大系统范围，先完成扩展村镇、人物/背包/任务切片的实机确认和项目自有核心玩法验证：

1. 将跨文档一致性检查作为后续每次设计变更后的固定步骤。
2. 完成当前 `CharacterBody3D` 玩家、桥梁、边界、鼠标点地、NPC 对话、人物面板、背包和任务管理切片的前台确认，随后接入出村/战斗入口，再完成项目自有五人独立回合战斗、战斗返回和失败/重开闭环。
3. 将静态装备扩展为最小装备槽、属性计算、获得/奖励和保存，并记录装备前后战斗差异。
4. 完成 3D 目标架构拆解，明确 `Node3D`、`CharacterBody3D`、`Camera3D`、碰撞、导航和遮挡迁移任务。
5. 用户确认扩展村镇的镜头、比例、水系层次和资产组合后，继续 `TASK_004` 约定的 3D 模块化素材生产，制作低成本地图/动作 `validation` 资源，最后才进入 WOW 风格、仅使用中国元素的最终美术生产。`docs/DEVELOPMENT_PLAN.md` 仍按约定暂缓更新。
6. 用户提供高模源资源后，先执行 `TASK_077` 的源资产扫描和第一批 GameReady/LOD 转换，完成 Godot 导入、固定 45° 镜头和角色动作/武器挂点验证，再扩大批处理范围。

在设计确认之前，不建议进入大规模 NPC、装备、多职业、存档或新地图开发；当前背包和任务管理只保持最小验证范围。

---

## 八、当前状态摘要

| 模块 | 状态 | 说明 |
|---|---|---|
| Godot 项目 | 已完成基础验证 | 可以加载并启动 |
| MMORPG World Editor | `TASK_026` 工作流升级代码已完成，首轮 Godot 4.7.1 解析反馈已修复，待重新加载确认 | `addons/mmorpg_world_editor/` 已支持资源库、资源搜索、预览对象选择、类别化场景树、W/E/R 变换、视口导航、网格/坐标轴、聚焦、0.5/1/5m 吸附、复制、删除、Undo/Redo、验证、Godot 场景 + JSON 双重保存与重建、道路/建筑/树木/装饰/NPC 的确定性生成、256m Chunk 划分/创建/加载/卸载/编辑，以及当前 Chunk 的 MultiMesh 植被散布（最多 10000 棵）；已修复 Array/String `to_lower()` 解析错误、相机状态声明遗漏和焦点初始化警告，当前剩余 Godot 重新加载、回归测试和用户前台手感确认 |
| 玩家移动 | 探索操作切片已接入 | `scenes/3d/player.tscn` + `scripts/3d/player_controller.gd` 已接入 `CharacterBody3D`、WASD/方向键、Z 键走/跑、空格跳跃、左键点地移动、地面碰撞和 `idle`/`walk`/`run`；固定角度镜头平移跟随；导航后置 |
| 固定镜头 WASD 方向 | 已完成 | `TASK_015` 已将 W/S、A/D 改为相对 `Camera3D` 的屏幕方向映射，实际移动方向和人物朝向一致；左键点地作为同一控制器的可选目标移动 |
| 青溪村地图 | 3D 扩展表现切片已接入 | `scenes/3d/expanded_starting_village.tscn` 已实例化 100m × 70m（7000m²）地形、草地、道路、水流、池塘、桥梁、桥面坡道碰撞、四面边界、丘陵、田地和杂物，仍为 `validation` |
| NPC/交互 | 最小验证与任务切片已接入 | 3 个任务/场景 NPC、1 个战斗试炼入口 NPC、右键 layer 4 射线、NPC 名牌、底部对话框、临时立绘、1 条 prototype 任务和任务追踪器已接入；完整 NPCSystem/任务持久化后置 |
| 战斗 | 五人战斗原型第一切片完成 | 独立 `5 对 3` 规则/UI 回归场景、3D 真人模型表现层和青溪村战斗试炼入口已接入；正式 GameFlow、返回地图和奖励仍未实现 |
| 战斗试炼 NPC | 待用户前台审核 | `TASK_021` 已接入 `BattleTrialMaster`、右键对话和“进入试炼”按钮，点击后加载独立真人模型 `5 对 3` 3D 战斗场景 |
| 3D 独立战斗表现 | 纵深错位列阵调整完成，待用户前台审核 | `TASK_020` 已实现固定 Camera3D、敌左我右、8 个 GLB 真人模型视图和透明 UI 叠层；`TASK_023` 扩大横向间距，`TASK_024` 加入纵深错位，阵法和位置规则后置；正式敌方模型后置 |
| 真人模型战斗动作 | 首轮实现完成，待用户前台审核 | `TASK_022` 已接入攻击前冲、防御姿态、受击、倒地和逃跑演示；当前为 validation 表现编排，正式骨骼动作资源后置 |
| Mixamo 男女性动作库 | validation 已完成，待当前角色重定向与用户前台确认 | `TASK_054` 基础库 + `TASK_056` 扩展库：Peasant Man/Peasant Girl 各 16 个 action-only 动作，含远程射击、盾牌攻击/防御、蓄力攻击/施法和重攻击；扩展库为 `mixamo_action_library_expanded.blend`，未覆盖现有 19 骨骼玩家资产 |
| 人物系统/成长 | 探索验证切片已接入 | `PlayerCharacterData`、`PlayerCharacterState`、`PlayerCharacterSystem`、C 键人物面板、经验/等级/铜钱/基础属性成长已接入；尚未同步战斗和存档 |
| 美术设计 | 混合风格基调已确认，资源待实机验证 | ART_GUIDE v2.6 已记录 A 方案东方 WOW 风格人物、C 方案模块化手绘低多边形建筑/地形、固定约 45° 摄像机、3D 比例、纯中国元素、逐动作验证、高模源到 GameReady/LOD 分层和模块化地图生产合同 |
| 高模源批量优化 | 首批扫描、GameReady LOD0 和树木/流水结构化验证输出已完成 | TASK_077/TASK_078/TASK_082 已规定并执行同目录 source_1m_glb/source_glb/game_ready_glb/reports 分层；22 个源 GLB、22 个原始 LOD0 输出和 21 个结构化树木/流水 LOD 输出均已登记，仍待前端视觉验收 |
| 系统架构 | 核心边界已确认，3D 表现层待迁移 | SYSTEM_ARCHITECTURE v1.3 已确定四层架构、五人队伍、BattleSession、统一指令结算、数据分层、固定 Camera3D、独立 3D 战斗表现层和未来联网控制器边界，尚未按目标架构重构代码 |
| 内容数据库 | 首轮索引已更新 | GAME_CONTENT_DATABASE v1.4 已登记探索人物、3 个验证 NPC、1 个 prototype 战斗入口、1 条 prototype 任务和 2 个 prototype 物品；正式 NPC、任务链、装备和剧情仍后置 |
| 编码规范 | 基线已确认 | CODING_STANDARD v1.2 已确定依赖方向、数据分层、3D 表现层边界、战斗编码边界、错误处理、测试要求和 AI 修改流程，旧原型暂不强制重构 |
| AI 协作提示词 | 混合风格 3D 资源与高模分层流程已确认 | AI_PROMPT_STANDARD v1.9 已确定 A 方案东方 WOW 风格人物、C 方案模块化手绘低多边形建筑/地形的 Prompt 方向，以及高模源→GameReady/LOD validation→final、逐动作姿态与播放过渡验证闭环 |
| 版本管理 | Git 已初始化并推送，持续追踪 | VERSION_CONTROL v1.4 已记录 `main`、远程仓库、提交规则、动作验证矩阵、validation/final 资源版本、用户确认节点、实机测试和安全回滚规则 |
| AI 团队管理 | WOW 风格 3D 方向与高模批量资源流程已确认 | AI_GAME_STUDIO_MANAGER v1.8 已同步角色职责、用户决策权、OpenCode/Codex 分工、WOW 风格纯中国元素基线、逐动作验证门槛、高模源到 GameReady/LOD 分层、任务流程、后台调试默认方式和前台测试授权规则 |
| 首轮战斗任务 | 开发中 | `TASK_001_five_member_battle_prototype.md` 已完成架构审核和 Codex 代码审核，规则层、数据层与占位 UI 第一切片已接入，后台规则/边界/旧场景回归通过，仍待用户操作确认和简单 validation 美术资源验证 |
| 村庄镜头布局任务 | 已删除旧 2D 任务 | 旧 `TASK_002` 已随 2D 场景、地图数据和生产脚本一并删除；当前镜头由 `starting_village.tscn` 的固定 `Camera3D` 管理 |
| 村庄参考图复刻任务 | 已删除旧 2D 任务 | 旧 `TASK_003` 及其参考图复刻运行时数据已删除；保留概念图仅作非运行时 3D 风格参考 |
| 模块化地图素材任务 | 3D 管线暂停/按新资产继续 | `TASK_004_modular_2_5d_map_asset_pipeline.md` 与 `docs/MAP_ASSET_PIPELINE.md` 保留为当前 3D 模块化素材合同，旧验证包已删除 |
| 2D 开源原型清理 | 已完成 | 原型工作目录、对应说明文档和任务文档已删除；第三方源码存档不接入项目 |
| 3D 方向文档任务 | 已完成 | `TASK_006_3d_direction_document_sync.md` 和 `TASK_007_wow_chinese_art_direction_document_sync.md` 已完成正式 3D、固定约 45° 摄像机、WOW 风格、纯中国元素和非 Q 版方向同步 |
| 新手村概念参考图任务 | 风格基准已由 TASK_037 确认 | `TASK_009_starting_village_concept_art.md` 的原始概念图仍为 `prototype` 参考；本次确认使用新的 A+C 混合基准图，不把概念图直接作为运行时资源 |
| 3D 初始村镇与固定资产 | 小型基线已完成 | `TASK_010_clear_2d_build_3d_starting_village.md` 已完成旧 2D 清理、第一栋住宅和 7 项村镇基础 GLB，并保留 `starting_village.tscn` 作为小型基线；资产仍为 `validation` |
| 3D 扩展村镇与独立资产 | 开发中，风格已确认、实机仍待验证 | `TASK_011_expand_starting_village_10x.md` 已完成 10 项新增 Blender/GLB 资产、7000m² 扩展地形、Godot 主场景和布局预览；下一步按 A+C 混合基调复核材质尺度、比例、遮挡、碰撞和可读性 |
| 玩家角色与移动 | 表现层修正已完成，资产待审核 | `TASK_012_player_3d_controller_and_character.md` 完成东方 WOW 风格蛮力型角色、19 骨骼、`idle`/`walk`、Godot `CharacterBody3D` 和 WASD 切片；`TASK_013`/`TASK_014` 已完成站立姿态、镜头可读性、左下至右上镜头和视觉朝向修正，`TASK_038` 已新增单图转 3D A-Pose 验证图；现有角色资产和新验证图均仍为 `validation` |
| 玩家跳跃/地形/NPC表现 | 已完成后台验证 | `TASK_016_jump_occlusion_terrain_npcs.md` 已接入空格跳跃、建筑遮挡渐隐、丘陵/田地/杂物和 3 个 NPC 验证实例；前台比例和最终资源仍待用户确认 |
| 探索交互/桥梁/边界 | 已完成后台验证 | `TASK_017_run_bridge_click_dialogue.md` 已接入 Z 走/跑、桥面坡道、四边边界、左键点地、右键 NPC 和带临时立绘的对话框；完整导航/NPC 数据系统后置 |
| 人物系统/简单任务 | 已完成后台验证 | `TASK_018_character_system_simple_quest.md` 已接入单人探索人物资料、C 键人物面板、经验/等级/铜钱/属性成长、任务追踪器和“田边的求助”对话任务；状态暂不持久化，等待用户前台确认 |
| 背包系统 | 已完成后台验证 | `TASK_019_inventory_quest_management.md` 已接入 24 格运行时背包、物品 Resource、默认小还丹、任务奖励入包和 B 键背包面板；物品使用/装备/存档后置 |
| 任务管理系统 | 已完成后台验证 | `TASK_019_inventory_quest_management.md` 已接入通用 `QuestManager`、任务列表/步骤/状态/奖励快照、J 键任务日志和村庄任务适配层；当前仅注册 1 条 prototype 任务 |
| 玩法设计 | 核心方向已确认 | 五人组队、整队调试、单机验证、单村庄范围、回合结构、SPD 行动顺序、初始行动集、四类职业方向、调试阵容、四类核心技能、5 对 3 敌方配置、基础 AI、五项基础属性、普通攻击公式、MP 规则、技能效果结构、3～5 回合战斗目标、首轮数值基线和初始状态范围已确认，运行后继续校准 |
| 数值设计 | 初始测试基线已确认 | 已记录属性、公式、职业定位、调试指标、首轮角色/敌人测试数值和核心技能参数，运行后继续校准 |
| 开发计划 | 暂缓更新 | 等设计讨论完成后再调整 |
| 项目状态 | 本次已更新 | 以本文件为当前状态基准 |

## TASK_138 资产目录规范化重组（2026-08-07 completed）

- **新规范**：`docs/ASSET_DIRECTORY_STANDARD.md` v1.0——图片/GLB/贴图/Game 资产按 `character`/`prop`/`env` 三类分目录，命名 `<role>_<短id>`（4 位小写字母数字，排除 0/o/1/l/i），提示词与生成信息统一 `data/asset_pipeline/prompts/<category>/`，溯源登记 `provenance.json`；AGENTS.md 目录条款同步更新
- **迁移**：154 条溯源（character 85/prop 7/env 62）——80 参考图 + 29 源 GLB + 33 PBR 贴图 + 13 Game asset_id 目录全部迁移重命名；引用同步（addons/tests/tools/contracts 路径重写）
- **清理**：tmp/ 5.2G 一次性产物、legacy、_processor_validation、旧 blender 工具（归档 tmp/test_assets/scripts_3d/）；task_075/076/090/094 等测试资源移 `tmp/test_assets/`
- **归档**：tasks/TASK_001~093 → `tasks/archive/`（70 个）
- **工具**：`scripts/tools/generate_provenance.py`、`migrate_assets_by_provenance.py`、`rewrite_asset_paths.py`
- **验证**：编译 0 错误；design_mode/generator/asset_import/ground_offset 测试全绿；代码无旧路径残留
- **遗留**：用户新 GLB（Source_GLB/env 17 个）headless 无法加载（运行时限制），真实编辑器导入待用户验证

## TASK_139 世界编辑器完善（2026-08-07 completed，本次会话登记）

- **生成器 v0.7.0**：设计 JSON 驱动生成（三河集 TASK_135 消费：分区/地标/golden 路网/intensity 建筑/出生/出口，零资产容错）；Rocks/Effects 放置；ground snap 修复；资产验收门禁（confirmed-only + allow_validation_preview）；标准缩放（`_standard_scale_of` 三层回退，1m 资产放大到真实比例）；注册容错；类别规范化统一
- **处理器 v1.4.0→1.6.0**：自动 ground_offset_m（世界 Y 最低点贴地 + source 标签）；世界空间 bounds（Python node 树遍历 + 角点变换，两分析路径统一）；read_glb chunk padding 修复；JSON 写回 4 对齐；禁用无契约缩放
- **导入链路**：asset_import 合并 processor metadata（ground_offset/runtime_bounds/status）
- **Dock**：中面板 7 tab 化（低分辨率可用）+ 诊断增强（实例化 X/跳过 Y）
- **初始场景**：`scripts/tools/task139_initial_scene_builder.gd`（尺寸标定 + 生成 + tscn/world json）；`scenes/generated/initial/map.chapter01.sanhe_market.world.json`
- **资产事故恢复**：task_076 game_ready 51 GLB 损坏→从导入缓存恢复几何 + legacy PNG 回填贴图；embed 脚本（内嵌 + uri 清理）
- **验证**：编辑器导入 0 错误；design_mode/generator/asset_import/ground_offset 测试全绿；三河集 23 建筑/200 树比例正确
- **遗留**：TASK_ENV 48 参考图待转 3D 走正式管线；用户新 GLB 真实编辑器导入待验证；TASK_086 垂直切片测试 PAUSED
