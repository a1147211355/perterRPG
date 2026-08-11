# ART RESOURCE HANDOFF

## 3D 资源交接、角色动作绑定与验证场景生成规范

版本：v0.7

状态：`validation` 管线，已增加统一源图片/源GLB目录、独立加工副本、第一版固定服装/独立武器/装备数值边界、面向 Hunyuan3D/Image-to-3D 的参考图路线分级、单图单资产、高模源到 GameReady/LOD 规则和按贴图语义选择格式/压缩方式的强制规则；TASK_132负责旧目录迁移

本文负责规定“参考图 → 用户转换的 3D 资源 → Godot 自动发现 → 验证场景”的交接边界。它不替代角色、地图和副本单体文档，也不把 AI 生成的参考图当作最终运行时资产。

## 统一源资产入口（2026-08-05 起）

TASK_132迁移完成后，所有新资产使用以下唯一入口：

```text
Assets_RAW/Source_Images/<category>/TASK_###_<content_slug>.<image_ext>
Assets_RAW/Source_Images/<category>_done/TASK_###_<content_slug>.<image_ext>
Assets_RAW/Source_GLB/<category>/TASK_###_<content_slug>.glb
Assets_PROCESSING/GLB/TASK_###/<content_slug>/
Assets_Game/<category>/<asset_id>/（规范见 ASSET_DIRECTORY_STANDARD.md）
data/asset_pipeline/contracts/TASK_###/
data/asset_pipeline/handoffs/TASK_###/
data/asset_pipeline/manifests/
```

`Source_Images/` 与 `Source_GLB/` 按资产类别分子目录（`character`/`prop`/`env`，小写）；命名 `<role>_<id>`，规范见 ASSET_DIRECTORY_STANDARD.md。

图片和GLB的canonical basename必须一致，例如 `TASK_109_talisman_book_a.png` / `TASK_109_talisman_book_a.glb`。两个 `Assets_RAW` 源目录只保存源媒体文件；合同、交接、`.import`、报告、LOD和加工副本都不得放入。任何会修改模型的步骤必须先复制到 `Assets_PROCESSING`，源GLB保持哈希不变；GameReady结果继续进入 `Assets_Game`。

本文后文出现的 `Assets_RAW/TASK_###/`、`Assets_RAW/<asset_id>/` 或任务级 `source_glb/` 是迁移前历史示例，由TASK_132映射；不得用于新任务。迁移完成前禁止自行部分搬移，避免合同和处理器同时指向两套源路径。

## 一、核心原则

- 内容设定以 `docs/` 对应单体文档为准；资源 ID 以 `docs/GAME_CONTENT_DATABASE.md` 登记为准。
- 参考图只能作为建模、材质、比例和空间布局输入，状态统一为 `validation`。
- 用户转换得到的模型和动作在通过 Godot 导入、接地、比例、碰撞、遮挡和播放检查前，不得标记为 `final`。
- 约 `1m` 面的高质量源模型可以作为源资产留档，但必须与运行时 GameReady/LOD 资源分离；高模源不直接进入 Godot 运行时。
- 批处理必须创建独立转换副本，保留源模型、源贴图、源工程和高模 manifest，不得覆盖或静默改写源文件。
- 自动生成只写入独立的 `scenes/generated/validation/` 和对应 JSON，不覆盖正式地图或战斗场景。
- 角色模型、动作和地图环境使用稳定 `content_id`/`asset_id` 绑定，不依赖中文显示名称。
- 缺少模型、动作、碰撞或 manifest 时必须输出警告或错误，不静默生成看似完整的正式资源。

## 二、目录合同

```text
assets/
├─ source/
│  ├─ environment/validation/<task_id>/
│  │  ├─ *.png
│  │  ├─ PROMPTS.md
│  │  ├─ resource_catalog.json
│  │  ├─ README.md
│  │  ├─ source_1m_glb/       # 用户提供的约 1M 面源 GLB，只读
│  │  ├─ source_glb/          # 用户提供的其他原始 GLB，只读
│  │  ├─ game_ready_glb/      # GameReady/LOD validation 输出
│  │  └─ reports/             # 扫描、转换和 Godot 验证报告
│  ├─ characters/<content_id>/
│     ├─ README.md
│     ├─ character_manifest.json
│     ├─ references/
│     ├─ models/          # 可放源文件或中间验证文件，不作为默认运行时来源
│     ├─ animations/      # 可放动作源文件或中间验证文件
│     └─ previews/
│  └─ high_poly/<asset_id>/
│     ├─ <asset_id>_source_1m.glb 或源工程
│     ├─ textures/
│     ├─ source_manifest.json
│     └─ README.md
└─ 3d/
   ├─ characters/<content_id>/
   │  ├─ <content_id>.glb 或主模型场景
   │  ├─ animations/      # 推荐放可直接被 Godot 导入的动作资源
   │  └─ asset_manifest.json
   └─ environment/<content_id>/
      ├─ terrain/
      ├─ structures/
      ├─ buildings/
      ├─ props/
      └─ asset_manifest.json

scenes/generated/validation/
├─ maps/<map_id_slug>.tscn
├─ characters/<content_id_slug>.tscn
└─ catalogs/<catalog_id_slug>.tscn

data/world_editor/
├─ asset_database.json
└─ asset_metadata/
```

当前首批归档目录为：

- tmp/test_assets/task_075/
- tmp/test_assets/task_076/：第一章大地图总览与单图单资产环境参考图，详见 TASK_076 catalog。
- tmp/test_assets/character.player_avatar/

`tmp/test_assets/3d/` 是用户完成 3D 转换后供 Godot 导入的运行时资源目录；TASK_074 清理完成后，不能继续引用被清理的旧资源路径。

## 三、资源生命周期

```text
地图/角色单体文档
→ 资源 ID 与用途登记
→ AI 参考图 validation
→ 用户转换 3D 高模源/材质/动画（默认可按约 1m 面生成）
→ 扫描源面数、三角形、贴图、骨骼、动作、UV 和拓扑
→ 创建不可覆盖的 GameReady 转换副本
→ 按资源类别降面、贴图处理并生成 LOD
→ 放入 tmp/test_assets/3d/<category>/<content_id>/
→ Asset Import Pipeline 扫描和分析
→ 角色动作绑定/环境资产分类
→ 生成独立 validation 场景
→ Godot headless + 实机检查
→ 用户确认
→ 才允许制作/登记 final 资源
```

### 3.1 高模源与游戏版预算

高模源的实际面数必须写入 `source_faces` 和 `source_triangles`；“1m”只是生成档位目标，不等于实际三角面数。GameReady/LOD 资源使用以下初始上限，具体结果必须由目标 Exploration/Battle Camera Profile 和 Godot 实机验证调整：

| 资源类别 | GameReady LOD0 上限 | LOD1 | LOD2 |
|---|---:|---:|---:|
| 场景/模块 | 80,000 三角形 | 50% | 20% |
| 建筑/硬表面 | 60,000 三角形 | 50% | 20% |
| 地形/岩石 | 40,000 三角形 | 50% | 20% |
| 主角/重要角色 | 60,000 三角形，验证上限 90,000 | 50% | 20% |
| 普通 NPC | 40,000 三角形 | 50% | 20% |
| 道具/武器 | 30,000 三角形 | 50% | 20% |

高模源可以保留 4K 或更高贴图；游戏版默认优先使用 2K 主颜色和 1K 配件/法线/粗糙度贴图。4K 运行时贴图必须有近景需求和性能记录。自动降面不能替代角色拓扑、权重、动作和武器跟手检查；失败时保持 `validation` 并转人工修正。

## 四、环境资源包规则

### 4.1 参考图的用途

环境概览图用于确认区域气氛、主色、地标关系、道路可读性和目标探索 Camera Profile 下的空间层次；模块板用于拆分地形、岸边、道路、墙体、道具和建筑的可建模轮廓。

参考图不直接驱动运行时地图布局。运行时场景必须使用用户转换后的 `PackedScene`/GLB 资源、地图 JSON 和确定性生成规则。

### 4.3 单图单资产规则（TASK_076 起生效）

从 `TASK_076` 开始，所有用于后续 3D 建模的独立环境资源必须“一项一图”：

- 一栋房屋一张图。
- 一棵树或一个独立植被资产一张图。
- 一段河流/岸边/水体模块一张图。
- 一座桥一张图。
- 一个场景道具一张图。
- 不生成多物体拼板、道具合集、九宫格、概念图中混入多个可建模资产的替代资源。

每张资源图必须在 Prompt 中明确唯一主体，主体完整可见，底部接地和主要建模边界清晰，背景保持简洁。大地图总览图是唯一允许同时出现多个地形区域、道路和水系的参考图，但它不作为独立模型资产，也不替代单独资源图。

TASK_075 以前生成的多物体地形板和道具板保留为历史风格参考，不作为 TASK_076 之后的单体建模输入和运行时资产来源。

### 4.3.1 Hunyuan3D / Image-to-3D 交接规则

> **2026-08-05 用户修订（最终版）：3D 生成 = 直接文生3D + T-Pose 参考图辅助。** 用户直接文生3D（无图生3D 参考图环节），但文生3D 对姿态约束弱（实测生成模型常非 T-Pose），须以 T-Pose 参考图辅助。开发 AI 交付：① 可执行 3D 生成提示词（≤150 字，单主体名词精确禁组合词如"刀盾"，含稳定 `asset_id`、模型规格/姿态/风格、面数档、输出 `GLB + PBR`、文件名 `TASK_###_<content_slug>.glb`、投放目录 `Assets_RAW/Source_GLB/<category>/`）；② 用 `imagegen` skill 生成建模友好 T-Pose 参考图（标准 T-Pose、简洁无特效、无突兀饰牌、纯色背景）存入 `Assets_RAW/Source_Images/<category>/TASK_###_<slug>_tpose_reference.png`（`<category>` 为 `character`/`env`，定稿后移入 `<category>_done/`）。用户按"参考图 + 提示词"生成 GLB 放入 `Assets_RAW/Source_GLB/<category>/`，输出须核对 T-Pose，不符重新生成。以下段落为图生3D 时代的历史规则，保留用于追溯已验收任务（如 TASK_107）；新任务以本节修订为准。

当参考图用于在线 Image-to-3D 时，AI 必须在出图前选择生产路线：

出图前置门禁：必须先为每个资产建立并保存 `asset_request.json`，作为 `asset_generation_plan.json` 对应条目的执行副本。Prompt、Hunyuan 面数选项、源 GLB 文件名/投放目录、Asset Processor Profile、LOD、材质语义、碰撞、目标尺寸和验收镜头均从这份合同产生，并使用合同中的稳定 `asset_id` 配对。Asset Processor 读取合同后，自动分类只能作为建议；合同缺失、asset_id 不匹配、材质语义冲突或 Profile 不存在时必须 `blocked/review_required`，不得猜测继续。

- 普通批量资产默认使用中等/游戏面数源模型，优先让结构大形和轮廓直接成立，避免先生成百万面再暴力压缩。当前 Hunyuan 只有 `5万`、`50万`、`100万`、`150万` 四档时，普通环境资产默认明确选择 `5万`；每张参考图交付必须注明四档中的具体一档。`50万` 仅用于获批的重要母版，`100万`/`150万` 仅用于已有重拓扑与烘焙方案的专项高模。
- 重要地标允许生成高模母版，但必须进入专用重拓扑/质量简化和高模到低模烘焙流程；不能直接注册到运行时。
- 角色、树木、水体、透明薄片和动画资产进入对应专项结构流程，不得当作普通封闭静态单网格处理。

用户下载前只需在在线预览中完成肉眼检查：旋转一周确认正面、背面和底部完整，关闭贴图后结构仍成立，没有破洞、黑点、漂浮碎片、融化部件或明显穿插。检查不通过时重新生成，不把问题留给后端减面器掩盖。

角色专项交接追加硬门禁：角色、人形 NPC、敌人和怪物只要需要配置骨骼动作/动画，单张建模图必须严格正面、完整全身、近似正交弱透视，并使用标准 T-Pose；三分之四只能作为补充图。双手、手指、脚底、头顶和服装边界必须可见，不能持有武器、法器或道具。`asset_request.json` 必须记录 `reference_view=front`、`reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true` 和对应负面约束，字段缺失时不得交付图片或继续 Image-to-3D。无动作静态模型才可在合同中选择 `light_a_pose`。

比例交接追加硬门禁：合同必须分别记录身高、肩宽和整体包围盒宽深；不得把肩宽当作完整模型包围盒宽度进行非等比压缩。优先按身高归一化并保留源模型宽深比例，若源模型深度过薄或宽深比例异常，状态保持 `review_required`，先返图或换源模型再进入同类变体。

TASK_132迁移完成后，用户统一把文件放入：

```text
Assets_RAW/Source_Images/<category>/TASK_###_<content_slug>.png
Assets_RAW/Source_Images/<category>/TASK_###_<content_slug>_settings.png
Assets_RAW/Source_GLB/<category>/TASK_###_<content_slug>.glb
data/asset_pipeline/contracts/TASK_###/<asset_id>/asset_request.json
```

`<category>` 按资产类别取 `character` 或 `env`（GLB 侧环境类别目录名为 `ENV`）。图片定稿后移入 `Assets_RAW/Source_Images/<category>_done/`。

设置截图推荐保存但不强制。用户不负责手工降面、LOD、碰撞、JSON、贴图重绑或 Godot 节点；AI/开发工具负责扫描并生成后续报告。参考图、设置图和GLB通过相同basename配对，并由manifest中的稳定asset_id确认。

每次交接必须记录：合同路径与稳定 `asset_id`、所选路线、用途、源模型精度档、输出格式、贴图档、用户肉眼检查结果、源目录和预期 GameReady 预算。详细出图行为以 `AI_PROMPT_STANDARD.md` 第 6.6 节为准。

### 4.4 历史同目录 GLB 资源分层（TASK_078，TASK_132迁移后停用）

对于环境 validation 资源，图片、模型源文件和游戏版验证文件必须以同一个 task_id 目录归档：

assets/source/environment/validation/<task_id>/
├─ <reference>.png
├─ source_1m_glb/
├─ source_glb/
├─ game_ready_glb/
└─ reports/

source_1m_glb 只保存用户提供的约 1M 面高质量源 GLB；实际面数必须以扫描报告为准。当前工作区的 22 个用户源 GLB 实际位于 source_glb，因此按实际路径登记，不强制搬移。后续优化得到的 <asset_slug>_game_ready.glb、<asset_slug>_lod1.glb 和 <asset_slug>_lod2.glb 放入 game_ready_glb，同目录保存但不得覆盖源文件。

同目录 game_ready_glb 是 validation 交付副本，不等于正式运行时资源。通过 Godot 导入、目标 Camera Profile、接地、碰撞、遮挡和性能检查，并得到用户确认后，才可以复制或登记到 tmp/test_assets/3d/environment/。

### 4.5 树木与流水专项边界（TASK_078）

树木不直接把单张概念图重建为封闭高模；应拆分树干/主枝、叶簇实例或叶片卡片、简单碰撞和可选风动材质。流水不直接作为厚重实体模型；应拆分河床、岸边、水面 Shader、瀑布水幕、泡沫/粒子和可行走碰撞。C01-C04 与 D01-D03 的处理状态必须在 manifest 中单独记录，质量不足时保持 validation 或 art_quality_blocked，不得自动标记 final。

**树叶参考图块面化规则（2026-08-06 实测补充）**：含大量树叶的树木（阔叶树/柳树等）参考图，树冠必须描述为**可建模的叶簇块面（clusters）**——主干→主分支→次分支→3-5 层叶簇块，每块是可建模体块，**不得提示逐片树叶细节**（文生3D 对高密度小几何体处理差：树叶会糊成团块/破面/飞散碎片）。提示词写"树冠由可建模的叶簇块面组成、层次分明、非单片树叶细节、无飞散碎片无破面"；转 3D 后树叶用透明十字片+贴图或叶簇低模实现（参考 TASK_082 结构化树木管线）。

**碰撞形状策略（2026-08-06 新增，对照 godot-physics 标准）**：按资产类别规定碰撞类型与预算，避免每任务口头约定：

| 资产类别 | 碰撞形状 | 预算/约束 |
|---|---|---|
| 角色/人形（玩家/NPC/敌人） | `CharacterBody3D` + 胶囊碰撞 | 唯一胶囊（半高/半径按合同）；不复制网格碰撞 |
| 建筑/硬表面 | `StaticBody3D` + 盒体/凸包（多块组合） | 碰撞面数 ≤ 几何的少量代理；门窗/台阶按可行走语义补形状 |
| 树木 | 树干专用碰撞（圆柱/盒） | 树冠不参与碰撞；参考 TASK_082 树干碰撞 |
| 水体/河流 | 不可行走 `Area3D`（`WaterNonWalkableArea`） | 水面无实体碰撞，河床/岸坡可走部分用静态碰撞 |
| 桥梁/坡道 | 静态碰撞随桥面坡面 | 保证实际可行走（对照 TASK_017 桥面坡道） |
| 道具/小型物件 | 简单盒体/球/凸包 | 不逐细节碰撞；静态物用 StaticBody3D |

- 碰撞统一登记于 `asset_metadata.json` 的 collision 字段（类型、形状数、面数）；缺失或超预算标 `review_required`。
- 地形/植被散布用 MultiMesh + 单树干碰撞代理，不逐实例建碰撞（性能约束）。

TASK_082 已按此边界生成 21 个结构化 validation 输出：4 种树木变体和 3 种流水变体各提供 LOD0/LOD1/LOD2。树木输出包含树干/主枝与叶簇模块；流水输出包含河床、岸缘、水面和泡沫模块，弯道与瀑布分别保留专用变体。输出位于 `tmp/test_assets/task_076/game_ready_glb/`，转换统计见 `reports/conversion/TASK_082_tree_water_structured_conversion.json`，在 Godot 目标探索 Camera Profile 前端验收完成前保持 `review_required`。

### 4.2 环境 manifest 最低字段

```json
{
  "format_version": 1,
  "asset_id": "art.validation.environment.kit.terrain_01",
  "status": "validation",
  "source_image": "res://tmp/test_assets/task_075/environment_modular_terrain_kit_validation_01.png",
  "runtime_root": "res://tmp/test_assets/3d/environment/<content_id>/",
  "expected_parts": ["terrain", "edge", "water", "structure", "prop"],
  "camera": "fixed_45_degree_oblique",
  "scene_output": "res://scenes/generated/validation/catalogs/<catalog_id>.tscn"
}
```

环境资源至少要声明 `asset_id`、原始参考图、模型路径、类别、世界单位尺寸、根节点、碰撞/导航状态和可用区域。未完成的碰撞、导航或遮挡必须标为 `pending`。

## 五、角色资源包规则

### 5.1 描述与图片的归档关系

角色的完整设定仍由 `docs/characters/<content_id>.md` 负责；同一角色的资源包放在 `assets/source/characters/<content_id>/`，其中 `README.md` 只保存资源摘要、引用链接、图片清单、模型交接约定和验证记录，不复制整篇角色设定。

当前玩家角色资源包：

- 稳定 ID：`character.player_avatar`
- 权威描述：[docs/characters/character.player_avatar.md](characters/character.player_avatar.md)
- 资源包：[tmp/test_assets/character.player_avatar/](../tmp/test_assets/character.player_avatar/)
- 当前状态：`validation`

### 5.2 模型与动作目录

用户准备好模型后，优先放入：

```text
tmp/test_assets/3d/characters/character.player_avatar/
├─ character_player_avatar.glb
├─ animations/
│  ├─ idle.glb 或包含 idle 的动作资源
│  ├─ walk.glb
│  ├─ run.glb
│  ├─ attack.glb
│  ├─ skill.glb
│  ├─ hit.glb
│  ├─ down.glb 或 death.glb
│  └─ optional/
└─ asset_manifest.json
```

高模源若需要进入项目归档，优先放在 `assets/source/characters/<content_id>/models/high/` 或 `assets/source/high_poly/<asset_id>/`；经过批量优化后，只有 GameReady GLB、LOD、manifest、mesh report 和 export index 进入 `tmp/test_assets/3d/` 运行时资源目录。

推荐使用 GLB/glTF 作为 Godot 运行时交接格式。FBX、Blend 和其他源工程可以保留在资源包的 `models/`/`animations/`，但不应未经转换直接被运行时自动实例化。

### 5.2.1 第一版固定服装与未来模块化换装边界

第一版玩家、重要角色和普通 NPC 均使用 `outfit_strategy=merged_fixed_outfit` 的完整穿衣人物。用户只提供完整、空手、标准 T-Pose 的人物 GLB；不提供裸体模型，不拆服装，也不处理身体显隐或服装权重。武器/法器保持独立挂点资产，非武器装备只改变数据和数值，不改变人物网格。

Image-to-3D 交接顺序固定为“AI 先交单体建模图，用户再生成模型”。AI 必须提供并登记正面、完整无遮挡、标准 T-Pose、空手、简洁背景的参考图，同时写明 `asset_id`、Hunyuan 面数档、`GLB + PBR`、文件名和源目录。用户只负责生成/选择模型、旋转检查并放入源目录；不得编辑 GLB、骨骼、动作、LOD、碰撞、JSON 或 Godot 节点。当前 TASK_107 的参考图为 `Assets_RAW\Source_Images\character\fixed_outfit_player_a_bm38.png`，合同为 `data/asset_pipeline/contracts/TASK_107/art.validation.chapter01.fixed_outfit_player_a/asset_request.json`，用户文件为 `TASK_107_fixed_outfit_player_a.glb`，放入 `Assets_RAW/Source_GLB/character/`，使用 Hunyuan `5万`。

若同一任务包含多件独立武器/道具，用户把所有源GLB放在统一 `Assets_RAW/Source_GLB/<category>/`；合同仍按稳定ID一件一份，并通过 `TASK_###_<content_slug>` 唯一basename追踪。AI不得要求用户为每个部件创建GLB文件夹，也不得把多件资产合并为一份合同或一次处理。

第一版运行时结构：

```text
CharacterRoot
├─ FixedOutfitCharacter           # 完整人物、固定服装、唯一角色骨骼
├─ MainHandAttachment             # 独立武器/法器
├─ OffHandAttachment
├─ BackAttachment
└─ CharacterCollision             # 唯一移动碰撞
```

固定人物合同至少登记 `outfit_strategy=merged_fixed_outfit`、`action_model=true`、标准 T-Pose、身高/完整包围盒、骨骼/动作目标、`weapons_embedded=false` 和 `equipment_visual_policy=stats_only_except_weapon`。完整人物源不得内嵌武器；角色移动碰撞仍只有一个。

以下模块化结构仅作为未来重新立项时的技术参考，当前任务不得实现：

```text
CharacterRoot
├─ Skeleton3D                     # 唯一权威骨骼
├─ BaseBody                       # 基础内衣人体，可按区域显隐
├─ Head
├─ Hair
├─ DeformableEquipment            # 与 Skeleton3D 共用蒙皮
│  ├─ Torso
│  ├─ Legs
│  └─ CapeOrSash
└─ RigidAttachments               # BoneAttachment3D/合同挂点
   ├─ Helmet
   ├─ Shoulders
   ├─ Waist
   └─ Weapons
```

模块化资产合同至少登记：

- `outfit_strategy`：`modular_body_regions` 或 `merged_fixed_outfit`。
- `equipment_slot`：如 `head`、`torso`、`legs`、`hands`、`feet`、`shoulders`、`waist`、`main_hand`、`off_hand`。
- `covered_body_regions`：穿戴后被覆盖的身体分区。
- `body_visibility_policy`：`hide_covered_regions`、`replace_body_region` 或经批准的 `keep_visible`。
- `target_body_id`、`target_skeleton_id`、`export_body_mesh` 和 `wearable_mesh_only`。
- 软质部件登记 `skinning_required=true`、`action_model=false`；刚性部件登记 `skinning_required=false`、`action_model=false` 和确定的骨骼挂点。

运行时不得为每件装备复制一套 Skeleton3D，也不得给每件穿戴物添加独立角色移动碰撞。角色控制器拥有唯一移动碰撞；装备只保留穿戴包围盒、命中表现或合同明确要求的特殊交互数据。

软质装备有两种允许交付形态：

1. `wearable_mesh_only`：只含服装网格，贴合基础人体并共享其骨骼权重。
2. `body_region_replacement`：替换躯干、腿部等身体区域，可保留槽位边界实际可见的局部皮肤，但不得夹带完整人体、头部、头发或其他装备槽。

未来模块化换装启用后，完整穿衣人物只能作为 `outfit_concept_reference`，不能登记为独立护甲。Image-to-3D 输出若把人体和装备熔成无法分离的整体，不能登记为模块化装备；开发 AI 必须自动拆分/重建或将结果保持 `review_required`，不得要求用户手工删除身体、传递权重或编辑 Godot 节点。

首轮只维护一种标准人体比例。多体型或多种族必须拥有明确的适配母版、槽位边界和穿插验证任务，不允许用非等比缩放装备或身体临时兼容。

### 5.3 动作命名与状态

| 动作组 | 首选名称 | 可接受别名 | 是否必需 | 循环 |
|---|---|---|---|---|
| 探索待机 | `idle` | `stand`, `breathing` | 是 | 是 |
| 探索移动 | `walk` | `move` | 是 | 是 |
| 探索跑步 | `run` | `sprint` | 首轮建议 | 是 |
| 普通攻击 | `attack` | `attack_1`, `basic_attack` | 战斗必需 | 否 |
| 技能/施法 | `skill` | `cast`, `spell` | 战斗必需 | 否 |
| 受击 | `hit` | `hurt`, `reaction` | 战斗必需 | 否 |
| 倒地/死亡 | `down` | `death`, `die` | 战斗必需 | 否 |
| 防御 | `defend` | `guard`, `block` | 可选 | 否/短循环 |
| 跳跃 | `jump` | `leap` | 可选 | 否 |
| 逃跑 | `escape` | `flee` | 可选 | 否 |

自动绑定必须优先读取 manifest；没有 manifest 时才按文件名和动画库名称做确定性推断，并把结果标记为 `pending_review`。同名动作冲突时不能随机选择。

**AnimationTree 状态机规范（2026-08-06 新增，对照 godot-animation）**：运行时动作播放统一使用 `AnimationTree` + `AnimationNodeStateMachine`，禁止散落的 AnimationPlayer 各自播放：

- **状态**：`idle` / `walk` / `run` / `attack` / `skill` / `hit` / `down` / `defend`（可选 `jump`/`escape`）——与 5.3 动作表一一对应。
- **过渡**：`idle ↔ walk ↔ run`（按速度参数，过渡 0.1-0.3s）；`idle/walk/run → attack/skill`（进入即时，回退经 `idle`）；`任意 → hit`（受击打断，0.1s）；`hit → idle`；`任意 → down`（倒地终态，不自动回退，由战斗结算/重开重置）。
- **参数**：`speed`（float，驱动 idle/walk/run 混合）、`grounded`（bool）、`in_combat`（bool，可选）——参数名固定，由表现层统一赋值。
- **循环策略**：idle/walk/run 循环；attack/skill/hit 单次播放后回 idle（`advance_mode` 配合）；down 保持终帧。
- **根运动**：播放运行时原地化派生动作（TASK_131 派生库），角色世界位移由控制器驱动，不得从动画根运动直接驱动（对照 TASK_110/131 合同）。
- **动作缺失**：动画库缺某动作时状态机保留该状态但标记 `pending_review`，不得用其他动作顶替；表现层记录缺失而非猜测。
- **接入验收**：Godot 实机验证过渡自然、无跳变、脚底无滑步、武器挂点跟手（对照 AI_PROMPT_STANDARD 动作验收）。

### 5.4 角色场景生成结果

自动生成器为每个已登记角色创建独立验证场景，至少包含：

```text
CharacterValidationRoot
├─ CharacterModel
├─ AnimationPlayer 或 AnimationTree
├─ CollisionShape3D
├─ GroundMarker
├─ CameraTargetMarker
├─ ActionPreviewMarkers
└─ ValidationMetadata
```

角色场景必须记录 `content_id`、模型路径、动作绑定结果、缺失动作、根节点、模型高度、接地偏移和资源状态。它只能作为验证场景，不能自动替换正式玩家场景。

## 六、自动生成场景的边界

自动生成器接收的是结构化资源 manifest 和地图配置，不读取图片像素来决定正式布局。推荐输入：

- `map_id`：必须已存在于 `docs/maps/` 和内容数据库。
- `resource_catalog`：环境 3D 资产及其类别、标签、尺寸和状态。
- `seed`：保证同一配置重复生成结果一致。
- `camera_profile`：明确记录投影方式、水平朝向、向下俯角、FOV、目标偏移、距离和用途（exploration/battle）的斜俯视验证配置。
- `spawn_rules`：道路、建筑、树木、道具、交互点和战斗区规则。
- `output_path`：只能指向 `scenes/generated/validation/`，除非后续任务明确授权正式场景应用。

生成器必须：

1. 只使用 `confirmed` 或任务明确允许使用的 `validation` 3D 资产。
2. 检查资源路径、稳定 ID、类别、尺寸和碰撞状态。
3. 输出 JSON 记录和 Godot 场景，保留原始 `PackedScene` 引用，不复制网格。
4. 对缺少模型、动作、碰撞或导航的资源给出可定位的警告。
5. 生成前后不修改 `docs/` 设定，不覆盖正式场景，不把参考图当运行时节点。

## 七、验收门槛

- 归档图片、Prompt、manifest 和资源 ID 可以相互追踪。
- 参考图全部标记为 `validation`，没有被登记为 `final`。
- 用户放入一个角色模型和部分动作后，扫描器能发现模型、识别已存在动作并列出缺失动作。
- 批处理能够读取高模源 manifest，记录源面数/三角形，并按资源类别输出 GameReady LOD0/LOD1/LOD2，不覆盖高模源。
- GameReady 输出的 manifest/report 能记录运行时面数、LOD、贴图尺寸、骨骼、动作、武器挂点和已知风险。
- 自动生成的角色验证场景可以加载，模型接地，动作可播放，缺失动作显示警告。
- 自动生成的地图验证场景使用确定性 seed，重复生成对象数量、类别和变换一致。
- 生成输出不会覆盖正式地图或旧场景，也不会重新引入 TASK_074 已清理的资源路径。
- Godot `--headless` 检查、资源数据库检查和必要的实机画面检查均有记录。

## 八、未决内容

- 用户最终采用的角色骨骼标准、动作来源和是否使用独立动作 GLB 尚未确认。
- 首轮环境 3D 模型的统一米制尺寸、LOD 距离、碰撞复杂度和导航预算需要实机验证；TASK_077 的面数预算是可调整的验证上限，不是最终性能承诺。
- 三河集、枯蝗荒原和枯蝗祭坛的正式场景仍为 `planned`/`validation`，本规范只支持验证包，不宣称正式地图已完成。

## 4.6 Asset Processor 原始资产与 Game Asset 分层

AI生成的源图片进入 `res://Assets_RAW/Source_Images/<category>/`（定稿后移入 `<category>_done/`），用户或工具交付的未修改GLB进入 `res://Assets_RAW/Source_GLB/<category>/`。Asset Processor需要可变处理时先复制到 `res://Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，再输出到 `res://Assets_Game/<category>/<asset_id>/（规范见 ASSET_DIRECTORY_STANDARD.md）`。Raw目录只读；Game Asset目录保存优化模型、LOD、碰撞、`asset_metadata.json`和`optimization_report.json`。

资产交付至少要能回答：源文件多大、源/目标三角形和顶点多少、材质/贴图多少、最大贴图尺寸、模型尺寸和缩放建议、LOD 是否生成、碰撞是否生成，以及源文件是否保持不变。输出默认是 `validation`，经过 Godot 导入和固定 45 度镜头验收后才可登记为正式运行时资源。

### 4.6.1 所有新 GLB 的生成后处理门禁

无论 GLB 来自 AI 生成、Blender 导出、Python 脚本、MCP 还是人工修正版，生成任务都必须在导出后执行一次 Asset Processor。资源任务必须按以下顺序交付：

```text
生成/导出 GLB
→ 图片保存到 res://Assets_RAW/Source_Images/<category>/，GLB保存到 res://Assets_RAW/Source_GLB/<category>/
→ 执行 res://scripts/tools/asset_processor_batch_runner.gd
→ 如需可变加工先复制到 res://Assets_PROCESSING/GLB/TASK_###/<content_slug>/
→ 输出到 res://Assets_Game/<category>/<asset_id>/（规范见 ASSET_DIRECTORY_STANDARD.md）
→ 保存门禁报告、asset_metadata.json 和 optimization_report.json
→ Godot 导入、比例/接地/碰撞/遮挡/性能验证
```

后处理命令和报告路径必须写入对应 `tasks/TASK_*.md`。报告不完整、源文件被修改、LOD/碰撞/贴图处理失败或后端不支持时，资产/门禁状态保持 `validation`、`review_required` 或 `blocked`，任务则按 `PROJECT_EXECUTION_STANDARD.md` 保持 `in_progress`、进入 `waiting_user_acceptance` 或明确暂停；不得把未经 Asset Processor 处理的源 GLB 直接复制到 `tmp/test_assets/3d/` 或正式场景。

### 4.6.2 贴图格式、压缩与 Godot 导入规则

贴图优化必须先识别语义，再决定格式、颜色空间和压缩方式。禁止为了统一扩展名或缩小磁盘体积，把模型的全部贴图一律转换为有损 WebP。源贴图属于只读源资产，Asset Processor 只能在 Game Asset 目录生成转换副本，不得覆盖 GLB、源工程或原始贴图。

| 贴图角色 | 源文件/交换格式 | Game Asset 允许方式 | 强制限制 |
|---|---|---|---|
| Base Color / Albedo | PNG、JPEG 或无损 WebP | 可保留无损；经固定镜头对比后可使用高质量有损 WebP，建议质量 `0.88～0.95` | 按 sRGB 颜色数据导入；不得出现色带、脏边、块状噪声或手绘笔触明显损失 |
| Emission | PNG 或无损 WebP | 可在实机对比通过后使用高质量有损 WebP | 按颜色数据处理；小型高亮图案优先无损，避免辉光边缘污染 |
| Normal | PNG/TGA 或其他无损格式 | 保持无损源；由 Godot 使用适合 Normal Map 的 GPU 压缩 | 禁止有损 WebP/JPEG；必须登记 OpenGL/DirectX 法线约定，不得当作 sRGB 颜色图处理 |
| Roughness / Metallic / AO | PNG 或其他无损格式 | 保持无损；允许按合同打包为 ORM/RMA 等数据贴图 | 禁止有损 WebP/JPEG；按线性数据导入，打包通道必须写入合同和报告 |
| Mask / Height / Splat / ID | PNG、EXR 或与精度需求匹配的无损格式 | 保持所需位深和无损数据 | 禁止有损压缩；不得因格式转换改变阈值、边界、通道或位深 |
| 植被、毛发等透明裁切贴图 | PNG 或无损 WebP | 优先无损；只有透明边缘实机检查通过后才允许高质量有损 WebP | 必须检查 mipmap 远景、黑边、白边、透明晕边和闪烁 |
| UI、字体、图标 | PNG、SVG 或无损 WebP | 默认无损 | 不套用 3D 模型贴图的有损批处理规则 |
| HDR 天空、光照与高动态数据 | EXR/HDR | 保留 HDR 格式并使用对应 Godot 导入设置 | 不得转换为 WebP、JPEG 或普通 8-bit PNG |

Godot 3D 运行时的主要性能手段是纹理导入后的 `VRAM Compressed`、正确 mipmap、合理尺寸上限和平台格式，而不是把源文件后缀统一改成 WebP。普通 WebP 主要减少仓库、下载或包体中的图像文件体积；如果导入模式没有改变，它不能等比例降低运行时显存。默认要求如下：

- 3D Base Color、Normal、ORM/RMA 等贴图启用 mipmap；只有经任务说明的特殊贴图可以关闭。
- 3D Game Asset 默认由 Godot 使用 `VRAM Compressed`；需要跨平台小包体时可评估 Basis Universal，但必须记录质量损失和导入时间。
- Normal Map 必须使用法线贴图导入语义和适合其数据的 GPU 压缩；不能与 Base Color 共用有损 WebP 策略。
- 数据贴图使用线性颜色空间；Base Color 与 Emission 通常使用 sRGB。Asset Processor 不得仅靠文件扩展名猜测颜色空间。
- 优先通过贴图尺寸预算节省显存：同等格式下，边长从 4K 降到 2K，像素数量约降为四分之一。4K 运行时贴图仍须满足近景用途和性能记录门禁。
- GLB 内嵌贴图默认保留其受支持的 PNG/JPEG及既有无损数据；不得为了 WebP 强行改写 GLB。只有导出器、glTF 扩展、Godot 导入和目标平台均验证支持时，才允许使用内嵌 WebP。

Asset Processor 的 `asset_metadata.json` 或 `optimization_report.json` 至少记录：贴图角色、源/目标格式、源/目标尺寸、是否有损、质量参数、颜色空间、通道打包、mipmap 策略和 Godot 目标压缩模式。无法确定贴图角色、法线约定或通道打包时必须保持原文件并标记 `review_required`，不得猜测后转换。

**贴图通道→Godot 材质属性映射（2026-08-06 新增）**：Game Asset 的 `StandardMaterial3D` 必须按以下映射绑定贴图，禁止靠实机猜测：

| 贴图角色 | StandardMaterial3D 属性 | 颜色空间 | 备注 |
|---|---|---|---|
| Base Color / Albedo | `albedo_texture` | sRGB | `albedo_color=Color(1,1,1,1)`（由贴图承载颜色） |
| Normal | `normal_enabled=true` + `normal_texture` | 线性（法线语义） | `normal_scale` 按需；登记 OpenGL/DX 约定 |
| Roughness | `roughness_texture` | 线性 | ORM/RMA 打包时走对应通道槽 |
| Metallic | `metallic_texture` | 线性 | 同上 |
| AO | `ao_texture`（如启用 AO） | 线性 | 打包贴图内对应通道 |
| Emission | `emission_enabled=true` + `emission_texture` | sRGB | `emission_energy_multiplier` 按需；仅特效/污染资产启用 |
| Mask / Height / 数据贴图 | 不直接绑 StandardMaterial3D 材质属性；用于 Shader 或专用材质 | 线性 | 保持无损 |

- 打包贴图（ORM/RMA）按通道语义映射：如 R=Occlusion、G=Roughness、B=Metallic，必须写入合同/报告并对应 `roughness_texture`/`metallic_texture`/`ao_texture` 的通道槽。
- 透明裁切贴图（植被/毛发）：`transparency=ALPHA_SCISSOR` + `alpha_scissor_threshold`（按资产），或 ALPHA 混合（半透明物），不得用错透明模式。
- 导入设置：Base Color/ORM 启用 `VRAM Compressed` + mipmap；Normal 用法线专用压缩；禁用 `Fix Alpha Border` 以外的自动修正除非验证需要。

贴图门禁至少检查：Base Color 色彩和手绘细节、Normal 凹凸方向、Roughness 高光范围、Metallic 非金属区域是否为零、透明边缘以及固定斜俯视远近景 mipmap 稳定性。贴图文件变小不能单独作为验收通过证据。

**环境资产模块化与低细节规则（2026-08-06 用户实测补充）**：环境资产参考图必须**模块化、低细节建模友好**，否则文生3D 无法转出可用模型：

- **道路/河岸/地面**：用**单块土块模块**（规整方形边界、可无缝拼接），禁止整片道路/河岸/地面图（整片无法转 3D 且不模块化）。水面不建模块（Shader 运行时生成），河岸/河床只做地形结构块。
- **树/草/灌木**：**低面数但结构清晰**——树冠由多个**独立叶簇块**组成（每块单独球状/椭圆叶簇，块间有明显间隔可见分枝，由主枝分叉支撑；叶簇块大小不一、高低错落更自然），禁止逐片树叶，**也禁止一整团无结构**；草/灌木为几簇独立简单块面；枯树为分叉枝干+少量枯叶簇。
- **土地块不得抽象**：单块土块表面必须有可辨识的简单纹理特征（车辙浅痕/土色层次/草皮边缘/石板缝/夯土层痕），低多边形可建模但不可空旷无物。
- 参考图提示词模板：`3D游戏模块化地形块/植被参考图：单块/单株，规整边界可拼接（地形），表面可辨识简单纹理，树冠为独立叶簇块（非整团非逐片叶），低多边形可建模，写实PBR材质，浅灰纯色背景，均匀平光，单块居中，无文字`。
- 转 3D 后树叶仍用透明十字片+贴图或叶簇低模；地面/道路由模块块拼接生成（对照 TASK_095 Terrain 与 TASK_099 道路）。
