# TASK_041：Pixal3D 质量档位递进测试与参数联动验证

状态：代码实现完成 / 待重启 ComfyUI 后进行用户实机分档测试

日期：2026-07-30

## 目标

解决用户无法确认质量档位是否真正传递到模型、贴图和导出阶段的问题，并提供多档递进配置，让 RTX 3060 12GB 可以从低风险到高质量逐档测试。

## 背景

上一轮只提高了一个“质量优先”档位，且输出没有记录解析后的参数。虽然主工作流的 preset 已连接到形体、贴图和导出节点，但缺少可见的联动证据，无法排除 ComfyUI 后端未重启、旧工作流缓存或某个节点仍使用自身默认值。

## 修改范围

- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/nodes.py`
  - 保留快速、平衡和原有质量档兼容性。
  - 新增 `质量测试 1（1536/2K）`、`质量测试 2（1536/3K）`、`极限测试（1536/4K+）`。
  - 统一解析 pipeline、形体步数、贴图步数、token、目标面数和贴图尺寸。
  - 在几何/贴图日志、GameReady 输出和导出清单中记录实际参数。
  - 将质量档参数传入 Blender manifest。
- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/blender/game_asset_package.py`
  - 增加生成参数字段解析和 manifest `generation` 记录。
- `workflow/pixal3d_game_asset_workflow.json`
  - 默认从质量测试 1 开始。
  - 将同一个 preset 连接到完整导出清单节点。
- `workflow/PIXAL3D_GAME_ASSET_WORKFLOW.md`
  - 记录档位表、升档顺序和联动检查方式。
- `scripts/tests/pixal3d_workflow_contract_test.py`
  - 检查全部质量档存在、preset 覆盖所有阶段和输出清单。

## 质量档位

| 档位 | pipeline | 形体步数 | 贴图步数 | token | 目标面数 | 贴图 |
|---|---|---:|---:|---:|---:|---:|
| 快速预览 | 1024 | 8 | 12 | 24576 | 30000 | 1024 |
| 3060 12GB 平衡 | 1024 | 12 | 14 | 49152 | 按类别 | 2048 |
| 质量测试 1 | 1536 | 12 | 14 | 49152 | 45000 | 2048 |
| 质量测试 2 | 1536 | 14 | 16 | 65536 | 60000 | 3072 |
| 质量优先 | 1536 | 16 | 18 | 65536 | 60000 | 4096 |
| 极限测试 | 1536 | 20 | 24 | 81920 | 90000 | 4096 |

## 验收标准

1. 主工作流 preset 的输出同时连接 GameInput、ImageToGeometry、TextureFromGeometry、ExportGLB、GameReadyExport 和 ExportPackageIndex。
2. 选择不同档位后，几何日志、贴图日志、GameReady UI 和 `_export_index.json` 中的参数一致。
3. `manifest.json` 包含 `generation.profile`、`pipeline_type`、`geometry_steps`、`texture_steps`、`max_num_tokens` 和 `texture_size`。
4. 用户可按“平衡 → 质量测试 1 → 质量测试 2 → 质量优先 → 极限测试”逐档比较耗时、显存、几何细节和贴图质量。
5. 旧档位名称和已有主流程连接保持兼容。

## 风险

- 1536 cascade、3K/4K 贴图和更高 token 会显著增加显存和耗时；RTX 3060 12GB 可能在质量测试 2 以上回退或 OOM。
- 单张参考图和当前动作来源仍限制最终模型与动作质量；质量档位只能改善采样细节，不能补回参考图中不可见的背面结构，也不能替代动捕重定向。
- 修改自定义节点后必须重启 ComfyUI 后端，并重新打开主工作流，才能看到新增选项和新的输出记录。
