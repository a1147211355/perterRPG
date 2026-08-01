# TASK_049 Pixal3D ComfyUI 原生崩溃稳定化

任务编号：

TASK_049

任务名称：

Pixal3D 贴图阶段 PyTorch 原生访问冲突稳定化

状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[x] 已完成

负责人：

AI 游戏工作室技术负责人 / 程序开发工程师 / QA

创建时间：

2026-07-31

---

## 一、任务目标

### 背景

Windows WER 记录到 ComfyUI 8188 的 `python.exe` 在 Pixal3D 贴图阶段以 `0xc0000005` 崩溃，故障模块为 PyTorch `c10.dll`。崩溃堆栈落在 `get_proj_cond_shape()` 为贴图条件模型执行 `.cpu()` 的阶段，且 1536/2K 与 1536/3K 两个质量档位均可复现。

### 用户需求

生成高质量模型时不能因为贴图阶段的显存切换让 ComfyUI 直接退出；模型生成失败时应保留已经生成的几何诊断文件，并允许用户重新生成。

### 功能目标

1. 几何阶段继续保留低显存分阶段卸载策略。
2. 贴图条件模型在贴图采样完成前留在 GPU，避免在显存压力最高的切换点触发 PyTorch 原生崩溃。
3. 贴图完成后由现有模型句柄统一释放显存。
4. 不修改独立的 SPAR3D 8189 服务及其 Python 环境。

---

## 二、参与角色

- 系统架构师：确认故障边界与 8188/8189 隔离。
- 程序开发工程师：修改 Pixal3D 贴图阶段的设备驻留策略。
- 技术美术：确认几何、贴图、GLB 导出阶段边界不变。
- QA 测试工程师：验证 Python 编译、工作流契约、8188 API 与质量档位回归。

---

## 三、技术方案

### 修改范围

- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/pixal3d/pipelines/pixal3d_image_to_3d.py`
- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/pixal3d_comfy/runtime.py`
- `workflow/PIXAL3D_GAME_ASSET_WORKFLOW.md`
- `PROJECT_STATUS.md`

### 实现方式

为 `get_proj_cond_shape()` 增加贴图阶段专用的设备驻留开关。形状采样仍按原策略卸载条件模型；贴图采样明确关闭这一次 `.cpu()`，待贴图采样和结果构建结束后由 `handle.offload()` 统一回收。

### 不在本任务范围

- 不升级或重装 PyTorch/CUDA。
- 不修改 `c10.dll` 文件。
- 不停止、重启或修改 SPAR3D 8189。
- 不改变模型质量档位、GLB 导出合同或人物骨骼绑定规则。

---

## 四、验收标准

- [x] 贴图阶段不再在 `get_proj_cond_shape()` 调用 `image_cond_model.cpu()`。
- [x] 1536/2K 与 1536/3K 工作流各完成一次 API 回归，未产生 `0xc0000005`。
- [x] 生成失败时仍能保留 raw geometry 诊断文件。
- [x] Python 编译、工作流 JSON、契约测试通过。
- [x] 8188 可响应，8189 PID 与监听状态保持不变。
- [x] `PROJECT_STATUS.md` 记录完成内容、影响、剩余风险。

---

## 五、风险

- 贴图阶段会暂时多占用约一份图像条件模型显存；若出现 CUDA OOM，应降档或改用模型模式，不应再次触发原生崩溃。
- Windows WER 中的旧崩溃记录不会自动删除；验收以修复后的新运行记录为准。

---

## 六、验证记录

### 根因确认

Windows WER 将故障模块定位为 ComfyUI 独立环境中的 PyTorch `c10.dll`，异常为 `0xc0000005`。8188 日志的调用链落在贴图条件模型的 `image_cond_model.cpu()`；该操作发生在贴图显存压力最高的阶段，属于 Windows/PyTorch 原生设备迁移冲突，不是缺少 `c10.dll` 文件。

### 修复内容

- `get_proj_cond_shape()` 增加 `offload_image_cond` 参数。
- 形体阶段保持原有低显存卸载策略。
- 完整流水线和独立贴图节点在贴图采样期间传入 `offload_image_cond=False`。
- 贴图结果构建结束后仍由现有 `handle.offload()` 统一释放模型。

### 实际回归

- 2K Prompt：`e0a770dc-1460-4080-90be-bcb591e5f399`，耗时约 425.69 秒，输出 `task049_native_fix_v2`。
- 3K Prompt：`93fbce9b-d98b-42ad-85c5-cd42a981308a`，耗时约 510.20 秒，输出 `task049_native_fix_3k`。
- 两次均完成贴图采样、闭合体修复、UV、GLB 和 GameReady 导出；日志无新的 `Windows fatal exception: access violation`，16:00 之后无相关 WER 事件。
- 2K 交付网格：41803 triangles，0 boundary，0 non-manifold，`watertight=true`。
- 3K 交付网格：55260 triangles，0 boundary，0 non-manifold，`watertight=true`。
- 8188 仍由 PID `36640` 监听；8189 仍由 PID `39216` 监听，未修改 SPAR3D 服务。

### 交付文件

- `C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output\pixal3d\game_assets\task049_native_fix_v2\`
- `C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output\pixal3d\game_assets\task049_native_fix_3k\`

两目录均包含 `*_game_ready.glb`、`*_project.blend`、`*_manifest.json` 和 `*_mesh_report.json`；本次使用人物静态未绑定配置，因此不生成动作和碰撞体，便于后续手动绑定。
