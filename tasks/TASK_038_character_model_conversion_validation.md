# TASK 038

任务编号：

TASK_038

任务名称：

生成单角色图生 3D 转模验证参考图

状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[x] 已完成

创建日期：

2026-07-30

负责人：

AI 角色：美术资源开发师、技术美术、Codex、QA；用户负责转模与最终前台确认

---

# 一、目标

基于已确认的“A 人物”方向，生成一张适合单图转 3D/Blender 流程的全身角色验证参考图，用于先测试形体生成、背景抠图、模型预览和初步 GLB 导出。

本任务只生成单张 `validation` 参考图，不制作最终角色、不接入 Godot 运行时、不替换现有 `CN_Player_Warrior_Brute_A` 资产。

---

# 二、角色约束

- 东方中国幻想 RPG 战士，非 Q 版、非照片级写实、非二次元大眼。
- WOW 风格的厚重 3D 体块、宽肩轮廓、简化雕塑面部、清楚的手脚和靴子。
- 青黛/翡翠绿长外袍，深色轻甲护肩与护臂，腰间少量玉饰和布挂件。
- 高束发，头发集中在背后，不能遮挡脸、肩、手臂和腰部结构。
- 剑与剑鞘固定在身体侧后方，不横穿躯干，不遮挡腿部。
- 自然 A-Pose，双臂略离身体，双手可见，双腿分开，脚底完整可见。
- 纯色浅暖灰背景，无场景、无文字、无徽标、无水印、无复杂阴影。

---

# 三、验收标准

- 全身完整入画，头顶、双手、双脚和武器没有裁切。
- 轮廓清楚，手臂、腿、腰部、肩甲和剑鞘之间没有严重粘连。
- 适合自动背景抠图和单图 Image-to-Geometry，不依赖背景表达角色结构。
- 保持当前 A 人物的东方 WOW 视觉语言，并与 C 环境的手绘块面方向兼容。
- 生成图保存至项目 `assets/generated/validation/characters/`。
- 生成记录说明输入用途、Prompt、阶段和已知单视图转模限制。

---

# 四、完成记录

输出文件：

- `assets/generated/validation/characters/qingxi_warrior_a_pose_validation_01.png`
- `assets/generated/validation/characters/qingxi_warrior_a_pose_validation_01.prompt.md`

结果：

已生成全身 A-Pose 单角色验证图，人物轮廓、手脚、装备和纯色背景满足先行图生 3D 测试条件。尚未执行转模、GLB 导出或 Godot 实机验收。

---

# 五、风险

- 单张图无法可靠提供背面、隐藏结构和真实材质；转模后必须检查背部、发型、衣摆、剑鞘和肩甲。
- A-Pose 只用于形体生成，不代表最终动作绑定姿态；后续仍需检查项目统一人形骨骼规范、脚底接地和动作变形。
- 该图不是最终美术资源，不得直接视为已通过 Godot 比例、碰撞、遮挡或动作验收。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
