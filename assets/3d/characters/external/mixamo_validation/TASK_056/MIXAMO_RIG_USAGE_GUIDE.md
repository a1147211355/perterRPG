# Mixamo Rig 动作绑定插件使用说明

版本：2026-08-01  
适用 Blender：5.2.0 LTS  
插件：Mixamo Rig 1.2.2  
资源状态：Blender validation 动作库

本文档说明本项目中 Mixamo Rig 插件、男女动作库和后续 Mixamo 动作导入的完整使用方法。

---

## 1. 资源位置

当前目录：

```text
assets/3d/characters/external/mixamo_validation/TASK_056/
```

主要文件：

```text
mixamo_action_library_expanded.blend
mixamo_action_library_expanded_report.json
male/*.fbx
female/*.fbx
```

动作库文件：

```text
mixamo_action_library_expanded.blend
```

这是已经配置好的男女动作库，包含：

- 男性 Peasant Man：16 个动作
- 女性 Peasant Girl：16 个动作
- 总计：32 个唯一 Action 数据块
- 男性控制骨架：`Mixamo_Male_ActionRig`
- 女性控制骨架：`Mixamo_Female_ActionRig`

动作库是 action-only 资源，不包含角色模型网格。它适合动作预览、动作整理、控制器编辑和后续重定向验证。

---

## 2. 插件的作用

Mixamo Rig 插件主要完成以下工作：

1. 将 Mixamo 标准骨架生成 Blender 控制骨架。
2. 提供手臂和腿部的 IK/FK 控制器。
3. 将另一个 Mixamo 动作 FBX 应用到控制骨架。
4. 将控制器动画烘焙为普通骨骼关键帧。
5. 提供控制骨架重新连接、控制器形状编辑和 GLTF 导出入口。

插件不会自动完成以下工作：

- 不会自动登录 Mixamo 网站。
- 不会自动搜索或下载 Mixamo 动作。
- 不会自动把任意骨骼角色转换成 Mixamo 骨架。
- 不会自动完成项目当前 19 骨骼角色的最终重定向。

Mixamo 网站负责下载 FBX，Blender 插件负责控制骨架和动作处理。

---

## 3. 打开已配置好的动作库

### 3.1 打开文件

在 Blender 中选择：

```text
File → Open
```

打开：

```text
assets/3d/characters/external/mixamo_validation/TASK_056/mixamo_action_library_expanded.blend
```

建议第一次使用时先另存为自己的工作文件：

```text
File → Save As
```

不要直接覆盖原始 validation 动作库。

### 3.2 选择男女骨架

在右上角 Outliner 中选择其中一个骨架：

```text
Mixamo_Male_ActionRig
Mixamo_Female_ActionRig
```

男性动作必须配合 `Mixamo_Male_ActionRig` 使用，女性动作必须配合 `Mixamo_Female_ActionRig` 使用。不要把两个骨架的动作混用。

### 3.3 播放 Action

推荐使用 Blender 顶部的：

```text
Animation 工作区
```

然后在下方的 Dope Sheet 编辑器中切换为：

```text
Action Editor
```

在 Action 下拉菜单中选择动作，按空格键播放。

动作命名规则：

```text
male_<动作名>
female_<动作名>
```

例如：

```text
male_shoot
male_shield_attack
female_charge_cast
female_heavy_attack
```

如果 Action Editor 没有显示动作：

1. 确认当前选中的是 Armature，而不是 Mesh。
2. 确认编辑器类型是 Action Editor。
3. 点击 Action 下拉菜单右侧的解除伪用户/新建相关按钮旁边的动作选择框。
4. 搜索 `male_` 或 `female_`。

---

## 4. 当前动作清单

### 4.1 通用动作

```text
idle
walk
run
attack
defend
cast
hit
death
escape
jump
```

### 4.2 新增战斗动作

| 通用名称 | Mixamo 原动作 | 用途 |
|---|---|---|
| `shoot` | `Shooting Arrow` | 弓箭远程射击 |
| `shield_attack` | `Sword And Shield Attack`（High Attack） | 盾牌配合武器攻击 |
| `shield_defend` | `Sword And Shield Block Idle` | 持盾防御待机 |
| `charge_attack` | `Standing Aim Overdraw` | 蓄力弓箭攻击 |
| `charge_cast` | `Standing 2H Magic Attack 03` | 持续蓄力施法 |
| `heavy_attack` | `Heavy Weapon Swing` | 双手重武器攻击 |

男女 Action 名称分别为：

```text
male_shoot / female_shoot
male_shield_attack / female_shield_attack
male_shield_defend / female_shield_defend
male_charge_attack / female_charge_attack
male_charge_cast / female_charge_cast
male_heavy_attack / female_heavy_attack
```

完整索引和帧范围见：

```text
mixamo_action_library_expanded_report.json
```

---

## 5. 打开 Mixamo 插件面板

在 Blender 的 3D Viewport 中：

1. 将鼠标放到 3D 视图。
2. 按 `N` 打开右侧 Sidebar。
3. 点击 `Mixamo` 标签。

插件面板包含以下区域：

### Mixamo Control Rig

显示当前选中的角色骨架。

如果显示：

```text
Character: None
```

说明当前选中的不是 Armature，需要从 Outliner 重新选择骨架对象。

### Control Rig

主要按钮：

| 按钮 | 作用 |
|---|---|
| `Create Control Rig` | 从 Mixamo 骨架创建控制骨架 |
| `Zero Out Rig` | 清除姿势并将骨骼恢复到零姿态 |
| `Edit Control Shape` | 编辑控制器外形 |
| `Reconnect Rig` | 重新连接控制骨架 |

已配置好的 `TASK_056` 动作库已经创建过控制骨架，不要再次点击 `Create Control Rig`。如果按钮不可用，通常表示该骨架已经完成绑定。

### Animation

主要按钮：

| 按钮 | 作用 |
|---|---|
| `Source Skeleton` | 选择包含新动作的源骨架 |
| `Apply Animation to Control Rig` | 将源骨架动作应用到当前控制骨架 |
| `Bake Animation` | 将控制器动画烘焙为关键帧 |

### Update

用于更新或修复已经创建的控制骨架。普通动作预览不需要使用。

### Export

提供 Blender 的 GLTF/GLB 导出入口。正式导出前需要先确认骨骼、动作、模型和材质都已经通过验证。

---

## 6. 从新的 Mixamo FBX 创建控制骨架

适用于以后从 Mixamo 下载的新角色或新动作。

### 6.1 在 Mixamo 下载

建议使用以下设置：

```text
Format: FBX Binary
Skin: Without Skin
Frames per Second: 30
Keyframe Reduction: none
```

如果需要同时下载角色模型，可以选择 `With Skin`，但动作库建议使用 `Without Skin`，文件更小、管理更清晰。

### 6.2 导入 FBX

在 Blender 中选择：

```text
File → Import → FBX
```

导入后，在 Outliner 中找到 Mixamo Armature。

注意：必须选择骨架对象，不要只选择角色 Mesh。

### 6.3 创建控制骨架

1. 进入 Object Mode。
2. 选中 Mixamo Armature。
3. 打开 `N → Mixamo`。
4. 点击 `Create Control Rig`。

弹出的设置建议如下：

```text
Apply Animation: 开启
IK Arms: 开启
IK Legs: 开启
```

`Apply Animation` 开启时，当前 FBX 中的动作会尝试应用到新控制骨架。如果只想创建控制骨架而不保留当前动作，可以关闭它。

插件完成后，会在原骨架中增加控制器骨骼、约束和驱动器。

---

## 7. 控制器操作

创建控制骨架后切换到：

```text
Pose Mode
```

常用控制器：

| 控制器 | 作用 |
|---|---|
| `Ctrl_Master` | 整体移动和旋转 |
| `Ctrl_Hips` / `Ctrl_Hips_Free` | 髋部和身体重心 |
| `Ctrl_Hand_IK_Left` | 左手 IK |
| `Ctrl_Hand_IK_Right` | 右手 IK |
| `Ctrl_ArmPole_IK_Left` | 左手肘方向 |
| `Ctrl_ArmPole_IK_Right` | 右手肘方向 |
| `Ctrl_Foot_IK_Left` | 左脚 IK |
| `Ctrl_Foot_IK_Right` | 右脚 IK |
| `Ctrl_LegPole_IK_Left` | 左膝方向 |
| `Ctrl_LegPole_IK_Right` | 右膝方向 |

编辑动作的基本流程：

1. 在时间轴移动到需要修改的帧。
2. 选择控制器。
3. 使用 `G` 移动或 `R` 旋转。
4. 按 `I`。
5. 选择 `Location & Rotation` 或 `Location Rotation Scale`。

修改动作前建议先复制一份 `.blend` 文件。

---

## 8. 将新的 Mixamo 动作应用到控制骨架

此流程适用于：已经有一个控制骨架，又下载了新的 Mixamo 动作 FBX。

### 8.1 导入动作 FBX

将新的动作 FBX 导入同一个 Blender 文件：

```text
File → Import → FBX
```

导入后通常会出现一个新的 Armature，它就是源骨架。

### 8.2 选择目标控制骨架

在 Outliner 中选择已经创建控制骨架的角色，并确保它是当前活动对象。

### 8.3 选择 Source Skeleton

打开：

```text
N → Mixamo → Animation
```

在 `Source Skeleton` 下拉框中选择刚刚导入的动作骨架。

### 8.4 应用动作

点击：

```text
Apply Animation to Control Rig
```

插件会根据 Mixamo 骨骼名称将动作应用到当前控制骨架。

应用完成后：

1. 播放时间轴。
2. 检查手腕、肘部、膝盖和脚底。
3. 检查角色是否发生异常缩放或漂浮。
4. 检查武器是否穿过身体。

### 8.5 烘焙动作

如果需要将控制器动作固定为普通关键帧，点击：

```text
Bake Animation
```

烘焙前建议保存备份，因为烘焙会改变动画数据结构并增加关键帧数量。

---

## 9. 播放、循环和动作切换

### 9.1 播放

```text
空格键：播放/暂停
左方向键：上一帧
右方向键：下一帧
Shift + 左方向键：跳到第一帧
Shift + 右方向键：跳到最后一帧
```

### 9.2 设置动作范围

在 Action Editor 中选择动作后，将时间轴的起止帧设置为该动作范围。动作具体帧数可以从：

```text
mixamo_action_library_expanded_report.json
```

中查看。

### 9.3 循环动作

适合循环的动作：

```text
idle
walk
run
shield_defend
```

在 Dope Sheet 或 NLA Editor 中可以复制、重复或循环动作。攻击、受伤、死亡和施法通常不应无限循环。

---

## 10. 原地动作与根骨位移

当前资源的位移策略：

- `walk`：Mixamo 下载时使用 In Place。
- `run`：Mixamo 下载时使用 In Place。
- `jump`：Mixamo 下载时使用 In Place。
- 新增六类战斗动作：Mixamo 动作页没有显示 In Place 选项，保留原始动作曲线，后续需要检查根骨位移。

检查方法：

1. 在 Pose Mode 选择 `mixamorig:Hips`。
2. 播放完整动作。
3. 观察角色是否整体向前移动。
4. 如果动作需要由游戏控制器控制位移，应在后续重定向或导出阶段清理根骨位移。

不要只看脚底是否移动，要同时观察髋部和整个角色原点。

---

## 11. 导出到 Godot 前的要求

当前 `TASK_056` 是 Blender validation 动作库，不是最终 Godot 资源。

正式接入 Godot 前需要完成：

1. 将 Mixamo 骨架重定向到项目当前 19 骨骼角色。
2. 检查角色比例和 A-Pose/T-Pose 差异。
3. 检查脚底贴地、手臂方向和髋部高度。
4. 检查盾牌、武器和手部挂点。
5. 检查动作之间的过渡和根骨位移。
6. 在 Blender 中完成验证后，再导出 GLB/GLTF。
7. 在 Godot 中重新导入并检查 AnimationPlayer/动画库。

插件不能直接把当前项目的 19 骨骼角色当作 Mixamo 骨架使用。若直接点击 `Create Control Rig`，可能出现骨骼缺失、手脚方向错误或控制器不完整。

---

## 12. 常见问题

### 12.1 看不到 Mixamo 标签

确认：

1. 鼠标在 3D Viewport 内。
2. 按过 `N` 打开 Sidebar。
3. 右侧标签栏中选择 `Mixamo`。
4. 在 `Edit → Preferences → Extensions/Add-ons` 中确认 Mixamo Rig 已启用。

### 12.2 Character 显示 None

当前选中的不是 Armature。请在 Outliner 中选择骨架对象，而不是 Mesh、Collection 或控制器形状。

### 12.3 Create Control Rig 按钮不可用

通常表示该骨架已经创建过控制骨架。此时使用：

```text
Reconnect Rig
```

不要重复创建控制骨架。

### 12.4 Source Skeleton 下拉框为空

确认当前文件中已经导入了包含动作的 FBX，并且当前目标控制骨架处于活动状态。源骨架必须是 Armature 对象。

### 12.5 Apply Animation 后角色不动

检查：

- 源骨架是否包含 Action。
- Action 是否已经分配给源骨架。
- Source Skeleton 是否选择正确。
- 源骨架和目标骨架是否都是 Mixamo 命名规则。
- 当前是否处于 Object Mode 或 Pose Mode，而不是 Edit Mode。

### 12.6 动作播放时角色变形

常见原因：

- 源骨架和目标骨架不是同一套 Mixamo 命名。
- 角色比例不同。
- A-Pose 与 T-Pose 不一致。
- 根骨或髋部方向不一致。
- 武器或盾牌没有正确挂点。

这类问题需要进入后续重定向验证，不建议直接修改当前项目正式角色。

### 12.7 Zero Out Rig 是否可以随便点击

不建议。`Zero Out Rig` 会删除当前动作关键帧并重置姿势。使用前必须保存备份，最好只在复制出来的测试文件上操作。

---

## 13. 推荐的日常操作流程

### 只预览现有动作

```text
打开 mixamo_action_library_expanded.blend
→ 选择男女 ActionRig
→ Animation 工作区
→ Action Editor
→ 选择 male_* 或 female_*
→ 空格播放
```

### 修改一个动作

```text
复制 .blend 文件
→ 选择对应 ActionRig
→ Action Editor 选择动作
→ Pose Mode
→ 调整 Ctrl_* 控制器
→ I 插入关键帧
→ 播放检查
→ 另存为新的 validation 文件
```

### 导入一个新 Mixamo 动作

```text
Mixamo 下载 FBX
→ Blender 导入 FBX
→ 选择目标控制骨架
→ Mixamo → Animation
→ Source Skeleton 选择新导入骨架
→ Apply Animation to Control Rig
→ 检查姿势和穿插
→ 必要时 Bake Animation
→ 保存新文件
```

---

## 14. 当前资源验证结果

当前扩展动作库已经完成：

- Blender 5.2.0 LTS 重载验证。
- Mixamo Rig 1.2.2 启用验证。
- 男女各 16 个动作验证。
- 共 32 个唯一 Action 数据块验证。
- 所有动作均有有效帧范围和动画曲线。
- 男性和女性控制骨架约束、驱动器验证通过。
- TASK_054 原有动作库未覆盖。
- 项目当前 19 骨骼角色未覆盖。

下一阶段是用户确认动作姿态和项目角色重定向质量，确认后再进入 Godot 接入或 final 资源生产。

