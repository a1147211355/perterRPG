# TASK_056 Mixamo 远程、盾牌与蓄力动作扩展

任务编号：TASK_056

任务名称：Mixamo 男女性远程/盾牌/蓄力/重攻击动作扩展

状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[x] 已完成

负责人：Codex 技术负责人

AI角色：系统架构师、美术资源开发师、技术美术、战斗设计师、QA 测试工程师

创建时间：2026-08-01

---

# 一、任务目标

在现有 TASK_054 Mixamo 男女性动作库基础上，增加：远程射击、带盾攻击、带盾防御、蓄力攻击、蓄力施法、重攻击；每类动作均准备男性和女性版本，并合并到独立 Blender validation 动作库。

# 二、动作矩阵

| 通用名称 | Mixamo 动作 | 动作语义 | 男性 | 女性 |
|---|---|---|---|---|
| `shoot` | `Shooting Arrow` | Shooting With Bow And Arrow | Peasant Man | Peasant Girl |
| `shield_attack` | `Sword And Shield Attack`（High Attack） | Sword And Shield High Attack | Peasant Man | Peasant Girl |
| `shield_defend` | `Sword And Shield Block Idle` | Sword And Shield Block Idle | Peasant Man | Peasant Girl |
| `charge_attack` | `Standing Aim Overdraw` | Charging Bow For Powershot | Peasant Man | Peasant Girl |
| `charge_cast` | `Standing 2H Magic Attack 03` | Two Handed Casting Spell Forwards Sustained | Peasant Man | Peasant Girl |
| `heavy_attack` | `Heavy Weapon Swing` | Two Handed Heavy Weapon Swing | Peasant Man | Peasant Girl |

Action 数据块使用 `male_<canonical_name>` / `female_<canonical_name>`，避免 Blender 全局 Action 名称冲突。

# 三、技术边界

- 仅新增 action-only FBX，不带角色网格。
- 保留男性/女性 Mixamo 标准骨架作为动作容器。
- `walk`/`run`/`jump` 使用 Mixamo 的 In Place；新增六类战斗动作的动作页未提供 In Place 选项，先保留原始动作曲线并在后续重定向时检查根骨位移。
- 远程、盾牌、攻击和施法动作作为 action-only 资源交给游戏控制器处理位移与命中距离。
- 不覆盖 `tmp/test_assets/3d/characters/player/`、Godot 场景或现有 TASK_054 文件。
- 本任务仍属于 validation，不代表已经重定向到项目现有 19 骨骼角色。

# 四、验收标准

- 男性新增 6 个动作、女性新增 6 个动作，共 12 个 FBX。
- 所有文件为 FBX Binary、Without Skin、30 FPS。
- 每个 Action 有有效帧范围和动画曲线。
- Blender 动作库重载后包含新增 12 个唯一 Action 数据块。
- 男女性控制绑定和既有 20 个动作保持可用。
- 动作索引记录来源、帧数、FPS、原地策略和 Mixamo 动作名称。

# 五、测试记录

测试人员：Codex QA

测试结果：通过。

测试记录：

- Mixamo 下载完成：男性 6 个、女性 6 个，共 12 个 FBX；格式为 FBX Binary、Without Skin、30 FPS、Keyframe Reduction=none。
- Blender 5.2.0 LTS 无界面构建通过，Mixamo Rig 1.2.2 启用成功。
- 扩展库重载校验通过：男女各 16 个动作，共 32 个唯一 Action 数据块，所有动作均有有效帧范围和动画曲线。
- 男性控制绑定约束/驱动校验通过（96 个约束、100 个驱动）；女性控制绑定约束/驱动校验通过（114 个约束、100 个驱动）。
- TASK_054 原有 20 个动作和当前项目 19 骨骼玩家资产未覆盖、未改写。

已知边界：盾牌动作来源包含 Sword and Shield 的武器语义，后续仍需在项目角色上进行盾牌挂点、武器穿插、根骨位移和播放过渡检查。

# 六、完成记录

完成时间：2026-08-01

- 新增动作文件：`tmp/test_assets/3d/characters/external/mixamo_validation/TASK_056/male/`、`female/`
- 扩展 Blender 动作库：`tmp/test_assets/3d/characters/external/mixamo_validation/TASK_056/mixamo_action_library_expanded.blend`
- 动作索引报告：`tmp/test_assets/3d/characters/external/mixamo_validation/TASK_056/mixamo_action_library_expanded_report.json`
- 使用说明：`tmp/test_assets/3d/characters/external/mixamo_validation/TASK_056/MIXAMO_RIG_USAGE_GUIDE.md`
- 构建脚本：`scripts/3d/blender_build_mixamo_action_library_task056.py`

最终结果：男女各新增远程射击、盾牌攻击、盾牌防御、蓄力攻击、蓄力施法、重攻击 6 个动作，已合并进独立 Blender validation 动作库；当前仍未重定向到项目现有 19 骨骼角色。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
