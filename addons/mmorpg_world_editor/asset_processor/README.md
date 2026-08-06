# MMORPG Asset Processor

`Asset Processor` 是 World Editor 的原始 3D 资产处理边界。它把只读的
`res://Assets_RAW/` 转换为可审计的 `res://Assets_Game/`，不会覆盖源文件。

## 模块

- `asset_scanner.gd`：扫描模型、纹理并生成统一记录。
- `asset_model_analyzer.gd`：按 building/character/NPC/tree/prop 预算给出面数、尺寸和处理建议。
- `asset_external_inspector.gd`：调用 `scripts/tools/asset_model_inspector.py` 读取大体积 GLB 容器，避免先让 Godot 解码 4K/8K 原图。
- `asset_texture_processor.gd`：处理 PNG/JPG/TGA/WebP，并按类别输出 WebP；Atlas 当前只生成需要 UV 重写的计划。
- `asset_backend_adapter.gd`：调用 `scripts/tools/asset_processor_backend.py` 处理静态单网格 GLB。
- `asset_collision_generator.gd`：生成碰撞资源和包装场景；无法及时取得 Godot 网格时使用有明确标记的尺寸兜底。
- `asset_processor_pipeline.gd`：串联分析、优化、LOD、碰撞、metadata、报告和批处理。
- `asset_processor_dock.gd`：Godot Editor Dock 操作入口。

## 输出约定

每个资产输出目录包含：

- `*_game.glb`、`*_lod1.glb`、`*_lod2.glb`
- `*_collision.tres` 和 `*_game.tscn`
- `asset_metadata.json`
- `optimization_report.json`

默认输出状态是 `validation`。经过 Godot 导入、固定 45 度镜头、接地、材质、碰撞和性能检查后，才允许登记为正式运行时资源。

## GLB 生成后强制门禁

任何 AI、Blender、Python 或其他工具新生成的 GLB，都必须先落到源资源目录，再运行一次通用后处理入口；“只生成 GLB”不算资源任务完成。源目录和输出目录必须分离，源 GLB 不得被覆盖。

```text
生成/导出 GLB
→ res://Assets_RAW/<batch>/（只读源）
→ asset_processor_batch_runner.gd
→ res://Assets_Game/<batch>/（Game Asset）
→ Godot 导入与视觉/性能验收
```

批处理入口：

```text
Godot --headless --path . --script res://scripts/tools/asset_processor_batch_runner.gd -- --source=res://Assets_RAW/Village --output=res://Assets_Game/Village --report=res://data/world_editor/asset_processor/village_gate.json
```

门禁报告必须记录源/目标文件大小、三角形、顶点、材质、贴图尺寸、模型尺寸、缩放建议、LOD、碰撞和源文件未修改状态。后端不支持的骨骼动画、多网格、多 primitive、GLTF/FBX 写出或 Atlas UV 重写必须输出 `blocked`/`review_required`，不得绕过门禁直接进入运行时目录。

## 当前边界

内置后端优先保证静态单网格 GLB 的安全处理：降面、嵌入 PNG/JPG 转 WebP、LOD 和报告。带骨骼/动画、多网格、多 primitive 的 GLB，以及 GLTF/FBX 的写出，需要 Blender、glTF 专用工具或未来适配器；系统会返回 `blocked`/`review_required`，不会伪造成功输出。
## TASK_106 character profile

`character_humanoid` is a deliberate rig-safe exception to the static mesh writer. It preserves the complete glTF document (skins, joint/weight accessors, nodes and animation channels) while resizing embedded PBR images. It does not invent topology LOD: when the source is skinned/animated, each requested LOD is emitted with preserved source geometry and a `SKINNED_LOD_GEOMETRY_PRESERVED` `review_required` warning until an approved rig-safe decimator is available.
