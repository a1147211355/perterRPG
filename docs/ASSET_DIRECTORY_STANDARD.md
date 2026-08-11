# 资产目录规范（Asset Directory Standard）

版本：v1.0（2026-08-07）
适用范围：本仓库全部资产文件（图片、GLB、PBR 贴图、Game 资产、提示词与生成信息）
状态：现行规范（替代 TASK_### 散落命名）

## 一、分类体系

资产按用途分三类：

| 类别 | 目录名 | 内容 |
|---|---|---|
| 人物 | `character` | 玩家/护甲/装备（穿戴类）/NPC/怪物/骨骼 rig/动作库/动作索引 |
| 道具 | `prop` | 可拾取独立道具（盾、符箓册、武器等非穿戴装备） |
| 场景 | `env` | 地形/植被/建筑/桥梁/水体结构/场景摆件/特效 |

## 二、目录树

```
Assets_RAW/
  Source_Images/{character,prop,env}/     # 参考图、T-Pose、概念图（<role>_<id>.png）
  Source_GLB/{character,prop,env}/        # 源 GLB（<role>_<id>.glb）
Assets_PROCESSING/
  Textures/{character,prop,env}/          # PBR 贴图（随父资产类别）
  GLB/{character,prop,env}/               # 待处理 GLB
Assets_Game/
  {character,prop,env}/<asset_id>/        # processor 输出（LOD/碰撞/metadata/tscn）
data/asset_pipeline/
  prompts/<category>/<role>_<id>.md       # 提示词与生成信息（统一文件夹）
  provenance/provenance.json              # 全量溯源索引（短 id 唯一注册表）
tmp/test_assets/                          # 仅测试用的旧资源（不落盘正式目录）
tasks/archive/                            # 已归档历史任务文档
```

## 三、命名规则

- **文件名**：`<role>_<id>.<ext>`
  - `<role>`：snake_case 英文作用名（≤24 字符），如 `player`、`armor_boots`、`shield`、`terrain_cliff`、`broadleaf_tree`
  - `<id>`：4 位小写字母数字短 id（**排除 `0/o/1/l/i`** 防混淆），由 `provenance.json` 分配，全局唯一
- **示例**：`player_fixed_outfit_a7x3.png`、`shield_xuange_nsbq.glb`、`terrain_cliff_q2mn/`
- **禁止**：文件名不再带 `TASK_###` 前缀、`_validation_01`、`_game_ready_lod` 等阶段后缀（溯源见 provenance）

## 四、溯源与生成信息

- **短 id 注册表**：`data/asset_pipeline/provenance/provenance.json` —— 所有资产必须有记录：
  ```json
  {"short_id": "a7x3", "role": "fixed_outfit_player",
   "old_path": "res://Assets_RAW/Source_Images/character_done/TASK_107_fixed_outfit_player_a.png",
   "new_path": "res://Assets_RAW/Source_Images/character/player_fixed_outfit_a7x3.png",
   "task_source": "TASK_107", "category": "character", "description": "玩家固定服饰"}
  ```
- **提示词与生成信息**：`data/asset_pipeline/prompts/<category>/<role>_<id>.md` —— 每个资产一个文档，含：生成提示词、参数、视觉验收记录、任务来源
- 新增资产流程：分配短 id（查重）→ 投放对应类别目录 → 写 prompts 文档 → 登记 provenance

## 五、新增资产流程

1. **参考图**：`imagegen`/用户生成 → `Assets_RAW/Source_Images/<category>/<role>_<id>.png`
2. **源 GLB**：用户文生 3D（按提示词）→ `Assets_RAW/Source_GLB/<category>/<role>_<id>.glb`（T-Pose 校验）
3. **提示词文档**：`data/asset_pipeline/prompts/<category>/<role>_<id>.md`
4. **登记**：`provenance.json` 追加记录
5. **处理**：Asset Processor → `Assets_Game/<category>/<asset_id>/`

## 六、测试资源

- 仅用于测试/验证的旧资源（如 task_076 game_ready 系列）统一放 `tmp/test_assets/`
- 不参与正式目录；测试脚本引用 `res://tmp/test_assets/...`

## 七、清理规则

- 无用/一次性文件（旧生成脚本、重复参考图、孤儿 .import）直接删除或归档
- 已完成历史任务文档归档至 `tasks/archive/`（不删除，保留可追溯性）
