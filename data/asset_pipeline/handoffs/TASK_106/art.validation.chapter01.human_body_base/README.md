# TASK_106 人类/玩家空手身体母版源目录

这是 `art.validation.chapter01.human_body_base` 的只读源目录。

当前参考图为 `chapter01_background_human_reference_01.png`，是一名严格正面、轻微 A-Pose 的普通背景人物建模参考；它只用于外观、比例和完整性判断，不登记为正式 NPC 内容。模型仍必须空手、完整无遮挡、正常成人比例；武器和法器不得焊接进身体 GLB，服装保持可替换的独立资产边界。

用户只需把在线生成/选择的原始 GLB、参考图和可选的设置截图放入这里：

- `human_body_base_source.glb`
- `human_body_base_reference.png`（可复用项目现有参考图）
- `human_body_base_generation_settings.png`（可选）

不要手工编辑 GLB、JSON、碰撞、LOD、骨骼或 Godot 节点。当前任务只接收一个空手、完整无遮挡、正常成人比例、轻微 A-Pose 的人类身体母版；武器、服装和法器保持独立资产。源文件不会被 Asset Processor 覆盖，处理输出另行写入 `res://Assets_Game/TASK_106/`。
