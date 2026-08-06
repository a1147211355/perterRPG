# TASK_075：环境参考资源归档与自动验证场景生成管线

状态：进行中（首批参考图与归档完成；Godot 自动绑定/生成待执行）

类型：美术资源生产 / 资源归档 / 角色动作接入 / 验证场景生成

优先级：P0（TASK_074 清理完成后的下一条资源基础设施任务）

前置任务：`TASK_074_visual_resource_reset.md`、`TASK_036_asset_import_pipeline.md`、`TASK_025_godot_scene_generation_plugin.md`

## 一、需求分析

### 目标

在清除旧 2D/3D 资源和运行时场景后，建立一条可以长期复用的资源交接管线：

```text
环境参考图
→ 用户转换为 3D 资产
→ 放入约定目录
→ Godot 自动扫描/登记
→ 自动绑定角色模型与动作
→ 生成独立验证场景
→ headless + 实机验收
```

同时把角色的权威描述、参考图片、模型交接位置、动作清单和绑定结果放在同一个角色资源包中，降低后续角色扩展和排错成本。

### 玩家价值

玩家最终看到的是风格统一、比例正确、脚底贴地、镜头可读的东方 3D 世界；用户不需要为每个新模型手工重复搭建场景，程序可以在资源落盘后给出可定位的绑定结果和验证场景。

## 二、参与角色

- 游戏制作人：确认首批资源范围和是否进入正式内容生产。
- 游戏设计师：确认地图用途、地标关系和角色表现边界。
- 系统架构师/Codex：维护资源 ID、目录合同、生成边界和文档一致性。
- 程序开发工程师/OpenCode：实现扫描、动作绑定、验证场景和 headless 测试。
- 美术资源开发师：把参考图拆分成可建模的环境和角色资源，记录模型与动作来源。
- 技术美术：确认单位、根节点、接地、材质、碰撞、导航、LOD 和遮挡。
- QA：验证资源扫描、场景生成、动作播放、缺失资源诊断和不覆盖正式场景。

## 三、当前已确认内容

- 项目视觉基线：3D、固定约 45° 斜俯视镜头、纯中国元素、非 Q 版、模块化手绘低多边形环境。
- 首批参考图状态：全部为 `validation`，只用于建模和场景验证，不是最终运行时资源。
- 参考图归档目录：`assets/source/environment/validation/task_075/`。
- 玩家角色资源包：`assets/source/characters/character.player_avatar/`。
- 角色权威描述：`docs/characters/character.player_avatar.md`。
- 运行时 3D 模型推荐目录：`assets/3d/characters/<content_id>/`。
- 自动生成结果只能写入 `scenes/generated/validation/`，不能覆盖正式场景。
- 现有 World Editor/Asset Import Pipeline 优先复用，禁止为本任务重写已有 WorldData、Chunk 或战斗规则。

## 四、当前暂不锁定的内容

- 角色最终骨骼、服装、职业武器和动作来源。
- 首轮正式地图的最终尺寸、LOD、导航和碰撞预算。
- 参考图是否直接对应正式地图名称；三河集、枯蝗荒原仍按内容数据库状态管理。
- 最终资源包是否需要独立材质贴图、多个 LOD 或分平台导出。

## 五、首批交付物

### 5.1 已生成并归档的环境参考图

| 资源 ID | 用途 | 文件 |
|---|---|---|
| `art.validation.environment.map.chapter01.sanhe_market.overview_01` | 三河集中立集镇空间基准 | `assets/source/environment/validation/task_075/map_chapter01_sanhe_market_overview_validation_01.png` |
| `art.validation.environment.map.chapter01.withered_locust_waste.overview_01` | 枯蝗荒原灾害环境基准 | `assets/source/environment/validation/task_075/map_chapter01_withered_locust_waste_overview_validation_01.png` |
| `art.validation.environment.map.chapter01.withered_locust_altar_arena.overview_01` | 枯蝗祭坛战斗区空间基准 | `assets/source/environment/validation/task_075/map_chapter01_withered_locust_altar_arena_overview_validation_01.png` |
| `art.validation.environment.kit.terrain_01` | 地形、道路、墙体、岸边模块板 | `assets/source/environment/validation/task_075/environment_modular_terrain_kit_validation_01.png` |
| `art.validation.environment.kit.village_props_01` | 村镇道具模块板 | `assets/source/environment/validation/task_075/environment_village_prop_kit_validation_01.png` |

每张图片的生成提示词、负面约束和来源路径见同目录 `PROMPTS.md` 与 `resource_catalog.json`。

> 2026-08-02：旧青溪验证地图不是第一章正式内容，已由 TASK_079 退役；其专属参考图和活动登记不再参与场景生成。历史任务中的青溪文字仅用于 legacy 追溯。

### 5.2 角色资源包

- 角色 ID：`character.player_avatar`。
- 参考图：`assets/source/characters/character.player_avatar/references/character_player_avatar_reference_background_01.png`。
- 描述链接、动作清单和模型交接规则：`assets/source/characters/character.player_avatar/README.md`。
- 角色 manifest：`assets/source/characters/character.player_avatar/character_manifest.json`。

## 六、技术方案

### 6.1 资源扫描

复用 `TASK_036` 的 Asset Import Pipeline，扩展角色专用绑定器：

1. 扫描 `res://assets/3d/characters/<content_id>/` 和 `animations/`。
2. 优先读取 `asset_manifest.json`；没有 manifest 时按允许的文件扩展名和动作别名推断。
3. 对每个模型记录 `content_id`、资源路径、骨骼、动画、模型高度、Bounds、材质和导入错误。
4. 对动作记录标准动作 ID、源文件、动画库名称、是否循环、长度和绑定状态。
5. 输出 `confirmed`/`pending_review`/`missing`，禁止静默跳过缺失动作。

### 6.2 角色验证场景

新增角色验证场景生成器，输入角色 manifest，输出：

```text
scenes/generated/validation/characters/<content_id_slug>.tscn
```

场景至少包含模型实例、AnimationPlayer/AnimationTree、碰撞体、GroundMarker、CameraTargetMarker、动作预览标记和验证 metadata。生成结果必须保留源模型/动作引用，不复制模型网格。

### 6.3 环境验证场景

扩展现有 World Editor Generator/Save System：

- 用地图 `content_id`、资源 catalog、seed、地图类型、建筑数量、树木密度和出口规则生成对象记录。
- 优先使用已确认或本任务明确允许的 validation 3D 资产。
- 参考图只作为 catalog 的来源和人工对照，不参与运行时像素解析。
- 输出 `scenes/generated/validation/maps/<map_id_slug>.tscn` 和可重建 JSON。
- 禁止覆盖正式地图；正式应用必须另建任务并经用户确认。

### 6.4 角色运行时调用边界

运行时只使用 `content_id` 解析到的角色场景或 PackedScene。探索/战斗系统不直接读取图片路径，也不把角色模型路径硬编码到战斗规则中；模型、动作和场景引用属于表现层数据。

## 七、OpenCode 开发指令

```text
目标：
实现 TASK_075 的第一阶段代码：角色模型/动作自动发现与验证场景生成，并让环境资源 catalog 能被现有 World Editor Generator 读取。

背景：
TASK_074 正在清理旧 2D/3D 资源和场景。不能引用旧资源路径，不能自动覆盖正式场景。首批参考图已经归档到 assets/source，用户后续会把转换后的 GLB/glTF 模型和动作放入 assets/3d。

当前系统：
复用 addons/mmorpg_world_editor/asset_import、generator、save_system、pipeline 和现有 headless 测试模式。不要重写 WorldData、Chunk、战斗规则或 UI。

允许修改文件：
- addons/mmorpg_world_editor/asset_import/character_asset_binder.gd（新增）
- addons/mmorpg_world_editor/generator/validation_scene_generator.gd（新增）
- addons/mmorpg_world_editor/asset_import/asset_import_pipeline.gd（只做最小接入）
- addons/mmorpg_world_editor/generator/world_generator.gd（只增加 catalog/角色过滤所需的最小字段）
- scripts/tests/mmorpg_world_editor_character_binding_headless_test.gd（新增）
- scripts/tests/mmorpg_world_editor_validation_scene_generator_headless_test.gd（新增）
- data/world_editor/validation_resource_catalog.json（如实现需要）

禁止修改范围：
- 不恢复或引用 TASK_074 清理的旧 assets/generated、concept_art、旧 scenes 和旧 data/world_editor 文件。
- 不覆盖正式地图、正式角色场景和 project.godot 主场景。
- 不修改战斗规则、ActorData、SkillData、任务规则或存档格式。
- 不把图片直接实例化为运行时节点，不执行外部 AI 返回的脚本。

数据结构：
- 角色来源：assets/source/characters/<content_id>/character_manifest.json。
- 运行时模型：assets/3d/characters/<content_id>/。
- 动作别名：idle/walk/run/attack/skill/cast/hit/down/death/defend/jump/escape。
- 结果状态：confirmed、pending_review、missing、error。
- 输出场景：scenes/generated/validation/characters/ 和 scenes/generated/validation/maps/。

实现步骤：
1. 完成 manifest 解析、路径校验、content_id 校验和动作别名归一化。
2. 扫描模型和动作，生成明确的缺失/冲突/导入失败诊断。
3. 用 PackedScene/GLB 引用创建角色验证场景，加入 GroundMarker、碰撞、动作 metadata 和固定 45° 相机目标。
4. 让环境 resource_catalog 能提供地图类型、资源过滤条件和 validation 资产白名单。
5. 接入现有生成/保存链路，输出独立 validation `.tscn` 与 JSON，不覆盖正式内容。
6. 添加 headless 测试，覆盖空目录、部分动作、动作冲突、重复生成确定性和场景可加载性。

测试方式：
- Godot 4.7.1 --headless 脚本/场景检查。
- 新增测试与现有 Asset Import、Generator、Save、Chunk、Pipeline 回归一起运行。
- 在用户提供至少一个 GLB 和两种动作后做一次实机验证；在此之前不得声称动作画面验收通过。

验收标准：
1. 不依赖图片即可完成资源扫描和场景生成；图片只作为来源记录。
2. 缺少必需动作或模型时返回可定位诊断，不静默成功。
3. 同一 manifest、资源集合和 seed 生成相同对象记录与场景结构。
4. 生成场景加载后模型脚底贴地，动作列表和缺失状态可读取。
5. 生成结果只写入 validation 目录，正式场景和旧清理目标不受影响。
6. headless 测试通过，测试记录写入任务和 PROJECT_STATUS.md。
```

## 八、测试与验收记录

### 资源归档验收（2026-08-02）

- 参考图生成：通过，5 张当前活动环境图 + 1 张角色 validation 参考图；青溪旧验证图已由 TASK_079 退役。
- 视觉检查：通过，环境图有可读道路/战斗区/模块轮廓；角色图双手空置且脚底完整。
- 归档检查：通过，图片位于 `assets/source/`，未覆盖既有文件。
- Prompt/manifest：已建立，待随代码接入继续校验。

### Godot 自动生成验收

- 状态：待 OpenCode 实现。
- 前置条件：TASK_074 清理完成；用户至少提供一个可导入角色模型和动作文件。
- 未完成前不得把本任务标记为完成。

## 九、风险

- 用户模型的骨骼命名、根节点方向和动作库命名可能不一致，需要以 manifest 优先、别名回退、冲突报错。
- 单独动作文件的重定向和骨骼绑定可能需要 Blender/导入工具配合，Godot 自动生成器不代替重定向工具。
- 环境参考图不是准确的尺寸图；建筑、道路、地形和角色比例必须在 Godot 实机中复核。
- TASK_074 若尚未完成，不能把当前目录中的旧场景当作新管线输入。

## 十、完成条件

- [ ] 资源交接规范和目录合同已登记。
- [x] 首批环境参考图已生成并归档。
- [x] 玩家角色描述、参考图和 manifest 已建立。
- [ ] 角色模型/动作自动扫描和绑定器完成。
- [ ] 环境 catalog 接入验证场景生成器完成。
- [ ] Godot headless 回归通过。
- [ ] 用户完成首个角色模型和动作实机确认。
- [ ] 更新 `PROJECT_STATUS.md` 并将任务状态改为已完成。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
