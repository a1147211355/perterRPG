# SPAR3D 本地 ComfyUI 配置

本配置针对 RTX 3060 12GB，使用独立的 ComfyUI 和 Python 环境，不修改现有 Pixal3D 工作流。

## 已完成

- 已保留官方 SPAR3D ComfyUI 节点和官方工作流。
- 已创建独立环境：`third_party/comfyui_spar3d/`。
- 已安装 PyTorch 2.10.0 + CUDA 13.0、SPAR3D 依赖和 Windows 原生 `texture_baker`。
- 已将 ComfyUI 节点注册到独立端口 `8189`，现有 Pixal3D 仍使用 `8188`。
- 已开启 `SPAR3D_LOW_VRAM=1`，并在工作流中预设低显存模式。
- 已准备测试图：青溪战士 A Pose。

## 首次授权模型

SPAR3D 模型在 Hugging Face 上需要加入授权名单。本机 CLI 已登录 `linlane`，授权已经生效，模型权重已缓存；如果以后更换账户，请按下面步骤重新授权。

1. 打开 [SPAR3D 模型页面](https://huggingface.co/stabilityai/stable-point-aware-3d)，登录当前账户并申请访问权限。
2. 在页面中完成模型条款/授权确认，等待 Hugging Face 将账户加入授权名单。
3. 如果当前账户还没有本地 Token，在项目根目录打开 PowerShell，执行：

```powershell
& .\third_party\comfyui_spar3d\.venv\Scripts\hf.exe auth login
```

按提示粘贴 Token。Token 会保存到当前 Windows 用户的 Hugging Face 凭据目录，不要把 Token 写入工作流或提交到项目。

授权完成后重新运行工作流即可；不需要修改节点、PyTorch 或显存参数。

## 启动独立 ComfyUI

在项目根目录执行：

```powershell
Set-ExecutionPolicy -Scope Process Bypass
& .\workflow\start_spar3d_comfyui.ps1
```

然后打开 <http://127.0.0.1:8189>。

如果页面已经打开，直接刷新即可。关闭 PowerShell 窗口会停止这个 SPAR3D 服务；原有 8188 服务不受影响。

## 使用工作流

在 ComfyUI 页面加载：

```text
workflow/spar3d_3060_12gb.json
```

这个版本已经绑定：

```text
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\input\peter_spar3d_qingxi_warrior_a_pose_validation_01.png
```

点击 Queue Prompt。输出 GLB 默认写入：

```text
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output
```

官方原始工作流保存在 `workflow/spar3d_example_official.json`，方便以后对比更新。

已验证输出示例：

```text
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output\SPAR3D_validation_512_00001_.glb
```

该文件已通过 GLB 结构读取检查，包含 1 个几何体和材质数据。

## 12GB 显存建议

- 保持 `SPAR3D_LOW_VRAM=1`。
- 工作流默认纹理分辨率为 512，已在 RTX 3060 12GB 上完成完整 GLB 验证；需要更高细节时再手动改为 1024。
- 一次只运行一个任务，生成期间关闭其他占用显存的程序。
- 首次加载会下载模型，时间和磁盘占用会明显增加；之后会复用 Hugging Face 缓存。
- 1024 会增加纹理查询和 CPU 兜底烘焙时间，建议先保持单任务运行。

## Windows 兼容适配

- ComfyUI 工作流已经直接提供图片和 Mask，因此 standalone demo 使用的 `transparent-background` 被设为可选依赖，不影响这条工作流。
- 官方 `uv_unwrapper` Windows wheel 在当前 PyTorch/CUDA 组合上会触发访问冲突；本地节点默认改用经过 smoke test 的 `xatlas` UV 兜底，仅影响 UV 展开阶段。
- 官方 `texture_baker` Windows wheel 在实际网格上会触发访问冲突；本地节点默认使用 NumPy UV 光栅化和 PyTorch 属性插值兜底，速度较慢但可稳定导出 GLB。
- `gpytoolbox` 和 `pynanoinstantmeshes` 属于可选重网格依赖，当前工作流默认不启用 remesh。

## 许可证

SPAR3D 官方仓库使用 Stability AI Community License。用于商业项目、再分发或对外服务前，请阅读仓库中的 [LICENSE](https://github.com/Stability-AI/stable-point-aware-3d/blob/main/LICENSE.md) 并确认符合条款。第三方 Windows wheel 的许可证需按其发布页面另行确认。

## 相关文件

- 官方代码：[stable-point-aware-3d](https://github.com/Stability-AI/stable-point-aware-3d)
- 官方工作流：[spar3d_example.json](https://github.com/Stability-AI/stable-point-aware-3d/blob/main/demo_files/workflows/spar3d_example.json)
- 项目任务：`tasks/TASK_047_spar3d_local_comfyui_workflow.md`
