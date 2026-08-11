# TASK_137：环境资产参考图包（衔接 TASK_095-104 环境路线）

任务编号：`TASK_137`  
任务状态：`in_progress`（2026-08-06 参考图已生成，待转 3D）  
负责人：执行时指定 OpenCode / 开发 AI  
visual_required：`false`（参考图已核验；转 3D 由用户执行）  
指定开发AI：`DeepSeek`（后续处理）/ 用户（转 3D）  
计划执行通道：`asset_production`（参考图归档完成）；GLB 处理待 `main_write`  
前置任务：`TASK_094`（环境路线）；19 张参考图已生成归档  
创建时间：2026-08-06

## 【需求分析】

第一章世界生成器需要环境模型资源。已按 WOW 风格化写实 + 3D 实机渲染模板生成 19 张环境资产参考图（含灾年资产），衔接 TASK_095-104 环境资源路线。用户按参考图转 3D 后进入 Asset Processor 处理。

## 【参考图清单（已生成并归档 `Assets_RAW/Source_Images/env/`）】

| 类别 | 资产 | 文件 | 对应 TASK_095-104 |
|---|---|---|---|
| 建筑 | 民居/茶馆/粮仓/客舍 | `TASK_ENV_{residence,tea_house,grain_warehouse,guesthouse}_a_reference.png` | TASK_101 建筑包 |
| 植被 | 阔叶树/柳树/枯树/竹丛 | `TASK_ENV_{broadleaf_tree,willow_tree,withered_tree,bamboo_cluster}_a_reference.png` | TASK_100 植被包 |
| 水体 | 河段/河湾岸/瀑布边 | `TASK_ENV_{stream_segment,stream_bend_bank,waterfall_edge}_a_reference.png` | TASK_098 河岸瀑布包（水面由 TASK_097 运行时生成） |
| 桥梁 | 石拱桥/木桥 | `TASK_ENV_{stone_bridge,wood_bridge}_a_reference.png` | TASK_099 道路村落结构 |
| 道具 | 灯笼/水井/竹篱/陶罐/手推车/粮筐/栓船桩/市集棚/香炉 | `TASK_ENV_{lantern,well,bamboo_fence,clay_jar,handcart,grain_basket,mooring_post,market_stall,brazier}_a_reference.png` | TASK_102 场景道具包 |
| 灾年 | 枯树加强版/蝗群巢穴/荒原岩石 | `TASK_ENV_{withered_tree_waste,locust_nest,waste_rock}_a_reference.png` | TASK_096 岩壁岩石 + 灾年补充 |

## 【转 3D 待办（用户）】

按参考图生成 GLB 投放 `Assets_RAW/Source_GLB/env/`（命名 `TASK_ENV_<slug>.glb`）：

1. 建筑 4：`TASK_ENV_residence_a.glb` 等（面数档 `5万`）
2. 植被 4：树木按**叶簇块面化**规则转 3D（树冠可建模块面，非逐片树叶；树叶用透明十字片+贴图或叶簇低模）
3. 水体 3：**不建模水面**（Shader 运行时生成）——只转河床/岸线地形结构
4. 桥梁 2、道具 9、灾年 3

## 【GLB 到位后的处理（main_write）】

- 登记合同（`data/asset_pipeline/contracts/TASK_ENV/`）→ Asset Processor（LOD/碰撞/metadata）→ 固定斜俯视证据 → 用户验收
- 碰撞按 ART_RESOURCE_HANDOFF「碰撞形状策略」（建筑凸包/树干专用/水 Area）
- 树木/水体按结构化流程（对照 TASK_082）

## 【允许修改】

- `Assets_RAW/Source_Images/env/`（参考图已归档，只读）
- 本 TASK 文档与 `PROJECT_STATUS.md`

## 【禁止】

- 修改参考图内容（已核验归档）
- 在用户转 3D 前登记正式合同或启动 Asset Processor

## 【验收】

- 用户转 3D 完成并投放后：19 个 GLB 哈希登记 → Asset Processor 处理 → 固定斜俯视验收 → 按 TASK_095-104 顺序进入对应包登记。

## 开发 AI 回应

（参考图已生成并核验，2026-08-06；转 3D 由用户执行。）

## Codex 审核反馈

（交付后由 Codex 追加，不得覆盖历史轮次。）

## 完成记录

（GLB 处理完成后填写。）

## 扩展批次登记（2026-08-06，生图不限量后批量补充）

### 第一批：三河集剧情地标（5，TASK_135 地标缺项）

- 医棚 `TASK_ENV_medical_tent_reference.png`、使者驻点×3（曹/刘/孙 `TASK_ENV_envoy_{cao,liu,sun}_reference.png`）、渡口码头 `TASK_ENV_ferry_dock_reference.png`
- 补全 TASK_135 设计 8 地标中的缺项（医棚/使者驻点/渡口），灰盒地标可配美术资产

### 第二批：地形/道路模块（6，MAP_ASSET_PIPELINE 地形变体）

- 草地/泥地/石板地/道路直段/广场纹样/夯土围墙（`TASK_ENV_{grass,mud,stone_paving,road,plaza,wall}_reference.png`）
- 对应 TASK_095 Terrain 基础 + TASK_099 道路村落结构

### 第三批：三河集场景道具（8）

- 告示牌/木箱/长凳/货架/晾衣杆/柴堆/水缸/石磨（`TASK_ENV_{signboard,wooden_crate,bench,shelf,clothes_line,firewood,water_vat,millstone}_reference.png`）

### 第四批：灾年荒原补充（5）

- 干裂地面/荒原灌木/骨堆/破损祭坛石/荒原枯草（`TASK_ENV_{cracked_ground,waste_shrub,bone_pile,broken_altar,waste_grass}_reference.png`）

### 当前总计

- env 目录 43 张（原 19 + 新增 24），全部核验通过（3D 渲染感/可建模/无文字）
- 待用户转 3D：人物 18 + 怪物 2 + 环境 43 = 63 个 GLB

### 第五批：河洛疫线环境（5，2026-08-06）

- 残破农田/疫雾村屋/军寨木栅/粮袋堆/疫线简易医棚（`TASK_ENV_{waste_field,sick_village_house,palisade,sack_pile,front_medical_tent}_reference.png`）
- 对应河洛疫线地图（土黄/灰绿/残破农田/军寨视觉基调）；env 目录现 48 张


## 最终参考图清单（2026-08-06 用户清理后定稿）

### env 目录 48 张（命名规范统一，无冗余冲突）

| 类别 | 资产 |
|---|---|
| 建筑（4） | residence / tea_house / grain_warehouse / guesthouse |
| 地形块（8） | road / grass / mud / stone_paving / plaza / wall / bank / bed（单块可拼接） |
| 水体结构（2） | waterfall_rock / （河段已删，水面由 Shader 生成） |
| 植被（7） | broadleaf_tree(natural 叶簇版) / willow_tree / bamboo / withered_tree / withered_waste / shrub / waste_grass(low) |
| 桥梁（2） | stone_bridge / wood_bridge |
| 道具（12） | grain_basket / mooring_post / brazier / signboard / wooden_crate / bench / shelf / clothes_line / firewood / water_vat / millstone / lantern / well / bamboo_fence / clay_jar / handcart / market_stall（部分在清理中保留） |
| 地标（5） | medical_tent / envoy_cao / envoy_liu / envoy_sun / ferry_dock |
| 灾年/疫线（8） | cracked_ground / waste_field / locust_nest / waste_rock / bone_pile / broken_altar / sick_village_house / palisade / sack_pile / front_medical_tent |

### 人物类根目录 35 张

TASK_107（玩家+护甲部件）、TASK_108（盾）、TASK_109（符箓册）、TASK_111（6 专精）、TASK_113（3 主公）、TASK_114（3 支援 NPC）、TASK_115（黄巾步卒）、TASK_116（3 变体）、TASK_117/118/119（3 Boss）、TASK_121/122（2 怪物）、TASK_123/124/125（3 种族）

### 清理记录

- 已删：v1 `_block` 冗余 11 张、`task_env_` 前缀重复 18 张（重命名规范）、整片地形/高细节植被旧版
- 保留用户清理后的最终版（植被 low/natural 版为用户确认）
- 总计：83 张参考图就绪待转 3D（环境 48 + 人物 35）

### 转 3D 规则提醒

- 地形/道路/河岸：单块土块模块，转 3D 后由模块拼接（对照 TASK_095/099）
- 树木：叶簇块面化（独立叶簇块非整团非逐片叶），转 3D 后树叶用十字片+贴图或叶簇低模
- 水面：不建模（Shader 运行时生成），河岸/河床只做地形块
- 人物：标准 T-Pose 掌心朝下，绑定骨骼+动作
