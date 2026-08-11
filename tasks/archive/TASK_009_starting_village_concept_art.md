# TASK 009

任务编号：

TASK_009


任务名称：

新手村（青溪村）3D 方向初始场景概念参考图生成


状态：

[ ] 未开始

[ ] 开发中

[x] 待审核

[ ] 已完成


负责人：

AI角色：美术资源开发师（主导）、游戏制作人（范围边界）、游戏设计师（功能元素核对）、技术美术（3D 拆解衔接）、QA（ART_GUIDE 对照检查）、Codex（审核）


创建时间：

2026-07-29


---

# 一、任务目标

## 背景

正式方向已于 2026-07-29 定为：3D、固定约 45° 摄像机、WOW 风格、纯中国元素、非 Q 版。当前村庄仅有历史 2D 原型，项目中尚无任何与 3D 正式方向一致的视觉锚点。在后续恢复 `TASK_004` 模块化 3D 地图管线、制作 3D 素材目录场景之前，需要一张符合正式方向的起始村庄概念参考图，统一画风、色彩、构图与素材拆分预期。

## 用户需求

使用用户提供的完整英文 Prompt（含负面 Prompt）生成起始村庄概念图：江南水乡风格的中国古代村镇，包含木屋、茶馆、铁匠铺、药铺、集市、广场、石井、竹篱、农田、荷塘、溪流、小瀑布、水车、石拱桥、码头、柳树、古树、竹林等元素；WOW 风格化渲染、手绘质感、固定 45° 等距镜头、宽幅环境构图；氛围安宁、温暖、充满希望。

## 功能目标

- 产出青溪村 3D 方向初始场景概念参考图，登记内容 ID：`art.concept.misty_valley_village_start_01`，状态 `prototype`。
- 图片保存至 `assets/generated/concept/`，并记录生成 Prompt 与参数。
- 该图定位为**风格与构图参考（validation 阶段）**，不直接作为运行时游戏资源，不违反 ART_GUIDE「概念图不得作为游戏资源」的禁令。
- 用户确认后，该图才提升为 `confirmed` 风格基准，用于后续 3D 素材目录场景和建筑/道具拆分参考。

---

# 二、参与角色

## 游戏制作人

负责：确认本任务不扩大当前玩法闭环范围，概念图仅服务于美术方向锚定。

## 游戏设计师

负责：核对图中村庄功能元素（茶馆、药铺、铁匠铺、集市、广场、码头等）与 GAME_DESIGN / ART_GUIDE 5.2 新手村基准的一致性。

## 美术资源开发师

负责：Prompt 与 ART_GUIDE v2.0 / AI_PROMPT_STANDARD v1.4 对齐性校准，执行图像生成，登记资源 ID 与生成记录。

## 技术美术

负责：评估概念图对后续 3D 模块化素材拆分（地形、结构件、建筑 PackedScene、道具）的可衔接性。

## QA测试工程师

负责：按 ART_GUIDE 美术审核标准 12 条逐项对照检查生成结果。

## Codex

负责：任务审核与 PROJECT_STATUS 状态维护。

---

# 三、设计方案

## 功能描述

以用户提供的英文 Prompt 为权威输入，通过云端文生图能力生成一张宽幅起始村庄概念图。Prompt 已覆盖：中国传统木构建筑（白墙深色木框架、夸张曲面瓦屋顶、阳台雕窗、红灯笼）、功能建筑（茶馆、铁匠铺、药铺、集市摊位）、公共空间（广场、石井、木招牌）、农业与自然（菜地、稻田、荷塘、溪流、瀑布、水车、石拱桥、木码头、柳树、古树、竹林、花草、青苔石、石板路）、背景（青山、丘陵、晨雾、蓝天白云、暖阳），以及 WOW 风格化渲染方向（手绘/画感纹理、夸张建筑、块状形体、圆角、大轮廓、彩色幻想调色板、暖光、柔和 AO、卡通着色、低多边形、模块化、固定 45° 等距镜头、宽幅构图）。

## 玩家体验

概念图用于锚定「玩家第一个家乡」的视觉情感：温暖、好奇、冒险欲与安全感。不产生直接玩家交互。

## 系统影响

- 不修改任何运行时代码、场景或数据。
- 新增一项 `prototype` 状态的美术参考内容登记。
- 概念图中的元素（水车、荷塘、集市摊位等）属于候选内容，超出 ART_GUIDE 5.2 首轮最小清单的部分须经用户确认后才进入后续素材拆分清单。

---

# 四、技术方案

## 涉及模块

美术资源（非运行时参考图）、内容登记。

## 修改范围

- `tasks/TASK_009_starting_village_concept_art.md`（新建）
- `docs/GAME_CONTENT_DATABASE.md`（新增美术参考资源登记）
- `assets/generated/concept/`（新增图片与生成记录）
- `PROJECT_STATUS.md`（状态同步）

## 数据变化

新增：

- 内容 ID：`art.concept.misty_valley_village_start_01`，状态 `prototype`
- `assets/generated/concept/misty_valley_village_start_concept_01.png`（生成结果）
- `assets/generated/concept/misty_valley_village_start_concept_01.prompt.md`（Prompt 与生成记录）

修改：无运行时数据修改。

删除：无。

---

# 五、开发指令

## 开发目标

生成并落地一张符合正式 3D 方向的起始村庄概念参考图，完成内容登记与状态同步。

## 实现要求

步骤：

1. 对齐性检查：用户 Prompt 对照 ART_GUIDE v2.0 与 AI_PROMPT_STANDARD v1.4（视角、文化范围、负面约束）。
2. 调用云端文生图能力生成图片。
3. 下载并保存至 `assets/generated/concept/`。
4. 记录完整 Prompt、负面约束和生成结果。
5. 登记内容 ID，更新 GAME_CONTENT_DATABASE 与 PROJECT_STATUS。
6. 提交用户确认。

## 开发限制

禁止：

- 把概念图作为运行时游戏资源导入场景。
- 用单张图片替代 Godot 实机验证（AI_PROMPT_STANDARD 禁止行为 #8）。
- 未经用户确认将概念图元素批量转化为最终美术资源。
- 修改与本任务无关的代码、场景或数据。

---

# 六、验收标准

## 功能测试

- 图片成功生成并保存到项目内指定目录，可正常打开。

## 视觉测试

- 符合：纯中国元素、江南水乡村镇、WOW 风格化体积感与强轮廓、固定约 45° 斜俯视构图、温暖宁静氛围。
- 不含：人物/NPC、动物、武器、现代物件、日本文化符号、文字、Logo、水印（与用户负面 Prompt 一致）。
- 与 ART_GUIDE 美术审核标准 12 条逐项对照，不符合项记录为待修正。

## 数据测试

- `GAME_CONTENT_DATABASE.md` 已登记 `art.concept.misty_valley_village_start_01`，状态 `prototype`。
- 生成记录文件与图片一并保存。

---

# 七、测试记录

测试人员：AI（QA 角色）

测试结果：

- 2026-07-29 文生图生成成功，图片已保存至 `assets/generated/concept/misty_valley_village_start_concept_01.png`（1024×1024，约 530KB），可正常打开。
- 原始完整 Prompt 超出文生图接口文本长度限制，按语义无损原则压缩后提交成功；完整记录见 `assets/generated/concept/misty_valley_village_start_concept_01.prompt.md`。
- ART_GUIDE 美术审核 12 条对照：中国元素、新手村氛围、风格化方向、负面约束、情感目标全部通过。

发现问题：

1. 构图视角为低角度平视/微俯视，与固定约 45° 斜俯视镜头合同存在偏差；概念图仅作风格参考，布局构图以实机 3D 验证为准。
2. 水车、稻田、瀑布、石井、集市广场、木码头等用户 Prompt 元素未全部出现在画面中。
3. 材质偏影视级细腻、色调偏翠绿冷调，与 low poly/toon 暖光最终资源方向有距离（概念图阶段可接受）。

---

# 八、审核结果

Codex审核：

通过：

[ ]


需要修改：

[ ]


审核意见：待生成结果后审核。

---

# 九、完成记录

完成时间：待填写。

修改文件：待填写。

最终结果：待用户确认后，概念图由 `prototype` 提升为 `confirmed` 风格基准。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
