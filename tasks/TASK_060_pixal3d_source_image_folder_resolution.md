# TASK_060：Pixal3D 源图片目录解析与资源归档修复

## 目标

修复 Pixal3D 主工作流没有把生成资产保存到原始图片目录的问题。用户的源图位于 `E:\godot\assets\pngs` 时，生成包应自动进入该目录下以图片名命名的版本文件夹，而不是只进入 ComfyUI 的共享 input/output 目录。

## 背景

ComfyUI 的 `LoadImage` 通常把外部图片复制到自己的 input 目录，工作流 prompt 里只保留复制后的文件名。旧逻辑通过 `folder_paths.get_annotated_filepath()` 解析到共享 input 副本，因此 `source_image_path`、版本目录和所有导出文件都被错误地分配到了 `C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Shared\input` 下。

## 修改范围

- 源图路径解析：优先识别绝对路径、用户配置的源图目录和项目默认目录 `E:\godot\assets\pngs`，最后才回退到 ComfyUI input 副本。
- 支持环境变量 `PIXAL3D_SOURCE_IMAGE_DIRS` 配置多个源图目录，Windows 使用分号分隔。
- 对源图目录进行精确文件名和递归文件名回溯，保持中文名和子目录兼容。
- 保留原有 `foo/`、`foo_v2/`、`foo_v3/` 版本目录规则和 fallback 行为。
- 增加路径解析与版本目录分配的测试，更新主工作流说明和项目状态。

## 验收标准

- `E:\godot\assets\pngs\人物1.png` 对应的 ComfyUI input 副本 `人物1 (1).png` 能解析回原始图片路径。
- 下一次生成会创建 `E:\godot\assets\pngs\人物1\` 或已存在时创建 `人物1_v2\`，完整输出 GLB、贴图、工程、manifest 和 export index。
- 源图目录不可用时，旧的 ComfyUI output fallback 仍可工作，不阻断生成。
- 现有模型、贴图风格、动作、碰撞、Preview3D 和导出清单逻辑不改变。

## 实现结果

- `Pixal3DGameInput` 新增 `source_directory`，主工作流默认指向 `E:\godot\assets\pngs`。
- 外部源图目录优先级高于 ComfyUI input 副本；支持 `人物1 (1).png` 回溯到 `人物1.png`，并支持 `PIXAL3D_SOURCE_IMAGE_DIRS` 多目录配置。
- 版本目录仍按 `人物1`、`人物1_v2`、`人物1_v3` 分配，源目录不可用时保持旧 fallback。
- 已将上一版 `人物1` 最新完整资产包复制到 `E:\godot\assets\pngs\人物1`，原共享 input 包保留不删除。

## 验证

- 源图路径解析测试通过：上传副本 `hero (1).png` 正确回溯到 `hero.png`。
- 版本分配测试通过：连续运行得到 `hero`、`hero_v2`。
- workflow contract、Python 编译和 8190 API 回归通过；API 已确认 `source_directory` 默认值。

## 状态

Completed; future generations now follow the original source-image directory
