# Pixal3D 游戏模型生成工作流交接说明

> 这是 `peter-rpg` 项目的游戏模型生产工作流合同。任何后续 AI 在修改、重建或扩展 Pixal3D 工作流前，必须先阅读本文件，并保持下面的输入、输出和兼容约定。

更新时间：2026-07-31  
项目：Godot 4.7.1、Forward Plus、WOW 风格东方 3D 五人组队回合制 RPG  
工作流目标：单张参考图生成游戏模型、可选自动贴图、游戏化导出、静态碰撞生成、人物动作工程化管理。

## 一、当前文件

本目录必须保持以下文件：

| 文件 | 用途 |
|---|---|
| `pixal3d_game_asset_workflow.json` | 主工作流。默认生成一个完整游戏资产包：封闭主模型、贴图、GameReady GLB、动作、碰撞、工程、manifest 和完整导出清单；也可以手动切换为模型后停止。 |
| `pixal3d_character_actions_append_workflow.json` | 人物动作追加工作流。向已有角色工程加入新动作，不重新生成模型。 |
| `PIXAL3D_GAME_ASSET_WORKFLOW.md` | 本交接说明，供后续 AI、技术美术和程序读取。 |

旧的双模型/双贴图候选流程不属于当前正式工作流，不得重新接回主流程。

## 二、主工作流结构

```text
LoadImage
    ├─> RemoveBackground ─┐
    └─────────────────────┤
GamePreset ───────────────┤
                         v
                   GameInput
                         │
Pixal3DModelLoader ─> ImageToGeometry ─> Preview3D（原始几何诊断）
                              │
                              v
                    TextureFromGeometry
                              │
                              v
                         ExportGLB
                         ├─> Preview3D（封闭主模型预览）
                         └─> GameReadyExport
                               ├─> Preview3D（最终 GameReady GLB，含动作，可右键导出）
                               ├─> Preview3D（静态碰撞，可选）
                               └─> ExportPackageIndex（完整文件清单）
```

### 2.1 主流程节点职责

- `Pixal3DGamePreset`：统一控制类别、输入图模式、显存/质量档位和是否自动贴图。
- `Pixal3DGameInput`：人物/道具默认使用前景抠图；建筑、场景和地形可以保留整张图。
- `Pixal3DImageToGeometry`：只生成一个原始形体结果。`candidate_label` 固定为“单模型”，不能恢复 A/B 候选逻辑；截图中显示的布尔值属于 `force_offload`，主工作流默认关闭。该节点输出的 GLB 文件名带有 `raw_geometry`，只用于观察模型问题，不作为最终游戏模型。
- `Pixal3DTextureFromGeometry`：根据 `process_mode` 决定贴图；主工作流默认自动贴图，模型后停止仍作为显式预览模式保留。
- `Pixal3DExportGLB`：把贴图模型导出为封闭实体的 `textured_master.glb`，并按照类别使用贴图尺寸预算；此文件是进入 Blender 前的贴图源母版，不是最后交给 Godot 的游戏 GLB。
- `Pixal3DGameReadyExport`：先保存 geometry master、textured master 和外部贴图，再从贴图母版执行尺寸统一、减面、平滑、角色绑定、动作生成和碰撞输出，最后生成 `game_ready.glb`。
- `Pixal3DManualBindingFinalize`：读取用户在 Blender/Mixamo 中保存的绑定工程，验证实际引用的骨架、Armature Modifier 和顶点权重覆盖，成功后只导出最终手动绑定 GLB、Manifest、绑定报告和最终工程；不会重新生成模型或贴图。
- `Pixal3DExportPackageIndex`：读取 GameReadyExport 的输出和 manifest，生成包含最终 GLB、源母版、贴图、碰撞和动作信息的完整文件清单及 `_export_index.json`，避免只依赖一个散落的路径链接。
- `Pixal3DAppendCharacterActions`：读取已有 `.blend` 工程并追加同骨骼动作。

## 三、用户可选参数

### 3.1 资产类别

| 选择 | 默认处理方式 | 平衡档目标面数 |
|---|---|---:|
| `场景/模块` | 保留整体画面，适合模块化场景块 | 60,000 |
| `建筑/硬表面` | 保留整体画面，生成静态碰撞 | 50,000 |
| `地形/岩石` | 使用手动相机参数，生成静态碰撞 | 40,000 |
| `人物/角色` | 自动抠图，创建稳定人形骨骼与动作 | 30,000（质量档 60,000） |
| `道具/武器` | 自动抠图，生成静态碰撞 | 24,000 |

### 3.2 3060 12GB 质量档位

质量档位是递进测试链，不要一开始直接使用最高档。每个档位会同时覆盖形体采样、贴图采样、token 上限、导出面数和贴图尺寸；`GameReadyExport` 与 `ExportPackageIndex` 会回显并记录最终解析值。

| 档位 | 形体 | 贴图 | token | 最终交付面数 | 预览面数 | 贴图尺寸 | 用途 |
|---|---:|---:|---:|---:|---:|---:|---|
| `快速预览（省显存）` | 1024 / 8 步 | 12 步 | 24,576 | 30,000 | 45,000 | 1024 | 只确认轮廓和构图 |
| `3060 12GB 平衡` | 1024 / 12 步 | 14 步 | 49,152 | 按资产类别 | 同最终 | 2048 | 日常基线 |
| `质量测试 1（1536/2K）` | 1536 / 12 步 | 14 步 | 49,152 | 45,000 | 70,000 | 2048 | 第一档升级，建议先测 |
| `质量测试 2（1536/3K）` | 1536 / 14 步 | 16 步 | 65,536 | 60,000 | 90,000 | 3072 | 检查几何和贴图细节提升 |
| `质量优先（较慢）` | 1536 / 16 步 | 18 步 | 65,536 | 60,000 | 100,000 | 4096 | 高质量基线 |
| `极限测试（1536/4K+）` | 1536 / 20 步 | 24 步 | 81,920 | 90,000 | 150,000 | 4096 | 高细节预览，可能更慢 |
| `极限测试 A（保细节）` | 1536 / 20 步 | 24 步 | 81,920 | 120,000 | 4096 | 开启低强度封闭修复，并尽量保留原始细节 |
| `极限测试 B（贴图增强）` | 1536 / 20 步 | 32 步 | 81,920 | 120,000 | 4096 | 在 A 基础上提高贴图引导到 1.5，同时保持封闭修复 |
| `极限测试 C（综合增强）` | 1536 / 24 步 | 36 步 | 81,920 | 120,000 | 4096 | 在 B 基础上提高贴图引导到 2.0，同时保持封闭修复，最慢 |

每次升档只改 `Pixal3DGamePreset` 的档位，其他节点不要手动填写同名参数。生成后查看 GameReadyExport 或 `_export_index.json` 中的 `profile_parameters`；如果仍显示旧值，说明 ComfyUI 后端或工作流没有重新加载。

说明：Pixal3D 的单图高分辨率级联原生上限是 1536，输入图也会在模型内部压到 1024 级别；4096 是导出烘焙贴图尺寸，不等于模型重建分辨率。A/B/C 主要分别验证网格细节保留、贴图采样增强和综合增强，最终交付仍强制走封闭体积修复；原始高面数网格只作为诊断备份，不能替代多视图输入或更高分辨率模型。

当前 Windows 环境没有可用的 CUDA NATTEN/libnatten，NAF 高分辨率特征会使用 `edge_interpolate_lr` 兜底：先把 DINO 空间特征插值到高分辨率，再用输入图像的边缘对原生 DINO 局部残差做保守门控，最后按相机投影采样。它比逐点重复低分辨率特征更能保留空间连续性和轮廓/服装边界，但仍不等同于官方训练好的 NAF；日志会明确记录 fallback 类型。

主工作流的模型加载器固定为 `native_low_vram`，适配 RTX 3060 12GB。除非重新做显存回归测试，不要默认切换到 `hybrid_low_vram` 或 `full_gpu`。预览面数现在和最终交付面数分离：预览用于检查形体细节，最终面数仍由 GameReady 资产预算控制。

Windows/PyTorch 2.11 的低显存贴图稳定性：`native_low_vram` 下，贴图条件模型会在贴图采样期间保持驻留，待贴图结果构建完成后再统一释放。这避免在显存压力最高的采样阶段执行 GPU→CPU 的原生迁移；代价是贴图阶段会暂时多占用一份条件模型显存。若出现 CUDA OOM，应降低质量档位或改用更低显存模式，不要恢复贴图阶段的中途 `.cpu()` 卸载。

### 3.3 模型封闭质量

当前流程明确区分三类模型/资产层：

- `raw_geometry`：ImageToGeometry 阶段的原始几何，可能有开放边界、破面或稀疏表面，仅用于检查单图重建是否失败。现在诊断 GLB 会在独立预览副本上先按预览预算简化，再执行重复面/非流形边清理和自适应小孔封口，并使用显式平滑法线和双面材质改善可读性；报告会记录 `preview_repair`、`preview_repair_topology` 和 `smooth_double_sided_closed_surface_diagnostic`（清理成功）或 `smooth_double_sided_diagnostic`（安全回退）。这只改善预览显示，不会改变 shape latent 或最终贴图母版。
- `solid master`：ExportGLB 阶段使用体积 remesh、孔洞修复和面方向统一后的贴图源母版；它会先保存为 `*_textured_master.glb`、`*_geometry_master.blend`、`*_textured_master.blend` 和 `textures/`，再交给 GameReady 转换。
- `game ready`：从贴图母版导出的游戏 GLB、静态碰撞和动作交付文件；它可以被重新生成，不覆盖源母版。

角色、建筑、道具和岩石类资产的最终导出会自动启用封闭修复，即使选择极限质量档也不会把开放网格直接交给游戏。`remesh_band` 控制修复范围，`remesh_project` 控制保留原始细节的程度。生成后优先查看“封闭主模型预览”和 `*_mesh_report.json`，不要根据黑底的原始几何诊断图判断最终模型质量。报告中的顶层 `boundary_edges`、`nonmanifold_edges` 和 `watertight` 以 UV 展开前的索引化 CuMesh 源拓扑为质量门槛；`exported_uv_topology`/`render_topology` 只用于定位 UV seam、材质图表和导出渲染问题。

### 3.4 贴图开关

`process_mode` 只有两个合法值；主工作流默认选择“模型后自动贴图”：

- `模型后停止（只生成模型）`：形体生成后停止贴图，使用上方形体 `Preview3D` 检查比例、轮廓和大结构；只有在需要分阶段验收时手动选择。
- `模型后自动贴图`：形体完成后自动运行贴图、GLB 导出和游戏交付节点，并生成完整文件清单。

当前主流程只运行一次几何和贴图推理，但会在导出阶段保存源母版副本；不要为了保存源文件重新复制几何或贴图推理分支。

#### 3.4.1 材质清晰贴图风格

`texture_style` 位于 `Pixal3DGamePreset`，会沿 preset 同时传递到贴图母版导出、GameReady 和完整导出清单：

- `原始细节`：保持旧的 UV 烘焙结果，不执行贴图净化，适合保留局部细节的对照实验。
- `材质清晰（低噪声）`：默认档。对基础色执行边缘保留平滑和轻度色阶收敛，对金属度/粗糙度执行更弱的稳定化；大块材质和明显边界保留，布料内部的随机色斑减少。
- `材质清晰（强约束）`：更强的同材质区域收敛，适合比较远景和固定 45° 镜头下的可读性；可能牺牲一部分刺绣、细小划痕和局部纹理。

该处理发生在 CUDA 贴图推理完成后的 CPU 导出阶段，不增加 Pixal3D 推理显存，也不改变模型面数、骨骼、动作和碰撞。`*_mesh_report.json`、manifest 和 `_export_index.json` 会记录 `texture_style`、`texture_style_id`、`texture_smoothing_strength` 和 `texture_color_compression`，用于确认选项确实联动到最终 GLB。

### 3.5 源模型、贴图母版与最终 GLB

主流程的文件关系如下：

```text
Pixal3D 贴图结果
        ↓
<asset>_textured_master.glb       未经过 GameReady 处理的贴图源
<asset>_geometry_master.blend     未经过归一化/减面/绑定的几何工程
<asset>_textured_master.blend     可编辑材质与贴图工程
textures/*.png                    从材质图像中导出的外部贴图
        ↓
<asset>_game_ready.glb            最终 Godot/通用 GLB
```

GameReady 的归一化、减面、骨骼、动作和碰撞只作用于最终转换副本；后续重新绑定、重做动作、调整贴图或重新导出时，应优先打开 `*_textured_master.blend`，不要直接修改 `*_game_ready.glb`。

### 3.6 人物风格、绑定、动作、性别和体型

`Pixal3DGamePreset` 在生成前提供人物版本选择，`Pixal3DGameReadyExport` 继承该选择并写入交付 manifest。可选项包括：

- 性别：`中性`、`男性`、`女性`
- 体型：`标准`、`纤细`、`强壮`
- 角色配置：`东方WOW（非Q版）`、`东方Q版（绑定优化）`
- 绑定方式：`不绑定骨骼（仅 GLB）`、`自动绑定（逐网格）`、`手动绑定（只生成 Blender 工程）`
- 动作包：`不生成动作`、`基础动作`、`移动动作`、`战斗动作`、`完整动作包`、`自定义`

主工作流提供两个明确的人物外观/绑定配置版本，默认选择 `东方WOW（非Q版）`；用户在队列生成前可切换为 `东方Q版（绑定优化）`。两种风格都经过封闭主模型修复。`自动绑定（逐网格）`、动作包和 `不绑定骨骼（仅 GLB）` 仍是独立选项；本轮模型验收只检查封闭主模型、贴图、源工程和 GLB，骨骼绑定与动作观感暂不作为模型质量结论。人物仍不生成静态碰撞体。需要注意：Pixal3D 的可见外观仍由输入参考图决定，风格下拉框负责选择对应的角色比例/骨架/动作元数据；要生成真正非 Q 或 Q 的形体，应分别使用匹配的参考图。

`东方WOW（非Q版）` 使用标准人物比例、标准骨架和标准动作幅度，符合当前项目的正式美术基线；`东方Q版（绑定优化）` 针对约 3～4 头身、正面 A-Pose、头部较大且四肢较短的参考图，使用 Q 版骨架比例、空间权重区域和动作幅度收敛。两者共享同一套模型封闭、贴图和导出文件合同。

`东方Q版（绑定优化）` 针对约 3～4 头身、正面 A-Pose、头部较大且四肢较短的参考图：骨架会扩大头部骨骼覆盖范围、压缩躯干和手臂比例，空间权重会使用 Q 版身体区域，程序动作幅度会自动收敛，降低袖子、肩甲、手臂和髋部穿插。它不是拓扑修复或最终动作验收的替代品，头发、肩甲、腰包和武器仍应在 Blender 中抽查。

显式选择完整动作包时包括：

```text
待机、走路、跑步、攻击、防御、施法、受伤、死亡、逃跑、跳跃
```

动作使用稳定骨骼标识：`PIXAL3D_HUMANOID_V1`。交付脚本现在按单个网格对象尝试自动权重/包络权重，只有失败对象才使用带身体区域和左右侧约束的空间权重兜底，并在 manifest 的 `bind_mode`、`motion_source`、`motion_ready` 和 `action_diagnostics` 中保留诊断结果。动作来源标记为 `procedural_validation_v2`：走路/跑步包含接触、承重、通过、抬脚和脚掌回收姿势，攻击包含准备、蓄力、命中、跟随和回收姿势；移动动作保持原地循环，避免与 Godot 的角色位移重复。交付同时保留 `ACT_*` 原名，并生成 `idle/walk/run/attack/...` 运行时别名，以匹配 Godot 播放代码。它仍不是动捕或完整的肌肉/布料/武器专用重定向系统，复杂披风、长裙、翅膀和多层盔甲仍需在 Blender 工程中检查。

绑定方式有三个选项：

- `不绑定骨骼（仅 GLB）`：人物默认模式，只导出未绑定的 `<项目名>_game_ready.glb`，manifest 标记 `static_unbound` 和 `manual_binding_required`，不生成骨骼、动作或人物碰撞体。

- `自动绑定（逐网格）`：自动权重、包络权重和受身体区域约束的兜底权重按网格分别尝试；只有通过完整覆盖和动作诊断才会将 `motion_ready` 标为 true。
- `手动绑定（只生成 Blender 工程）`：不写入自动权重，保留标准骨架、动作和原始网格到 `<项目名>_project.blend`，交付 GLB 会命名为 `<项目名>_manual_bind.glb` 并明确标记 `manual_binding_required`。它是绑定前的检查副本，不是最终游戏角色。

手动绑定现在分为两个可恢复阶段：

1. 打开 `*_project.blend`，使用 Mixamo 插件完成骨骼、父子关系和权重绘制；建议另存为同目录的 `*_manual_bound.blend`，不要覆盖原始工程。
2. 打开 `workflow/pixal3d_manual_binding_finalize_workflow.json`，把 `*_manual_bound.blend` 填入“手动绑定后最终导出”的 `bound_project_file`；如果原始 manifest 不在同一目录，再填入 `source_manifest`。
3. 执行后，节点会选择实际被网格 Armature Modifier 引用的骨架，检查每个可变形网格的权重覆盖率。未通过时不会生成最终 GLB，并输出 `*_manual_binding_report.json` 指出具体网格。
4. 通过后生成 `*_manual_final.glb`、`*_manual_final_manifest.json`、`*_manual_final_project.blend` 和绑定报告；右侧 Preview3D 可直接右键导出，完整清单节点会生成 `_export_index.json`。

最终化节点不会自动伪造动作；已保存工程中的动作会原样导出，但 Manifest 会标记动作仍需在 Blender/Godot 前台验收。人物不生成静态碰撞体。

## 四、游戏交付输出合同

主工作流优先使用源图片目录归档。`Pixal3DGameInput` 的 `source_directory` 默认是：

```text
E:\godot\assets\pngs
```

当 LoadImage 只提供 ComfyUI 上传副本的文件名时，节点会先在 `source_directory` 中按原文件名查找，再回退到环境变量 `PIXAL3D_SOURCE_IMAGE_DIRS` 指定的目录，最后才使用 ComfyUI input 副本。Windows 环境变量使用分号分隔多个目录。

例如源图 `E:\godot\assets\pngs\人物1.png` 的输出为：

```text
E:\godot\assets\pngs\人物1\
E:\godot\assets\pngs\人物1_v2\
E:\godot\assets\pngs\人物1_v3\
```

每个版本目录内包含 raw geometry、贴图母版、最终 GameReady GLB、碰撞（非人物）、Blender 工程、外部贴图、manifest、mesh report 和 export index。只有在源目录不可用时，才回退到：

```text
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output\pixal3d\game_assets\<项目名>\
```

主工作流的 `project_name` 默认留空；GameReadyExport 会从导出 GLB 文件名派生唯一项目目录。需要长期维护的资产可以手动填写稳定名称，但不会覆盖源图片目录的版本分配。

### 4.1 人物输出

```text
<项目名>_game_ready.glb                 # 默认东方 WOW 非Q版配置；是否绑定/生成动作由选项决定
<项目名>_manual_bind.glb                # 手动绑定模式
<项目名>_project.blend
<项目名>_manifest.json
<项目名>_mesh_report.json
<项目名>_export_index.json

# 完成人工绑定后由最终化工作流新增
<项目名>_manual_final.glb
<项目名>_manual_final_project.blend
<项目名>_manual_final_manifest.json
<项目名>_manual_final_mesh_report.json
<项目名>_manual_binding_report.json
<项目名>_manual_final_export_index.json
```

- `game_ready.glb`：主工作流默认使用东方 WOW 非Q版配置；绑定方式和动作包由选项决定，启用绑定/动作时包含 `ACT_*`/Godot 小写运行时别名，选择静态模式时输出未绑定 GLB。
- `manual_bind.glb`：手动绑定模式的预览交付，不应直接作为最终游戏角色；最终源文件是同目录的 `project.blend`。
- `manual_final.glb`：通过手动绑定报告后生成的最终角色 GLB；它只来自用户保存的 Blender 工程，不会重新运行图生模型或贴图。
- `manual_binding_report.json`：记录实际采用的骨架、每个网格的 Armature Modifier、骨骼权重覆盖率和未通过对象。
- `project.blend`：封闭主模型、材质、场景和（若启用）绑定数据的唯一工程源文件；不要只保存 GLB 而丢弃它。
- `manifest.json`：记录资产类型、面数、骨骼、动作、运行时别名、动作诊断、绑定方式、角色配置（`chibi_q_v1`/`standard_v1`）和本次生成档位的 `generation` 参数。
- `mesh_report.json`：记录最终 Blender GameReady 模型的顶点、三角面、开放边界、非流形边和 `watertight` 状态。
- `*_export_index.json`：集中记录输出目录、模型、工程、manifest、碰撞（如有）、动作列表和 `profile_parameters`。
- 人物不生成静态碰撞 GLB；Godot 运行时角色应继续使用 `CharacterBody3D + CollisionShape3D`。

### 4.2 建筑、场景、地形和道具输出

```text
<项目名>_game_ready.glb
<项目名>_collision.glb
<项目名>_collision_UCX.fbx       # 仅 Unreal 引擎选择时
<项目名>_project.blend
<项目名>_manifest.json
<项目名>_mesh_report.json
<项目名>_export_index.json
```

碰撞质量：

- `自动盒体`：稳定、轻量，默认推荐建筑和场景使用。
- `凸包`：更贴近外形，但碰撞复杂度和失败概率更高。
- `原模型（仅静态）`：最贴近视觉网格，不推荐大建筑批量使用。
- `*_export_index.json`：集中记录输出目录、游戏 GLB、碰撞文件、工程、manifest、实际质量档参数；人物动作列表为空时会明确显示。

注意：碰撞 GLB 是独立碰撞资源，不会因为放进 Godot 项目就自动变成 `StaticBody3D`。后续 Godot 接入应创建或完善静态场景包装器，并把碰撞资源登记为正式 collision 引用。

## 五、人物动作追加规则

使用 `pixal3d_character_actions_append_workflow.json`：

1. `project_file` 填首次交付的 `<项目名>_project.blend`。
2. `action_files` 填 `.blend`、`.fbx` 或 `.glb` 动作文件；多个文件用英文分号 `;` 分隔。
3. 动作文件必须使用 `PIXAL3D_HUMANOID_V1` 或可映射的常见人形骨骼。
4. 运行后使用新的 `*_updated.glb` 和 `*_project_updated.blend`；manifest 会同时报告新动作是否驱动了足够的骨骼，以及是否生成了 Godot 运行时别名。

追加动作不会重新运行 Pixal3D 图像建模，也不会覆盖原角色网格。重复动作会自动添加数字后缀。动作复制器已经兼容 Blender 5.2 分层 Action，并会跳过同一动作中重复的 F-Curve。

后续 AI 如果要加入新动作，优先修改 Blender 交付脚本中的 `ACTION_DEFINITIONS`、`POSE_BUILDERS` 和动作名称映射，不要复制主建模分支。

## 六、必备运行环境

### 6.1 本机硬件

- Windows
- NVIDIA RTX 3060 12GB
- 系统内存 32GB
- Blender 5.2.0 LTS
- Godot 4.7.1 Forward Plus

### 6.2 ComfyUI 和自定义节点

当前安装位置：

```text
ComfyUI 安装根目录：
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI

ComfyUI 源码目录：
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI

Pixal3D 自定义节点：
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\custom_nodes\Pixal3D-ComfyUI

ComfyUI Python：
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\.venv\Scripts\python.exe
```

已验证的版本基线：

- ComfyUI `0.29.0`
- Python `3.13.12`
- PyTorch `2.11.0+cu130`
- CUDA 可见设备：RTX 3060
- ComfyUI HTTP 地址：`http://127.0.0.1:8188`

### 6.3 Blender 交付脚本

自定义节点使用的脚本：

```text
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\custom_nodes\Pixal3D-ComfyUI\blender\game_asset_package.py
```

Blender 可执行文件：

```text
C:\Program Files\Blender Foundation\Blender 5.2\blender.exe
```

脚本必须支持两种模式：

- `--mode package`：导入 GLB/GLTF/FBX/OBJ/PLY/STL，归一化、减面、角色绑定/动作、碰撞、GLB/FBX/Blend/manifest 输出。
- `--mode append`：打开已有角色工程，导入同骨骼动作并重新导出。

### 6.4 必备模型文件

当前模型位于 ComfyUI 安装目录，不在 Godot 项目中：

```text
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\models\Pixal3D\TencentARC_Pixal3D\
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\models\Pixal3D\camenduru_dinov3-vitl16-pretrain-lvd1689m\
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\models\geometry_estimation\moge_2_vitl_normal_fp16.safetensors
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\models\rembg\RMBG-1.4.pth
```

Pixal3D 目录至少要包含 `pipeline.json`、`ckpts/` 下的 shape/texture/sparse 模型和对应配置文件。MoGe 用于自动相机估计；RMBG-1.4 用于前景抠图。当前工作流默认不依赖 gated RMBG-2.0，因此不要求 Hugging Face 登录才能运行已有本地模型。

共享模型路径配置：

```text
C:\Users\peter\AppData\Roaming\Comfy Desktop\shared_model_paths.yaml
```

该配置的默认模型根目录为：

```text
C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\models
```

### 6.5 启动参数

如果 ComfyUI Desktop 没有自动启动后端，后续 AI 应使用等价参数启动，不能丢失共享输入/输出目录：

```powershell
$comfyInstall = 'C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI'
$comfyPython = Join-Path $comfyInstall 'ComfyUI\.venv\Scripts\python.exe'
& $comfyPython -s 'ComfyUI\main.py' --listen 127.0.0.1 --port 8188 `
  --feature-flag show_signin_button=true `
  --feature-flag enable_telemetry=true `
  --enable-manager `
  --extra-model-paths-config 'C:\Users\peter\AppData\Roaming\Comfy Desktop\shared_model_paths.yaml' `
  --input-directory 'C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\input' `
  --output-directory 'C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\output'
```

启动后至少检查：

```text
GET http://127.0.0.1:8188/system_stats
GET http://127.0.0.1:8188/object_info/Pixal3DGamePreset
GET http://127.0.0.1:8188/object_info/Pixal3DGameReadyExport
GET http://127.0.0.1:8188/object_info/Pixal3DManualBindingFinalize
GET http://127.0.0.1:8188/object_info/Pixal3DAppendCharacterActions
```

## 七、Godot 项目接入约定

项目根目录：

```text
E:\godot\project\peter-rpg
```

工作流 JSON 和交接文档放在 `workflow/`，不要把工具配置混入运行时 `assets/3d/`。

审核通过的生成模型应按类别复制到 Godot 资源目录，例如：

```text
人物：res://assets/3d/characters/<character_id>/
建筑：res://assets/3d/village/structures/<asset_id>/
道具：res://assets/3d/village/props/<asset_id>/
地形：res://assets/3d/village/terrain/<asset_id>/
```

导入 Godot 后必须：

1. 检查 GLB 的尺寸、朝向、底部接地、材质和贴图。
2. 检查 `AnimationPlayer` 是否能看到动作。
3. 为人物确认 `idle`、`walk`、`run` 等运行时名称映射。
4. 为建筑/静态物体创建 `StaticBody3D`、`CollisionShape3D` 或项目约定的碰撞包装场景。
5. 更新 `data/world_editor/asset_metadata/`、`data/world_editor/asset_database.json` 和对应 manifest。
6. 运行 Godot 无界面启动检查，再进行前台比例、动作和碰撞验收。

当前项目已有的运行时约定：

- 玩家场景：`scenes/3d/player.tscn`
- 玩家模型：`res://assets/3d/characters/player/CN_Player_Warrior_Brute_A.glb`
- 玩家控制脚本会查找 `AnimationPlayer`，并使用 `idle`、`walk`、`run` 名称。
- 玩家碰撞当前是 `CharacterBody3D + CapsuleShape3D`，人物生成工作流不能把静态碰撞 GLB当作玩家碰撞替代品。
- 项目 World Editor 的资产导入合同见 `docs/WORLD_EDITOR_ARCHITECTURE.md`；地图模块化资产合同见 `docs/MAP_ASSET_PIPELINE.md`。

当前 Pixal3D 交付脚本的动作内部名称为 `ACT_Idle`、`ACT_Walk`、`ACT_Run`、`ACT_Attack` 等。后续 Godot 接入必须增加稳定的名称映射，或者统一把导出动作别名改成项目运行时名称；不能假设两套名称天然一致。

## 八、后续 AI 的扩展优先级

按以下顺序扩展，避免重新制造双候选和重复建模问题：

1. 完成生成 GLB 到 Godot `assets/3d/` 的安全复制、manifest 登记和 Asset Import Pipeline 接入。
2. 完成 `collision.glb` 到建筑 `StaticBody3D/CollisionShape3D` 的场景包装或导入器。
3. 完成 `ACT_*` 到 `idle/walk/run/attack/defend/cast/death` 的 AnimationLibrary 映射。
4. 在 Godot 中增加动作预览、动作状态机和动作验收清单。
5. 只有在基础接入稳定后，才增加 LOD、武器挂点、脚底接地修正、材质分层和引擎专用导出。
6. 如果要支持 Unity/Unreal/Godot 专用零手工导入，必须先明确目标引擎；通用 GLB 无法同时替代三个引擎的碰撞和动画导入规则。

## 九、验收与回归清单

每次修改工作流或自定义节点后，至少完成：

- JSON 可以被 `json.loads` 解析，所有 link 的源输出和目标输入一致。
- ComfyUI `/object_info` 能看到 `Pixal3DGamePreset`、`Pixal3DGameReadyExport`、`Pixal3DManualBindingFinalize`、`Pixal3DExportPackageIndex`、`Pixal3DAppendCharacterActions`。
- 3060 12GB 下 `native_low_vram` 可以完成一次形体生成。
- 模型后停止模式不会触发贴图推理，并仍能看到形体预览。
- 自动贴图模式可以输出最终 GLB。
- 自动贴图模式同时输出 `*_textured_master.glb`、`*_geometry_master.blend`、`*_textured_master.blend`、`textures/` 和最终 `*_game_ready.glb`。
- 静态资产至少输出 `game_ready.glb`、`collision.glb` 和 `manifest.json`。
- 人物至少输出 `game_ready.glb`、`geometry_master.blend`、`textured_master.blend`、`manifest.json`，并能看到所选动作。
- 追加动作不会重新生成几何，并能输出 updated GLB 和 updated Blend。
- 手动绑定最终化在没有绑定工程时只显示等待提示；绑定工程校验通过后输出 `manual_final.glb`、Manifest、绑定报告和最终工程，校验失败时不输出伪造的最终 GLB。
- Godot 无界面启动通过；前台检查人物比例、底部接地、动作播放和静态碰撞。

## 十、已知限制

- 单张图片无法可靠恢复背面、隐藏结构和真实材质；工作流结果必须经过 Godot/Blender 验收。
- 复杂披风、长裙、多层盔甲可能使用空间权重回退方案，必须检查攻击、跳跃、死亡等极端动作。
- 通用 GLB 能直接作为模型导入，但 Unity/Godot 的碰撞资源仍需引擎侧指定；只有 Unreal 的 UCX 命名 FBX 可以按其惯例被识别。
- 工作流不会自动把生成文件复制进 Godot 项目，也不会自动覆盖现有正式资产；正式资产替换必须由用户或受控的导入任务确认。
- 生成资产默认应标记为 `validation`，通过用户前台确认和 Godot 实机检查后才可提升为正式资源。
