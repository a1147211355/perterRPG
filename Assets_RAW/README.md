# Assets_RAW

这里存放 AI 生成或用户提供的**原始源资产**，默认只读，不作为 Godot 运行时资源直接引用。

## 目录结构（TASK_132 统一源资产目录迁移，2026-08-05；2026-08-07 增加类别子目录与完成归档）

```text
Assets_RAW/
├─ Source_Images/
│  ├─ character/         # 角色类参考图（进行中/待迭代）
│  ├─ character_done/    # 角色类参考图（已完成定稿，不再迭代）
│  ├─ env/               # 环境类参考图（进行中/待迭代）
│  └─ env_done/          # 环境类参考图（已完成定稿，不再迭代）
├─ Source_GLB/
│  ├─ character/         # 角色类源 GLB（完成验收后投放）
│  └─ ENV/               # 环境类源 GLB（完成验收后投放）
└─ legacy/               # 已退役/重复的历史归档，非活动源资产
```

- `Source_Images/`：只允许源图片（原始/生成的建模参考图等，`.png` 等图片格式），按类别（`character`/`env`）与状态（进行中/已完成定稿）分子目录；参考图定稿不再迭代后移入对应的 `<category>_done/`。canonical 源图片与源 GLB 使用相同 basename：`TASK_<三位序号>_<content_slug>.<ext>`；同一资产多张图使用 `_front`、`_back`、`_material`、`_legacy_v1` 等后缀。
- `Source_GLB/`：只允许**未修改**的源 `.glb`，按类别（`character`/`ENV`）分子目录；GLB 在完成验收后投放，未单独设 `_done` 拆分（需要时可沿用图片规则扩展）。处理过程必须使用 `Assets_PROCESSING/` 下的独立加工副本，不得直接修改本目录。
- `legacy/`：已退役/重复的历史归档，非活动源资产。
- 本目录通过 `.gdignore` 阻止 Godot 导入，不在源目录生成 `.import` 文件；Asset Processor 通过文件系统直接读取。

两个源目录均不允许出现合同、HANDOFF、JSON、报告、脚本、LOD 或加工副本。合同、交接说明与清单分别位于 `data/asset_pipeline/contracts/`、`data/asset_pipeline/handoffs/`、`data/asset_pipeline/manifests/`；可变加工副本位于 `Assets_PROCESSING/`；正式 GameReady 输出位于 `Assets_Game/`。

使用 MMORPG World Editor 的 Asset Processor Dock 扫描 `res://Assets_RAW/` 并输出到 `res://Assets_Game/`。任何源文件的改名、覆盖或移动都应单独登记任务。
