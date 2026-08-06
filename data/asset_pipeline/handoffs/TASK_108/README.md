# TASK_108 源文件交接

本任务使用统一源文件目录，不为每件武器创建单独 GLB 文件夹。

当前唯一可执行资产：

- 稳定 ID：`art.validation.chapter01.xuange.equipment.shield_a`
- 参考图：`references/xuange_shield_a_model_reference.png`
- 用户文件名：`xuange_shield_a_source.glb`
- 用户放置：`source_glb/xuange_shield_a_source.glb`
- Hunyuan：`5万` 面档，`GLB + PBR`

参考图必须只包含盾牌本体，不得出现人物、手臂、手、皮肤、完整角色或其他装备。用户只负责生成/选择模型、旋转检查并放入 `source_glb/`；不得编辑 GLB、JSON、骨骼、动作、LOD、碰撞或 Godot 节点。AI 在文件到位后负责只读预检、Asset Processor、Game Asset、Godot 导入和固定斜俯视证据。
