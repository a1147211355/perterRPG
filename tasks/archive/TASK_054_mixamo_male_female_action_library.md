# TASK_054 Mixamo 男女性通用动作库安装与 Blender 配置

任务编号：

TASK_054

任务名称：

Mixamo 男性/女性通用动作库安装与 Blender 配置

状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[x] 已完成

负责人：Codex 技术负责人

AI角色：游戏制作人、系统架构师、美术资源开发师、技术美术、QA 测试工程师

创建时间：2026-07-31

---

# 一、任务目标

## 背景

项目现有玩家验证角色是 19 根骨骼的项目自有角色，当前只有 `idle`/`walk`，攻击、防御、受击和逃跑主要由表现层编排。Mixamo 是本次动作验证和后续角色动作生产的外部来源，但不能直接覆盖现有角色资源。

## 用户需求

在本机 Blender 5.2 中安装可用的 Mixamo Rig 扩展，并准备男性、女性两套仅动作内容的通用动作库：待机、走路、跑步、攻击、防御、施法、受伤、死亡、逃跑、跳跃。

## 功能目标

1. 安装并验证 Blender 5.2 可用的 Mixamo Rig 扩展。
2. 分别准备男性和女性 Mixamo 标准骨架的动作容器，不导入到当前 Godot 正式角色。
3. 将动作统一为可复用名称：`idle`、`walk`、`run`、`attack`、`defend`、`cast`、`hit`、`death`、`escape`、`jump`。
4. Walk/Run 优先使用原地动作，方便 Godot 控制器处理位移；战斗动作优先保持原地，便于固定站位战斗。
5. 输出 Blender 验证工程和动作索引，保留源文件与授权/来源记录。

---

# 二、参与角色

## 游戏制作人

负责：确认动作范围与验证资源边界。

## 游戏设计师

负责：确认动作在探索和回合制战斗中的用途。

## 系统架构师

负责：确保动作库与当前 Godot 控制器、项目角色资源解耦。

## 美术资源开发师

负责：选择适合东方 WOW 风格角色验证的男女动作来源和动作命名。

## 技术美术

负责：检查骨架、根节点、原地位移、脚底接地和动作帧范围。

## QA 测试工程师

负责：检查 20 个动作是否存在、可播放、名称正确且没有破坏现有资源。

---

# 三、设计方案

## 功能描述

使用 Blender Extensions 中当前可用的 Mixamo Rig 扩展安装包；在独立 validation 目录建立男/女动作库。最终动作库以动作数据为主，保留各自的 Mixamo 标准骨架作为动作容器，不把角色网格作为 Godot 正式角色使用。

## 动作矩阵

| 类别 | 男性 | 女性 | 用途 |
|---|---|---|---|
| 待机 | `idle` | `idle` | 探索/战斗循环 |
| 走路 | `walk` | `walk` | 探索原地循环 |
| 跑步 | `run` | `run` | 探索原地循环 |
| 攻击 | `attack` | `attack` | 普通攻击验证 |
| 防御 | `defend` | `defend` | 护卫/防御姿态 |
| 施法 | `cast` | `cast` | 职业技能/法术 |
| 受伤 | `hit` | `hit` | 受击反馈 |
| 死亡 | `death` | `death` | 倒地/死亡结束姿态 |
| 逃跑 | `escape` | `escape` | 逃跑表现 |
| 跳跃 | `jump` | `jump` | 探索跳跃 |

## 边界

- 当前 `tmp/test_assets/3d/characters/player/` 下已有角色和 Godot 场景不覆盖、不重命名。
- 本任务只建立 Blender/Mixamo validation 动作库，不宣称已完成当前 19 骨骼角色的自动重定向。
- Mixamo 账号登录、验证码或下载权限若需要用户操作，必须停在对应页面等待用户完成。
- 用户确认动作姿态、脚底、比例和 Godot 播放效果后，才进入正式角色绑定或 final 资源生产。

---

# 四、技术方案

## 涉及模块

- Blender 5.2 用户扩展目录
- Mixamo Rig Blender 扩展
- 独立 Mixamo validation 动作目录
- Blender 动作库工程与动作索引
- 后续 Godot 动画导入验证（本任务先不覆盖正式角色）

## 修改范围

预计新增：

- `tasks/TASK_054_mixamo_male_female_action_library.md`
- `scripts/3d/blender_build_mixamo_action_library.py`
- `tmp/test_assets/3d/characters/external/mixamo_validation/TASK_054/`
- `mixamo_action_library.blend`、`mixamo_action_library_report.json`
- 男性/女性各 10 个 FBX Binary、Without Skin、30 FPS 动作文件

预计不修改：

- 现有 Godot 场景、脚本和正式/验证角色资源

## 数据变化

新增男性 10 个动作、女性 10 个动作，以及每个动作的帧范围、帧率、循环方式、原地位移和来源记录。

Blender 工程中的 Action 数据块使用 `male_<canonical_name>` / `female_<canonical_name>`，每个骨架同时保存 `idle`、`walk`、`run`、`attack`、`defend`、`cast`、`hit`、`death`、`escape`、`jump` 的通用映射。

---

# 五、OpenCode 开发指令

## 开发目标

在 Blender 5.2 中安装 Mixamo Rig 扩展，并建立男/女两套动作 validation 库。

## 实现要求

1. 先验证 Blender 版本和扩展安装结果。
2. 通过 Mixamo 获取或整理男性、女性动作源文件；不记录账号密码。
3. 为 20 个动作建立统一的 Blender Action 名称和动作索引。
4. 确认 Walk/Run 与战斗动作的根节点策略，优先使用原地动作。
5. 保存独立 Blender 工程并进行 Blender 重载/动作列表回归。

## 开发限制

- 禁止覆盖、删除或批量改写项目现有角色和 Godot 资源。
- 禁止把未完成重定向的 Mixamo 骨架直接标为正式玩家角色骨架。
- 禁止在用户未确认 validation 结果前批量生产 final 角色资源。

---

# 六、验收标准

## 功能测试

- Blender 5.2 可识别并启用 Mixamo Rig 扩展。
- 男性动作库存在 10 个统一名称的动作。
- 女性动作库存在 10 个统一名称的动作。
- 每个动作均有有效帧范围和可播放 F-Curve。

## 视觉/技术测试

- `idle`、`walk`、`run` 能循环播放。
- `attack`、`defend`、`cast`、`hit`、`death`、`escape`、`jump` 姿态可辨认。
- Walk/Run 不产生不希望的根节点持续位移。
- 动作容器脚底和骨架方向没有明显异常。

## 数据测试

- 动作索引记录男性/女性、来源、帧数、FPS、循环方式和原地策略。
- 项目现有角色资源文件内容和修改时间不被本任务覆盖。
- 能从独立 Blender 工程重新打开并查看动作列表。

---

# 七、测试记录

测试人员：Codex QA

测试结果：通过。

测试记录：

- Blender 5.2.0 LTS 后台重载 `mixamo_action_library.blend` 通过。
- Mixamo Rig 1.2.2 已启用；男性/女性控制绑定均创建成功。
- 男性骨架 128 根骨骼、女性骨架 172 根骨骼；各有 10 个有效 Action，共 20 个动作数据块。
- 20 个动作均有有效帧范围和曲线；男性/女性 Action 数据块名称唯一，没有 `.001` 冲突。
- `walk`、`run`、`jump` 记录为原地动作；项目现有 19 骨骼角色和 Godot 文件未被覆盖。
- 当前项目角色仍是自有 19 骨骼，Mixamo 动作到该角色的重定向质量尚未验证。

---

# 八、审核结果

Codex 审核：通过，作为独立 validation 动作库交付。

通过：

[x]

需要修改：

[ ]

审核意见：动作库先作为独立 validation 输入，用户确认后再决定是否接入当前角色和 Godot。

---

# 九、完成记录

完成时间：2026-08-01

修改文件：

- `C:/Users/peter/AppData/Roaming/Blender Foundation/Blender/5.2/extensions/user_default/mixamo_rig/`
- `scripts/3d/blender_build_mixamo_action_library.py`
- `tmp/test_assets/3d/characters/external/mixamo_validation/TASK_054/`
- `.learnings/ERRORS.md`

最终结果：已安装并启用 Mixamo Rig 1.2.2；已建立男性 Peasant Man 与女性 Peasant Girl 两套动作库，各含 10 个通用动作和控制绑定。该资源仍属于 validation，未接入当前 Godot 角色。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
