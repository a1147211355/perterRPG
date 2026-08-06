# TASK_077：高模源资源到 Godot 游戏版的批量优化流程

任务编号：TASK_077

任务名称：高模源资源到 GameReady/LOD 游戏版的批量转换规范与实现任务

状态：

已登记，待用户提供高模源资源后执行批量转换

负责人：Codex 技术负责人

AI 角色：游戏制作人、系统架构师、美术资源开发师、技术美术、程序开发工程师、QA 测试工程师

创建时间：2026-08-02

前置文档：

- `docs/ART_GUIDE.md`
- `docs/ART_RESOURCE_HANDOFF.md`
- `docs/AI_PROMPT_STANDARD.md`

---

# 一、任务目标

建立“高质量源模型 → 批量游戏化处理 → Godot 验证资源 → 用户确认 → final 资源”的统一流程。

用户可以将可生成资源按生成工具的高质量档位（默认目标约 `1m` 面；实际以 manifest 中的 `faces` 和 `triangles` 为准）保留在源资源目录。程序不得直接把高模源文件作为运行时模型，而应对源文件创建不可覆盖的转换副本，批量生成适合本项目固定约 45° 摄像机和 Godot 运行的 GameReady/LOD 资源。

高模源文件用于保留细节、重新绑定、重新贴图和回滚；游戏性能只由实际导入、加载和渲染的 GameReady/LOD 资源决定。高模源的存在不能被误登记为正式运行时资源。

# 二、目录合同

## 2.1 环境 validation 资源的同目录优先规则

如果资源来自 TASK_076 环境图片归档包，优先使用以下同目录结构：

assets/source/environment/validation/<task_id>/
├─ source_1m_glb/                 # 用户提供的约 1M 面源 GLB，只读
├─ source_glb/                    # 用户提供的其他原始 GLB，只读
├─ game_ready_glb/                # GameReady/LOD validation 输出
└─ reports/                       # 扫描、转换和 Godot 验证报告

该目录合同优先于通用的 assets/source/high_poly/<asset_id>/ 归档建议。GameReady 输出仍不得覆盖源文件，也不自动替代 assets/3d/ 中的运行时资源。TASK_078 负责 TASK_076 的实际同目录接入、树木修复和流水拆分。

高模源资源推荐放置在：

```text
assets/source/high_poly/<asset_id>/
├─ <asset_id>_source_1m.glb 或源工程
├─ textures/                  # 源贴图，可选
├─ source_manifest.json       # 生成来源、授权、面数和输入信息
└─ README.md
```

按角色内容包归档时，也可以放在：

```text
assets/source/characters/<content_id>/models/high/
```

游戏版输出必须与源文件分离：

```text
assets/3d/<category>/<content_id>/
├─ <asset_id>_game_ready.glb
├─ lod/
│  ├─ <asset_id>_lod1.glb
│  └─ <asset_id>_lod2.glb
├─ <asset_id>_manifest.json
├─ <asset_id>_mesh_report.json
└─ <asset_id>_export_index.json
```

高模源目录不得作为 Godot 默认运行时资产目录；GameReady 输出不得覆盖高模源、贴图母版或 Blender 工程。

# 三、标准流程

```text
用户生成/提供约 1m 面高模源
→ 记录 asset_id、来源、授权和实际面数
→ 扫描模型、材质、贴图、骨骼、动作、UV 和拓扑
→ 创建独立转换副本
→ 按资源类别执行智能降面、贴图压缩、材质清理和 LOD 生成
→ 保留骨骼、权重、UV、动作名称和武器挂点
→ 输出 GameReady GLB、LOD、manifest、mesh report 和 export index
→ Godot 导入、无界面检查和固定 45° 实机验证
→ 记录问题并迭代 validation 版本
→ 用户确认后才登记为 final
```

批量转换必须是可重复的确定性流程：同一源文件、同一参数和同一版本脚本应产生可比较的面数、纹理、动作和报告；每次重跑必须创建版本目录或明确更新转换副本，不能静默覆盖源文件。

## 3.1 所有新 GLB 的强制生成后处理门禁

本任务规范同时适用于后续所有 AI、Blender、Python、MCP 和人工工具生成的 GLB。后续生成任务不得以“已导出 GLB”作为完成条件，必须在任务中执行通用入口：

```text
Godot --headless --path . --script res://scripts/tools/asset_processor_batch_runner.gd -- --source=<source_root> --output=<game_root> --report=<report_path>
```

门禁执行要求：

- `<source_root>` 只能指向只读源目录；`<game_root>` 必须是独立输出目录。
- 任务报告必须包含源/目标文件大小、vertices、triangles/faces、材质、贴图尺寸、模型尺寸、缩放建议、LOD、碰撞和源文件未修改状态。
- 门禁成功后仍需完成 Godot 导入、固定约 45° 镜头、比例、接地、碰撞、遮挡和性能检查；`validation` 未经用户确认不得登记 `final`。
- 骨骼动画、多网格、多 primitive、GLTF/FBX 写出或 Atlas UV 重写暂不受内置静态后端覆盖时，必须留下 `blocked`/`review_required` 报告并转专用适配器，不能直接复制原始 GLB 到运行时目录。

因此，任何新增资源任务的验收清单都必须包含“GLB 生成后 Asset Processor 门禁”和对应报告路径。

# 四、默认游戏资源预算

以下是当前项目的初始上限，不是脱离 Godot 实机测试的永久冻结值：

| 资源类别 | GameReady LOD0 初始上限 | LOD1 默认比例 | LOD2 默认比例 |
|---|---:|---:|---:|
| 场景/模块 | 80,000 三角形 | 50% | 20% |
| 建筑/硬表面 | 60,000 三角形 | 50% | 20% |
| 地形/岩石 | 40,000 三角形 | 50% | 20% |
| 主角/重要角色 | 60,000 三角形，验证上限 90,000 | 50% | 20% |
| 普通 NPC | 40,000 三角形 | 50% | 20% |
| 道具/武器 | 30,000 三角形 | 50% | 20% |

实际预算必须写入 manifest。固定 45° 镜头下看不清的细节优先烘焙到法线/贴图或删除，不用高面数替代材质和轮廓设计。角色、头发、手指、布料薄片、武器尖端和碰撞关键轮廓必须在每个 LOD 中抽查。

# 五、贴图与材质规则

- 高模源贴图可以保留原始尺寸；游戏版默认主颜色贴图不超过 2048，普通配件和法线/粗糙度贴图优先使用 1024。
- 4K 贴图只允许用于固定镜头近景、主角特写或用户明确确认的资源，并必须记录显存/包体风险。
- 无透明的颜色贴图可以使用有损压缩；透明、法线和遮罩必须在 Godot 中检查压缩伪影。
- 删除未使用贴图、空材质槽、重复材质和未引用动作；不能为了减小文件而删除运行时必需的骨骼、UV 或动作。
- GLB/Blend 中的源贴图、GameReady 外部贴图和 Godot 导入贴图必须在 manifest 中分别记录，不能把源贴图尺寸误当成运行时贴图尺寸。

# 六、角色与动作保护规则

角色批量优化必须优先保留：

- Mixamo 或项目角色骨骼名称、层级和根骨策略。
- Armature Modifier、顶点组和权重覆盖率。
- UV、材质槽和动作曲线。
- `idle`、`walk`、`run`、`attack`、`defend`、`cast`、`hit`、`death`、`escape`、`jump` 等运行时名称或 manifest 映射。
- `RightHand`、`LeftHand` 等武器/盾牌挂点骨骼。

自动降面不能保证复杂 AI 网格的权重和动作质量。出现权重丢失、手指/头发破坏、武器穿插、动作脚底漂移或根骨位移异常时，必须保留高模源并转入 Blender 手动修正，不得把失败结果标记为 `motion_ready` 或 `final`。人物不使用静态碰撞 GLB 替代 Godot 的 `CharacterBody3D + CollisionShape3D`。

# 七、验收标准

每个批量转换资源至少必须通过：

1. 源文件未被修改，源文件和输出文件路径可追踪。
2. `source_faces`、`source_triangles`、`runtime_triangles`、LOD 面数、材质数、贴图尺寸和文件大小写入报告。
3. 高模源没有开放边界或非流形问题时，GameReady 继承拓扑报告；存在问题时必须输出警告并阻止静默进入 final。
4. 角色骨骼、权重、动作、根节点、脚底接地和武器挂点可以在 Blender 中检查。
5. Godot 能导入 GameReady GLB，动画名称可读取，模型尺寸/朝向/接地正确。
6. 固定约 45° 镜头下完成模型轮廓、材质、动作、遮挡和可读性检查。
7. 必需动作逐项检查 Idle、Walk/Run、Attack、Skill/Cast、Hit、Down/Death；盾牌、远程、蓄力和重攻击资源还要检查武器跟手与根骨位移。
8. Godot 无界面启动、资源数据库/manifest 检查和必要的前台验证结果写入任务或项目状态。
9. 用户确认前保持 `validation`，不得批量登记为 `final`。

# 八、开发交接

后续程序实现时，应优先复用现有 Blender `--mode package`、manifest、mesh report 和 export index 逻辑，不重写已经存在的 GameReady 单资产导出逻辑。新增批处理入口负责扫描源目录、按 asset_id 分类、调用同一套转换参数、生成版本目录和汇总报告。

程序不得默认把所有高模都压成同一个面数；必须按 manifest 的 `category`、`camera_profile`、`runtime_budget` 和是否角色/动作资源选择预算。批处理失败时保留失败报告和原始源文件，不生成伪造的可运行 GLB。

# 九、当前状态与未决项

- 本任务的通用规范已登记；TASK_078 已完成首批环境源扫描和 GameReady LOD0 验证副本转换。
- TASK_076 当前实际收到 22 个位于 `source_glb/` 的环境源 GLB；三角形、顶点数、文件哈希和输出追踪见 `assets/source/environment/validation/task_076/resource_catalog.json` 与 TASK_078 转换报告。新增源文件仍需补充来源/授权信息。
- 角色最终骨骼标准、动作重定向质量、LOD 距离、贴图压缩模式和不同硬件性能指标仍需 Godot 实机验证。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
