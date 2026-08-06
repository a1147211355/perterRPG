# SYSTEM ARCHITECTURE DOCUMENT

系统架构与数据边界

版本：v1.7
更新时间：2026-08-02
状态：第一章战斗、内容数据和 3D 表现边界基线

## 一、本文档职责

本文只定义系统模块、数据流、运行时状态、场景职责和未来联网迁移边界。游戏设定不写入架构文档；具体内容通过 [CONTENT_INDEX.md](CONTENT_INDEX.md) 和单体文档引用。

关联文档：

- [项目文档入口](README.md)
- [游戏设计](GAME_DESIGN.md)
- [内容设定规范](CONTENT_DOCUMENTATION_STANDARD.md)
- [游戏内容数据库](GAME_CONTENT_DATABASE.md)
- [编码规范](CODING_STANDARD.md)
- [战斗设计](BATTLE_DESIGN.md)

## 二、总体分层

```text
表现层
  ↓ 事件/状态订阅
流程与会话层
  ↓ 规则调用
规则与领域逻辑层
  ↓ 静态定义/运行时状态
数据与持久化层
```

### 2.1 表现层

负责探索角色、地图、NPC、战斗场景、UI、动作、特效和音效。不直接决定伤害、冷却、保护、胜负或内容状态。

### 2.2 流程与会话层

负责 `GameFlow`、探索流程、战斗入口、`BattleSession`、奖励结算和未来联网会话替换。当前单机输入可以由本地控制器提供，未来再替换为网络输入，不改变规则层接口。

### 2.3 规则与领域逻辑层

负责 `BattleRules`、`BattleResolver`、`BattleAI`、`SkillSystem`、状态、目标、意图、速度、冷却、保护、延迟技能、死亡和胜负判断。

### 2.4 数据与持久化层

负责角色、种族、职业/专精、技能、敌人、副本、地图、任务、装备和玩家进度的静态定义与存档。静态数据必须有稳定 ID，运行时状态不能写回设计文档。

## 三、内容数据流

```text
单体内容文档/专项设计
→ GAME_CONTENT_DATABASE.md 登记 ID、状态和来源
→ data/actors、data/skills、data/map、encounter 等运行时数据
→ 规则层加载并校验
→ 表现层订阅事件和状态
```

内容文档是设定来源，数据库是登记来源，运行时资源是执行来源。三者不应互相复制完整背景或规则。

代码、场景或资源发现未登记的新正式内容时必须停止接入，先补充单体文档、索引和内容数据库。

## 四、当前探索到战斗流程

```text
探索地图
→ 玩家/任务触发战斗入口
→ GameFlow 创建战斗会话
→ BattleSession 加载队伍、敌人和 encounter 定义
→ 独立 3D 战斗场景绑定表现对象
→ 指令、规则和事件循环
→ 战斗结果返回 GameFlow
→ 奖励/任务/存档系统处理结果
```

战斗场景不负责地图传送、奖励、成长、任务推进和存档；它只表现战场、固定站位、镜头、角色、UI 和规则事件。

## 五、战斗模块边界

| 模块 | 负责 | 不负责 |
|---|---|---|
| `BattleSession` | 会话状态、回合、队伍和生命周期 | 具体视觉动作 |
| `BattleRules` | 指令锁定、速度、目标、状态和胜负规则 | 资源加载和 UI 排版 |
| `BattleResolver` | 按顺序结算伤害、治疗、保护、打断和延迟行动 | 选择敌方意图 |
| `BattleAI` | 敌人意图和行动选择 | 直接改写规则结果 |
| `SkillSystem` | 技能定义、目标验证、效果和冷却 | 战斗场景摄像机 |
| `BattleCoordinator` | 规则事件与 3D 表现层的桥接 | 成为第二套规则引擎 |
| 3D 战斗场景 | 敌我锚点、角色、动作、UI 和特效 | 计算伤害、改变目标或决定胜负 |

具体战斗规则见 [BATTLE_DESIGN.md](BATTLE_DESIGN.md)，具体静态数据 ID 见 [GAME_CONTENT_DATABASE.md](GAME_CONTENT_DATABASE.md)。

## 六、地图与内容系统

- 地图定义、区域、出口、碰撞、可行走面和对象来源由地图数据与单体地图文档共同登记。
- 地图场景负责空间和交互表现，不能把临时 NPC 或测试任务自动注册为正式内容。
- 副本通过独立 encounter/场景进入，副本任务边界由副本文档定义。
- 角色、种族、职业和专精的可用性由内容 ID 与数据校验决定，不由 UI 文本硬编码。
- 地图资源生产细节见 [MAP_ASSET_PIPELINE.md](MAP_ASSET_PIPELINE.md)；世界编辑器提案见 [WORLD_EDITOR_ARCHITECTURE.md](WORLD_EDITOR_ARCHITECTURE.md)。

### 6.1 Camera Rig 边界

- `ExplorationCameraRig` 负责固定对角线斜俯视跟随、有限缩放、前向留白、遮挡处理、地形高度适配和镜头防穿透。
- `BattleCameraRig` 负责敌我标准构图、意图/UI 可读性以及不影响规则的短促表现镜头。
- 两者读取共享的视觉基线，但分别保存距离、目标偏移、FOV 和 validation Profile；不得用一个硬编码“45°”同时代表水平朝向、俯角和投影方式。
- Camera Rig 属于表现层，不得修改移动、目标选择、战斗距离、命中、行动顺序或伤害结果。

**相机 current 管理（2026-08-06 补充，对照 Godot 3D 标准）**：每个视口同时只有一个 `current` 相机渲染，场景切换/镜头切换必须显式管理，否则黑屏：

- 场景初始化：目标 Camera3D 显式 `make_current()`（或 `current=true`），不得依赖编辑器默认状态。
- 探索↔战斗切换：旧相机先 `current=false` 再新相机 `make_current()`，或由场景根统一在就绪后指定；禁止两个相机同时 current（Godot 取最后设置的，行为不确定）。
- 表现性短促镜头（技能推近/震动）：临时镜头结束必须显式交回标准 BattleCamera 的 current 状态（对照 ART_GUIDE"结束后回到标准战斗构图"）。
- 多视口（若有 UI 3D 视口/缩略图）：各自视口独立指定 current 相机，不互相影响。

## 七、运行时状态边界

运行时状态包括：

- 当前地图、位置、交互和任务进度。
- 队伍成员、HP/MP、Buff/Debuff、资源、冷却、死亡和复活状态。
- 战斗回合、指令、敌方意图、读条、反应窗口和结算事件。
- 装备、装等、随机属性、套装、饰品和外观收集状态。

第一版装备运行时只要求数值装备状态和独立武器/法器挂点；人物服装使用固定整装模型。不得因为长期字段包含外观收集就提前实现服装槽位、身体显隐、权重转移或模块化换装系统。

运行时状态不能覆盖单体文档的设计设定，也不能让 `planned`、`validation` 或 `debug` 内容自动成为正式玩家数据。

## 八、当前单机与未来联网

当前单机阶段：

- 本地控制器提交整队指令。
- 本地加载角色、技能、敌人和 encounter 数据。
- 优先使用 `--headless` 进行规则、数据和场景启动检查。

未来在线阶段：

- 服务器成为角色、队伍、战斗和世界状态的权威来源。
- 本地输入层替换为网络指令提交层。
- 规则层保持确定性、可回放和可校验。
- 处理断线、重连、超时、重复指令和恶意客户端输入。

当前不为长期联网目标提前加入网络代码。

## 九、测试与验收

每个新模块至少需要：

- 无界面脚本/数据检查。
- 场景启动检查。
- 规则单元或 headless 回归。
- 必要时的 Godot 实机比例、动作、UI 和可读性检查。
- 在任务和 [PROJECT_STATUS.md](../PROJECT_STATUS.md) 中记录结果、已知问题和未完成边界。

## 十、维护规则

- 架构文档只维护模块边界和数据流，不复制角色、专精、地图或副本设定。
- 新系统需要在对应任务中说明修改文件、原因、实现内容、测试方式和验收标准。
- 旧原型可以保留兼容入口，但必须标记为 `legacy`/`debug`，不得成为当前架构的第二套正式规则。
- 发生设计与代码冲突时，先检查内容文档规范、项目状态、专项文档和任务，再决定是否修改实现。

## Asset Processor 资产处理边界

`addons/mmorpg_world_editor/asset_processor/` 是 World Editor 的离线资产处理模块，不属于运行时战斗或地图规则层。数据流固定为：

```text
Assets_RAW/ → Asset Scanner/Analyzer → Optimization Backend → Assets_Game/
                                      ├→ asset_metadata.json
                                      └→ optimization_report.json
```

扫描阶段记录文件体积、vertices、triangles/faces、materials、textures、贴图尺寸、骨骼、动画、尺寸和规格建议。静态单网格 GLB 可使用内置 Python 后端完成降面和嵌入贴图 WebP 重写；复杂网格、骨骼动画、GLTF/FBX 写出和需要 UV 重写的 Atlas 必须通过专用适配器，并保持 `blocked`/`review_required`。

所有新生成 GLB 都要经过 `scripts/tools/asset_processor_batch_runner.gd` 作为生成任务的后处理门禁。该入口把源目录、游戏输出目录和门禁报告作为显式参数，只有处理结果与报告成功写出后，资源任务才可以进入 Godot 运行时导入阶段；不支持的资产必须以 `blocked`/`review_required` 结束，不能直接把原始 GLB 登记为 Game Asset。
