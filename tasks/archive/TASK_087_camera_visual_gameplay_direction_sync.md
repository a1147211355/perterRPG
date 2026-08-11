# TASK_087：镜头、画面与回合制产品方向同步

任务编号：TASK_087

任务名称：统一“固定斜俯视探索 + WOW 式画面与部分 MMORPG 结构 + 五人回合制核心”的项目合同

任务状态：`completed`

负责人：Codex 技术负责人

AI 角色：游戏制作人、游戏设计师、战斗设计师、美术指导、系统架构师、QA

创建时间：2026-08-02

## 一、任务目标

用户确认项目核心不是复刻 WOW 的实时战斗，而是采用类似经典固定斜俯视回合制网游的镜头、探索模式与回合制核心，并吸收 WOW 的风格化 3D 画面、职业职责、任务、副本、装备和成长结构。现有文档反复使用“固定约 45°”但没有区分水平朝向、俯角和投影方式，也把探索与战斗镜头写成同一套参数，容易造成实现偏差。

本任务统一产品定位、镜头合同、美术语言、地图生产、战斗表现、系统边界和 AI Prompt，不修改游戏代码、场景、资产或战斗数值。

## 二、已确认设计

- 核心玩法保持五人组队、同步指令、敌方意图、速度结算和反应窗口的回合制战斗。
- 探索采用固定对角线斜俯视的 3D 透视镜头；首轮不允许自由旋转，但允许有限缩放。
- “45°”只描述首轮水平对角线朝向，不等于俯角，也不代表数学等距或正交投影。
- 首轮探索俯角验证范围为向下约 35°～40°，透视 FOV 验证范围为约 32°～38°；最终值以 Godot 实机可读性为准。
- 探索与战斗共享视觉语言，但使用独立 Camera Rig。战斗保持固定构图，可使用短促表现镜头并返回标准构图。
- WOW 只作为风格化 3D 体量、手绘材质、强轮廓、职业职责、任务、副本、装备和成长结构的参考，不引入实时战斗、自由第三人称旋转镜头或受保护内容复制。
- 环境采用风格化、手绘材质、结构块面明确且经过性能优化的 3D 语言；“低多边形”是优化手段，不是必须露出尖锐切面的画风目标。
- 建模参考视角与游戏验收视角分离：建模使用正面/侧面/背面/三分之四弱透视参考，正式验收使用目标 Camera Rig。

## 三、修改范围

- `AGENTS.md`
- `AI_GAME_STUDIO_MANAGER.md`
- `PROJECT_STATUS.md`
- `docs/GAME_DESIGN.md`
- `docs/ART_GUIDE.md`
- `docs/BATTLE_DESIGN.md`
- `docs/MAP_ASSET_PIPELINE.md`
- `docs/AI_PROMPT_STANDARD.md`
- `docs/SYSTEM_ARCHITECTURE.md`
- `docs/WORLD_EDITOR_ARCHITECTURE.md`
- `docs/ART_RESOURCE_HANDOFF.md`
- `docs/DEVELOPMENT_PLAN.md`
- `docs/CODING_STANDARD.md`
- 受镜头合同影响的地图单体文档

## 四、验收标准

- 产品总览明确回合制是不可被 WOW 实时玩法替代的核心。
- 文档不再把“固定 45°”当成一个同时代表水平角、俯角和投影方式的单值。
- 探索与战斗 Camera Rig 的职责清晰分开。
- 美术文档不再把可见低多边形切面当作目标画风。
- AI Prompt 区分建模参考视角、资产预览视角和游戏验收视角。
- 地图生产文档符合“用户提供模型和视觉确认，AI 负责处理、注册、生成和验证”的工作方式。
- 全文检索后，活动文档中的旧表述要么被替换，要么具有明确历史/兼容语境。

## 五、测试记录

- 文档交叉引用与目标词检索：通过。
- 未运行 Godot 代码测试：本任务不修改代码、场景或运行时数据。
- 后续需要在固定窗口中分别建立探索和战斗 Camera Profile 进行视觉 validation。

## 六、完成记录

完成时间：2026-08-02

最终结果：项目方向统一为固定对角线斜俯视探索、五人策略回合制核心，以及 WOW 式风格化 3D 画面和部分 MMORPG 成长/副本结构。

## TASK_132 源目录迁移说明（2026-08-05）

- 本任务正文中的 `Assets_RAW/TASK_###/` 混合目录路径是迁移前历史记录，保留用于追溯，机器不得继续依赖旧路径。
- TASK_132 已执行统一源资产目录迁移（SHA-256 前后一致）：源图片 → `Assets_RAW/Source_Images/`，未修改源 GLB → `Assets_RAW/Source_GLB/`（canonical 同 basename `TASK_###_<content_slug>.<ext>`），PBR 材质贴图 → `Assets_PROCESSING/Textures/`，可变加工副本 → `Assets_PROCESSING/GLB/TASK_###/<content_slug>/`，合同 → `data/asset_pipeline/contracts/TASK_###/`，HANDOFF/README → `data/asset_pipeline/handoffs/TASK_###/`。
- 新源资产一律按上述统一目录投放，禁止再创建混合 `Assets_RAW/TASK_###/` 目录；完整 old→new 映射见 `data/asset_pipeline/manifests/task132_source_asset_migration_manifest.json`。
