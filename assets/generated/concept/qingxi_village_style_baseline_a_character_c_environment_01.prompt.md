# 青溪村混合美术基准图生成记录

资源文件：

`qingxi_village_style_baseline_a_character_c_environment_01.png`

内容状态：

`confirmed_style_baseline`（仅作为风格基准，不是运行时最终资源）

确认日期：

2026-07-30

用户选择：

- 人物：A 方案修正版的东方 WOW 风格 3D 人物。
- 建筑/地形：C 方案的模块化手绘低多边形建筑与地形。

输入参考：

- `style_candidate_a_character_01.png`
- `style_candidate_c_environment_01.png`

生成用途：

用于确认青溪村及后续东方幻想 RPG 的人物、建筑、地形混合视觉语言；不直接替代 GLB/glTF、PackedScene、碰撞、导航、动作或材质验证资源。

---

## 生成 Prompt

Use case: compositing

Input images: Image 1 is the C visual board and composition base; Image 2 is the revised A visual board and character style reference only.

Create the confirmed hybrid visual baseline by replacing only the left character panel of the C visual board with a new character that follows the revised A character style. Preserve the modular Chinese building kit, separated roof/wall/porch/prop pieces, faceted terrain chunk, bamboo, stone path, stream, bridge, lighting, palette, camera and panel layout from C.

The character is a full-body East Asian Chinese fantasy RPG warrior with stylized WOW-like 3D game proportions: broad readable silhouette, simplified sculpted facial planes, chunky layered teal cloth and dark light-armor masses, clear boots and hands, strong contour separation, hand-painted material blocks, grounded feet, non-chibi and not a realistic portrait. Adapt the character to C's modular hand-painted low-poly material language so the character belongs in the same game world.

Constraints: original Chinese elements only; preserve the three-panel layout; no text, labels, logos or watermark; this is a visual style baseline, not a final game asset.

Avoid: photorealistic facial rendering, delicate fashion-model proportions, anime eyes, Q-style chibi proportions, glossy plastic, European armor, Japanese motifs, extra characters, changing the center or right panels, poster typography.

---

## 生产备注

- 生成工具：内置 ImageGen。
- 参考图来源：项目内候选风格预览图的复制版本。
- 后续必须在 Godot 4.7.1、固定约 45° 镜头、1280×720 原型窗口和实际场景中验证比例、接地、遮挡、碰撞、导航、动作和可读性。
- 未完成上述验证前，禁止将本图或其局部直接当作正式运行时资源。

