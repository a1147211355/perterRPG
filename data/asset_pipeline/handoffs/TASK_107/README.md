# TASK_107 源资产交接说明

第一版采用“完整人物固定套装 + 独立武器 + 非武器装备只改变数值”。本任务不再接收或处理独立服装部件。

## 当前唯一输入

- 参考图：`art.validation.chapter01.shared_armor_set_a/references/shared_armor_set_a_outfit_concept_reference.png`
- 新合同：`contracts/art.validation.chapter01.fixed_outfit_player_a/asset_request.json`
- 新源目录：`art.validation.chapter01.fixed_outfit_player_a/`
- 固定文件名：`fixed_outfit_player_a_source.glb`
- Hunyuan：`5万` 面档，输出 `GLB + PBR`

用户只需用参考图生成一个完整穿衣、空手、标准 T-Pose 的人物，旋转检查后把未经编辑的 GLB 放入新源目录。不要添加武器，不要拆衣服，不要编辑骨骼、LOD、碰撞、JSON 或 Godot 节点。

## 旧部件归档

`art.validation.chapter01.shared_armor_set_a/source_glb/` 下的 8 个独立部件、对应参考图、合同和 `cloth_top` 处理结果均因第一版范围调整而标记为 `cancelled/archived`。这些文件保留历史记录，但不得继续处理、验收、注册或进入运行时。
