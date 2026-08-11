# TASK_066：人物建模优先与空手素材约束

状态：已完成（2026-08-01）

## 目标

统一后续人物素材生成规则，使单图建模、骨骼绑定和角色基础验证不被武器及手持道具干扰。

## 背景

用户确认项目人物应保持《人物1.png》的正常成人比例和东方 WOW 式手绘 3D 风格。后续生成的人物素材需要优先服务建模，不再使用 Q 版比例，也不在基础人物图中随机出现武器。

## 已确认规则

- 正常成人比例，正面或近正交视图，轻微 A-Pose，完整全身。
- 肩、肘、腕、髋、膝、踝和脚底接地点清晰可辨。
- 服装、护甲、腰带、袖口、裤靴等结构尽量保持可拆分。
- 双手空置，不出现剑、刀、枪、弓、盾、法杖、暗器或其他武器。
- 武器和手持装备作为独立资源；只有用户明确要求战斗或装备展示时才合成。

## 修改范围

- `docs/ART_GUIDE.md`
- `docs/AI_PROMPT_STANDARD.md`
- `PROJECT_STATUS.md`

## 验收标准

- 后续角色生成提示词默认包含 `empty hands`、`no weapons`、`no held props`。
- 不覆盖已有角色图片、模型、动作或 Godot 场景。
- 未来武器资源可以独立建模、挂载和在战斗动作中单独验证。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
