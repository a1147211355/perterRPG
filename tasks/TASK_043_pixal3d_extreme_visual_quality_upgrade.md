# TASK_043：Pixal3D 极限档视觉细节增强

状态：已完成实现与静态验证，待用户视觉确认

日期：2026-07-31

## 目标

在不更换 Pixal3D 原生模型的前提下，提升人物模型的边缘、小饰件、衣纹和贴图细节，并让用户可以用多个高质量档位逐级对比。

## 背景

最新极限测试已经实际使用 `1536_cascade`、20 步几何、24 步贴图、81920 tokens 和 4096 贴图，输出约 8.75 万三角面与 4K 贴图。检查源码后确认：

- Pixal3D 原生高分辨率级联上限是 1536，继续增加目标面数不会突破模型重建分辨率；
- 输入图会在 Pixal3D 内部限制到 1024 级别；
- 高质量档的贴图引导强度一直是 1.0；
- 导出默认启用体素 remesh，可能平滑掉小比例几何细节；
- 旧清单没有完整记录这些实际影响外观的开关，用户无法判断差异来自哪一项。

## 修改范围

- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/nodes.py`
- `workflow/pixal3d_game_asset_workflow.json`
- `workflow/PIXAL3D_GAME_ASSET_WORKFLOW.md`
- `scripts/tests/pixal3d_workflow_contract_test.py`
- `PROJECT_STATUS.md`

## 技术要求

1. 保留现有快速、平衡和基础质量档，不改变默认质量测试 1 的显存安全性。
2. 新增多个高质量增强档，一次提供完整梯度，至少区分：
   - 保留原始网格细节；
   - 贴图采样增强；
   - 综合极限增强。
3. 高质量增强档关闭 remesh，仅在导出阶段按目标面数做必要简化，避免额外体素重建抹平细节。
4. 将 `guidance`、`texture_guidance`、`remesh` 纳入 preset 参数和导出清单，保证 UI 选择、实际执行和 manifest 一致。
5. 不声称突破 Pixal3D 的 1536 原生模型上限；清单中明确显示这是“原生上限内的细节保留/贴图采样增强”。

## 验收标准

- 工作流可看到并选择新增的多个高质量档；
- preset、几何、贴图、GLB 导出和 GameReady 使用同一组已解析参数；
- 质量清单能显示几何引导、贴图引导和 remesh 状态；
- JSON、Python 编译和工作流契约测试通过；
- 不破坏现有动作、GameReady 导出和 Asset Database 接口。

## 风险

- 高质量档仍受 1536 原生级联和单图重建的信息上限影响，不能保证完全复原原图细节；
- 关闭 remesh 后可能保留少量非流形或双面几何，适合质量对比，不应直接替代面向大地图的轻量档；
- 贴图引导增强可能增加采样时间和显存压力，3060 12GB 建议逐档测试并查看 manifest。
