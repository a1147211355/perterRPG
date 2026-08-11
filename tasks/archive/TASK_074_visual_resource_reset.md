# TASK_074：旧美术资源与场景基线清理

状态：已完成（旧运行时美术/场景清理与骨骼动作源恢复完成；新美术生产另建任务）

类型：资源清理 / 场景基线重置 / Godot 逻辑保留

## 一、目标

清除当前项目中已经过时的 2D/3D 美术资源、运行时场景和资产登记信息，为从头制作新的 3D 美术资源建立空白基线；保留 Godot 逻辑代码、战斗规则、内容数据和编辑器工具代码。

## 二、清理范围

删除：

- `tmp/test_assets/3d/`、`assets/generated/`、`assets/manifests/` 及其中的旧模型、贴图、动画、预览、导入文件和资源登记。
- `concept_art/`、根目录旧图片和 `icon.svg` 项目图标资源。
- `scenes/` 下所有旧运行时场景，包括村庄、战斗、角色和验证场景。
- `data/world_editor/` 下旧资产数据库、元数据、预览和村庄规则。
- `.godot/` 导入缓存及 `midscene_run/` 临时视觉测试报告。

例外：旧模型中可复用的骨骼与动作源不作为运行时美术恢复，而是复制到 `tmp/test_assets/animation_sources/` 独立保存。

保留：

- `scripts/` 下 Godot 逻辑代码、战斗规则、数据加载器和测试代码。
- `addons/` 下世界编辑器和工具逻辑，包括其工具场景。
- `data/actors/`、`data/skills/`、`data/encounters/`、`data/items/` 和角色数据等非美术运行时数据。
- `docs/`、`tasks/`、`workflow/`、`third_party/` 外部候选工程和版本控制信息。
- `assets/blender_mcp_addon.py` 等资源制作工具代码。
- `tmp/test_assets/animation_sources/` 中恢复的 legacy rig/action 源，不作为当前运行时模型。

## 三、必要的引用清理

- 移除 `project.godot` 对旧主场景和旧项目图标的引用。
- 清除角色面板、对话和角色数据中的旧肖像默认路径。
- 保留战斗与地图逻辑脚本；不为新美术资源预设临时模型或新场景。

## 四、验收标准

- 活动项目不再包含旧 `tmp/test_assets/3d`、旧运行时 `scenes`、旧概念图、旧资产登记和旧导入缓存。
- `scripts/`、`addons/`、战斗/角色/技能/道具数据文件仍存在。
- `project.godot` 不再指向已删除的主场景或图标。
- Git 差异可审计；删除目标路径明确，不触及 `.git/`、逻辑代码和外部候选工程。

## 五、后续工作

新 3D 美术资源应单独建立资源任务，先确认角色比例、镜头下可读性、导入规范和资源 ID，再接入新的场景壳与表现脚本。

## 六、骨骼动作恢复记录（2026-08-02）

- 从清理备份恢复旧玩家 GLB 的 `idle`、`walk` 骨骼动作源，保存为 `tmp/test_assets/animation_sources/legacy_player/CN_Player_Warrior_Brute_A_legacy_rig.glb`。
- 恢复 Mixamo TASK_054/TASK_056 的 36 个 FBX 动作片段，以及两个动作库 Blender 源。
- 恢复 Quaternius Godot、Unity、Unreal 三套通用 AnimationLibrary 源。
- 未恢复旧村庄模型、旧人物运行时模型、贴图、场景或旧导入缓存。

## 七、验收记录（2026-08-02）

- 活动项目不存在旧 `tmp/test_assets/3d/`、`assets/generated/`、`assets/manifests/`、`concept_art/`、运行时 `scenes/`、`data/world_editor/`、`.godot/` 和 `midscene_run/`。
- 旧玩家 GLB 校验通过：包含 1 套骨架、48 个节点和 `idle`/`walk` 两个动画；活动项目恢复的 38 个二进制动作/骨骼源按 `.fbx`、`.blend`、`.glb` 分类存在。
- `battle_headless_test.gd`、`battle_edge_cases_test.gd`、`battle_reaction_window_headless_test.gd`、`battle_protection_delayed_headless_test.gd` 和 `chapter01_specialization_data_headless_test.gd` 均通过 Godot 4.7.1 headless 回归。
- 测试期间生成的全局脚本索引缓存已移入项目外恢复备份；当前活动项目保持无 `.godot/` 导入缓存状态。
- 清理目标没有直接删除，完整备份位于 `E:\godot\project\peter-rpg_art_reset_archive_20260802`，可按明确目标恢复。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
