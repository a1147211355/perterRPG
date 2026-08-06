# TASK_084：TASK_076 GameReady 资产重建与目录整理

任务编号：`TASK_084`

状态：`validation`

创建时间：2026-08-02

## 目标

将 `assets/source/environment/validation/task_076/source_glb/` 中的 22 个源 GLB 重新交给 Asset Processor 批处理，替换之前尺寸偏大的普通 GameReady 导出，并整理验证目录，使源资产与新的转换结果清晰分离。

## 处理边界

- 源 GLB 只读，禁止覆盖或改名。
- 普通模型重新生成 LOD0/LOD1/LOD2，并将嵌入式 4096 贴图压缩到分类上限与 WebP。
- 树木与流水的结构化验证 GLB 继续由专用结构化构建器维护，避免破坏现有验证场景的树干碰撞和水体不可行走区域。
- `source_glb/` 和 `game_ready_glb/` 不保留重复的外部 PNG/JPG 贴图及 Godot 导入中间文件；统计、元数据和转换报告放入 `reports/conversion/` 与 `Assets_Game/`。
- 删除/替换只限于已确认的旧转换产物，不触碰地图、场景和源 GLB 的非相关文件。

## 验收标准

- [x] 22 个源 GLB 仍存在且哈希不变。
- [x] 普通 GameReady 产物全部由当前 Asset Processor 重新生成。
- [x] LOD0/LOD1/LOD2、碰撞、`asset_metadata.json` 和优化报告可追溯。
- [x] 普通输出的最大纹理不超过对应类别上限，优先使用 WebP。
- [x] `source_glb/` 只保留源 GLB 与 Godot 导入索引；`game_ready_glb/` 只保留新的 GLB 交付文件与导入索引。
- [x] 目录清单、前后体积、三角形、顶点、材质、纹理和规格统计写入审计报告。
- [x] Godot 4.7.1 headless 回归和验证场景资源引用检查通过。

## 风险与状态

树木和流水的 Asset Processor 几何降面输出仍属于 review_required；本任务保留已有结构化验证资源，仅替换普通导出，避免丢失已接入的验证碰撞语义。

## 最终结果（2026-08-02）

- 新 Asset Processor 处理 22 个源 GLB，发布 66 个普通 LOD 文件；GameReady 目录共 87 个 GLB，大小约 51.9 MiB。
- 普通 LOD0 合计约 20.3 MiB，较旧普通导出约 596.8 MiB 明显下降；纹理为 1024/2048 WebP。
- `TASK_084_game_ready_publish.json`、`TASK_084_final_game_ready_audit.json` 和 `TASK_084_new_game_output_audit.json` 保存统计与哈希记录。
- Godot 为重新导入生成的 `.import` 文件保留；重复的内嵌纹理 PNG/JPG 已移入 `legacy_retired/task084_source_texture_exports/`，可恢复但不再参与运行时目录。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
