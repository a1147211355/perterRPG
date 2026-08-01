# TASK_044：人物静态 GLB 与静态资源默认碰撞体

状态：已完成实现与验证，待用户前台确认

日期：2026-07-31

## 目标

调整 Pixal3D 游戏资产工作流：人物默认只输出未绑定、无动作、无人物碰撞的静态 GLB；建筑、场景、地形和道具继续默认生成自动盒体碰撞资源。

## 背景

人物自动绑定和程序动作仍需要用户在 Blender/Godot 前台检查。当前工作流默认会创建人物骨架、写入权重并生成动作，和用户希望自行绑定、只接收 GLB 的流程不一致。

## 修改范围

- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/nodes.py`
- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/blender/game_asset_package.py`
- `workflow/pixal3d_game_asset_workflow.json`
- `workflow/PIXAL3D_GAME_ASSET_WORKFLOW.md`
- `scripts/tests/pixal3d_workflow_contract_test.py`
- `PROJECT_STATUS.md`

## 技术要求

1. 新增并默认选择“不绑定骨骼（仅 GLB）”模式。
2. 静态人物模式不得创建 Armature、不得写入自动权重、不得生成动作或动作别名。
3. 静态人物模式导出正常的 `<asset>_game_ready.glb`，manifest 标记为 `static_unbound`，并标记需要后续人工绑定。
4. 人物不得生成 collision GLB，manifest 的 `collision_mode` 必须为 `none`。
5. 建筑、场景、地形和道具仍使用 `自动盒体`，并生成对应的 collision GLB。
6. 保留已有“自动绑定（逐网格）”和“手动绑定（只生成 Blender 工程）”选项，供以后显式启用。
7. 默认动作集改为“不生成动作”；显式选择自动/手动绑定时仍可选择完整动作包。

## 验收标准

- 主工作流默认绑定模式为“不绑定骨骼（仅 GLB）”，动作模式为“不生成动作”；
- 静态人物输出 GLB 不包含 skin、skeleton 或 animations；
- 静态人物 manifest 没有 collision GLB，且 `collision_mode=none`；
- 静态资源仍生成自动盒体 collision GLB；
- 既有自动/手动绑定回归不被破坏；
- 工作流 JSON、Python 编译和契约测试通过。

## 风险

- 静态人物 GLB 不包含可直接播放的动作，也不包含可用于刷权重的标准骨架；后续人工绑定需要在 Blender 中自行建立或导入骨架。
- 人物不生成碰撞体后，Godot 中必须使用 `CharacterBody3D` 等运行时碰撞体；不能把人物 GLB 当作碰撞替代品。
