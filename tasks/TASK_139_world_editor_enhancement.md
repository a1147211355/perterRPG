# TASK_139：世界编辑器完善（生成器/处理器/Dock/初始场景）

任务编号：`TASK_139`
任务状态：`completed`（2026-08-07）
指定开发AI：`DeepSeek`（纯非视觉任务）
创建时间：2026-08-07（登记本次会话的世界编辑器开发工作）

## 【需求】

用户要求完善世界编辑器（MMORPG World Editor addon）与初始场景产出，本次会话完成的工作按 AGENTS.md 流程登记：

1. 世界生成器接入三河集设计 JSON 驱动生成 + 补齐 Rocks/Effects 放置
2. 资产处理器自动 ground_offset_m + 初次处理体积正确化（世界空间 bounds）
3. 生成器健壮性（资产验收门禁、禁用无契约缩放、类别规范化统一）
4. Dock 中面板 Tab 化（低分辨率可用）+ 生成链路修复
5. 初始场景生成（环境资产恢复 + 场景构建工具）

## 【执行结果】

### 1. 世界生成器 v0.6.0 → v0.7.0（`generator/world_generator.gd` + `design_mode_generator.gd`）
- **设计 JSON 驱动生成**：`generate()` 分发（`design` 内联或 `design_path`）→ 消费 TASK_135 三河集设计（分区/地标/golden 路网/intensity 加权建筑/出生/出口/zone 占位），零资产也出完整结构（容错）
- **Rocks/Effects 放置**：`_place_rocks`/`_place_effects` + `rock_density`/`effect_density` 参数
- **ground snap 修复**：`_snapped_y`——放置 y 不再写死 0，正确应用 `ground_offset_m`
- **资产验收门禁**：默认只用 `status == confirmed` 资产；`allow_validation_preview` 放行预览
- **标准缩放**：`_standard_scale_of` 三层回退（显式/分析建议/类别语义推断——建筑 5m/树 8m/道具 2m），1m validation 资产放大到真实比例
- **注册容错**：registry 部分记录无效时跳过 + 警告，不整体失败
- **类别规范化统一**：`_normalize_category` 改 static（category-first + editor_category 兜底），dock_utils 复用

### 2. 资产处理器 v1.4.0 → v1.6.0（`asset_processor/`）
- **自动 ground_offset_m**：Python 检查器输出 `bounds_min_m/bounds_max_m` → `_auto_ground_offset`（世界 Y 最低点贴地），`ground_offset_source` 标签（auto_bounds_min/authored/default）
- **世界空间 bounds**：`audit_asset_folder.py` node 树遍历 + 角点变换（四元数/TRS/matrix），统一两条分析路径语义；`read_glb` 修复 chunk padding 跳过；写回 JSON 数据 4 对齐（Godot 不跳 chunk padding）
- **禁用无契约缩放**：scale_suggestion 不再自动应用（防 footprint 失真）

### 3. 导入链路
- `asset_import_pipeline.gd`：`_merge_processor_metadata`（同目录 asset_metadata.json 合并 ground_offset/runtime_bounds/status）

### 4. Dock（`mmorpg_world_editor_dock.gd`）
- **中面板 Tab 化**：7 个 tab（场景编辑/地图保存/生成器/地形/规则集/Chunk/植被），语义化分组替代固定索引（修分组错乱）
- **诊断增强**：生成消息含「实例化 X，跳过 Y」+ 实例化失败路径警告；失败显示具体 errors

### 5. 初始场景与资产恢复
- **`scripts/tools/task139_initial_scene_builder.gd`**：三河集初始场景构建（尺寸标定表 + 生成 + 实例化 + tscn/world json）
- **资产事故恢复**：task_076 game_ready GLB（51 个损坏）从 .godot/imported 缓存反导出恢复几何，legacy PNG 回填贴图；`embed_textures_into_glb.py`（内嵌 PNG + 清理 uri 引用）
- **场景生成**：`scenes/generated/initial/map.chapter01.sanhe_market.world.json`（数据完整）

### 6. 其他
- `scene_generator` 插件语法修复（if/else 结构 + 类型标注）

## 【验证】

- 编辑器导入 0 错误（GLB 清理后）；编译 0 错误
- 测试回归：design_mode（场景 A-F）/ generator / asset_import / ground_offset 全绿
- 生成验证：三河集 5 道路/6 分区/8 地标（4 真 4 占位）/23 建筑/200 树；建筑 5m/树 8m 比例正确

## 【遗留】

- 环境资产（TASK_ENV 48 张参考图）待用户转 3D 后走 contract + processor 正式管线；地标占位（医棚/使者）自动升级
- 用户新 GLB（Source_GLB/env 17 个）真实编辑器导入待用户验证
- 垂直切片（TASK_086）测试保持 PAUSED（茶馆 fixture 待重建）

## 【2026-08-07 续：17 个新 env GLB 正式管线 + 初始场景升级】

TASK_139 主体 completed 后，用户已按 ASSET_DIRECTORY_STANDARD v1.0 投放 17 个环境 GLB 至 `Assets_RAW/Source_GLB/env/`（`<role>_<id>.glb` 命名，provenance 已登记），本次续完成遗留项：

### 1. 环境资产合同 schema（新增）

- `asset_request_contract.gd` 新增 `mmorpg_asset_request_environment_v1` 校验分支：task_id 以 `TASK_ENV` 开头、profile 限 `terrain_cliff/building/tree/prop`、source 必须在 `Assets_RAW/Source_GLB/env/`、expected_output_dir 必须为 `Assets_Game/env/<asset_id>/`、LOD 有序且不超 profile 预算、source 只读。不再依赖已损坏的 TASK_094 generation plan。
- `asset_processor_pipeline.gd` 输出目录逻辑修正：合同 `expected_output_dir` 在 caller output_root 下时优先（支持 `Assets_Game/env/<asset_id>/` 布局），外来 scratch root 仍受保护。

### 2. 17 份合同 + 批量处理

- `scripts/tools/gen_env_contracts.py` 生成 17 份合同（`data/asset_pipeline/contracts/TASK_ENV/<asset_id>/asset_request.json`），参考图按 provenance role 匹配（GLB 与图片短 id 不同）。
- `scripts/tools/run_env_processor_batch.sh` 逐资产跑 `asset_processor_batch_runner.gd`（require-asset-request=true）。
- 全部 17 个输出 `Assets_Game/env/art.validation.environment.*/`：LOD0/LOD1/LOD2 + collision + tscn + `asset_metadata.json`；LOD0 预算符合 profile（tree 20000 / prop 10000 / terrain_cliff·building 50000）；`runtime_bounds_m` 为真实米、`runtime_scale_xyz` 为渲染放大倍率、`ground_offset_m` 自动贴地。
- 碰撞 headless 下为 bounds fallback（新 GLB 未导入），各 gate `review_required`；编辑器导入完成后可重跑获得精确碰撞。
- Godot headless 导入验证：17 个 GameReady 资产全部导入成功（各 8 个 .godot/imported 缓存，0 错误）。

### 3. 初始场景升级（`scripts/tools/task139_initial_scene_builder.gd`）

- 资产来源从 tmp/test_assets/task_076 旧 19 资产切换为 `Assets_Game/env/` 正式 GameReady 资产（自动读取 asset_metadata.json，不再手写标定表）。
- 修复双倍缩放：生成器语义为 footprint = 源尺寸(dimensions_m) × standard_scale(runtime_scale_xyz)，此前误用真实米 runtime_bounds 再乘 scale 导致树 footprint 49m 全部被拒。
- 地标升级：`landmark.ferry_dock` 通过 `LANDMARK_ASSET_OVERRIDES` 绑定真实渡口资产，从占位升级为实体；其余 7 个地标（医棚/市集棚/粮仓/客舍/使者×3）无对应 GLB，保持占位（新 GLB 到位自动升级机制已就绪）。
- 重新生成：`scenes/generated/initial/map.chapter01.sanhe_market.generated.tscn`（2247 节点）+ world.json（242 对象：树 179 / 建筑 36 / 道具 5 / 地标 8）；headless 加载验证通过（`SCENE_LOAD OK children=244`）。

### 续遗留

- 剩余 7 个地标占位等待对应 GLB（TASK_ENV 参考图转 3D 后自动升级）。
- 碰撞精确化：编辑器导入完成后对 17 个资产重跑 processor（bounds fallback → 精确网格/胶囊碰撞）。
- 垂直切片（TASK_086）测试保持 PAUSED（茶馆 fixture 待重建）。
