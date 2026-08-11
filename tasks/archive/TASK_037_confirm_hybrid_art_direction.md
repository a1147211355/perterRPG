# TASK 037

任务编号：

TASK_037

任务名称：

确认混合美术基调（A 人物 + C 建筑/地形）

状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[x] 已完成

完成日期：

2026-07-30

负责人：

AI 角色：游戏制作人（用户决策）、美术资源开发师、技术美术、QA、Codex

---

# 一、需求分析

用户已从多组人物、建筑和地形风格候选中确认：

- 人物采用 A 方案的东方 WOW 风格 3D 角色语言。
- 建筑和地形采用 C 方案的模块化、低多边形体块化、手绘色块语言。
- 两者必须合成为一个可用于青溪村和后续东方 RPG 资源生产的混合风格基线。

本任务只确认视觉语言和参考图，不把概念图直接作为运行时资源，也不提前冻结比例、网格尺寸、动作或最终材质参数。

---

# 二、已确认方案

## 角色方向（A）

- WOW 风格的 3D 体积感、强轮廓和非 Q 版比例。
- 东方中国角色身份，面部使用简化的雕塑块面，不采用照片级写实或二次元大眼表现。
- 宽肩、清楚的手脚、厚重的衣物与轻甲层次，保证固定约 45° 镜头下的职业可读性。
- 青黛/翡翠绿、深灰、木色和少量朱红/金属色作为识别辅助，颜色不替代轮廓和装备识别。

## 建筑与地形方向（C）

- 手绘色块与低多边形体块结合，但不使用像素风，也不做抽象几何山水。
- 建筑按屋顶、墙体、门窗、台阶、廊桥和道具等可复用部件拆分。
- 地形强调可行走路径、台阶、河流、竹林、草地、石块和木桥的模块化接口。
- 暖色定向光、柔和阴影、适度环境遮蔽和清晰的材质层次服务固定镜头可读性。

## 混合统一规则

- 统一固定约 45° `Camera3D` 斜俯视镜头、接地锚点、世界单位和光照方向。
- 角色材质细节必须向 C 方案的模块化环境尺度收敛，避免人物成为独立写实立绘。
- 建筑和地形保留 C 的模块化生产要求；角色保留 A 的东方 WOW 轮廓与装备语言。
- 仅使用中国建筑、服饰、器物、山水、纹样和神话语汇。

---

# 三、输出与修改范围

新增：

- `assets/generated/concept/qingxi_village_style_baseline_a_character_c_environment_01.png`
- `assets/generated/concept/qingxi_village_style_baseline_a_character_c_environment_01.prompt.md`
- `assets/generated/concept/style_candidate_a_character_01.png`
- `assets/generated/concept/style_candidate_c_environment_01.png`

同步：

- `docs/ART_GUIDE.md`
- `PROJECT_STATUS.md`

本任务不修改 Godot 场景、脚本、运行时数据或正式 GLB/Blender 资产。

---

# 四、验收标准

- [x] 用户确认 A 人物 + C 建筑/地形组合。
- [x] 混合风格参考图已生成并保存到项目。
- [x] ART_GUIDE 已记录角色、建筑、地形和统一规则。
- [x] PROJECT_STATUS 已记录新的美术基调和下一步验证范围。
- [x] 参考图保持概念/风格基准状态，未冒充 `final` 运行时资源。

---

# 五、风险与后续

- A 角色与 C 环境存在细节密度差异，后续需要通过简化材质、统一光照和 Godot 实机镜头验证收敛。
- 角色比例、建筑高度、地形网格、碰撞、遮挡和动作仍属于 `validation`，不能因为风格确认而直接进入批量 `final` 生产。
- 后续优先制作低成本角色/建筑/地形验证资源，并在青溪村探索镜头和独立战斗镜头中复核可读性。

---

# 六、完成记录

完成结果：

用户确认项目美术基调为“A 的东方 WOW 风格人物 + C 的模块化手绘低多边形建筑与地形”。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
