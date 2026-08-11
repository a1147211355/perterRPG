# TASK_085：所有生成 GLB 的 Asset Processor 后处理门禁

任务编号：TASK_085

任务名称：将 GLB 生成后的资源精简、统计和辅助数据生成固化为项目强制流程

状态：validation

负责人：Codex 技术负责人

AI 角色：游戏制作人、系统架构师、程序开发工程师、技术美术、QA 测试工程师

创建时间：2026-08-02

## 一、需求分析

后续资源生成任务可能只产出 GLB，导致高面数、4K/8K 贴图、过多材质、异常尺寸、缺少 LOD/碰撞和缺少统计信息的源资产直接进入 Godot。需要把“GLB 生成后必须走 Asset Processor”从单次 TASK_084 操作提升为所有资源任务的可执行门禁。

## 二、范围

- 适用于 AI、Blender、Python、MCP 和人工工具生成或修订的 GLB。
- 源文件进入 `res://Assets_RAW/` 或 task 目录的 `source_glb/`，源文件只读。
- 通用入口为 `scripts/tools/asset_processor_batch_runner.gd`。
- 输出进入 `res://Assets_Game/` 或 task 目录的 `game_ready_glb/`，并保存独立报告。
- 复杂资产暂不由内置静态后端覆盖时，必须输出 `blocked`/`review_required`，转专用适配器或人工处理。

## 三、强制交付合同

每个生成任务必须完成：

1. 归档源 GLB，不覆盖或改写源文件。
2. 执行 Asset Processor 扫描、降面、贴图处理、LOD 和碰撞生成。
3. 写入 `asset_metadata.json`、`optimization_report.json` 和批次门禁报告。
4. 记录源/目标文件大小、vertices、triangles/faces、材质、贴图尺寸、模型尺寸、缩放建议和处理状态。
5. 完成 Godot 导入检查；通过固定约 45° 镜头的比例、接地、碰撞、遮挡和性能验证后，才允许进入正式运行时资源目录。

标准命令：

```text
Godot --headless --path . --script res://scripts/tools/asset_processor_batch_runner.gd -- --source=res://Assets_RAW/<batch> --output=res://Assets_Game/<batch> --report=res://data/world_editor/asset_processor/<batch>_gate.json
```

## 四、已实现内容

- [x] 新增通用 `asset_processor_batch_runner.gd`，支持源目录、输出目录、报告路径、质量档位、LOD、碰撞、贴图和材质合并选项。
- [x] 门禁报告增加 `asset_processor_post_glb_gate_v1` 记录，明确 `passed`/`blocked` 状态。
- [x] 将规则同步到 `AGENTS.md`、`AI_GAME_STUDIO_MANAGER.md`、`docs/SYSTEM_ARCHITECTURE.md`、`docs/ART_RESOURCE_HANDOFF.md`、`docs/AI_PROMPT_STANDARD.md` 和 TASK_077。
- [x] 空 `res://Assets_RAW/` 真实执行检查通过，报告为 `data/world_editor/asset_processor/TASK_085_gate_smoke.json`。
- [x] 保留 `TASK_084` 的真实批处理、统计和 Godot 回归结果作为首个落地样例。

## 五、验收标准

- [ ] 新资源生成任务必须引用本任务规则和门禁报告路径。
- [x] 通用入口可在 Godot 4.7.1 headless 下解析命令行参数并执行检查模式和空源目录批处理。
- [ ] 至少一批后续新增 GLB 使用通用入口完成真实处理，并通过 Godot 导入与视觉验收。
- [x] 不支持资产不会被伪造为成功输出，流程保留 `blocked`/`review_required`。

## 六、风险与未决项

- 当前内置后端重点覆盖静态单网格 GLB；角色骨骼/动画、多网格、多 primitive、GLTF/FBX 写出和 Atlas UV 重写仍需专用适配器。
- 本门禁保证生成流程可追踪，不代替固定 45° 镜头下的人工视觉验收和实机性能测试。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
