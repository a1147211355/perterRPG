# TASK_059：Pixal3D 材质清晰低噪声贴图模式

## 目标

针对当前模型贴图局部纹理和色彩变化过密、材质识别不够清晰的问题，在 Pixal3D 主工作流中加入可切换的材质清晰模式。默认使用适合 WOW 风格游戏资产的低噪声材质表现，同时保留原始细节模式，便于用户进行 A/B 对照。

## 背景

当前模型几何质量已经明显改善，但基础色纹理在 UV 烘焙后仍会出现布料、皮革和配件内部的高频色斑。单纯增加面数或贴图分辨率会保留甚至放大这些变化，不能直接解决游戏内的材质可读性问题。需要在贴图导出阶段对同一材质区域做边缘保留的平滑和轻度色阶收敛。

## 修改范围

- Pixal3D 自定义节点：增加贴图风格选择，并把实际风格参数写入 profile manifest。
- Pixal3D UV 贴图烘焙：增加原始细节、材质清晰（低噪声）、材质清晰（强约束）三档后处理。
- GameReady 调用：把贴图风格传入 Blender 交付清单，便于追溯生成配置。
- 主工作流：默认选择“材质清晰（低噪声）”，保留“原始细节”用于对照。
- 项目文档和契约测试：记录选择方式、参数联动和验收条件。

## 技术要求

1. 基础色使用边缘保留滤波，只压低局部色彩噪声，不跨越明显材质边界。
2. 金属度和粗糙度只做更弱的稳定化，不能把材质差异抹平。
3. 原始细节档必须保持旧行为，不改变模型、动作、碰撞和源母版分层导出。
4. 风格选择必须从 GamePreset 传递到 Pixal3DExportGLB、GameReadyExport 和 `_export_index.json`。
5. 发生 CUDA OOM 时，现有几何/贴图降级逻辑仍然有效；贴图后处理不得依赖额外 GPU 显存。

## 验收标准

- 主工作流默认显示“材质清晰（低噪声）”。
- 选择“原始细节”时导出的 base color 与现有导出路径一致，不执行净化滤波。
- 低噪声模式能够在导出报告中看到风格名称、风格 ID 和实际平滑参数。
- 贴图后处理只发生在导出纹理，不影响 raw geometry、网格面数、骨骼、动作和碰撞输出。
- 契约测试、Python 语法检查和小尺寸后处理自检通过。

## 实现结果

- `Pixal3DGamePreset` 新增 `原始细节`、`材质清晰（低噪声）`、`材质清晰（强约束）` 三档，主工作流默认低噪声档。
- UV 烘焙后的 base color 使用边缘保留滤波和轻度色阶收敛；metallic/roughness 使用更弱的边缘保留稳定化。
- 贴图风格和实际强度会进入 mesh report、GameReady manifest 和 export index 的 `profile_parameters`。
- 未改变 raw geometry、面数预算、骨骼、动作、碰撞或源母版分层导出。

## 验证

- Pixal3D `nodes.py`、runtime、postprocess 和 Blender 交付脚本 Python 编译通过。
- 项目 workflow contract test 通过：`nodes=16 links=26 append_nodes=3`。
- JSON 解析和小尺寸 RGB/单通道贴图后处理 smoke test 通过。
- 8190 API 已加载新节点定义，确认选项和默认值为低噪声材质档。

## 状态

Completed; waiting for the user's visual A/B generation comparison
