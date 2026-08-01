# TASK_038 Pixal3D 主工作流动作与导出整合

状态：已完成 / 第一轮实现

## 目标

修正 Pixal3D 主工作流的默认执行路径，使人物模型生成后自动继续贴图、游戏交付和完整动作包生成；同时让 GameReady GLB 进入可直接预览/导出的 3D 预览节点，并集中显示完整资产包文件，避免用户只看到一个难以定位的文件链接。

## 已确认问题

- `workflow/pixal3d_game_asset_workflow.json` 的 `Pixal3DGamePreset` 默认 `process_mode` 为“模型后停止（只生成模型）”，流程不会继续到贴图、`Pixal3DExportGLB` 和 `Pixal3DGameReadyExport`。
- `Pixal3DGameReadyExport` 虽然返回 `game_glb`、`collision_glb`、`project_file` 和 `manifest` 四个输出，但主工作流只把碰撞输出接到 `Preview3D`；人物的碰撞输出为空，真正含动作的 `game_glb` 没有可视化导出入口。
- Blender 交付脚本只在 `asset_type=人物/角色` 时生成动作，角色动作集合默认是“完整动作包”；建筑、地形、道具不应生成骨骼动作。

## 修改范围

- 主工作流 JSON：默认改为自动贴图/完整交付；将 GameReady GLB 接入可右键导出的 `Preview3D`，新增碰撞预览和完整文件清单节点。
- Pixal3D 自定义节点：新增资产包清单输出节点，统一展示模型、碰撞、工程、manifest、动作列表和输出目录；保留独立字符串输出，方便继续接线。
- 工作流交接文档：更新默认行为、文件入口、动作条件和验收步骤。
- `PROJECT_STATUS.md`：记录原因、修改范围、测试和限制。

## 验收标准

1. 主工作流默认队列后不会停在形体阶段。
2. 角色选择 `人物/角色` 和 `完整动作包` 时，GameReadyExport 会生成带动作的 `*_game_ready.glb`、工程 `.blend` 和 manifest。
3. 主模型预览使用 GameReady GLB，而不是碰撞 GLB；在 3D 预览中可使用现有右键导出入口导出包含动作的 GLB。
4. 输出清单完整显示游戏 GLB、碰撞 GLB（若有）、工程文件、manifest、动作列表和目录。
5. 建筑/地形/道具仍只生成静态交付资源，不虚构动作。
6. JSON 可解析、所有工作流 link 类型匹配，自定义节点 Python 编译检查通过。

## 风险

- ComfyUI 内置 `Preview3D` 的右键下载能力由当前 ComfyUI 前端提供，工作流只能保证正确接入含动作的 GameReady GLB，不能替换前端菜单。
- 真实动作效果仍需在 Blender/Godot 前台验证；工作流生成动作不等于项目最终美术资源确认。
- 外部 ComfyUI 安装目录不属于 Godot 项目源码，修改后必须保留项目 `workflow/` 合同和版本记录。

## 交付记录

- 原因：主工作流默认停在模型阶段，GameReady 输出未接入最终模型预览，导致动作未生成、右键导出目标错误且文件路径分散。
- 实现：主工作流默认切换为自动贴图；GameReady GLB 接入最终 `Preview3D`，碰撞 GLB 独立预览；新增 `Pixal3DExportPackageIndex`，集中输出模型、碰撞、工程、manifest、动作和目录；追加动作工作流新增 Updated GLB 预览；空项目名自动派生唯一输出目录。
- 测试：工作流 JSON 结构测试通过；主/追加工作流 JSON 解析通过；自定义节点 `py_compile`、实际导入注册和清单节点临时输出测试通过。
- 使用：修改 ComfyUI 自定义节点后需要重启 ComfyUI Desktop/后端，使新节点和默认值重新加载。
