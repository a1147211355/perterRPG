# TASK_105：按贴图语义修复 Asset Processor

任务编号：`TASK_105`  
任务状态：`completed`  
负责人：Codex（按 AGENTS 规则承担本次高风险处理器修复）  
唯一写入者：Codex；其他 AI/工具只读  
前置任务：`TASK_094` 已完成；`TASK_095`～`TASK_104` 的环境路线保持原样但尚未授权  
用户验收人：用户  
创建时间：2026-08-03  
开始时间：2026-08-03

## 【需求分析】

### 背景

当前 `asset_texture_processor.gd` 仍可能把所有贴图统一转成有损 WebP，违反项目已确认的贴图语义规则。该公共门禁必须先修复，后续人物、装备、敌人和 VFX 才能安全进入同一条资产链。

### 目标与资产清单

本任务只修复处理器与最小测试夹具，不生成新模型、不处理 TASK_095～TASK_104 环境资产，也不创建 TASK_106～TASK_129 的运行时资源。

| 稳定 ID | 夹具/用途 | 源目录 |
|---|---|---|
| `pipeline.asset_processor.texture_semantics.v1` | 公共处理器合同 | `res://Assets_RAW/TASK_105/fixtures/`（只读） |
| `art.validation.environment.terrain.cliff.straight_a` | 既有悬崖回归夹具 | `res://assets/source/environment/validation/task_094/`（只读） |

### `asset_request` 合同

执行时只创建测试合同：`res://Assets_RAW/TASK_105/contracts/pipeline.asset_processor.texture_semantics.v1/asset_request.json`。必须包含 `asset_id`、`source_dir`、`hunyuan_option`、`profile`、`lod_triangles`、`dimensions_m`、`skeleton_id/actions`（可为 `none`）、`texture_semantics`、`camera_profile`、`acceptance_questions` 和 `status`。合同缺失、路径不匹配、语义冲突或 Profile 未注册时必须 `blocked/review_required`，不得猜测继续。

### 资源规格

- Hunyuan 四档明确选择：`5万`；本任务不调用 Hunyuan、不生成资产，档位只作为合同兼容字段。
- 面数预算：回归夹具源约 `50,000 triangles`；LOD0 `50,000`（可保留源几何）、LOD1 `20,000`、LOD2 `8,000`；不得通过测试夹具掩盖处理器错误。
- 尺寸：复用悬崖合同 `8m × 4m × 2.5m`；尺寸仅用于验证合同透传。
- 骨骼/动作：不得删除或改写骨骼、权重、动画；静态夹具为 `none`。
- 贴图语义：Base Color/Emission 为 sRGB，可保留无损或经固定镜头验证后高质量 WebP；Normal、Roughness、Metallic、AO、ORM、Mask、Height 和透明裁切图保持无损、按线性/法线语义导入；不得仅按扩展名猜测。

## 【Asset Processor、Godot 与执行指令】

1. 修改范围仅限现有处理器语义识别、报告字段和必要的最小回归夹具；不重写 Catalog、Loader 或 WorldData。
2. 每个 GLB 仍须由 `res://scripts/tools/asset_processor_batch_runner.gd` 从只读源目录处理到 `res://Assets_Game/TASK_105/`，生成 LOD、碰撞、`asset_metadata.json`、`optimization_report.json` 和贴图语义报告。
3. 运行 Godot 4.7.1 导入检查，确认颜色空间、mipmap、VRAM 压缩模式、Normal 方向、MR 通道和透明边缘；固定对角线斜俯视镜头 `fixed_45_degree_oblique`（水平约 45°、俯角 35°～40°、FOV 32°～38°）提供近景/远景对比截图。
4. OpenCode 不得处理全库或自动开始下一任务。

## 【测试与用户验收】

测试风险等级：`high`（公共 Asset Processor 合同）。最小检查为语义分类、格式/颜色空间、通道打包、报告完整性和单夹具 Godot 导入；只有公共接口改变且证明跨模块影响时才扩大回归。

用户只需查看报告和固定镜头证据，不编辑 GLB、JSON、碰撞、LOD、贴图或 Godot 节点。验收标准：Normal/数据贴图未被有损转换，Base Color 颜色和细节保持，透明边缘无黑白晕边，源文件未改写，失败输入会阻断；用户确认后任务才可进入 `waiting_user_acceptance`，不得自动标记完成。

## 【风险、禁止与恢复】

禁止批量生成/处理 TASK_095～TASK_129 资产、覆盖源文件、用后缀猜语义或用测试通过替代用户视觉确认。恢复点为源目录只读副本、处理器修改前 checkpoint 和单夹具报告；禁止整库回滚。

## Execution log (2026-08-03)

- Implemented semantic texture policies in `asset_processor_config.gd` and bumped the processor contract to `1.4.0`.
- Sidecar texture processing now defaults to PNG, blocks lossy output for Normal/Roughness/Metallic/AO/ORM/Mask/Height/opacity/cutout data, and only permits explicit high-quality WebP for Base Color/Emission with `review_required`.
- Contract-provided `texture_semantics` overrides filename suggestions; unknown roles emit a lossless PNG but remain `review_required`.
- Scanner and output reports now record role source/confidence, color space, mipmap/import mode, channel packing, and lossless status.
- Embedded glTF bindings now recognize Base Color, Metallic-Roughness, Emission, AO, and Normal roles; unbound unknown images no longer silently become Base Color.
- Added the non-model contract `res://Assets_RAW/TASK_105/contracts/pipeline.asset_processor.texture_semantics.v1/asset_request.json` and the minimal headless regression test `scripts/tests/asset_processor_texture_semantics_headless_test.gd`.
- Wrote `res://data/world_editor/asset_processor/task_105_texture_semantics_regression_report.json`; it records the exact checks, source-untouched boundary, no-model/no-batch assertion, and the reused fixed oblique evidence path.
- Validation passed: the semantic regression test, existing Asset Processor headless scan test, and existing pipeline smoke test (22 models / 3 LODs / collision) all passed. No model was generated and no TASK_095–TASK_104 source was processed.
- Automated checks were complete and the task was held at `waiting_user_acceptance`; after the user's explicit acceptance on 2026-08-03 it is now `completed`.
- User acceptance received on 2026-08-03: semantic report and fixed-oblique evidence accepted; TASK_105 is now `completed`. TASK_106 is the only authorized next task.

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
