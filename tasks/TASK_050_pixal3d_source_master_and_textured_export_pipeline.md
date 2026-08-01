# TASK_050 Pixal3D 源模型与贴图母版分层导出

任务编号：

TASK_050

任务名称：

Pixal3D 高质量源模型、贴图母版与最终 GLB 分层导出

状态：

[ ] 未开始

[ ] 开发中

[ ] 待审核

[x] 已完成

负责人：

AI 游戏工作室技术负责人 / 程序开发工程师 / 技术美术 / QA

创建时间：

2026-07-31

---

## 一、任务目标

### 背景

当前 Pixal3D 主链路会先输出贴图 GLB，再由 Blender GameReady 导出最终 GLB；虽然已有 `project.blend`，但输出目录没有明确区分“源模型/贴图母版”和“最终游戏转换文件”，贴图也没有从 GLB 中单独保存出来，不利于后续重新绑定、重新减面、重新导出或替换材质。

### 用户需求

采用明确的资产生产层级：

1. 保留未经过 GameReady 变换的高质量源模型母版。
2. 保留可编辑的贴图母版 Blender 工程和外部贴图文件。
3. 最后从贴图母版导出游戏用 `game_ready.glb`。
4. manifest 和完整导出索引必须列出这些文件，不能只返回一个 GLB 链接。

---

## 二、修改范围

- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/blender/game_asset_package.py`
- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/nodes.py`
- `workflow/PIXAL3D_GAME_ASSET_WORKFLOW.md`
- `scripts/tests/pixal3d_workflow_contract_test.py`
- `PROJECT_STATUS.md`

不改变：

- Pixal3D 几何/贴图推理参数和质量档位。
- 8189 SPAR3D 服务。
- 人物不生成碰撞体的规则。
- 最终游戏 GLB 的现有接口和 Preview3D 连接。

---

## 三、实现方案

GameReady 导出目录统一生成：

```text
<asset>_geometry_master.blend
<asset>_textured_master.blend
<asset>_textured_master.glb
textures/
    <material_texture>.png
<asset>_game_ready.glb
<asset>_collision.glb          # 静态资产
<asset>_manifest.json
<asset>_mesh_report.json
<asset>_export_index.json
```

其中 `textured_master.glb` 是进入 Blender 前保存的未经过 GameReady 归一化、减面、骨骼和碰撞处理的贴图模型；`geometry_master.blend` 保存进入 GameReady 前的源几何工程；`textured_master.blend` 保存带材质和贴图引用的可编辑工程；`game_ready.glb` 是最后交给 Godot 的转换结果。

贴图从 Blender 导入的 GLB 材质图像中导出为 PNG，并在 manifest 的 `source_master` 字段中记录路径、数量和来源。若输入 GLB 没有可提取图像，仍保留母版工程并记录空贴图列表，不阻断最终导出。

---

## 四、验收标准

- [x] GameReady 输出目录包含 geometry master、textured master、外部 textures 目录和最终 GLB。
- [x] source master 在归一化、减面、绑定、动作和碰撞处理前保存。
- [x] 贴图文件可以从 GLB 材质中导出为 PNG，并在 manifest/index 中列出。
- [x] 最终 GLB、碰撞 GLB、Blender 工程和 manifest 的原有输出接口保持兼容。
- [x] 人物静态未绑定模式仍不生成动作和碰撞体。
- [x] 建筑、场景、地形和道具仍生成默认碰撞体。
- [x] Python 编译、工作流契约、Blender 实际打包回归通过。
- [x] `PROJECT_STATUS.md`、工作流文档和任务状态同步完成。

---

## 五、风险

- 复制源 GLB 和保存两份 Blender 母版会增加磁盘占用，但可以避免最终 GLB 处理破坏源资产。
- 某些 GLB 可能使用外部 URI 或不含可读图像，贴图提取必须允许部分失败并记录诊断。
- 源母版保留的是当前 Pixal3D 贴图导出阶段的最高可用模型，不等同于多视图重建或 DCC 手工高模；后续仍可继续接入更高质量源格式。

---

## 六、验证记录

- Python 编译检查：`PY_COMPILE_PASS`。
- 工作流契约检查：`PIXAL3D_WORKFLOW_CONTRACT_TEST_PASS nodes=16 links=22 append_nodes=3`。
- Blender 5.2 实际打包回归：通过。输入为既有 3K 贴图 GLB，输出目录为：
  `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Shared/output/pixal3d/game_assets/task050_source_master_validation`
- 验证结果包含：`*_geometry_master.blend`、`*_textured_master.blend`、`*_textured_master.glb`、2 张外部 PNG 贴图、`*_game_ready.glb`、manifest、网格报告和导出索引。
- 导出索引 API 回归：成功，prompt id 为 `02bbf6de-542d-44ed-9088-a739b5442ad8`；索引已记录 `source_master` 和 `texture_count=2`。
- 角色静态模式保持原有规则：`static_unbound=true`、不生成碰撞体、动作列表为空。
- ComfyUI 8188 已重新加载新节点代码并通过接口检查；8189 SPAR3D 未修改。
