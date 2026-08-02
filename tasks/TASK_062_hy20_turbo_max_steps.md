# TASK_062：Hunyuan3D 2.0 Turbo 最大步数调优

状态：已完成

## 目标

将本机 3D Gen Studio 当前 Hunyuan3D 2.0 Turbo 图片转模型工作流的生成步数提高到可控上限，用于质量对比测试。

## 修改范围

- 本机 3D Gen Studio 工作流：`Gen Mesh Only with Hy20`
- 仅修改 `Hy3DGenerateMesh.steps`

## 技术要求

- 使用标准 Turbo 权重，不切换到 Mini 或 2.1。
- 保持种子、Guidance、调度器、输入预处理和网格解码参数不变。
- 步数设置为 100。

## 验收标准

- 工作流 JSON 可正常解析。
- `steps` 为 100。
- `model` 仍为 `hunyuan3d-dit-v2-0-turbo-fp16.safetensors`。
- `is_mini_turbo` 仍为 `false`。
