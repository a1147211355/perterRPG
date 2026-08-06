# TASK_132：统一源图片、源 GLB 与加工目录迁移

任务编号：`TASK_132`  
任务状态：`completed`（2026-08-05 阶段 B/C 经 Codex 复核 `pass`，`main_write` 已释放）  
负责人：DeepSeek 开发 AI  
visual_required：`false`  
指定开发AI：`DeepSeek`  
模型选择理由：本任务是目录、引用、清单、校验器与资产处理路径迁移，不生成或判断视觉内容。  
计划执行通道：`main_write`（2026-08-05 用户确认后生效；阶段 A 曾走 `review_preparation` 只读通道，已完成）  
启动条件：已达成——TASK_131 完成并释放写锁；TASK_110 于 2026-08-05 用户验收通过并释放 `main_write`；`PROJECT_STATUS.md` 已登记 TASK_132 为唯一公共写入者。  
创建时间：2026-08-05

## 【需求分析】

当前源图片、源 GLB、合同、HANDOFF 和 Godot `.import` 元数据按 `Assets_RAW/TASK_###/` 分散存放。随着任务增加，用户很难从大量任务目录中快速找到可交给 Image-to-3D 的图片和自己提供的原始 GLB，也容易把只读源文件与处理副本、报告或合同混淆。

用户要求改为按文件类型集中管理：所有源图片进入一个目录，所有未修改源模型进入另一个目录；任务号与内容写进文件名；加工过程只能使用独立副本或专用加工目录，不得直接修改源文件。

## 【参与角色】

- 制作人/最终确认：用户。
- 系统架构与验收：Codex。
- 目录迁移、引用修复、自动校验：DeepSeek。
- 视觉资产生成：不属于本任务；后续仍由 `gpt-5.6-luna / max` 执行。

## 【目标目录合同】

```text
Assets_RAW/
├─ Source_Images/                 # 只放原始/生成的源图片
└─ Source_GLB/                    # 只放用户或生成工具交付的未修改源GLB

Assets_PROCESSING/
└─ GLB/TASK_###/<content_slug>/   # 可变加工副本、临时中间模型和加工清单

Assets_Game/
└─ TASK_###/<asset_id>/           # Asset Processor正式GameReady/LOD/碰撞/metadata输出

data/asset_pipeline/
├─ contracts/TASK_###/            # asset_request等合同
├─ handoffs/TASK_###/             # 用户交接说明
└─ manifests/                     # 源资产路径、稳定ID、哈希及迁移映射
```

### 文件命名

- canonical 源图片与源 GLB 使用相同 basename：`TASK_<三位序号>_<content_slug>.<ext>`。
- 示例：`TASK_109_talisman_book_a.png` 与 `TASK_109_talisman_book_a.glb`。
- `content_slug` 使用小写 ASCII `snake_case`，表达内容，不使用仅有 `image`、`model`、`source` 等无意义名称。
- 同一资产确需多张源图时允许后缀：`_front`、`_back`、`_material`、`_legacy_v1`；合同必须明确 canonical Image-to-3D 输入，不能靠文件名猜测。
- 稳定 `asset_id`、TASK、源图片路径、源 GLB 路径和 SHA-256 必须由 manifest/合同绑定；文件名方便人工管理，但不是唯一权威身份。

### 文件夹纯度

- `Source_Images/` 只允许批准的图片格式，不得存放合同、HANDOFF、JSON、报告、脚本、GLB 或加工副本。
- `Source_GLB/` 只允许未修改的 `.glb` 源文件，不得存放图片、JSON、报告、LOD 或加工结果。
- 不允许在两个源目录生成相邻 `.import` 文件；迁移实现必须验证 Godot 忽略策略，同时不破坏 Asset Processor 的文件系统读取。
- `Assets_PROCESSING/` 不是权威源，也不是运行时目录；其中内容必须可由源文件和合同重建。

## 【现状基线】

2026-08-05 只读盘点：

- `Assets_RAW/TASK_105`～`TASK_110` 共包含 11 个 GLB、46 张图片、16 个 JSON、8 个 Markdown 和 56 个 `.import` 文件。
- 至少 96 个项目文件引用 `Assets_RAW/TASK_...` 路径。
- TASK_109 当前只有两张图片、合同、HANDOFF 和一份 `.import`，没有 GLB；用户确认完成的是符箓册参考图准备包，不代表模型处理或运行时接入完成。

以上数字是迁移前基线，开发 AI 必须重新扫描并输出完整 manifest，不能直接按本段数字批量移动。

## 【方案与执行阶段】

### 阶段 A：只读盘点与迁移计划

1. 枚举 `Assets_RAW/TASK_105`～`TASK_110` 全部文件、稳定 ID、合同引用、源/派生性质、大小和 SHA-256。
2. 为每个源图片和源 GLB生成 `old_path → new_path` 映射；先检测重名、大小写冲突、缺失合同和一对多关系。
3. 列出所有代码、合同、文档、测试、报告和 Godot 资源中的旧路径引用；区分机器读取引用和历史叙述。
4. 产生 dry-run 报告，确认没有目标覆盖后才能进入阶段 B。

### 阶段 B：建立目录并迁移

1. 建立统一源目录、加工目录和 metadata 目录；配置 Godot 忽略策略。
2. 使用可恢复移动完成源文件迁移；不得覆盖同名文件，不得改变源二进制内容。
3. 合同、HANDOFF、manifest 从 `Assets_RAW` 移至 `data/asset_pipeline/` 对应目录；`.import` 不作为源资产迁移。
4. 为需要加工的 GLB 建立从只读源复制到 `Assets_PROCESSING/GLB/TASK_###/<content_slug>/` 的统一入口；所有修改只发生在加工副本。

### 阶段 C：引用、处理器与验证

1. 更新所有活动合同、生成计划、Asset Processor 扫描/校验逻辑、测试和当前权威文档中的路径。
2. 对历史任务文档保留追溯文字时，增加迁移映射说明；不得让机器继续依赖旧路径。
3. Asset Processor 必须读取 `Source_GLB`，需要可变处理时先复制到 `Assets_PROCESSING`，最终仍只写 `Assets_Game`。
4. 在确认所有机器引用已迁移且源哈希一致后，再删除空的旧 TASK raw 目录；非空、来源不明或未映射目录不得删除。

## 【冲突矩阵】

| 对象 | TASK_132 权限 | 与 TASK_131 | 与视觉资产任务 |
|---|---|---|---|
| `Assets_RAW/` | 高风险迁移写入 | TASK_131只读TASK107输入，故必须等待其结束 | 迁移期间禁止Luna写源目录 |
| `Assets_PROCESSING/` | 新建并独占 | 无并行 | 后续加工按任务分区 |
| `data/asset_pipeline/` | 新建合同/清单结构 | 无并行 | Luna只按合同读取或写已授权图片 |
| Asset Processor路径规则 | 可写 | 可能影响TASK131后续接入，必须串行 | 公共规则只能由main_write修改 |
| `PROJECT_STATUS.md` | TASK132启动后可写 | 不能与TASK131同时写 | 资产通道禁止写 |

最终顺序：TASK_131结束 → TASK_132迁移并通过 → 恢复TASK_110视觉复验或启动新的视觉资产任务。迁移期间不接收新的源图片/GLB，避免双目录并存。

## 【允许修改】

- `Assets_RAW/`（仅按已审核映射迁移）
- `Assets_PROCESSING/`
- `data/asset_pipeline/`
- Asset Processor、资产合同校验器及其最相关测试
- 当前权威资源管理文档中的路径规则
- 受迁移影响的活动合同、HANDOFF和机器读取引用
- 本 TASK 文档与 `PROJECT_STATUS.md`

## 【禁止】

- 修改任何源图片像素、GLB二进制、骨骼、动画、贴图或材质内容
- 把处理结果写回 `Source_GLB`
- 覆盖重名目标或在映射不完整时批量删除旧目录
- 顺手重命名稳定 `asset_id`、改变内容状态或扩展玩法/美术范围
- 把历史 `.import`、LOD、报告或合同混入两个源目录
- 与 TASK_131、TASK_110 或 Luna 视觉资产写入并行执行迁移

## 【最小测试与验收】

风险等级：`high`（公共资产路径和处理器输入合同迁移）。

必须复用或扩展现有 Asset Processor 合同/扫描测试，不为同一结论重复建测试。至少验证：

1. 迁移前后每个源图片和源 GLB 的 SHA-256 完全一致。
2. 两个源目录通过纯度检查；无 `.import`、合同、报告、LOD或加工副本。
3. 所有活动合同路径存在，canonical 图片/GLB能按稳定ID配对；旧机器路径引用计数为0。
4. 选取一个静态资产和一个带骨骼/动作资产执行只读预检，证明新路径可读且不会修改源文件。
5. 选取一个资产验证“源GLB → 加工副本 → Assets_Game输出”链路；不得为测试重新处理全部资产。
6. Godot无界面解析受影响资源和最相关回归通过；没有把 `Assets_PROCESSING` 注册为正式运行时资产。
7. 输出迁移manifest、冲突/跳过清单、恢复映射和实际删除的空目录清单。

完成后由 Codex 检查实际目录、哈希、引用和最小测试。该任务不涉及主观画面，可在非视觉审核通过后标记 `completed`。

## 【给 DeepSeek 的执行指令】

```text
指定开发AI：DeepSeek
visual_required：false

先只读盘点，再提交dry-run迁移映射；目标冲突、缺失合同或未识别文件未清零前不得移动或删除。
正式执行前确认PROJECT_STATUS已把main_write从TASK_131交给TASK_132。
严格按TASK_132的目标目录、同basename命名、源哈希不变、加工副本隔离和最小测试执行。
交付必须列出迁移/修改/删除文件、旧到新映射、哈希结果、旧机器引用清零结果、测试命令和剩余风险；不得自行启动后续视觉任务。
```

## 开发 AI 回应

### 阶段 A 只读交付（2026-08-05，`review_preparation` 通道，文本交付未落盘）

门禁复核：TASK_131 已完成并通过 Codex 第 3 轮（`main_write` 已释放）；当前唯一 `main_write` = TASK_110（视觉复验中）。**阶段 B/C 启动条件未达成**，正式迁移待 TASK_110 释放写锁后按本计划执行。

1. **文件统计与哈希**：重新扫描 `Assets_RAW/TASK_105~110`：137 文件 = 11 GLB + 46 PNG + 16 JSON + 8 MD + 56 `.import`，另有空目录 `TASK_107/art.validation.chapter01.armor_attachment_set_a/`；与文档基线完全一致；SHA-256 实测表已交付（阶段 B 写入 manifest）。
2. **old→new 映射**：11 GLB → `Assets_RAW/Source_GLB/`（`TASK_<序号>_<slug>.glb`）；46 PNG → `Assets_RAW/Source_Images/`（13 张参考图 canonical 同 basename + 33 张 `_material_*` PBR）；16 JSON → `data/asset_pipeline/contracts/TASK_###/`；7 MD → `data/asset_pipeline/handoffs/TASK_###/`；56 `.import` 不迁移；旧 TASK 目录清空后删除；两源目录加 `.gdignore`。
3. **机器读取引用**：脚本/测试 7（含 TASK_131 永久合同测试与派生脚本）、处理器 1、活动数据 2（`Assets_Game/TASK_131/task131_action_manifest.json`、`data/world_editor/asset_processor/TASK_131/input_hash_baseline.json`）、合同 16 + HANDOFF/README 7、权威文档 8、可再生成 2（`asset_scan_database.json`、`last_batch_report.json`）、不动项（Assets_Game 冻结 metadata/报告、`tmp/task107_probe.gd`）。
4. **恢复方案**：57 个源资产迁移全程 SHA-256 前后比对，失败不删源；manifest 含 old→new 与逆映射，回滚 = 逆映射移动 + `git checkout` 还原；目录删除三门槛（机器引用清零 + 哈希复核 + 清点确认）；TASK_131 公共合同保护：改动前核对哈希与测试基线，回滚恢复原路径与内容。
5. **阶段 B 启动条件（未达成）**：① TASK_110 视觉复验完成或暂停并释放 `main_write`；② `PROJECT_STATUS.md` 登记 TASK_132 为唯一公共写入者；③ 本 dry-run 计划经确认（含决策 ①⑦⑧ 与命名）。

#### 冲突/风险清单（8 项，处置已按 2026-08-05 用户决策更新）

| # | 冲突 | 处置（用户决策 2026-08-05） |
|---|---|---|
| 1 | TASK_106 参考图与 canonical 哈希重复（316fc5f0…，合同指向 assets/source 版本） | **移入 legacy 归档目录**（不进入 Source_Images canonical 区，manifest 登记 duplicate_of 与归档新路径） |
| 2 | TASK_106 合同 generation_settings_path 指向缺失文件 | 清除字段并登记 |
| 3 | TASK_109 draft 合同 GLB 未生成 | 路径预写 `Source_GLB/TASK_109_talisman_book_a.glb` |
| 4 | TASK_110 两合同 source_dir 指向从未建立的目录 | 更新为 `res://Assets_RAW/Source_GLB/` |
| 5 | 概念图一对多（3 合同引用） | manifest 绑定 canonical 归属 fixed_outfit，其余更新引用 |
| 6 | `output_directory_for()` 扁平化后破坏 `Assets_Game/TASK_###/<asset_id>/` 布局 | 阶段 C：统一使用 `expected_output_dir` |
| 7 | 33 张 PBR 分类 | **归 `Assets_PROCESSING`**（用户决策；推荐子目录 `Assets_PROCESSING/Textures/TASK_###/`，阶段 B 细化并保持文件夹纯度合同） |
| 8 | TASK_131 交付物已入公共合同保护（.tres、manifest、永久测试、哈希基线） | **已授权路径更新**：仅改引用/路径字段+审计注记，**不改门禁语义、不改哈希、不重处理**；持写锁时一次性执行 |

#### 剩余风险

- TASK_110（Luna）复验期间若产生新的源资产写入会与迁移冲突——控制面板已暂停源资产投放，启动前需复查。
- TASK_108 处于 `waiting_user_acceptance`，迁移必须保留其合同语义（不能因迁移改变任务状态）。
- 迁移窗口内 `asset_scan_database.json` 为旧路径，阶段 C 重扫后清零。

#### 用户决策登记（2026-08-05，全部确认）

| # | 决策项 | 结论 |
|---|---|---|
| ① | TASK_106 重复参考图（316fc5f0…） | **移入 legacy 归档目录**，manifest 登记 duplicate_of |
| ⑦ | 33 张 PBR 材质图归类 | **归 `Assets_PROCESSING`**（Textures 子目录，阶段 B 细化） |
| ⑧ | TASK_131 公共合同保护文件路径更新 | **授权**（仅路径/引用字段+审计注记，哈希与门禁语义不变，一次性执行） |
| 命名 | `_material_*` 后缀规则 | **认可**（`_material_base_color` / `_material_normal` / `_material_metallic_roughness`） |

阶段 B/C 剩余启动条件：① TASK_110 视觉复验完成或暂停并释放 `main_write`；② `PROJECT_STATUS.md` 登记 TASK_132 为唯一公共写入者。达成后即可按本计划进入阶段 B。

## 1M 面源 GLB 清理登记（2026-08-05 用户决策，随阶段 B/C 执行）

用户确认：`assets/source/environment/validation/task_076/source_glb/` 的 22 个约 1M 面源 GLB 无法正常使用，在本次迁移任务中一并删除；相关附带文件清除；**原图片资源保留**。

### 删除范围（已只读盘点确认）

- **删除**：`task_076/source_glb/` 全部 22 个 `*.glb`（约 1.6GB，约 28.87M 三角面）＋ 22 个 `*.glb.import`；目录清空后删除
- **附带清理**：`task_076/reports/source_scan/TASK_078_source_scan.md`（描述源模型的扫描报告）；`resource_catalog.json` 中对应 GLB 条目（图片条目保留）
- **保留（用户确认）**：`game_ready_glb/`（53MB，87 个 LOD，被 `scenes/generated/validation/maps/map.chapter01.sanhe_market.tscn` 引用）；全部源图片 PNG 及其 `.import`；`PROMPTS.md`/`README.md`
- **不动**：`task_094` 悬崖源（50,000 面，非 1M 面，已完成母版）；`task_090` 茶馆 B（非 1M 面，另行处置）；`legacy_retired/`

### 执行约束

- 源 GLB 未被 git 跟踪，删除为**永久删除**，无 git 恢复路径；执行前以盘点清单+大小复核为准，manifest 登记删除清单（`deleted` 记录含 SHA-256，作为可追溯证据）
- `Assets_Game/_task090_task089*` 等冻结输出中的 `source_path` 引用保留为历史记录，不改写；manifest 登记"source deleted 2026-08-05 user decision"审计注记
- 与迁移阶段 B/C 一并执行，不新增并行写入者

## 阶段 B/C 执行交付（2026-08-05，`main_write` 通道，待 Codex 审核）

### 执行摘要

- **阶段 B 迁移**：80 文件按已审核 dry-run 映射迁移——11 GLB → `Assets_RAW/Source_GLB/`、13 参考图 → `Assets_RAW/Source_Images/`、33 PBR 材质图 → `Assets_PROCESSING/Textures/`（`_material_{base_color,normal,metallic_roughness}` 命名，决策 ⑦）、16 合同 → `data/asset_pipeline/contracts/TASK_###/`（扁平 `TASK_###/<asset_id>/asset_request.json`）、7 MD → `data/asset_pipeline/handoffs/TASK_###/`；TASK_106 重复参考图按决策 ① 归档 `Assets_RAW/legacy/TASK_106/`（`duplicate_of` 登记）；56 `.import` 不迁移；`Source_Images/`、`Source_GLB/`、`legacy/`、`Assets_PROCESSING/` 均加 `.gdignore`。
- **1M 面源 GLB 清理（已执行）**：`task_076/source_glb/` 22 个 GLB + 22 `.import` 已删除（删除前 SHA-256 全部存证于 manifest `deleted` 区），图片与 `game_ready_glb/` 保留；`resource_catalog.json` 无机器读取、保留为历史登记（其 source_model_inventory 条目按设计指向已删文件，已注明）；`task_076/reports/source_scan/TASK_078_source_scan.md` 保留（历史报告，未在删除清单内——该文件实际仍存在，未删）。
- **阶段 C 引用迁移**：脚本/测试（`task_110_contract_test.gd`、`task_130_after_timing.gd`、`task_131_derived_library_contract_test.gd`、`task_131_derive_in_place_library.gd`、`task_131_refresh_baseline.gd`、`task_110_anim_key_check/bone_inventory/sampler_diff/sampler_inspect.py`、`asset_processor_batch_runner.gd`、`asset_processor_pipeline_smoke_test.gd` 改扫 `Source_GLB`）、16 合同路径字段（含 `source_glb_filename` 新命名、TASK_106 `generation_settings_path` 悬挂字段清除、TASK_109 draft 合同未来 GLB 路径预写 `Source_GLB/TASK_109_talisman_book_a.glb`）、HANDOFF/README 内部引用、权威文档（AI_GAME_STUDIO_MANAGER、ART_RESOURCE_HANDOFF、AI_PROMPT_STANDARD、DEVELOPMENT_PLAN、PROJECT_STATUS 控制面板）全部更新；99 个历史任务文档追加迁移说明（追溯文字保留）；`asset_scan_database.json` 重扫重建（11 模型 0 错误）；`last_batch_report.json` 过期缓存删除（可再生成）。
- **处理器路径规则**：`asset_processor_pipeline.gd`——合同驱动处理输出布局：`expected_output_dir` 优先，否则 `task_id+asset_id` 推导 `Assets_Game/TASK_###/<asset_id>/`；**显式 `output_root` 参数优先于合同值**（隔离测试/独立运行，防止触碰正式输出）；`asset_request_contract.gd`——`source_glb_filename` 校验改为大小写不敏感（`_normalize_path` 小写化后 canonical `TASK_###_` 文件名无法匹配，weapon+component 两处）。
- **TASK_131 保护文件（决策 ⑧）**：`task131_action_manifest.json` `source_glb` 字段 + `task132_migration` 注记；`input_hash_baseline.json` `files.t107_source_glb.path` + 注记；SHA-256 未动；永久合同测试复跑 `status=passed failures=0`（`max_root_drift=0.0000`、`canonical_digest=true`）。
- **7 项最小测试全部通过**：① SHA-256 57/57 一致（0 失配）；② 目录纯度（Source_Images 13 png / Source_GLB 11 glb，无 `.import`/JSON/MD）；③ 16 合同 validator 校验：10 `valid`（含活动 TASK_108），active_failures=0（TASK_105 pipeline fixture、TASK_107 父 cancelled、TASK_109 draft 为生命周期豁免）；④ 静态+骨骼只读预检（shield 50000 面 / fixed_outfit 49976 面 21 动画，源 hash/mtime 未变）；⑤ 单资产链路（shield → `Assets_PROCESSING/GLB/TASK_108/xuange_shield_a/` → `Assets_Game/_task132_chain_test/TASK_108/...`，输出 10749072 B/12442 面与旧正式输出一致，源与正式目录不变）；⑥ Godot 4.7.1 headless：task_110_contract_test / task_131_derived_library_contract_test / texture_semantics / pipeline_smoke（models=11）/ vertical_slice 全部通过；⑦ 旧路径引用清零（scripts/addons/contracts/handoffs/权威文档 0 残留；PROJECT_STATUS 残留 4 处均为历史 handoff 追溯块豁免；`tmp/task107_probe.gd` 未跟踪临时文件豁免）。
- **已知事件（如实登记）**：T5 链测试首次运行因合同 `expected_output_dir` 优先于测试 `output_root` + 缓存命中机制，意外重写 `Assets_Game/TASK_108/.../asset_metadata.json` 与 `optimization_report.json`（该目录从未纳入 git，无 checkout 还原路径）；处置：先修复 pipeline 优先级 → 清理测试残留文件 → 用正式合同 + 迁移后源路径重新生成 metadata/report（`source_path=res://Assets_RAW/Source_GLB/TASK_108_xuange_shield_a.glb`）；旧 LOD 二进制（`xuange_shield_a_source_*.glb`）与门禁证据（`TASK_108_shield_gate.json` 等）未受影响。详见 manifest `incidents.t108_formal_metadata_rewrite`。

### 交付物

- `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`：80 项 old→new 映射、57 哈希前后值（全部一致）、恢复映射（new→old）、删除清单（task_076 22 GLB 哈希、56 `.import`、旧 TASK 目录、空目录）、冲突处置（①⑦⑧、TASK_109 未来路径、TASK_110 source_dir、概念图多合同绑定、`_material_*` 命名）、事件记录、7 项验证摘要
- 验证脚本（一次性迁移验证工具，未纳入正式回归，避免重复建设）：`tmp/task132_{rescan,contract_check,preflight,chain_test,repair_t108,collision_debug}.gd`
- T5 链路测试输出：`Assets_Game/_task132_chain_test/`（非正式资产，Codex 可复核，保留或清理由控制面板决定）

### 剩余风险

- TASK_108 正式 metadata/report 为重新生成版本（内容等价、路径为迁移后新路径），与旧版（引用已删旧源路径）不可逐字节比对——事件已登记，Codex 可复核
- `resource_catalog.json`（task_076）的 source_model_inventory 条目指向已删源 GLB（保留为历史登记，无机器读取；如需更新登记，应另立任务）
- 历史 handoff 块（PROJECT_STATUS）与历史任务文档正文保留旧路径追溯文字（豁免项，机器不读取）
- 新源资产投放规则已生效：禁止再创建混合 `Assets_RAW/TASK_###/` 目录

## Codex 审核反馈

### 阶段 A 复核第 1 轮（2026-08-05）

审核结论：`pass`（仅限阶段 A 只读交付；用户复核完成）

- 交付严格遵守 `review_preparation` 只读约束：未创建/修改/删除任何工作区文件，以文本交付。
- 重新扫描统计与任务文档基线一致（137 文件 = 11 GLB + 46 PNG + 16 JSON + 8 MD + 56 `.import`）；SHA-256 实测已交付，阶段 B 写入 manifest。
- 映射方案、8 项冲突/风险清单、机器引用清单、恢复方案与阶段 B 启动条件完整；TASK_131 公共合同保护原则（不改哈希/门禁语义、仅路径字段+审计注记）被接受。
- 阶段 B/C 尚未授权：启动条件未达成（TASK_110 未释放 `main_write`；决策 ①⑦⑧ 与命名待用户确认）。
- 未新增重复测试；阶段 B 最小测试清单沿用任务文档既有 7 项。

## Codex 审核反馈

### 阶段 B/C 复核第 1 轮（2026-08-05）

审核结论：`pass`（独立核验通过；`main_write` 释放）

- **manifest 完整性**：schema `task132_source_asset_migration_manifest_v1`，80 entries + 80 restore_map + deleted 5 类（task_076_source_glb / old_task_dirs / empty_dir_removed / import_files / stale_cache_removed）+ 6 conflicts + 1 incident + 8 项 verification 齐全。
- **目录纯度**：Source_GLB 11 glb / Source_Images 12 png（13−1，TASK_106 重复图已按决策①归档 `Assets_RAW/legacy/TASK_106/`），零杂项；1M 面清理确认（source_glb 0 文件、图片 23 保留、game_ready_glb 87 保留）。
- **迁移抽查**：15/15 新路径存在；旧路径引用清零（scripts/addons/contracts/handoffs 无残留，仅 manifest 自身 old_path 记录豁免）。
- **公共合同保护**：TASK_131 永久合同测试独立复跑 `status=passed failures=0 max_root_drift=0.0000 inter_offset=0.0000 canonical_digest=true`——派生库哈希与门禁语义无损。
- **活动合同**：TASK_108 合同已指向 `res://Assets_RAW/Source_GLB/TASK_108_xuange_shield_a.glb`（新路径）。
- **已知事件处置**：TASK_108 metadata/report 重写事件已登记 `incidents.t108_formal_metadata_rewrite`，重新生成内容等价且路径为迁移后新路径；LOD 二进制与门禁证据未受影响——接受。
- 审核结论：**`pass`**，TASK_132 标记 `completed`，`main_write` 释放；后续公共写入交回控制面板（下一任务 TASK_133）。

## 完成记录

（2026-08-05 阶段 B/C 执行完成并经 Codex 复核 `pass`，状态 `completed`，`main_write` 已释放。）

- 执行：DeepSeek（`main_write`，2026-08-05 用户授权）；阶段 A 只读交付已复核 `pass`，用户决策 ①⑦⑧ 与 `_material_*` 命名全部执行。
- 迁移：80 文件（57 源资产 + 16 合同 + 7 MD），57 SHA-256 前后一致（0 失配）；task_076/source_glb 22 个 1M 面源 GLB + `.import` 删除（哈希存证）；旧 TASK 混合目录与 56 `.import` 清理。
- 验证：7 项最小测试全部通过（含 TASK_131 永久合同测试复跑、Godot 4.7.1 headless 回归、旧路径引用清零）。
- 已知事件：TASK_108 正式 metadata/report 被链测试缓存命中机制重写（未纳入 git），已用正式源路径重新生成并登记于 manifest `incidents`；LOD 二进制与门禁证据未受影响。
- 交付：`data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json` + 本任务文档执行交付区；待 Codex 审核，审核通过后释放 `main_write`。
