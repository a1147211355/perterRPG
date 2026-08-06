# TASK_113：三河集已登记三方使者 NPC 母版

任务编号：`TASK_113`  
任务状态：`planned`  
负责人：执行时指定 OpenCode / 开发 AI  
唯一写入者：未分配  
前置任务：`TASK_105`、`TASK_106`、`TASK_110`；三河集地图仍为 `planned`  
用户验收人：用户  
创建时间：2026-08-03

## 【需求分析】

三河集的三方使者必须使用已有单体文档和稳定 ID，不允许开发 AI 临时创造姓名、阵营或外观。首轮只做曹操、刘备、孙坚各一个代表性 NPC 母版，用来验证三河集固定斜俯视下的人物比例和阵营可读性。

## 【资产清单、稳定 ID 与源目录】

| 稳定内容 ID | 资源 ID | 资产 | 源目录 |
|---|---|---|---|
| `npc.chapter01.cao_cao` | `art.validation.chapter01.sanhe_npc.cao_cao` | 河洛使者/导师外观母版 | `res://Assets_RAW/TASK_113/art.validation.chapter01.sanhe_npc.cao_cao/` |
| `npc.chapter01.liu_bei` | `art.validation.chapter01.sanhe_npc.liu_bei` | 益州使者/导师外观母版 | `res://Assets_RAW/TASK_113/art.validation.chapter01.sanhe_npc.liu_bei/` |
| `npc.chapter01.sun_jian` | `art.validation.chapter01.sanhe_npc.sun_jian` | 吴会使者/导师外观母版 | `res://Assets_RAW/TASK_113/art.validation.chapter01.sanhe_npc.sun_jian/` |

三名人物文档已存在且登记于内容库；执行前仍须复读对应单体文档，不能把“使者”扩写成新人物。

### `asset_request` 合同与资源规格

每个合同放在 `res://Assets_RAW/TASK_113/contracts/<asset_id>/asset_request.json`，字段含 `content_id/asset_id/source_dir/source_glb_filename/hunyuan_option=5万/profile/lod_triangles/dimensions_m/rig.humanoid.chapter01.v1/actions/texture_semantics/camera_profile/acceptance_questions/status`。Hunyuan 明确选择 `5万`；源约 `50,000 faces`，LOD0 `35,000`、LOD1 `18,000`、LOD2 `7,000`；成人身高按文档/镜头实测 `1.65～1.85m`；动作 `idle/walk/run/talk/gesture/hit/down`，不得把领袖做成战斗 Boss；贴图 Base Color sRGB，Normal/Roughness/Metallic/AO/Mask 无损。

## 【Asset Processor、Godot 与用户验收】

人物参考图必须空手、完整无遮挡、正常成人比例、轻微 A-Pose、简洁背景；服装、武器和法器单独引用。GLB 由用户投放 `Assets_RAW/TASK_113`，Asset Processor 输出 `Assets_Game/TASK_113` 的 LOD、碰撞、动作索引、metadata 和报告。固定 `fixed_45_degree_oblique` 三河集验证入口提交三人同镜头比例、接地、遮挡和阵营色彩截图。用户只生成/选择、旋转检查和投放文件，不编辑任何后处理数据。风险 `medium`；三名母版确认前不得制作普通居民。

## 姿态政策更新（2026-08-03）

本任务属于需要配置动作的 NPC 母版，执行时必须使用标准 `T-Pose` 参考图、Image-to-3D 生成姿态和绑定静止姿态；旧的 A-Pose 描述不再作为本任务执行依据。合同必须写入 `reference_pose=t_pose`、`rig_rest_pose=t_pose`、`action_model=true`。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。

## 登记与视觉准备（2026-08-05）

- 前置（TASK_105/106/110）已满足；三个 NPC 单体文档已存在（`npc.chapter01.cao_cao/liu_bei/sun_jian`，均 `confirmed`）。
- 3 张 T-Pose 参考图已生成并归档 `Assets_RAW/Source_Images/`（`TASK_113_cao_cao_tpose_reference.png` / `TASK_113_liu_bei_tpose_reference.png` / `TASK_113_sun_jian_tpose_reference.png`，标准 T-Pose、无特效、纯色背景，vision 核验通过）。
- 3 份 3D 生成提示词已交付（≤150 字，见开发 AI 回应区），用户按"参考图+提示词"生成 GLB 投放 `Assets_RAW/Source_GLB/`。
- 待用户生成 GLB 后：登记合同（`npc.chapter01.cao_cao/liu_bei/sun_jian` 内容 ID）→ Asset Processor → 固定斜俯视证据 → 用户验收。

## 开发 AI 回应

（提示词交付，2026-08-05）

- 曹操（103字）：中国元素河洛镇军使者，成年男性壮年约1.75米，玄黑将袍深红内衬简约锁甲护肩束发武冠，克制威严，标准T-Pose双臂水平掌心向下，完全正面全身，纯色浅灰背景均匀平光，风格化3D，仅中国元素单主体无武器无文字
- 刘备（99字）：中国元素益州义盟使者，成年男性约1.75米，青灰布袍麻褐绑腿简约革甲束发布巾，仁厚质朴，标准T-Pose双臂水平掌心向下，完全正面全身，纯色浅灰背景均匀平光，风格化3D，仅中国元素单主体无武器无文字
- 孙坚（101字）：中国元素吴会水盟使者，成年男性壮年约1.75米，青蓝水纹战袍深色水军皮甲束发武冠，沉毅敏锐，标准T-Pose双臂水平掌心向下，完全正面全身，纯色浅灰背景均匀平光，风格化3D，仅中国元素单主体无武器无文字
- 文件名：`TASK_113_cao_cao.glb` / `TASK_113_liu_bei.glb` / `TASK_113_sun_jian.glb`，投放 `Assets_RAW/Source_GLB/`。

## 人物参考图最终确认（2026-08-05）

- 用户确认 10 张人物参考图（WOW 风格化写实、标准 T-Pose 掌心朝下、服装特色差异化、脸部差异化帅气漂亮）。
- 已归档 `Assets_RAW/Source_Images/`：TASK_111 六专精（镇岳=军事将帅鱼鳞甲、破军=赤褐皮甲武人、五雷=道袍、玄诏=素净女冠无字、慈佑=温婉祭司、镇劫=黑暗神秘契约守护者）、TASK_113 三主公（曹操=黑金枭雄、刘备=仁君华服、孙坚=赤袍银鳞猛虎）、TASK_115 黄巾步卒。
- 详细版 3D 生成提示词已交付（开发 AI 回应区），用户按"参考图+提示词"生成 GLB 投放 `Assets_RAW/Source_GLB/`。

## 开发 AI 回应（详细版 3D 生成提示词，2026-08-05）

```text
【通用模板】WOW风格化写实3D角色模型，[角色描述]，成年[性别]约1.7X米正常成人比例（约7头身），[脸/发型描述]，[服装描述]（华丽有特色），手绘贴图质感（美术化笔触、明快饱和色彩），标准T-Pose双臂水平与肩同高完全伸直掌心朝下五指并拢双腿直立分开平稳接地，完全正面全身，单主体居中，双手空置无武器，无特效光效，无突兀饰牌，无文字水印；输出GLB+PBR，面数档5万。

镇岳：玄戈重甲将帅，国字脸剑眉浓目坚毅沉稳，玄黑鱼鳞甲暗金虎纹护肩护腕金纹将带玄色披风将帅武冠。
破军：玄戈轻装武人，刀削脸剑眉星目凌厉帅气，束发高马尾，赤褐皮甲青铜护具短打劲装皮甲铆钉皮革纹理。
五雷：天箓雷法道人，眉目俊朗清逸，靛蓝电紫渐变道袍宽袖雷纹刺绣束带道冠无挂饰。
玄诏：天箓方术女冠，鹅蛋脸柳叶眉明眸皓齿清丽秀美，月白法袍青灰罩衫玄色飘带无字白玉簪发髻。
慈佑：灵契治疗祭司，瓜子脸弯眉杏眼温婉美丽，暖白金宽袖祭服莲花纹样衣缘灵契玉饰。
镇劫：灵契契约守护者，方脸浓眉刚毅冷峻，青黑重甲赤红火焰纹路兽面肩甲厚重粗犷，无文字。
曹操：河洛镇军使者/三国枭雄，面如冠玉剑眉凤目长髯及胸，玄黑帝王华袍金线龙纹暗金兽纹甲胄玄金武冠。
刘备：益州义盟使者/三国仁君，面如冠玉唇若涂脂剑眉星目双耳饱满，玄色汉室华服金线滚边白玉冠金玉带。
孙坚：吴会水盟使者/三国猛虎，虎目浓眉国字脸刚毅俊朗，赤红锦袍银白鳞甲金护肩红缨金冠。
黄巾步卒：底层百姓武装者，面容坚毅有棱角，束发缠黄巾，粗布短打灰褐麻布补丁，简易皮甲革片铆钉，麻绳带绑腿草鞋。
```

- GLB 文件名与投放：`TASK_111_{zhenyue,pojun,wulei,xuanzhao,ciyou,zhenjie}_a.glb`、`TASK_113_{cao_cao,liu_bei,sun_jian}.glb`、`TASK_115_yellow_scarf_common_a.glb` → `Assets_RAW/Source_GLB/`；须绑定骨骼+动作。
