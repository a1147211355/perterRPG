# TASK_047

任务名称：SPAR3D 本地 ComfyUI 图生 3D 工作流配置

状态：

- [ ] 未开始
- [ ] 开发中
- [ ] 待审核
- [x] 已完成

负责人：

AI 游戏工作室技术负责人（Codex）

创建时间：2026-07-31

---

# 一、任务目标

## 背景

为项目增加官方 Stability AI SPAR3D 单图转 3D 对比流程，利用本机 RTX 3060 12GB 显存进行本地验证。

## 用户需求

用户希望使用 SPAR3D 官方仓库及其 ComfyUI 官方工作流，在本地将单张图片生成可导出的 3D 模型。

## 功能目标

1. 在现有 ComfyUI Desktop 环境中安装官方 SPAR3D ComfyUI 节点。
2. 保持现有 ComfyUI、自定义桥接节点和模型路径可用，不强制降级现有 PyTorch 环境。
3. 导入项目内可复用的官方 SPAR3D 工作流副本。
4. 为 12GB 显存设置低显存优先配置，并记录模型下载、授权和失败恢复步骤。
5. 使用项目验证图片完成至少一次工作流加载与运行条件检查；若 Hugging Face 门控模型尚未授权，明确记录阻塞点。

---

# 二、参与角色

- 游戏制作人：确认新增流程服务于游戏资产验证，不替换现有主流程。
- 游戏设计师：确认角色、建筑、道具等输入图片的验证用途。
- 系统架构师：隔离 SPAR3D 节点、模型目录和 12GB 显存配置，避免影响其他本地生成服务。
- 程序开发工程师：执行 ComfyUI 节点安装、依赖检查和工作流导入。
- 美术资源开发师：准备纯背景、轮廓清晰的单图验证输入。
- QA 测试工程师：检查工作流加载、模型推理、GLB 输出和 ComfyUI 回归。

---

# 三、设计方案

## 功能描述

使用独立 ComfyUI（8189）安装 Stability AI 官方 SPAR3D 节点，复用现有 ComfyUI Desktop 的共享模型、输入和输出目录，导入官方 `SPAR3DLoader → LoadImage → InvertMask → SPAR3DSampler → SPAR3DSave` 工作流。SPAR3D 作为独立路径，输出 GLB 后再进入项目现有 Blender/Godot 资产验收流程。

## 显存策略

RTX 3060 12GB 默认采用 `SPAR3D_LOW_VRAM=1` 低显存模式；优先使用 1024 输入、单模型、低并发和完成后卸载。若官方节点或当前 ComfyUI 版本不兼容，则保留节点与工作流文件，记录具体依赖阻塞，不破坏现有本地生成环境。

## Windows 兼容策略

官方扩展 wheel 已保留用于对照，但原生 `texture_baker` 和 `uv_unwrapper` 在当前 Windows/PyTorch 组合中对实际网格触发访问冲突；导出阶段改用 NumPy/PyTorch 纹理兼容实现和 `xatlas` UV 兼容实现。该适配不改变 SPAR3D 推理模型和官方工作流节点结构。

## 系统影响

- 新增独立 ComfyUI 自定义节点目录和项目工作流副本。
- 可能需要重启 ComfyUI 后端才能加载新节点。
- 不修改 Godot 场景、角色脚本或现有其他自定义节点。
- 成功生成的 GLB 仍属于 `validation` 资源，未经用户确认不替换正式运行时资源。

---

# 四、技术方案

## 涉及模块

- ComfyUI Desktop
- Stability AI `stable-point-aware-3d`
- ComfyUI SPAR3D 官方节点
- Hugging Face SPAR3D 模型权重
- 项目 `workflow/` 工作流文档
- 项目 `tasks/` 与 `PROJECT_STATUS.md`

## 修改范围

- 新增 ComfyUI 官方 SPAR3D 自定义节点。
- 新增 `workflow/spar3d_example_official.json` 官方工作流副本和 `workflow/spar3d_3060_12gb.json` 12GB 预设副本。
- 新增 SPAR3D 本地配置和使用说明。
- 更新本任务状态和 `PROJECT_STATUS.md`。

## 数据变化

- 新增 SPAR3D 工作流配置、环境变量说明和验证记录。
- 不删除或覆盖现有其他工作流和模型。

---

# 五、OpenCode 开发指令

## 开发目标

完成 SPAR3D 官方 ComfyUI 节点在独立 ComfyUI 8189 中的隔离安装，导入官方工作流，并在 RTX 3060 12GB 环境完成可运行性验证。

## 实现要求

1. 安装前检查官方依赖与现有 Python、PyTorch、CUDA 版本。
2. 避免无依据地升级或降级现有 ComfyUI 依赖。
3. 使用官方工作流原始结构，另存项目副本供资产团队使用。
4. 记录低显存环境变量、模型授权、模型缓存位置和 ComfyUI 重启要求。
5. 通过节点扫描、工作流 JSON 解析和至少一次推理/明确的授权阻塞检查。

## 开发限制

- 禁止修改 SPAR3D 之外的本地 ComfyUI 服务和模型。
- 禁止删除现有模型或工作流。
- 禁止将未经验证的 SPAR3D 输出直接替换 Godot 正式资产。

---

# 六、验收标准

- [x] 官方 SPAR3D 节点目录已安装且独立 ComfyUI 节点扫描通过。
- [x] 官方工作流副本已解析，5 类节点可识别。
- [x] 12GB 低显存配置已写入使用说明并可复现。
- [x] Hugging Face 账户 `linlane` 已获得授权，`config.yaml` 和 `model.safetensors` 已下载。
- [x] 已完成真实推理并输出 GLB；首次输入 Mask 和 Windows 原生纹理扩展问题已修复并记录。
- [x] 其他 ComfyUI 后端的独立运行状态未被本任务破坏。
- [x] `PROJECT_STATUS.md` 已记录新增对比流程、当前问题和下一步计划。

---

# 七、验证记录

验证日期：2026-07-31

- 独立服务 `127.0.0.1:8189` 已启动，`/system_stats` 可访问。
- `SPAR3DLoader`、`SPAR3DSampler`、`SPAR3DSave` 和 `LoadImage` 已在 `/object_info` 中识别；工作流 JSON 解析通过。
- RTX 3060 已确认使用 `torch 2.10.0+cu130`，CUDA 可用。
- `texture_baker` 原生 CUDA/CPU 扩展已验证会在实际网格上崩溃，已改用 NumPy/PyTorch 兼容路径。
- 原生 `uv_unwrapper` 在当前 Windows/PyTorch 组合中触发访问冲突，已改用 `xatlas` 兼容路径；xatlas smoke test 通过。
- 512 纹理分辨率真实推理成功，耗时约 36 秒，GLB 文件大小约 526KB；输出位于共享 ComfyUI output 目录。

---

# 八、风险

- SPAR3D 模型需要 Hugging Face 门控访问，未授权时无法完成首次推理。
- 官方仓库依赖可能与现有 ComfyUI Desktop 的 Python 3.13、PyTorch/CUDA 版本存在兼容风险。
- 12GB 显存适合低显存模式，但高分辨率、多并发或其他节点同时驻留可能触发 OOM。
- 当前 Windows 兼容路径使用 CPU/NumPy 纹理光栅化，高纹理分辨率会增加耗时；512 档已完成端到端验证，1024 档需单独做性能验收。
- 单图生成的背面、拓扑和材质仍需 Blender 与 Godot 实机验收，不等同于正式生产资产。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
