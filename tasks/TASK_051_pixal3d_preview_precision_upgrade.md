# TASK_051 Pixal3D 预览精度与形体细节升级

任务编号：
TASK_051

任务名称：
Pixal3D 原始预览显示、NAF 兜底特征和极限档形体质量升级

状态：

[ ] 未开始
[ ] 开发中

[ ] 待审核
[x] 已完成

负责人：

AI 游戏工作室技术负责人 / 程序开发 / 技术美术 / QA

创建时间：
2026-07-31

---

## 一、任务目标

用户反馈极限测试下的模型预览仍然显得精度低。检查发现：

1. Windows 当前没有可用的 CUDA NATTEN/libnatten，Pixal3D 的 NAF 高分辨率图像特征使用 `duplicate_lr` 兜底，形体阶段缺少真正的高分辨率空间特征。
2. 原始几何 GLB 使用平面、单面、无明确平滑法线的诊断材质，开放网格在 Preview3D 中会显得破碎、稀疏，放大了低精度观感。
3. 极限档的实际参数已生效，不能继续只提高贴图尺寸来解决形体问题。

本任务在不修改 8189 SPAR3D、不中断 12GB 显存安全路径的前提下：

- 将 NAF 缺失时的特征兜底从简单重复改为廉价的空间插值高分辨率特征，并保留严格 NAF 可用时的原路径。
- 改善原始几何诊断 GLB 的平滑法线、双面显示和诊断标记，使预览更接近真实网格形体。
- 在报告和工作流文档中明确记录 NAF fallback 和预览显示模式，避免把显示问题误判成拓扑质量。

---

## 二、修改范围

- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/pixal3d/trainers/flow_matching/mixins/image_conditioned_proj.py`
- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/pixal3d_comfy/runtime.py`
- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/nodes.py`
- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/pixal3d_comfy/runtime.py`
- `workflow/PIXAL3D_GAME_ASSET_WORKFLOW.md`
- `scripts/tests/pixal3d_workflow_contract_test.py`
- `PROJECT_STATUS.md`

不修改：

- 8189 SPAR3D 服务。
- 角色静态不绑定、不生成碰撞体的规则。
- 当前已有的 1024/1536 模型文件和 GameReady 母版导出合同。

---

## 三、技术方案

### 1. NAF fallback

当 `natten.HAS_LIBNATTEN` 不可用时，继续使用低显存安全的 fallback，但将 `duplicate_lr` 改为 `interpolate_lr`：把 DINO 低分辨率空间特征插值到 NAF 目标尺寸，再通过同一投影网格采样。该路径不伪造训练好的 NAF 权重，但比逐点重复特征保留更多空间连续性。

### 2. 原始几何诊断预览

在不改变原始网格拓扑的前提下：

- 显式导出顶点法线。
- 使用平滑表面预览。
- 使用双面材质，避免开放网格因背面剔除而显示成碎片。
- 报告增加 `preview_render_mode`，继续明确 `raw_geometry_diagnostic` 不代表最终封闭模型质量。

### 3. 验收标准

- NAF 缺失时日志显示 `interpolate_lr fallback`，不再显示 `duplicate_lr fallback`。
- 原始诊断 GLB 导入 Blender 后具有顶点法线，并使用双面材质。
- 1024 低显存 smoke 流程可完成；不触发已修复的 c10 访问冲突。
- 现有工作流契约测试、Python 编译和 Blender 导出回归通过。
- 极限档 manifest/index 继续记录真实档位与参数。

---

## 四、风险

- 插值 fallback 不是训练好的 NAF，可能改善空间连续性但不能等同于官方 NAF 质量；必须通过实际模型结果验证。
- 真正的 NAF 仍需要与 Python/PyTorch/CUDA/GPU 匹配的 Windows CUDA NATTEN 构建，不在本任务中强行安装，以免破坏现有 ComfyUI 环境。
- 原始诊断预览的双面平滑只改善可读性，不会修复源网格的开放边和非流形拓扑；最终模型仍以 GameReady 封闭预览和 mesh report 为准。

---

## 五、验证记录

- `py_compile` 通过：`nodes.py`、`pixal3d_comfy/runtime.py`、`image_conditioned_proj.py`。
- 工作流契约测试通过：`PIXAL3D_WORKFLOW_CONTRACT_TEST_PASS nodes=16 links=22 append_nodes=3`。
- 插值兜底单元 smoke 通过：`INTERPOLATED_FALLBACK_PASS (1, 1, 8)`。
- 8188 轻量实测通过：快速预览档实际输出 29,646 三角面；日志记录 `interpolate_lr fallback`；无崩溃。
- 8188 高档实测通过：`质量测试 1（1536/2K）` 实际使用 `1536_cascade`，输出 44,174 三角面，耗时约 141.93 秒；日志记录 `interpolate_lr fallback`。
- 高档诊断报告确认 `preview_render_mode=smooth_double_sided_diagnostic`；Blender 导入后平滑面 26,922/26,928，双面材质有效。
- 8188 已按新代码重载并通过 `/object_info` 回归；8189 SPAR3D 未修改。

最终结论：任务完成，进入用户前台复测。原始诊断 GLB 仍可能是开放网格；最终游戏模型应以贴图后的封闭 GLB 为准。
