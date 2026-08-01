# 青溪战士 A-Pose 图生 3D 验证记录

资源文件：

`qingxi_warrior_a_pose_validation_01.png`

内容 ID：

`art.validation.character.qingxi_warrior_a_pose_01`

资源阶段：

`validation`

用途：

用于 Pixal3D/单图 Image-to-Geometry 形体生成测试、自动背景抠图测试、模型后停止预览和初步 GLB 导出测试。

---

## 设计约束

- 基于已确认的 A 人物方向，并向 C 环境的手绘块面尺度收敛。
- 东方中国幻想 RPG 战士，非 Q 版、非照片级写实、非二次元大眼。
- 全身、前方略 3/4、自然 A-Pose、双臂略离身体、双脚平放且完整可见。
- 青黛/翡翠绿长外袍、深色轻甲护肩/护臂、深色靴子、少量玉饰和布挂件。
- 高束发集中在背后，剑与剑鞘位于身体侧后方，不横穿躯干。
- 纯色浅暖灰背景，无场景、无文字、无徽标、无水印、无复杂阴影。

---

## 生成 Prompt

Use case: stylized-concept

Asset type: validation reference image for single-image-to-3D character generation

Create one full-body Chinese fantasy RPG warrior character reference image for a Pixal3D/Image-to-Geometry test. This is a clean model-conversion input, not a cinematic illustration and not a final game asset.

Scene/backdrop: perfectly clean uniform warm light-gray matte background, no environment, no props except the character's own equipment, no floor plane, no cast shadow, no gradient, no reflection.

Subject: one East Asian Chinese fantasy RPG warrior, adult, neutral confident expression, stylized WOW-like 3D game character with a broad readable silhouette, slightly heroic non-chibi proportions, simplified sculpted facial planes, clear hands, clear boots, full body visible from top of head to soles.

Wardrobe and equipment: deep jade-teal layered Chinese robe with broad cloth panels, dark charcoal padded trousers, chunky dark bracers and boots, modest dark bronze shoulder armor, leather belt with one jade pendant and two small cloth pouches, one sheathed Chinese straight sword attached at the left hip and angled away from the body; no loose equipment crossing the torso.

Hair: dark hair in a compact high tied ponytail gathered behind the shoulders, keep face, neck, shoulders and arms visible; no hair covering the hands or waist.

Pose/composition: front-facing three-quarter view turned slightly to the viewer's left, neutral A-pose with both arms slightly away from the torso, elbows relaxed, palms and fingers visible, legs shoulder-width apart, feet flat and fully visible, sword and scabbard separated from the body silhouette, centered with generous padding on all sides; no dramatic action pose.

Style/medium: stylized hand-painted low-poly 3D game art, broad faceted planes, strong clean silhouette, matte materials, controlled toon shading, visible material blocks, the character style from the project's confirmed A-person direction adapted to the modular C-environment scale; original Chinese fantasy design only.

Lighting/mood: soft even studio illumination designed to reveal the model silhouette and material boundaries without directional drama.

Constraints: no text, labels, logo, watermark, extra character, background objects, cropping, transparency checkerboard, or busy scenic background; keep the entire silhouette unobstructed and suitable for automatic background removal.

Avoid: photorealistic portrait, realistic skin pores, anime eyes, Q-style chibi proportions, fashion-model pose, flowing cinematic cloth, giant weapon, oversized effects, European armor, Japanese motifs, sci-fi, steampunk, glossy plastic, harsh black outline.

---

## 已知限制

- 单张图无法可靠恢复背面、隐藏结构和真实材质。
- A-Pose 只用于形体生成，不代表最终动作绑定姿态。
- 转模后必须检查背部、发型、衣摆、剑鞘、肩甲、脚底接地和 `PIXAL3D_HUMANOID_V1` 绑定。
- 通过 Godot 实机比例、碰撞、遮挡和动作验收前，不得提升为 `final`。

