# PROJECT STATUS

## 2026-08-02 第一章后续工作排程

本轮已完成后续工作的依赖排程，形成第一章“创建角色 → 开放世界任务 → 枯蝗祭坛副本 → 结算奖励 → 返回世界”的最小垂直切片目标。

- 新增 `tasks/TASK_073_first_chapter_next_work_roadmap.md`，登记 P0/P1/P2 工作包、依赖图、阶段验收门和范围边界。
- 当前最优先继续收口 `TASK_069` 和 `TASK_070`；二者可以并行，但开放世界和副本整合必须等待基础战斗接口、美术比例和战斗可读性稳定。
- `TASK_069` 完成后再创建角色创建/阵营入口任务；随后依次接入开放世界任务框架、第一章地图壳、枯蝗祭坛副本和最小成长奖励。
- 本轮仅更新排程文档和项目状态，没有新增第二章内容，也没有修改 Godot 代码、场景或运行时数据。

排程完成状态：

- `TASK_073_first_chapter_next_work_roadmap.md`：已完成（仅完成工作安排，不代表工作包已经实现）。
- 当前开发任务仍为 `TASK_069`、`TASK_070`；二者均为进行中。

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
- `TASK_069_first_chapter_battle_foundation.md`：进行中；第一至四切片已完成首轮实现并通过战斗回归，正式六专精数据和最终表现仍待实现。
- `TASK_070_first_chapter_art_validation_resources.md`：进行中；枯蝗祭坛战斗环境 validation 模块已接入 5 对 3 场景，角色本体、敌人和技能表现资源仍待补齐。

2026-08-02 战斗基础首轮验证：

- 已接入敌方攻击意图、反应窗口、打断独立冷却和 3D 战斗界面显示。
- `battle_headless_test.gd`、`battle_edge_cases_test.gd`、`battle_reaction_window_headless_test.gd`、`battle_protection_delayed_headless_test.gd`、`battle_3d_scene_headless_test.gd`、`battle_3d_action_headless_test.gd`、`battle_3d_protection_visual_headless_test.gd` 均通过 Godot 4.7.1 无界面回归。
- 当前战斗实现仍属于第一章基础切片，不能视为完整六专精或最终职业系统。

2026-08-02 美术 validation 首轮：

- 新增 `CN_Battle_Altar_WitheredLocust_Validation.tscn`，包含祭坛地台、黑水、压制符文、石柱、枯芦苇、枯麦和基础碰撞。
- 通过 `assets/manifests/chapter01_art_validation_manifest.json` 登记，状态为 `validation`；不生产最终资源，不创建阵营专属装备变体。

第二章及后续资料片没有进入当前开发计划。现有 Godot 代码和旧 5 对 3 调试内容保留为技术基线，不能把旧四职业和旧确定性规则误当作第一章正式实现。

2026-08-01 用户确认后续建筑、地形、植被、装饰和交互道具素材也默认采用“建模优先”规则：遵守 C 方案模块化手绘低多边形中国环境风格，以单体或清晰分离的模块套件生成，保持主体轮廓、底部接地、连接接口、可行走面、碰撞和遮挡边界可读；除非明确要求风格板，不生成用复杂场景遮挡结构的概念图。

2026-08-01 用户确认后续人物素材默认采用“建模优先、双手空置、无武器”规则：人物基础建模/`validation` 参考图使用正常比例、正面或近正交、轻微 A-Pose、完整全身和清晰关节分件；剑、刀、枪、弓、盾、法杖等武器改为独立资源，只有用户明确要求战斗或装备展示时才合成。此次仅更新美术与提示词规范，不替换已有角色素材。

2026-08-01 `TASK_065_hy20_mini_turbo_high_quality.md` completed: the stored Gen Mesh Only with Hy20 workflow now uses the installed Hunyuan3D 2 Mini Turbo loader with a 50-step, Guidance 8.0, octree-512, one-million-face, offload-safe quality profile.

2026-08-01 `TASK_064_hy20_turbo_steps_20.md` completed: the stored Hunyuan3D 2.0 standard Turbo workflow now uses 20 steps with Guidance 7.5; the currently running TRELLIS2 task was left untouched.

2026-08-01 `TASK_063_hy20_turbo_safe_quality_profile.md` completed: Hunyuan3D 2.0 standard Turbo now uses 100 steps and guidance 7.5 while retaining the RTX 3060 12 GB tested offload, octree, and decode chunking safeguards; stored workflow persistence was verified against the 3D Gen Studio startup path.

2026-08-01 `TASK_062_hy20_turbo_max_steps.md` completed: local 3D Gen Studio workflow `Gen Mesh Only with Hy20` now uses 100 generation steps for Hunyuan3D 2.0 Turbo quality comparison; model, seed, guidance, scheduler, preprocessing, and mesh decode settings were preserved.

2026-08-01 `TASK_061_pixal3d_manual_rig_finalize_workflow.md` 已完成：人物主工作流的“手动绑定（只生成 Blender 工程）”现在有完整后续闭环。新增 `Pixal3DManualBindingFinalize` 节点与 `workflow/pixal3d_manual_binding_finalize_workflow.json`；用户可在 Blender/Mixamo 中保存 `*_manual_bound.blend` 后再次执行最终化工作流。最终化会选择实际被网格引用的骨架，检查 Armature Modifier、顶点权重覆盖和动作数据，成功输出 `*_manual_final.glb`、最终工程、Manifest、绑定报告和完整导出清单；校验失败不会生成伪造的最终 GLB。人物仍不生成静态碰撞体。Python 编译、工作流契约、空路径节点、Blender 5.2 实际 GLB 烟测和 8190 API 注册均通过。

2026-08-01 `TASK_060_pixal3d_source_image_folder_resolution.md` 已完成：修复 ComfyUI LoadImage 外部图片被复制到共享 input 后，Pixal3D 误把副本目录当作源图片目录的问题。`Pixal3DGameInput` 新增 `source_directory`，主工作流默认使用 `E:\godot\assets\pngs`；解析顺序为绝对/指定源目录、`PIXAL3D_SOURCE_IMAGE_DIRS` 配置目录、项目默认目录，最后才回退到 ComfyUI input。支持 `人物1 (1).png` 等上传副本名称回溯到 `人物1.png`，版本目录恢复为 `人物1`、`人物1_v2`、`人物1_v3`。上一版最新完整资产包已安全复制到 `E:\godot\assets\pngs\人物1`，共享 input 原文件保留；源图解析、版本分配、workflow contract、Python 编译和 8190 API 回归通过。

2026-08-01 `TASK_059_pixal3d_material_clarity_texture_mode.md` 已完成：针对当前贴图局部色彩和纹理变化过密的问题，Pixal3D 主工作流新增“原始细节”“材质清晰（低噪声）”“材质清晰（强约束）”三档，默认使用低噪声材质档。UV 烘焙完成后的 CPU 导出阶段对 base color 使用边缘保留滤波与轻度色阶收敛，对 metallic/roughness 使用更弱的稳定化；明显的布料、皮革、金属材质边界保留，局部随机色斑减少。贴图风格、ID、平滑和色彩压缩参数会写入 mesh report、GameReady manifest 与 export index 的 profile_parameters；模型面数、骨骼、动作、碰撞和源母版分层导出不变。主 workflow、任务文档和契约测试已更新；Python 编译、JSON/contract、贴图后处理 smoke test 均通过，8190 API 已确认新选项和低噪声默认值。尚未替用户执行完整 GPU 生成，下一步用同一张源图比较“原始细节”与“材质清晰（低噪声）”，必要时再试强约束档。

2026-08-01 已初始化项目 Git 仓库并推送到 `https://github.com/a1147211355/perterRPG.git`：默认分支为 `main`，初始项目快照 commit 为 `1b74a8c`，当前本地 `main` 与 `origin/main` 同步。根目录 `.gitignore` 排除了 Godot 导入缓存、本地 Python/ComfyUI 虚拟环境、运行输出、临时目录和第三方嵌套仓库元数据；项目源码、Godot 场景、文档、任务记录、美术资源和 Mixamo 动作绑定资源已纳入首个远程快照。

2026-08-01 `TASK_057_pixal3d_preview_reference_annotation_fix.md` completed: Preview3D now receives ComfyUI annotated relative resource references (`relative/path.glb [input|output|temp]`) while export and package outputs keep absolute paths. The updated Pixal3D custom node loads on port 8189; existing raw, textured, and GameReady GLBs remain readable.

2026-08-01 `TASK_056_mixamo_ranged_shield_charge_actions.md` 已完成：在 TASK_054 基础上从已登录 Mixamo 下载男性 Peasant Man 与女性 Peasant Girl 各 6 个 action-only 动作，新增 `shoot`、`shield_attack`、`shield_defend`、`charge_attack`、`charge_cast`、`heavy_attack`；来源分别为 `Shooting Arrow`、`Sword And Shield Attack (High Attack)`、`Sword And Shield Block Idle`、`Standing Aim Overdraw`、`Standing 2H Magic Attack 03`、`Heavy Weapon Swing`。所有新增文件为 FBX Binary、Without Skin、30 FPS，扩展库 `mixamo_action_library_expanded.blend` 在 Blender 5.2.0 LTS 中重载校验通过，男女各 16 个动作、共 32 个唯一 Action 数据块，Mixamo Rig 1.2.2 控制绑定约束/驱动校验通过。该资源仍为 validation，未接入当前项目 19 骨骼角色，也未覆盖 TASK_054、Godot 场景或现有角色文件；后续需用户确认盾牌挂点、武器穿插、根骨位移、动作过渡和重定向质量后，才进入 Godot 接入或 final 资源生产。

2026-08-01 `TASK_054_mixamo_male_female_action_library.md` 已完成：Blender 5.2.0 LTS 已安装并启用 Mixamo Rig 1.2.2；在独立 `assets/3d/characters/external/mixamo_validation/TASK_054/` 建立男性 Peasant Man 与女性 Peasant Girl 两套 action-only 动作库，各含 `idle`、`walk`、`run`、`attack`、`defend`、`cast`、`hit`、`death`、`escape`、`jump`，下载格式为 FBX Binary、Without Skin、30 FPS。`mixamo_action_library.blend` 已保存两套 Mixamo 标准骨架和控制绑定，重载校验通过，共 20 个唯一 Action 数据块；`walk`/`run`/`jump` 使用原地策略。该资源仍为 validation，未接入当前项目 19 骨骼角色，也未覆盖现有 Godot 场景或角色文件；后续需用户确认动作姿态、脚底、比例和当前角色重定向质量后，才进入 Godot 接入或 final 资源生产。

2026-07-31 `TASK_055_pixal3d_preview_reference_path_fix.md` 已完成：修复源图片目录版本化输出后 Preview3D 无法显示模型的路径回归。真实 GLB 绝对路径继续用于 GameReady、导出清单和外部工具；ImageToGeometry、ExportGLB、GameReadyExport、AppendCharacterActions 额外输出独立的 ComfyUI `api/view` 预览引用，主工作流和追加动作工作流的 Preview3D 已切换到这些引用。中文源目录和嵌套子目录会正确 URL 编码，外部路径只缓存预览副本到 temp，不改变交付文件位置。8188 已重启并通过工作流契约、JSON/Python 编译、预览引用解析、实际 `/view` 200 响应和 `/object_info` 输出检查；8189 未修改。

2026-07-31 `TASK_053_pixal3d_texture_quality_and_source_folder_exports.md` 已完成：主 Pixal3D 工作流新增源图片输出上下文，源图 `foo.png` 会原子分配 `foo/`、再次生成分配 `foo_v2/`，几何诊断、贴图母版 GLB、GameReady GLB、碰撞体、Blender 工程、外部贴图、manifest、mesh report 和 export index 统一落在同一版本目录；没有源图上下文的旧工作流继续回退到 ComfyUI/output。新增“高模贴图（在线级）”档，贴图母版最多保留 650,000 三角面并保留 `*_textured_master.glb`、`*_textured_master.blend`、`*_geometry_master.blend` 和纹理目录，最终 GameReady 使用独立的智能降面预算，不覆盖高模母版：场景/模块 80,000、建筑/硬表面 60,000、地形/岩石 40,000、人物/角色 90,000、道具/武器 30,000 三角面；manifest 同时记录母版面数、游戏目标面数和 `smart_decimate_silhouette_preserving` 拓扑策略。8188 已重载并通过 object_info/API 回归，源目录 `foo/foo_v2` 分配器测试、已有 GLB GameReady 打包烟测、workflow contract、JSON 和 Python/Blender 编译均通过；8189 SPAR3D 未修改。当前未直接运行高模推理，需用户在界面选择“高模贴图（在线级）”进行真实显存/耗时/画质验证。

2026-07-31 `TASK_052_pixal3d_detail_reconstruction_upgrade.md` 已完成：针对当前模型预览细节不足、开放诊断网格容易显示成镂空的问题，Pixal3D 的 NAF 缺失兜底升级为可回退的 `edge_interpolate_lr`，在空间插值基础上用低分辨率图像边缘引导细节残差；几何预览副本现在按“预览预算简化 → 重复面/非流形边清理 → 自适应封口”处理，并使用显式平滑法线和双面诊断材质；预览面数与最终交付面数分离，极限档为 150,000/90,000 三角面。1024 快速档和 1536 质量档均成功完成，最终清理回归报告为 18,865 顶点/19,906 三角面、0 boundary，Blender 5.2 实际导入数量一致，清理阶段的 CuMesh 拓扑报告为 `watertight=true`；源几何仍保留约 440 万顶点/1983 万三角面。8188 已重载新版代码，8189 SPAR3D 未修改。当前限制仍是 Windows 环境缺少与现有 Torch/CUDA 匹配的 NATTEN/libnatten，edge-guided 兜底不等同于官方训练 NAF；下一步应在匹配依赖后单独对比 NAF 实际细节收益。

2026-07-31 `TASK_051_pixal3d_preview_precision_upgrade.md` 已完成：针对预览精度低的问题，NAF 缺失时改用空间插值特征兜底，不再简单复制低分辨率特征；原始诊断 GLB 增加显式平滑法线、双面材质和预览模式标记，并降低诊断材质亮度以避免细节过曝。8188 已重载并通过 1024 快速档与 1536/2K 高档实测，1536 档实际使用 `1536_cascade`、输出 44,174 三角面且无崩溃；8189 SPAR3D 未修改。当前限制仍是 Windows 环境缺少可用 CUDA NATTEN/libnatten，插值兜底不等同于官方训练 NAF；原始诊断网格也可能开放，最终质量以贴图后的封闭 GameReady GLB 和 mesh report 为准。

2026-07-31 `TASK_050_pixal3d_source_master_and_textured_export_pipeline.md` 已完成：主流程现在按“Pixal3D 贴图结果 → 几何母版/贴图母版 → 最终 GameReady GLB”分层保存。每个资产会保留 `*_geometry_master.blend`、`*_textured_master.blend`、`*_textured_master.glb`、`textures/*.png`，再生成 `*_game_ready.glb`、manifest、网格报告和完整导出索引；索引会明确列出源母版、外部贴图、最终 GLB、动作和碰撞文件。Blender 5.2 实际打包回归通过，验证资产含 2 张外部 PNG 贴图；角色静态未绑定模式仍不生成动作和碰撞体，建筑/场景/地形/道具规则保持不变。8188 已重新加载新节点代码并通过 API 回归，8189 SPAR3D 未修改。当前限制是母版来自 Pixal3D 当前可用的贴图 GLB 导出阶段，不是原生 CuMesh/DCC 手工高模；后续可继续接入更高质量源格式。

2026-07-31 `TASK_049_pixal3d_comfy_native_crash_stabilization.md` 已完成：定位到 8188 Pixal3D 贴图阶段在显存压力最高时执行 `image_cond_model.cpu()`，触发 Windows/PyTorch `c10.dll` 的 `0xc0000005` 原生访问冲突；新增贴图专用 `offload_image_cond=False`，贴图结束后由 `handle.offload()` 统一释放。质量测试 1（1536/2K，Prompt `e0a770dc-1460-4080-90be-bcb591e5f399`）和质量测试 2（1536/3K，Prompt `93fbce9b-d98b-42ad-85c5-cd42a981308a`）均完整生成 GLB、Blender 工程、manifest 和网格报告，分别耗时约 425.69 秒与 510.20 秒；两次均 `watertight=true`、0 boundary、0 non-manifold，修复后无新的访问冲突或相关 WER 事件。8188 保持 PID `36640`，独立 SPAR3D 8189 保持 PID `39216`；贴图阶段会暂时多占用条件模型显存，4K/极限档仍需谨慎逐级测试。

2026-07-31 `TASK_048_pixal3d_character_style_variants.md` 已完成：主工作流人物生成预设现在提供两个版本，GameReady 继承并记录：`东方WOW（非Q版）`（默认，映射 `standard_v1`）和 `东方Q版（绑定优化）`（映射 `chibi_q_v1`）。8188 `/object_info/Pixal3DGamePreset` 已确认两个选项及默认值；标准静态包 `task046_wow_adaptive_v2`、Q 版 smoke 包 `task048_q_style_smoke` 和主预设驱动的 `task048_q_style_mainpreset_v2` manifest 映射通过，人物仍不生成碰撞体。可见模型风格仍由输入参考图决定，版本选择负责对应角色比例/骨架/动作元数据。

2026-07-31 `TASK_046_pixal3d_closed_model_master_pipeline.md` 已完成：修复了 UV 展开后读取源拓扑造成的误报，最终质量门槛改为 UV 展开前的索引化 CuMesh 快照；主链路实际生成 `task046_wow_adaptive_v2` 的源拓扑为 0 boundary、0 non-manifold、`watertight=true`，UV seam 另存为渲染诊断。raw geometry 仍保留为诊断文件，GameReady 报告继承源拓扑门槛。

2026-07-31 `TASK_047_spar3d_local_comfyui_workflow.md` 已完成 SPAR3D 独立对比流程：创建 `third_party/comfyui_spar3d/` 隔离 ComfyUI/Python 环境，使用 RTX 3060 12GB 的 `SPAR3D_LOW_VRAM=1`，独立服务端口为 8189，现有 Pixal3D 8188 流程保持不替换。官方 `SPAR3DLoader`、`SPAR3DSampler`、`SPAR3DSave`、`LoadImage` 节点已通过服务注册检查；官方工作流副本和 12GB 预设分别位于 `workflow/spar3d_example_official.json`、`workflow/spar3d_3060_12gb.json`，启动脚本和授权说明位于 `workflow/start_spar3d_comfyui.ps1`、`workflow/SPAR3D_LOCAL_SETUP.md`。Hugging Face 账户 `linlane` 已获授权并完成 7.33GB 模型下载。原生 Windows `uv_unwrapper` 和 `texture_baker` 在实际网格上触发访问冲突，已分别改用 `xatlas` 和 NumPy/PyTorch 兼容路径。512 纹理分辨率低显存真实推理成功，约 36 秒输出 526KB GLB：`C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output\SPAR3D_validation_512_00001_.glb`，后续仍需 Blender/Godot 前台查看资产观感。

2026-07-31 `TASK_045_pixal3d_chibi_character_rig_optimization.md` 实现：用户确认新的 3～4 头身东方 Q 版 A-Pose 参考图适合转模和绑定；该阶段曾将主工作流临时设为 Q 版默认。Blender 新增 Q 版骨架比例、Q 版空间权重区域和 0.72 动作幅度收敛，manifest 记录 `character_style`、`rig_profile`、`motion_profile`；静态未绑定和手动绑定仍为显式选项，人物不生成碰撞 GLB。Q 版自动/静态/手动 Blender 导出、GLB 结构、工作流契约和 8188 API 回归通过；随后由 TASK_048 恢复 WOW 非 Q 版默认并保留双风格选择。

2026-07-30 `TASK_041_pixal3d_quality_profile_ladder_and_linkage.md`：新增快速、平衡、质量测试 1、质量测试 2、质量优先和极限测试六档递进配置，统一覆盖 pipeline、形体/贴图步数、token、导出面数和贴图尺寸；主工作流默认从质量测试 1 开始。preset 现在也连接完整导出清单，GameReady UI、日志、manifest 和 `_export_index.json` 会记录实际解析参数，用于确认选项联动。当前需重启 ComfyUI 后端并按档位逐级生成验证，极限档可能触发 RTX 3060 12GB 显存不足。

2026-07-30 `TASK_042_pixal3d_character_motion_fix.md` 已完成代码与验证：将 Pixal3D 程序动作升级为完整身体的 `procedural_validation_v2`，Walk/Run 各驱动 21 个骨骼并保持原地循环，Attack 驱动 13 个骨骼；修复 Blender 5.2 F-Curve 外推枚举兼容问题；保留 `ACT_*` 并新增 Godot `idle/walk/run/attack/...` 别名；manifest 增加动作诊断、根骨位移和绑定状态。GameReady 新增“自动绑定（逐网格）/手动绑定（只生成 Blender 工程）”选项：手动模式输出 `*_manual_bind.glb`、`*_project.blend` 并设置 `manual_binding_required=true`，不伪造自动权重结果。自动和手动新包均已通过 Blender 导出、GLB 重导入和 Godot 4.7.1 无界面动作读取检查，10 个运行时动作均存在且包含动画轨道；自动包仍有一个网格使用空间权重兜底，因此 `motion_ready=false`，需用户前台检查或在手动模式刷权重。修改后的 ComfyUI 自定义节点需要重启后端后才会显示新绑定选项。

2026-07-31 `TASK_042` 追加验证：攻击准备/命中/回收姿势已降低过大的侧向翻转并增加右臂前伸，走路/跑步关键姿势的画面抽查通过；最新自动包与手动绑定包均通过 Godot 4.7.1 GLB 动画轨道回归和 World Editor 资产导入回归。当前不再继续扩大程序动作设计，最终武器跟手、服装穿插和动作观感以用户在 Preview3D/Godot 前台确认及手动权重修正为准。

2026-07-31 `TASK_043_pixal3d_extreme_visual_quality_upgrade.md` 实现：新增“极限测试 A（保细节）/B（贴图增强）/C（综合增强）”三个高质量对比档。A/B/C 均关闭 remesh 以保留原始网格细节，B/C 分别提高贴图采样步数与贴图引导强度；GameReady manifest 和 `_export_index.json` 现在记录 `guidance`、`texture_guidance`、`remesh` 及 `detail_strategy`。已通过 Python 编译、工作流 JSON 解析、契约测试和 8188 后端接口回归；仍需用户用同一参考图按 A→B→C 逐档做前台视觉确认。

2026-07-31 `TASK_044_pixal3d_static_character_glb_and_static_collisions.md` 实现：主工作流默认切换为“不绑定骨骼（仅 GLB）+不生成动作”。人物交付不创建 Armature、不写入自动权重、不生成动作和 collision GLB，manifest 标记 `static_unbound`、`manual_binding_required=true`、`collision_mode=none`；建筑、场景、地形和道具仍默认生成 `auto_box` 碰撞体。自动绑定与手动绑定选项保留为显式高级模式。静态人物 GLB 与静态资源碰撞体均已通过 Blender 实际交付回归。

2026-07-30 `TASK_040_pixal3d_quality_and_character_animation.md` 第一轮实现：主 Pixal3D 工作流切换为质量优先测试档，启用 1536 cascade、16/18 步、65536 token、60000 面预算和 4096 贴图；保留 3060 12GB 平衡档作为回退。Blender 角色绑定改为按网格独立尝试自动/包络权重，失败对象才使用区域约束空间权重，并输出部分兜底诊断；动作接口和输出合同保持不变。当前仍需用户重启 ComfyUI 后重新生成并在 Blender/Preview3D 检查动作质量。

2026-07-30 已完成 `TASK_039_pixal3d_candidate_label_default.md` 代码修改：确认 `candidate_label` 是固定字符串 `单模型`，截图中的 `true` 实际属于 `force_offload`；已将 Image To Geometry 的 `force_offload` 默认值和主工作流保存值改为 `false`，并补充契约测试。修改后的自定义节点仍需重启 ComfyUI 后端，已打开的旧工作流需要重新加载。

2026-07-30 已完成 `TASK_038_pixal3d_main_workflow_actions_and_export.md` 第一轮实现：修正主工作流默认停在“模型后停止”导致的贴图、游戏 GLB 和动作不生成问题；人物默认执行自动贴图与完整动作包，最终 GameReady GLB 已连接到主预览节点，追加动作工作流也增加更新后模型预览。新增 `Pixal3DExportPackageIndex`，为模型、静态碰撞、可编辑 Blender 工程、Manifest、动作列表和输出目录生成完整导出索引 JSON；空白 `project_name` 会按输入 GLB 生成唯一输出目录，避免覆盖。工作流契约测试、JSON 解析、Python 编译、节点直接加载和临时导出索引测试均通过；修改后的自定义节点仍需重启 ComfyUI 后端后才会加载。

项目当前状态记录

更新时间：2026-07-31

当前阶段：Pre-Alpha（设计初始化与技术原型阶段）

当前结论：

项目已经具备基础的 Godot 运行环境、3D 起始村镇技术原型、Blender 固定资产库和独立五人战斗 UI/规则原型，但尚未形成正式的 Alpha 可玩版本。当前正式产品方向为：3D、固定约 45° 摄像机、WOW 风格、仅使用中国元素的东方五人组队回合制 RPG；用户已确认“A 的东方 WOW 风格人物 + C 的模块化手绘低多边形建筑与地形”混合美术基调，非 Q 版比例、体积感、材质层次和强轮廓继续作为共同基线。核心设计、架构、内容数据库和编码规范已完成首轮基线确认；ART_GUIDE、AI_PROMPT_STANDARD、SYSTEM_ARCHITECTURE、CODING_STANDARD、AI_GAME_STUDIO_MANAGER 和地图管线均已同步 3D 目标。旧 2D 表现、地图数据、资源生产脚本、验证包及对应任务文档已按用户要求删除，后续不再作为任何参考。

2026-07-30 已完成 `TASK_037_confirm_hybrid_art_direction.md`：用户确认 A 方案人物与 C 方案建筑/地形的混合美术基调。混合参考图已保存至 `assets/generated/concept/qingxi_village_style_baseline_a_character_c_environment_01.png`，并记录 Prompt；`docs/ART_GUIDE.md` 已更新至 v2.4，`docs/AI_PROMPT_STANDARD.md` 已更新至 v1.5。该图为 `confirmed_style_baseline`，只用于风格与资源拆分参考，不是运行时最终资源。下一步仍需制作低成本角色、建筑和地形 `validation` 资源，在固定约 45° 镜头下验证比例、接地、材质尺度、碰撞、遮挡、导航和战斗可读性。

2026-07-30 已完成 `TASK_038_character_model_conversion_validation.md`：生成单角色 A-Pose 图生 3D 验证参考图 `assets/generated/validation/characters/qingxi_warrior_a_pose_validation_01.png`，并记录 Prompt。该图用于 Pixal3D/单图 Image-to-Geometry 的首轮形体测试，尚未转模、导出 GLB 或接入 Godot，资源状态保持 `validation`。

2026-07-30 已建立 Pixal3D 游戏资产生产工作流交接包，文件位于 `workflow/`：主工作流支持单模型、模型后停止/自动贴图、游戏 GLB、人物动作包和静态碰撞；独立追加动作工作流支持在不重新建模的情况下扩展角色动作；`workflow/PIXAL3D_GAME_ASSET_WORKFLOW.md` 记录 ComfyUI、Pixal3D、本机 Blender、模型路径、输出合同和 Godot 接入回归项。当前工作流已在 ComfyUI/Blender 环境完成静态资产、人物资产和追加动作节点验证；Godot 侧的 GLB 复制、动作名称映射、碰撞场景包装和 Asset Metadata 正式登记仍需后续接入，生成资产默认保持 `validation`。

2026-07-30 已登记 MMORPG World Editor 平台扩展架构提案 `TASK_027_world_editor_platform_expansion.md`，新增 `docs/WORLD_EDITOR_ARCHITECTURE.md`。本提案将 WorldData v2 底座、Terrain、Asset Metadata、Prefab/Blueprint、Gameplay Layer、外部规则生成、AI World Designer、World Streaming 和地图验证拆为 `TASK_028`～`TASK_035`，并规定 `WorldData v1` 兼容读取、WorldData v2 分层契约、256m Chunk 复用、PackedScene 引用和 AI JSON 白名单边界。后续已按子任务开始实现数据基础；正式村庄场景仍未被修改，完整编辑器闭环也尚未完成。

2026-07-30 已完成 `TASK_028_world_data_v2_foundation.md`：新增 WorldData v2 schema 校验、v1/v2 兼容读取、v1 对象迁移 ID 和 v2 嵌套对象到现有编辑器扁平记录的适配；`WorldDataStore.load_world_json()` 已接入兼容层，新增显式 `save_world_v2_json()`，旧 `save_world()` 仍保持 v1 输出。新增 WorldData v2 无界面回归测试；Godot 4.7.1 编辑器加载、World Editor 原有四项回归和本任务测试通过。后续 Terrain、Prefab、Gameplay、Streaming、AI 规则和验证已分别完成第一轮数据基础，正式 v2 场景保存仍待后续。

2026-07-30 已完成 `TASK_029_terrain_editing_foundation.md`：新增单 Chunk 高度场、Raise/Lower/Flatten/Smooth/Terrace 高度笔刷、四层材质权重 Paint/Erase/Replace、FastNoiseLite 确定性地貌生成、河流中心线/水体多边形特征、Terrain JSON sidecar 和基础高度 `ArrayMesh` 构建。Terrain 无界面回归通过；Dock 已提供数据原型控件和视口连续高度笔刷/中心河流特征入口，材质 Shader、碰撞/导航生成、运行时水面和正式地图接入仍未实现。

2026-07-30 已完成 `TASK_030_asset_metadata_placement.md`：新增 Asset Metadata 注册表和 Placement Solver，兼容旧资源记录并规范化 kind、尺寸、适用区域、地面吸附、最大坡度、占地间距、连接点、LOD 和成本字段；非法尺寸、坡度规则、重复 ID、区域不匹配、占地重叠和连接点缺失可返回稳定错误码。无界面测试通过；Dock 拖放规则接入、metadata 编辑面板、连接点 Gizmo 和运行时 LOD 资源接入仍未实现。

2026-07-30 已完成 `TASK_031_prefab_gameplay_layer.md`：新增 Prefab/Blueprint 注册表、组件规范化、Prefab 实例记录和无 Mesh 复制的展开描述；建筑可描述模型、collision、navigation、NPC 出生点、交互点、装饰插槽、逻辑模板和连接点。新增统一 Gameplay Layer，支持 NPC 出生点、交互点、传送点、刷怪区域、触发区域、导航区域和水域，并支持按类型/Chunk 索引及跨记录引用检查。无界面测试通过；编辑器 Gizmo、运行时 Node 构建、当前青溪村接入仍未实现。

2026-07-30 已完成 `TASK_032_external_rules_ai_world_designer.md`：新增外部 JSON Rule Set schema、禁止脚本/命令字段扫描、白名单规则执行器和 AI World Designer 预览接口。规则支持 Prefab/资产线性布局、网格、确定性散布、Gameplay 输出和 Terrain 请求；同 seed 输出稳定，缺失引用被拒绝，AI 方案在用户确认前不会写正式地图。新增 `data/world_editor/rules/qingxi_village.json` 示例和无界面测试；Dock 已提供本地 Rule Set/AI JSON 校验预览入口，正式保存提交和外部服务调用仍未实现。

2026-07-30 已完成 `TASK_033_world_streaming_lod_visibility.md`：新增运行时独立 `scripts/map/world_stream_manager.gd` 和同步 `world_stream_runtime.gd`，支持 Chunk LOADING/PRELOADING/LOADED/UNLOADING/FAILED 状态、加载失败重试、预加载/卸载滞回、基础 PackedScene/primitive 实例化、LOD 距离选择、Chunk 和对象视距过滤。两个无界面测试通过；异步加载、节点池、遮挡查询和正式运行时场景接入仍未实现。

2026-07-30 已完成 `TASK_034_world_validation.md`：新增统一 World Validator，输出包含 code、severity、object_id、chunk_key、message 和 fix_hint 的报告，覆盖资源/Prefab/collision、悬空/埋入、占地重叠、连接点、Gameplay 引用、路径连通、Chunk 边界和性能预算。多故障无界面测试通过；真实物理、导航烘焙和实机性能采样仍未实现。

2026-07-30 已完成 `TASK_035_world_editor_pipeline_integration.md` 第一轮：新增 Pipeline Facade 串联 Terrain、资产注册、Prefab、Gameplay、外部规则/AI、WorldData v2、Validator 和 WorldStreamManager；Dock 已接入 Terrain 数据原型的高度/材质中心笔刷、seed 地貌生成、中心河流特征、预览网格、本地 Rule Set/AI JSON 校验预览和新验证器入口；WorldDataStore 新增显式 v2 JSON 写入。端到端无界面测试、编辑器脚本检查和编辑器无界面加载通过；Dock Prefab/Gameplay 专用编辑面板、Terrain 材质 Shader、碰撞/导航生成、运行时水面、异步运行时加载、正式运行时场景接入和前台地图 QA 仍未完成。

2026-07-30 已完成 `TASK_036_asset_import_pipeline.md` 第一轮：新增 Asset Import Pipeline，严格优先扫描 `res://Assets/`，兼容当前项目的 `res://assets/3d/`，递归识别 `.glb`、`.gltf`、`.tscn`；自动分析 Mesh、三角面、Bounds、Pivot、材质/贴图、骨骼、动画、LOD 和碰撞信息，并生成 `data/world_editor/asset_metadata/` 单资产 Metadata 与 `data/world_editor/asset_database.json` 统一索引。Dock 已接入扫描与分析、缩略图、AI 分类建议、Metadata 字段编辑和人工确认；确认后的字段在源文件未变化时不会被重复分析覆盖。`AssetAIClassifier` 当前使用可替换适配器和本地确定性回退，已生成结构化 AI 输入，但尚未接入外部视觉模型。Asset Import 无界面测试、编辑器无界面扫描/加载、Asset Metadata 与 World Editor Pipeline 回归通过；当前资产数据库包含 20 条扫描记录，均处于待确认状态，前台缩略图质量和外部 AI 服务仍待后续确认。

2026-07-30 已创建并完成 `TASK_025_godot_scene_generation_plugin.md` 第一阶段：建立 `addons/mmorpg_world_editor/` Godot 4 `EditorPlugin` 框架、内置工具菜单入口、可停靠编辑器面板、资源分类占位树、原生 `SubViewport` 3D 预览和 Node3D 选择属性占位面板。当前只完成 UI 框架，资源扫描、拖拽实例化、摆放工具、JSON 保存、程序化生成、Chunk 和植被刷子均保持待开发；旧实验性 `addons/scene_generator/` 保留但已不再作为启用入口。Godot 4.7.1 无界面插件加载检查通过，待用户前台确认 Dock 布局。

2026-07-30 已完成 `TASK_025` 第二阶段：MMORPG World Editor 现在优先扫描 `res://Assets/`，并兼容当前项目的 `res://assets/3d/`；支持 `.glb`、`.gltf`、`.tscn` PackedScene 资源读取、manifest 元数据、Buildings/Trees/Rocks/Props/NPC/Effects 分类、3D 缩略图、点击预览和拖入插件预览视口实例化。实例对象保留 PackedScene 引用并记录 asset metadata，不复制 Mesh。第三阶段的主编辑器视口摆放工具、快捷键、吸附、复制、删除和撤销尚未实现；本阶段无界面编辑器检查和现有回归测试通过，待用户前台验证资源库与拖拽观感。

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
- `assets/3d/characters/player/player_character_asset_manifest.json`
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
- `assets/3d/village/expanded_village_asset_manifest.json`
- `assets/3d/village/CN_Village_Extended_Asset_Library.blend`
- `assets/3d/village/CN_Village_Extended_Layout_Preview_A.png`
- `assets/3d/village/starting_village_asset_manifest.json`（原有资产）
- `assets/3d/village/CN_Village_Starter_Asset_Library.blend`（原有资产库）
- `scripts/3d/blender_build_extended_village.py`
- `assets/3d/village/terrain/`
- `assets/3d/village/structures/`
- `assets/3d/village/props/`
- `assets/3d/village/nature/`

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
- 已新增单图转 3D 验证参考图：`assets/generated/validation/characters/qingxi_warrior_a_pose_validation_01.png`；该图采用全身 A-Pose、纯色背景和可分离轮廓，供 Pixal3D 首轮形体测试使用，尚未转模或替换现有玩家 GLB。
- 已归档 Quaternius Universal Animation Library Standard 的本地 CC0 包作为后续动作重定向参考；当前玩家不依赖外部动画运行。
- 已补齐村镇资产的独立 Blender 源文件索引：现有基础资产、扩展资产共 18 个独立 `.blend` 源文件，树木、竹丛、灯笼、房屋和水系模型均可单独打开、修改和重新导出。
- 已在 Godot 扩展主场景中实例化原有住宅、牌坊、石桥、水井、灯笼、竹丛和树木，以及新增建筑、水系、草地、池塘和木桥，并建立扩展场景的地面/建筑/桥梁/水系碰撞代理。
- `TASK_004` 与 `docs/MAP_ASSET_PIPELINE.md` 现在作为当前 3D 模块化地图生产合同保留；旧 2D/2.5D 验证包和运行时资源已删除。
- 资源制作和整理进度暂时领先于玩法闭环进度；正式资源不得沿用 Q 版或非中国元素方向。
- 已确认最终美术资源生产前必须先制作简单 `validation` 资源，逐项验证 Idle、Walk/Run、Attack、Skill、Hit、Down/Death 的关键姿态、动作过渡、帧布局、方向、脚底锚点、比例、碰撞、遮挡和游戏内可读性；只有全部必需动作通过并经用户确认验证结果后，才允许生成 `final` 最终资源。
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
| 美术设计 | 混合风格基调已确认，资源待实机验证 | ART_GUIDE v2.4 已记录 A 方案东方 WOW 风格人物、C 方案模块化手绘低多边形建筑/地形、固定约 45° 摄像机、3D 比例、纯中国元素、逐动作验证和模块化地图生产合同 |
| 系统架构 | 核心边界已确认，3D 表现层待迁移 | SYSTEM_ARCHITECTURE v1.3 已确定四层架构、五人队伍、BattleSession、统一指令结算、数据分层、固定 Camera3D、独立 3D 战斗表现层和未来联网控制器边界，尚未按目标架构重构代码 |
| 内容数据库 | 首轮索引已更新 | GAME_CONTENT_DATABASE v1.4 已登记探索人物、3 个验证 NPC、1 个 prototype 战斗入口、1 条 prototype 任务和 2 个 prototype 物品；正式 NPC、任务链、装备和剧情仍后置 |
| 编码规范 | 基线已确认 | CODING_STANDARD v1.2 已确定依赖方向、数据分层、3D 表现层边界、战斗编码边界、错误处理、测试要求和 AI 修改流程，旧原型暂不强制重构 |
| AI 协作提示词 | 混合风格 3D 资源验证流程已确认 | AI_PROMPT_STANDARD v1.5 已确定 A 方案东方 WOW 风格人物、C 方案模块化手绘低多边形建筑/地形的 Prompt 方向，以及逐动作姿态与播放过渡验证、先 validation 后 final 的实机验证闭环 |
| 版本管理 | Git 已初始化并推送，持续追踪 | VERSION_CONTROL v1.4 已记录 `main`、远程仓库、提交规则、动作验证矩阵、validation/final 资源版本、用户确认节点、实机测试和安全回滚规则 |
| AI 团队管理 | WOW 风格 3D 方向与动作验证流程已确认 | AI_GAME_STUDIO_MANAGER v1.5 已同步角色职责、用户决策权、OpenCode/Codex 分工、WOW 风格纯中国元素基线、逐动作验证门槛、任务流程、后台调试默认方式和前台测试授权规则 |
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
