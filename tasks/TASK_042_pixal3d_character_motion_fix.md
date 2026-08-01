# TASK_042：Pixal3D 角色动作系统修复

状态：已完成实现与后台验证 / Godot 前台动作观感和手动刷权重待用户确认

日期：2026-07-30～2026-07-31

## 目标

修复 Pixal3D 角色交付中的动作质量问题，使验证动作具备更完整的全身协调、合理的动作循环、可用的运行时名称和可诊断的绑定状态。

## 背景

最新角色输出虽然包含 10 个动作，但 Manifest 标记为 `procedural_validation` 和 `motion_ready=false`。当前动作由少量固定姿势直接插值生成：Walk/Run 缺少脚底接地和腿部协调，Attack 只有右臂/前臂/脊椎变化；绑定覆盖率不能证明服装和武器变形正确；导出名称 `ACT_*` 也没有与 Godot 的 `idle/walk/run` 运行时名称统一。用户补充要求允许手动绑定骨骼，因此本任务同时增加自动/手动绑定模式。

## 修改范围

- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/blender/game_asset_package.py`
  - 将程序化验证动作升级为多关键姿势的全身动作：待机、走路、跑步、攻击、防御、施法、受击、死亡、逃跑、跳跃。
  - 增加腿部/脚部、骨盆、脊椎、手臂、头部的协调变化，处理动作循环和关键帧平滑。
  - 保留 `ACT_*` 兼容动作，同时生成 `idle`、`walk`、`run`、`attack` 等 Godot 运行时别名。
  - 增加动作实际变化骨骼、脚底/根骨诊断和动作质量标记。
  - 改善部分权重兜底的判断，区分“有权重”和“有正确变形”。
- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/nodes.py`
  - 在 GameReady 输出中显示动作质量和运行时别名诊断。
- `workflow/PIXAL3D_GAME_ASSET_WORKFLOW.md`
  - 同步动作验证门槛和名称映射说明。
- `scripts/tests/pixal3d_workflow_contract_test.py`
  - 增加动作修复代码契约检查。
- `scripts/tests/pixal3d_character_glb_headless_test.gd`
  - 直接从 Godot 读取外部 GLB，检查运行时动作别名和动画轨道。
- `scripts/tests/pixal3d_action_visual_qa.py`
  - 从 Blender 工程渲染走路、跑步和攻击关键姿势，供动作画面抽查。
- `PROJECT_STATUS.md`、`.learnings/LEARNINGS.md`、`.learnings/ERRORS.md`
  - 记录用户纠偏、Blender 5.2 外推枚举兼容问题和最终验证结果。

## 技术要求

1. Walk/Run 必须保持原地循环，不重复推动角色根节点；根骨只负责合理的上下起伏或重心变化。
2. Walk/Run 至少包含接触、下压、经过、抬腿四类姿势，并让左右腿、膝盖、脚掌和手臂产生协调变化。
3. Attack 必须包含准备、蓄力、命中、回收四个阶段，并带有骨盆、脊椎、肩臂和手部联动。
4. 所有导出动作继续保留 `ACT_*`，并提供 Godot 使用的 lowercase alias。
5. 不能把“100% 顶点有权重”直接当作动作通过；Manifest 必须保留绑定回退信息和动作诊断。
6. 手动绑定模式必须保留标准骨架、动作和 Blender 工程，不伪造 `motion_ready=true`。

## 测试与验收

- Blender 无界面读取最新 `.blend`，检查每个动作的帧范围、实际变化骨骼和根骨位移。
- 使用修复后的交付脚本重新打包最新角色 GLB，检查新 Manifest 和动作列表：已通过；动作诊断为 true，Walk/Run 各驱动 21 个骨骼，Attack 驱动 13 个骨骼。
- 检查导出 GLB 可被 Blender 重新导入，并能找到 `idle`、`walk`、`run`：已通过。
- Godot 4.7.1 无界面读取自动绑定和手动绑定 GLB：均通过，10 个运行时动作均存在且包含动画轨道。
- Blender 画面抽查：走路/跑步存在左右腿与重心差异；攻击已收敛侧倾并保留准备、命中、回收三段。剑体属于模型网格附件，自动权重仍需用户确认，手动模式可在 Blender 中修正。
- 手动绑定模式重新打包：已通过，输出 `*_manual_bind.glb`、`*_project.blend`，`manual_binding_required=true` 且不执行自动绑定步骤。
- 前台验收待用户确认：待机、走路循环、跑步循环、攻击命中、受击、死亡、脚底接地、服装/武器变形和动作切换。

## 风险

- 没有真实动捕或标准人形动作源时，程序化动作只能达到验证级，不能替代最终动捕重定向。
- 复杂披风、长裙、武器和非标准身体仍可能需要手工权重或 Blender 动作修正。
- 新增运行时别名会增加 GLB 中的动作数量，但保持旧 `ACT_*` 兼容，便于 Preview3D 和现有资源继续使用。
