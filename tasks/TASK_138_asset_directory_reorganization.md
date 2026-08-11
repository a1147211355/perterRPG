# TASK_138：资产目录规范化重组

任务编号：`TASK_138`
任务状态：`completed`（2026-08-07）
指定开发AI：`DeepSeek`（纯非视觉任务）
创建时间：2026-08-07

## 【需求】

项目资源按 TASK_### 散落各目录，管理困难。用户要求：
1. 图片资源按**人物(character)/道具(prop)/场景(env)**分文件夹，命名 `<作用>_<短id>`（如 `player_fixed_outfit_a7x3.png`）
2. 二次生成资源（Assets_Game）同步重组为三类目录
3. 提示词与生成信息统一文件夹
4. 清理无用资源/文件；历史任务文档归档（不删除）
5. 旧测试资源（task_076 等）移临时目录 `tmp/test_assets/` 仅测试用
6. 更新管理文档（docs + AGENTS.md），以后按新规范执行

## 【执行结果】

- **新规范**：`docs/ASSET_DIRECTORY_STANDARD.md`（v1.0）+ `AGENTS.md` 目录条款更新 + `ART_RESOURCE_HANDOFF.md`/`PROJECT_EXECUTION_STANDARD.md` 相关章节
- **溯源**：`data/asset_pipeline/provenance/provenance.json`（154 条：character 85 / prop 7 / env 62；短 id 唯一，排除 0/o/1/l/i）
- **迁移**：80 参考图 + 29 源 GLB + 33 PBR 贴图 + 13 Assets_Game asset_id 目录 → 三类目录，全部重命名 `<role>_<id>`
- **引用同步**：addons（asset_processor/import/dock/world_data_store/vegetation_painter 等 14 文件）、测试、工具、contracts 路径全部更新（重写脚本 `scripts/tools/rewrite_asset_paths.py`）
- **清理**：tmp/ 5.2G 一次性产物、Assets_RAW/legacy、Assets_Game/_processor_validation、旧 blender 生成工具（归档 `tmp/test_assets/scripts_3d/`）
- **归档**：tasks/TASK_001~093 → `tasks/archive/`（70 个，不删除）
- **测试资源**：task_075/076/090/094、player_avatar、animation_sources → `tmp/test_assets/`
- **工具脚本**：`scripts/tools/generate_provenance.py`、`migrate_assets_by_provenance.py`、`rewrite_asset_paths.py`（可复用）

## 【验证】

- 编译检查 0 错误（dock/generator/import/store/vegetation/scene_generator）
- 测试回归：design_mode / generator / asset_import / ground_offset 全绿
- 残留检查：代码无旧路径引用（仅历史注释）

## 【遗留】

- 用户新生成 GLB（`Assets_RAW/Source_GLB/env/` 17 个）已按新规范命名；headless 无法加载带内嵌贴图 GLB（运行时限制），真实编辑器导入验证待用户
- 合同（TASK_105~111）为历史记录，保留原路径信息；TASK_110 输出路径已更新
