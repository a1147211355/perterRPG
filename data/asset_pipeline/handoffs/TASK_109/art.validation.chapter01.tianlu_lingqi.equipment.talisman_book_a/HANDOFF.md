# TASK_109 母版准备包交接说明（返修第 2 轮 HANDOFF）

资产 ID：`art.validation.chapter01.tianlu_lingqi.equipment.talisman_book_a`
任务：`TASK_109`（天箓与灵契法器母版）
本包范围：**只准备符箓册 `talisman_book_a` 一件母版准备包**。雷令（`thunder_staff_a`）、契约铃（`contract_bell_a`）、治疗法器（`healing_reliquary_a`）未启动。

本轮状态：

- 参考图已由指定视觉开发 AI `gpt-5.6-luna / max` 完成提示词规划、ImageGen 调度与视觉筛选；Codex 已完成准备包复核。
- 参考图状态：`ready_for_image_to_3d`（等待用户视觉确认，不代表 GLB 已生成）。
- 源模型状态：`blocked_pending_reference_acceptance_and_schema_extension`。
- 本轮仍未生成或接收 GLB，未运行 Asset Processor、Godot，也未写入 `Assets_Game/`。

## 交付物

| 内容 | 路径 |
|---|---|
| 单体建模参考图 | `Assets_RAW/Source_Images/TASK_109_talisman_book_a.png` |
| 旧版返修对照图（非正式输入） | `Assets_RAW/Source_Images/TASK_109_talisman_book_a_legacy_v1.png` |
| Godot 自动生成的参考图元数据 | 已随 TASK_132 源目录迁移清理（`.import` 不作为源资产迁移） |
| 合同草案 | `data/asset_pipeline/contracts/TASK_109/art.validation.chapter01.tianlu_lingqi.equipment.talisman_book_a/asset_request.json` |
| 交接说明 | 本文件 |

## 参考图说明

- 一图一物：只有一本完整闭合的符箓册（藏蓝布封面 + 金属包边 + 朱砂抽象符印 + 宽布带与厚实扣件 + 书脊 + 书口纸页块 + 底部闭合边缘 + 近身碧玉坠），无人物、手臂、皮肤或其它装备。
- 参考图为高保真 3D 工作室产品渲染，不再是扁平矢量图标。主体约占画布 80%，居中且四周有安全边距；封面、书脊、页块厚度、封底边缘、底部闭合和连接硬件均可推断。
- 视角为正面主视向右侧的轻微三分之四弱透视；右侧书口和底部结构可见，同时不裁切顶部、底部或玉坠。合同保留 `reference_view=front` 作为兼容主视分类，并以 `reference_view_detail=front_right_three_quarter` 记录真实构图。
- 玉坠贴近书体下侧，通过短而粗的连续金属环/连接件与书体硬件相连；没有远离主体的细线孤岛、悬浮碎片或无法推断的连接。
- 背景简洁，只有轻微软接触阴影；无文字、Logo、水印、环境道具或第二个可建模物体。符印和扣件纹样为抽象装饰，不构成可读文字。
- 生成方法：项目内置 ImageGen；提示词规划、筛选与视觉验收准备由指定 `gpt-5.6-luna / max` 开发 AI 完成。该图仍是 Image-to-3D 建模输入参考，不是已处理的运行时模型。

## 合同草案要点

- Hunyuan 面档：`5万`；源面数预算 `50,000 faces`；LOD0/1/2 = `18,000 / 9,000 / 3,500` triangles；输出 `GLB + PBR`。
- 尺寸：符箓册 `0.22m` 长（语义 `0.22m × 0.10m × 0.05m` 长×高×厚；源轴序 `target_dimensions_m=[0.22,0.05,0.10]`）。
- 贴图：Base Color/Emission sRGB，Normal/Roughness/Metallic/AO/Mask 无损；符文发光单独 Emission；纸/布/金/玉分材质。
- 碰撞：仅穿戴包围盒，无独立游戏碰撞。
- 挂点：**候选挂点已登记 `RightHand / LeftHand / Back / Waist`**，别名映射来自 TASK_110 骨骼合同（`hand.r / hand.l / spine_02.x / spine_01.x`）。
- 参考图合同状态：`reference_image_status=ready_for_image_to_3d`；合同仍是未处理母版草案，不表示源 GLB 已存在。

## 挂点验证边界（重要）

- `mount_point_verified = false`，`mount_point_verification_status = waiting_TASK_110_rig_skeleton_index_and_TASK_112_weapon_mount_gate`。
- **不猜测绑定**：上述骨骼名只是候选映射，未经任何骨骼索引或动作验证。正式挂点、旋转、缩放、接地与 `skill/cast/attack/hit` 跟手验证统一由 TASK_110（骨骼/动作母版）与 TASK_112（武器挂点与动作重定向门禁）执行。

## 执行边界

- 未运行 Asset Processor、未运行 Godot、未修改 `Assets_Game/`、未修改公共代码/数据库/场景/`PROJECT_STATUS.md`。
- 源资产已按 TASK_132 迁移至统一目录：参考图在 `Assets_RAW/Source_Images/`，未来源 GLB 进入 `Assets_RAW/Source_GLB/`；旧混合任务目录已清理。
- 待办：TASK_109 正式执行前，需扩展 `mmorpg_asset_request_equipment_weapon_v1` 校验器接受 `TASK_109` 与 `tianlu_lingqi.equipment` 前缀，并登记本资产条目；扩展还必须接受本合同的准备包状态和 `front_right_three_quarter` 参考图细节（当前校验器硬编码 TASK_108/xuange、`generated_by_codex` 和 `front`）。在此之前处理器会 `blocked`，属预期。

## 用户当前不应执行的步骤

在用户确认这张新参考图、且任务登记/校验器扩展完成前，**不要生成或投放 GLB**。本轮交付只申请用户确认参考图是否作为 Image-to-3D 输入。

确认后，后续才可使用 Hunyuan `5万`、输出 `GLB + PBR`，生成一本封闭符箓册（无人物/手臂/其它装备）。下载前旋转检查封面、书口、底部与玉坠完整；用户只需将未修改的源文件放入：

```
Assets_RAW/Source_GLB/TASK_109_talisman_book_a.glb
```

用户只负责生成/选择模型并放入源目录；不编辑 GLB、JSON、碰撞、LOD、骨骼或 Godot 节点。
