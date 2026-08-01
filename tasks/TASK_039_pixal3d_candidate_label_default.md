# TASK_039 Pixal3D candidate_label 默认值修正

状态：开发中 / 已完成代码修改，待 ComfyUI 重启确认界面

## 目标

修正 Pixal3D Image To Geometry 节点中容易混淆的默认值，确保 `candidate_label` 保持字符串 `单模型`，而截图中显示为 `true` 的资源卸载开关 `force_offload` 默认关闭。

## 已确认问题

- `candidate_label` 不是布尔值，当前节点契约为固定字符串 `单模型`，用于兼容旧工作流。
- 截图中真正显示 `true` 的是 `force_offload`；它会在生成后卸载 Pixal3D 模型，不应作为默认行为。
- 主工作流节点仍保存了旧的 `force_offload=true` widget 值，即使代码默认值被修改，已保存工作流也会继续显示开启。

## 修改范围

- 外部 Pixal3D 自定义节点：将 `Pixal3DImageToGeometry.force_offload` 默认值改为 `false`，保持 `candidate_label="单模型"`。
- 项目主工作流：将对应节点的 widget 值从 `true` 改为 `false`。
- 工作流说明、任务记录和项目状态：记录字段含义，避免把 `force_offload` 误认为 `candidate_label`。
- 回归测试：检查 `candidate_label` 不是布尔 `true`，并检查主工作流默认关闭 `force_offload`。

## 验收标准

1. 重启 ComfyUI 后，Image To Geometry 节点显示 `candidate_label=单模型`。
2. 同一节点的 `force_offload` 默认显示为 `false`。
3. 主工作流打开后不会继续携带 `force_offload=true`。
4. Python 编译、工作流 JSON 解析和工作流契约测试通过。

## 风险

- 已经打开的 ComfyUI 工作流会保留内存中的旧 widget 值，需要重新加载主工作流或手动关闭开关。
- `force_offload=false` 会保留更多模型显存；如果显存紧张，可在单次任务中手动开启，不影响 `candidate_label`。
