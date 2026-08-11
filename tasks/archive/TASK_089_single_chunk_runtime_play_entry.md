# TASK_089：WorldData v2 单 Chunk 可运行入口与固定 45°交互验收

任务编号：`TASK_089`

任务名称：WorldData v2 单 Chunk Runtime 入口、玩家移动和建筑碰撞实机验收

任务状态：`rework_required`

负责人：Codex 技术负责人

唯一写入者：用户授权的开发 AI

AI 角色：游戏制作人、游戏设计师、系统架构师、Godot 程序开发工程师、技术美术、QA

前置任务：`TASK_085`、`TASK_086` 技术闭环、`TASK_087`、`TASK_088`

创建时间：2026-08-03

用户验收人：用户

视觉返工记录：2026-08-03 用户反馈“人物还是有点大了，模型和材质也很丑”。因此 TASK_089 的技术测试仍保留，但固定 45°视觉验收不通过；TASK_090 负责修正验证人物 proxy 和建筑 validation 资产，未获用户确认前不得标记 TASK_089 completed。

---

## 一、任务目标

### 1.1 背景

`TASK_086` 已经打通了一个茶馆资产的处理、元数据、只读 Asset Catalog、Registry、Placement Solver、WorldData v2 单 Chunk、Runtime Adapter 和 headless 碰撞探针。现有 Runtime Adapter 已能把：

```text
WorldData bundle
→ Asset Catalog
→ asset_id
→ runtime_scene_path
→ PackedScene
→ 材质、LOD、碰撞
```

但是当前项目没有把这条链路挂到一个可直接运行的验证场景上：项目没有默认 `run/main_scene`，旧的 `player_headless_test.gd` 仍引用已经移除的旧玩家/村庄场景。下一步需要把现有模块接成一个最小、可见、可操作的单 Chunk 入口，而不是再创建一个 Loader、Generator 或资产数据库。

### 1.2 用户目标

用户打开指定的单 Chunk 验证场景并运行后，应能看到茶馆和道路，使用现有玩家移动控制围绕茶馆行走，撞到建筑时不能穿透；固定 45° 镜头跟随玩家但不自由旋转。该入口只用于确认正式资产闭环，茶馆仍保持 `validation/review_required`，不自动晋级为 `confirmed`。

### 1.3 功能目标

1. 建立一个明确的 `WorldData/chapter01/sanhe_market/` 单 Chunk 运行入口。
2. 复用现有 `world_data_store.gd` 读取 bundle，复用现有 Asset Catalog Builder/Pipeline 读取只读索引。
3. 复用现有 `scripts/map/world_stream_runtime.gd` 和 `scripts/map/world_stream_manager.gd` 完成同步加载，不创建新 Loader。
4. 复用现有 `scripts/3d/player_controller.gd`，只提供验证所需的最小玩家碰撞体和显示占位，不启动角色资产管线。
5. 使用 TASK_087 已确认的探索镜头约定：透视、水平对角线约 45°、向下俯角约 35°、FOV 35°，并保存运行时截图和报告。
6. 将运行入口、玩家移动、建筑碰撞、Asset Catalog 引用和固定镜头纳入可重复的 Godot 测试。

### 1.4 非目标

- 不批量生成村庄、NPC、怪物或任务内容。
- 不实现完整 AI World Designer。
- 不扩展 3×3 Chunk、异步加载、节点池、Streaming 预算或大地图策略。
- 不重写 WorldData v2、Terrain、Prefab、Gameplay、Validator、World Streaming 或 Runtime Adapter。
- 不把任何 `validation` 资产标记为 `confirmed/final`。
- 不恢复或覆盖当前工作区中来源不明的旧场景、旧资产和删除记录。

---

## 二、现状核对结果

### 2.1 已确认可复用模块

- `addons/mmorpg_world_editor/save_system/world_data_store.gd`：已有 `load_world_v2_bundle()`，能读取 manifest、zones、gameplay、Chunk sidecar 和 Terrain sidecar。
- `scripts/map/world_stream_runtime.gd`：已有 Asset Catalog 注入、`asset_id` 查询、状态门禁、`runtime_scene_path` 解析、PackedScene 实例化、标准缩放和 Chunk 节点管理。
- `scripts/map/world_stream_manager.gd`：已有同步 Chunk 状态机、焦点位置和 Chunk LOD 选择。
- `scripts/3d/player_controller.gd`：已有 WASD、相机相对方向、跑步切换、点击移动和 `CharacterBody3D.move_and_slide()`。
- `addons/mmorpg_world_editor/asset_metadata/asset_catalog_builder.gd`：每资产 `asset_metadata.json` 为权威，全局 `data/world_editor/asset_database.json` 为 Builder 生成的只读索引。
- `WorldData/chapter01/sanhe_market/`：已有 v2 manifest、`chunks/0_0.json`、`terrain/0_0.json`、`zones.json` 和 `gameplay.json`。
- `data/world_editor/asset_processor/visual/TASK_086/`：已有固定 45°单资产、单 Chunk 和运行时截图，已通过人工查看材质/白模排除的初步检查。

### 2.2 当前缺口

- 没有把 WorldData v2 bundle、Runtime Adapter、玩家和固定镜头组成一个可直接运行的验证场景。
- `project.godot` 当前没有默认 `run/main_scene`；本任务先提供明确的 validation scene 入口，不把它误设为正式产品主场景。
- `scenes/3d/player.tscn` 和 `scenes/3d/expanded_starting_village.tscn` 当前不存在；旧 `player_headless_test.gd` 依赖它们，不能作为本任务的运行入口。
- TASK_086 的技术 gate 已通过，但茶馆 metadata 的 `status` 仍为 `validation`，`review_required` 仍为 `true`，固定 45°最终用户确认仍未替代。

### 2.3 TASK_086 验收边界

本任务允许在明确 `allow_validation_preview` 的前提下加载茶馆验证资产，但不得修改其状态、不得把它加入 confirmed Generator 资产池。TASK_086 的原始 GLB、Game Asset、metadata、Catalog、WorldData 和已有截图均视为输入证据，不在本任务中重新生成或覆盖。

---

## 三、参与角色

### 游戏制作人

确认本任务只服务于“一个建筑可运行”的最小可玩闭环，禁止范围外扩。

### 游戏设计师

确认固定斜俯视探索、玩家绕建筑移动和入口/道路可读性。

### 系统架构师

确认继续使用 WorldData v2、Asset Catalog、Runtime Adapter 和现有 Streaming 状态机，不产生平行 Loader 或玩家世界数据通路。

### Godot 程序开发工程师

实现验证场景编排、玩家碰撞体、固定镜头接线和测试，不重写底层世界系统。

### 技术美术

检查运行时材质、比例、接地、LOD/碰撞显示关系和固定 45°镜头可读性。

### QA 测试工程师

运行新旧回归测试，检查场景加载失败、Catalog 缺失、资产状态门禁、玩家移动和建筑碰撞，并整理截图证据。

---

## 四、设计方案

### 4.1 运行链路

```text
TASK_089 validation scene
        ↓
WorldDataStore.load_world_v2_bundle()
        ↓
Asset Catalog Builder/Pipeline.load_asset_catalog()
        ↓
WorldStreamRuntime.configure(... allow_validation_preview=true)
        ↓
WorldStreamRuntime.set_focus_position()
        ↓
Chunk_0_0 / road / tea-house PackedScene
        ↓
PlayerController + validation collision body
        ↓
fixed 45° Camera3D
```

入口脚本只负责组装和生命周期管理；资产解析、Chunk 状态、PackedScene 实例化和状态错误继续由现有模块负责。

### 4.2 玩家与碰撞

- 使用现有 `player_controller.gd`，不复制移动逻辑。
- 验证场景提供一个带 `CapsuleShape3D` 的 `CharacterBody3D`，必要的显示使用轻量验证占位，不引入新的角色资产。
- 运行时使用现有茶馆 PackedScene 中的碰撞资源；地面只建立与当前平坦 Terrain sidecar 相符的验证碰撞面。
- 测试至少覆盖：从出生点移动到茶馆侧面、沿建筑外缘移动、碰撞后不能穿过建筑、从道路入口方向接近建筑。

### 4.3 固定镜头

- 透视 `Camera3D`。
- 水平对角线方向约 45°，向下俯角约 35°，FOV 35°。
- 镜头跟随玩家位置并保持方向，不允许玩家输入自由旋转。
- 不把固定镜头参数写入资产 metadata，也不让镜头逻辑承担 WorldData 或 Streaming 职责。

### 4.4 错误处理

入口必须把现有 Runtime Adapter 的失败结果保留为可诊断报告，至少覆盖：

- bundle manifest/sidecar 读取失败；
- Asset Catalog 不存在或缺少 `asset_id`；
- 资产状态不允许预览；
- `runtime_scene_path` 不存在或 PackedScene 无法实例化；
- Chunk 进入 `FAILED`；
- 玩家或碰撞体缺失。

不允许用 `asset_path` 直接绕过 Catalog；不允许遇到错误时静默生成替代房屋。

---

## 五、允许修改范围

### 5.1 计划新增

- `scripts/map/world_data_runtime_entry.gd`：单 Chunk validation 入口编排和固定镜头/验证玩家接线；不是新的 Loader。
- `scenes/generated/validation/runtime/task_089_single_chunk_runtime.tscn`：可直接打开运行的验证场景。
- `scripts/tests/mmorpg_world_editor_task089_single_chunk_runtime_headless_test.gd`：场景、bundle、Catalog、Runtime、玩家和碰撞回归。
- `scripts/tests/mmorpg_world_editor_task089_visual_capture.gd`：使用实际 TASK_089 场景保存固定 45°运行时截图。
- `data/world_editor/asset_processor/visual/TASK_089/`：本任务运行时截图、截图 manifest 和错误/验收报告。

### 5.2 计划修改

- `PROJECT_STATUS.md`：只记录 TASK_086 进入用户验收、TASK_089 设计/执行状态和本任务证据。
- `tasks/TASK_089_single_chunk_runtime_play_entry.md`：记录实际修改、测试、截图和恢复点。

### 5.3 默认禁止修改

- `scripts/map/world_stream_runtime.gd`
- `scripts/map/world_stream_manager.gd`
- `addons/mmorpg_world_editor/save_system/world_data_store.gd`
- `addons/mmorpg_world_editor/data/world_data_schema.gd`
- `addons/mmorpg_world_editor/data/world_data_compatibility.gd`
- `addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd`
- `addons/mmorpg_world_editor/generator/world_generator.gd`
- `addons/mmorpg_world_editor/validation/world_validator.gd`
- `data/world_editor/asset_database.json`
- `WorldData/chapter01/sanhe_market/`
- 任何源 GLB、Game Asset、旧场景、旧角色资产和与本切片无关的文档/系统。

如果实现时发现上述现有模块必须修改，先停止，说明原因、替代方案和影响，更新本任务后再写入。

### 5.4 开始前工作区记录

- 当前分支：`main`，与 `origin/main` 对比无领先提交。
- 工作区已有大量跨历史任务的修改、删除和未跟踪文件；这些不归属于 TASK_089。
- 本任务必须按新增/修改文件清单交付，不能使用整库恢复或把既有脏改动作为回滚手段。

---

## 六、测试方式

### 6.1 自动测试

新增 TASK_089 headless 测试至少验证：

1. 指定 validation scene 能加载，入口脚本存在且没有新增 Loader。
2. `world_data_store.gd` 能加载既有 v2 bundle，Catalog 能加载既有只读索引。
3. Runtime Adapter 通过 `asset_id` 实例化 `Chunk_0_0`，节点保留 `asset_id`、`runtime_scene_path` 和标准缩放 metadata。
4. 建筑节点有可用碰撞，材质检查不出现默认白色材质，LOD 资源路径仍可加载。
5. 复用 `player_controller.gd` 的玩家能移动、相机相对方向成立，并在茶馆外墙产生滑动/阻挡碰撞。
6. 相机保持固定 45° profile，跟随玩家位置而不自由旋转。
7. 删除/伪造 Catalog 或 runtime scene 的失败能进入现有错误报告，不会静默放置替代物。
8. 同一 bundle 和 seed 的两次运行结果一致，既有 TASK_086 数据不被改写。

### 6.2 既有回归

保留并运行现有 World Editor、WorldData v2、Asset Processor、Streaming、Runtime Adapter、Generator、Validator 和 TASK_086 垂直切片测试。任何旧回归失败都必须单独列出，不得把它改写成 TASK_089 通过。

### 6.3 Godot 前台运行

使用 Godot 4.7.1 打开：

```text
res://scenes/generated/validation/runtime/task_089_single_chunk_runtime.tscn
```

通过当前场景运行验证，不默认改变正式项目主场景。需要记录：Chunk 是否加载、建筑材质是否正常、玩家能否移动、碰撞是否有效、镜头是否保持固定方向，以及是否出现红色错误。

---

## 七、视觉验收方式

至少保存以下 1280×720 截图到 `data/world_editor/asset_processor/visual/TASK_089/`：

- `runtime_start_45deg.png`：出生点、道路和茶馆同框；
- `runtime_side_collision_45deg.png`：玩家在茶馆侧面、能读出建筑比例和接地；
- `runtime_entrance_45deg.png`：从道路/入口方向接近茶馆，确认入口朝向和道路连接。

截图 manifest 必须记录：

- `asset_id`、WorldData bundle、Catalog 路径；
- WorldData schema/version、seed、Chunk key；
- projection、horizontal azimuth、downward pitch、FOV；
- Runtime Adapter 加载结果和 material/collision inspection；
- `manual_review_required: true`；
- `promotion: not_performed`。

用户只需要确认三件事：

1. 茶馆比例、材质、接地和朝向是否正确；
2. 玩家围绕茶馆移动时是否真的被建筑挡住、没有穿模；
3. 固定 45°镜头下，道路入口和建筑布局是否自然可读。

技术测试通过不替代上述视觉和操作确认。

---

## 八、完成门禁

只有同时满足以下条件，TASK_089 才能进入 `waiting_user_acceptance`：

- 单 Chunk 验证场景可直接运行；
- WorldData v2、Asset Catalog、Runtime Adapter 链路全部来自现有模块；
- 玩家移动和建筑碰撞通过自动测试及 Godot 前台确认；
- 材质不是默认白模，建筑接地、比例和入口方向可见；
- 固定 45°三张截图及 manifest 已保存；
- 既有回归测试保持通过；
- 没有修改资产状态、没有批量生成、没有第二套 Loader/Registry/Database；
- 已列出精确修改文件和恢复点。

用户确认前，任务不能标记 `completed`，茶馆不能从 `validation/review_required` 晋级。

---

## 九、回滚方案

- 只移除或恢复 TASK_089 新增的入口脚本、validation scene、测试脚本和 TASK_089 专属报告/截图；不触碰 TASK_086 输出和用户已有修改。
- 如果运行入口失败，保留错误报告，撤回场景入口，不修改现有 Runtime Adapter、WorldData、Asset Catalog 或资产 metadata。
- 如果必须修改现有模块才能通过，先暂停并回到本任务设计审核，不执行局部热修复掩盖架构问题。
- 不使用 `git reset --hard`、`git checkout --`、批量删除或整库覆盖回滚。
- 回滚后应仍能运行 TASK_086 的 headless 垂直切片和查看其既有三张截图；资产状态仍为 `validation/review_required`。

---

## 十、当前阶段提交

本文件已完成设计、实现和自动测试。TASK_089 已进入 `waiting_user_acceptance`，等待用户通过实际运行入口和截图确认；资产状态仍保持 `validation/review_required`。

---

## 十一、执行结果（2026-08-03）

### 11.1 实际修改与新增

- 新增 `scripts/map/world_data_runtime_entry.gd`：只做场景编排，复用现有 WorldDataStore、Asset Catalog、WorldStreamRuntime 和 player controller，不是新 Loader。
- 新增 `scenes/generated/validation/runtime/task_089_single_chunk_runtime.tscn`：TASK_089 可直接打开的单 Chunk validation scene。
- 新增 `scripts/tests/mmorpg_world_editor_task089_single_chunk_runtime_headless_test.gd`：验证稳定 asset_id、Chunk 加载、材质、LOD、玩家移动和建筑碰撞。
- 新增 `scripts/tests/mmorpg_world_editor_task089_visual_capture.gd`：通过实际 OpenGL Windows 渲染器保存运行时截图。
- 新增 `data/world_editor/asset_processor/visual/TASK_089/`：三张截图、capture manifest 和本任务验证报告。
- 更新本任务文件与 `PROJECT_STATUS.md`；没有修改 Asset Catalog、WorldData bundle、Runtime Adapter 或资产 metadata。

### 11.2 测试证据

- TASK_089 Runtime headless：通过。
- TASK_086 Asset Processor vertical slice：通过。
- TASK_086 single-building vertical slice：通过。
- 现有 World Editor/WorldData/Generator/Validator/Streaming/Terrain 回归：17 项通过，0 项失败。
- 实际 Godot 4.7.1 Windows OpenGL 渲染截图：通过。
- Godot headless dummy renderer 截图：不适用，SubViewport 没有真实纹理；未将空图视为通过，也没有覆盖有效截图。

### 11.3 视觉证据

- `data/world_editor/asset_processor/visual/TASK_089/runtime_start_45deg.png`
- `data/world_editor/asset_processor/visual/TASK_089/runtime_side_collision_45deg.png`
- `data/world_editor/asset_processor/visual/TASK_089/runtime_entrance_45deg.png`
- `data/world_editor/asset_processor/visual/TASK_089/capture_manifest.json`
- `data/world_editor/asset_processor/visual/TASK_089/TASK_089_validation_report.json`

截图中已能看到有贴图的茶馆、道路、平坦地面和验证玩家；最终比例、接地、朝向、入口布局和操作手感仍由用户确认。

### 11.4 当前结论

技术闭环已达到 TASK_089 的自动验收条件，但任务尚不能标记 `completed`。用户确认前，茶馆继续保持 `validation/review_required`，不得进入 confirmed Generator 资产池。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
