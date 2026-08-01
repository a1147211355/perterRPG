# TASK_055

任务名称：Pixal3D Preview3D 资源引用路径修复

状态：

- [x] 需求确认
- [x] 开发中
- [x] 待审核
- [x] 已完成

创建时间：2026-07-31

---

## 一、任务目标

修复 TASK_053 引入源图片目录版本化输出后，Preview3D 无法显示初始模型、贴图模型、最终游戏模型和碰撞模型的问题。

## 二、背景与原因

资源导出节点需要继续返回真实的绝对文件路径，供 GameReady、导出清单、Blender 和 Godot 使用；但 ComfyUI 内置 Preview3D 的前端不能直接解析 Windows 绝对路径，只能通过 `/view` 资源接口读取 `type/subfolder/filename` 引用。此前两种路径被复用为同一个输出，导致模型已经生成但预览请求落到错误位置。

## 三、修改范围

- 外部 Pixal3D 自定义节点 `nodes.py`。
- 主工作流 `workflow/pixal3d_game_asset_workflow.json`。
- 追加动作工作流 `workflow/pixal3d_character_actions_append_workflow.json`。
- Pixal3D 工作流契约测试。

## 四、实现要求

1. 新增 Preview3D 资源引用转换：输入、输出、临时目录下的 GLB 转为 ComfyUI `api/view` 引用，并正确编码中文和嵌套子目录。
2. 外部路径只复制预览缓存到 ComfyUI 临时目录，不能改变实际交付文件位置。
3. ImageToGeometry、ExportGLB、GameReadyExport、AppendCharacterActions 保留真实路径输出，同时增加独立的预览引用输出。
4. 工作流中的 Preview3D 只连接预览引用；GameReady 和导出清单只连接真实路径。
5. 人物无碰撞输出时，碰撞预览保持为空，不改变原有资源规则。

## 五、验收标准

- 工作流 JSON 可以解析，链接源/目标插槽合法。
- 主流程初始几何、贴图母版、最终 GameReady、碰撞四个 Preview3D 使用独立预览引用。
- 追加动作工作流的预览使用独立预览引用。
- 真实 GLB 路径仍能进入 GameReady 和 ExportPackageIndex。
- `api/view?type=input&subfolder=...&filename=...` 对源图片目录下的 GLB 返回 200。
- 重启 8188 后 `/object_info` 能看到新增预览输出，8189 不发生变化。

## 六、测试记录

已完成：

- `python scripts/tests/pixal3d_workflow_contract_test.py`：通过，`nodes=16 links=26 append_nodes=3`。
- 两个工作流 JSON 解析和 Python 编译：通过。
- 使用 8188 同一套 ComfyUI Python 验证源图片子目录 GLB 能生成 `api/view?type=input&filename=...&subfolder=...` 引用：通过。
- 8188 实际 `/view` 请求：HTTP 200，返回 19,925,392 字节 GLB。
- 8188 `/object_info`：ImageToGeometry、ExportGLB、GameReadyExport、AppendCharacterActions 均显示新增预览输出。
- 8188 已重启并加载新节点；8189 未修改。

完成时间：2026-07-31。
