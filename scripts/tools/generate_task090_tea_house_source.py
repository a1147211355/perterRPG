"""Generate the TASK_090 clean tea-house validation source GLB.

The source is deliberately simple and authored as one static mesh/primitive so
the existing Asset Processor backend can validate it without introducing a
second geometry pipeline.  It is written to a new validation source directory;
the TASK_076/TASK_086 source remains untouched.
"""

from __future__ import annotations

import math
import os
import random
import sys

import bpy
from mathutils import Euler, Matrix, Vector


OUTPUT_DEFAULT = os.path.join(
    "assets",
    "source",
    "environment",
    "validation",
    "task_090",
    "source_glb",
    "building_tea_house_b_validation_01.glb",
)

ATLAS_SIZE = 512
UV_RECTS = {
    "wood": (0.02, 0.02, 0.31, 0.47),
    "roof": (0.35, 0.02, 0.64, 0.47),
    "stone": (0.68, 0.02, 0.98, 0.47),
    "plaster": (0.02, 0.53, 0.47, 0.98),
    "accent": (0.51, 0.53, 0.98, 0.98),
}

PALETTE = {
    "wood": (0.28, 0.105, 0.045),
    "roof": (0.075, 0.14, 0.19),
    "stone": (0.36, 0.38, 0.35),
    "plaster": (0.66, 0.55, 0.39),
    "accent": (0.46, 0.075, 0.035),
}


def parse_output() -> str:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    for index, value in enumerate(argv):
        if value == "--output" and index + 1 < len(argv):
            return os.path.abspath(argv[index + 1])
        if value.startswith("--output="):
            return os.path.abspath(value.split("=", 1)[1])
    project_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    return os.path.join(project_root, OUTPUT_DEFAULT)


def clear_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.cameras, bpy.data.lights):
        for datablock in list(collection):
            collection.remove(datablock)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.unit_settings.length_unit = "METERS"


def make_image(name: str, role: str):
    image = bpy.data.images.new(name, width=ATLAS_SIZE, height=ATLAS_SIZE, alpha=False)
    if role == "base_color":
        image.colorspace_settings.name = "sRGB"
    else:
        image.colorspace_settings.name = "Non-Color"

    pixels: list[float] = []
    rng = random.Random(20260803 + len(name))
    for y in range(ATLAS_SIZE):
        v = y / float(ATLAS_SIZE)
        for x in range(ATLAS_SIZE):
            u = x / float(ATLAS_SIZE)
            column = 0 if u < 0.33 else (1 if u < 0.67 else 2)
            row = 0 if v < 0.5 else 1
            key = ["wood", "roof", "stone", "plaster", "accent", "wood"][row * 3 + column]
            if role == "normal":
                color = (0.5, 0.5, 1.0)
            elif role == "roughness":
                roughness = {"wood": 0.72, "roof": 0.54, "stone": 0.9, "plaster": 0.83, "accent": 0.62}[key]
                grain = 0.025 * math.sin(float(x) * 0.07 + float(y) * 0.01)
                color = (roughness + grain, roughness + grain, roughness + grain)
            else:
                base = PALETTE[key]
                grain = 0.035 * math.sin(float(x) * 0.06 + float(y) * 0.018)
                grain += 0.018 * (rng.random() - 0.5)
                if key == "roof" and (x // 9) % 2 == 0:
                    grain -= 0.025
                color = tuple(max(0.0, min(1.0, channel + grain)) for channel in base)
            pixels.extend((color[0], color[1], color[2], 1.0))
    image.pixels = pixels
    image.pack()
    return image


def make_material():
    base_image = make_image("task090_tea_house_base_color", "base_color")
    normal_image = make_image("task090_tea_house_normal", "normal")
    roughness_image = make_image("task090_tea_house_roughness", "roughness")

    material = bpy.data.materials.new("TASK090_TeaHouse_PBR")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    nodes.clear()

    output = nodes.new("ShaderNodeOutputMaterial")
    output.location = (520, 0)
    shader = nodes.new("ShaderNodeBsdfPrincipled")
    shader.location = (260, 0)
    shader.inputs["Metallic"].default_value = 0.0
    shader.inputs["Specular IOR Level"].default_value = 0.28

    base = nodes.new("ShaderNodeTexImage")
    base.name = "Base Color"
    base.label = "Base Color"
    base.image = base_image
    base.location = (-420, 120)

    roughness = nodes.new("ShaderNodeTexImage")
    roughness.name = "Roughness"
    roughness.label = "Roughness"
    roughness.image = roughness_image
    roughness.location = (-420, -80)

    normal = nodes.new("ShaderNodeTexImage")
    normal.name = "Normal"
    normal.label = "Normal"
    normal.image = normal_image
    normal.location = (-420, -300)
    normal_map = nodes.new("ShaderNodeNormalMap")
    normal_map.name = "Normal Map"
    normal_map.label = "Normal Map"
    normal_map.inputs["Strength"].default_value = 0.35
    normal_map.location = (-80, -260)

    links.new(base.outputs["Color"], shader.inputs["Base Color"])
    links.new(roughness.outputs["Color"], shader.inputs["Roughness"])
    links.new(normal.outputs["Color"], normal_map.inputs["Color"])
    links.new(normal_map.outputs["Normal"], shader.inputs["Normal"])
    links.new(shader.outputs["BSDF"], output.inputs["Surface"])
    return material


def add_box(vertices, faces, face_parts, center, size, part, rotation=(0.0, 0.0, 0.0)) -> None:
    half = Vector((size[0] * 0.5, size[1] * 0.5, size[2] * 0.5))
    local = [
        (-half.x, -half.y, -half.z),
        (half.x, -half.y, -half.z),
        (half.x, half.y, -half.z),
        (-half.x, half.y, -half.z),
        (-half.x, -half.y, half.z),
        (half.x, -half.y, half.z),
        (half.x, half.y, half.z),
        (-half.x, half.y, half.z),
    ]
    transform = Matrix.Translation(Vector(center)) @ Euler(rotation, "XYZ").to_matrix().to_4x4()
    start = len(vertices)
    vertices.extend([tuple(transform @ Vector(point)) for point in local])
    faces.extend(
        [
            (start + 0, start + 3, start + 2, start + 1),
            (start + 4, start + 5, start + 6, start + 7),
            (start + 0, start + 1, start + 5, start + 4),
            (start + 1, start + 2, start + 6, start + 5),
            (start + 2, start + 3, start + 7, start + 6),
            (start + 3, start + 0, start + 4, start + 7),
        ]
    )
    face_parts.extend([part] * 6)


def build_mesh(material):
    vertices = []
    faces = []
    face_parts = []

    # Stone plinth and a timber floor keep the footprint clear and grounded.
    add_box(vertices, faces, face_parts, (0.0, 0.0, 0.13), (6.35, 3.75, 0.26), "stone")
    add_box(vertices, faces, face_parts, (0.0, 0.0, 0.38), (5.85, 3.2, 0.18), "wood")

    # Back and side walls; the front remains open around the central door.
    add_box(vertices, faces, face_parts, (0.0, -1.52, 1.58), (5.65, 0.18, 2.35), "plaster")
    add_box(vertices, faces, face_parts, (-2.78, -0.03, 1.58), (0.18, 3.0, 2.35), "plaster")
    add_box(vertices, faces, face_parts, (2.78, -0.03, 1.58), (0.18, 3.0, 2.35), "plaster")
    add_box(vertices, faces, face_parts, (-1.78, 1.45, 0.78), (1.62, 0.16, 0.62), "wood")
    add_box(vertices, faces, face_parts, (1.78, 1.45, 0.78), (1.62, 0.16, 0.62), "wood")

    # Front posts and beams establish a clean Chinese timber frame.
    for x in (-2.55, -1.25, 1.25, 2.55):
        add_box(vertices, faces, face_parts, (x, 1.38, 1.65), (0.22, 0.22, 2.55), "wood")
    add_box(vertices, faces, face_parts, (0.0, 1.38, 2.84), (5.65, 0.24, 0.24), "wood")
    add_box(vertices, faces, face_parts, (0.0, -1.52, 2.84), (5.65, 0.24, 0.24), "wood")
    add_box(vertices, faces, face_parts, (-2.78, -0.02, 2.84), (0.24, 3.0, 0.24), "wood")
    add_box(vertices, faces, face_parts, (2.78, -0.02, 2.84), (0.24, 3.0, 0.24), "wood")

    # Central dark wood door, framed by red accents and a compact lantern.
    add_box(vertices, faces, face_parts, (0.0, 1.49, 1.47), (1.02, 0.08, 1.75), "wood")
    add_box(vertices, faces, face_parts, (-0.65, 1.52, 1.52), (0.14, 0.18, 1.95), "accent")
    add_box(vertices, faces, face_parts, (0.65, 1.52, 1.52), (0.14, 0.18, 1.95), "accent")
    add_box(vertices, faces, face_parts, (0.0, 1.57, 2.42), (1.45, 0.18, 0.14), "accent")
    add_box(vertices, faces, face_parts, (0.0, 1.60, 2.17), (0.34, 0.18, 0.42), "accent")
    add_box(vertices, faces, face_parts, (0.0, 1.61, 2.43), (0.52, 0.20, 0.08), "wood")

    # Simple framed windows add readable wall rhythm without noisy geometry.
    for x in (-1.75, 1.75):
        add_box(vertices, faces, face_parts, (x, -1.64, 1.75), (1.15, 0.08, 0.85), "wood")
        add_box(vertices, faces, face_parts, (x, -1.69, 1.75), (0.78, 0.05, 0.52), "accent")

    # Two roof planes, ridge, eaves and end caps produce a legible silhouette.
    roof_angle = math.radians(27.0)
    add_box(vertices, faces, face_parts, (0.0, 0.67, 3.47), (7.0, 2.25, 0.20), "roof", (roof_angle, 0.0, 0.0))
    add_box(vertices, faces, face_parts, (0.0, -0.67, 3.47), (7.0, 2.25, 0.20), "roof", (-roof_angle, 0.0, 0.0))
    add_box(vertices, faces, face_parts, (0.0, 0.0, 4.03), (7.05, 0.28, 0.24), "roof")
    add_box(vertices, faces, face_parts, (0.0, 1.74, 3.05), (7.15, 0.18, 0.20), "roof", (roof_angle, 0.0, 0.0))
    add_box(vertices, faces, face_parts, (0.0, -1.74, 3.05), (7.15, 0.18, 0.20), "roof", (-roof_angle, 0.0, 0.0))
    for x in (-3.45, 3.45):
        add_box(vertices, faces, face_parts, (x, 0.0, 3.55), (0.18, 0.34, 0.72), "accent")
        add_box(vertices, faces, face_parts, (x, 0.0, 4.02), (0.24, 0.40, 0.16), "roof")

    mesh = bpy.data.meshes.new("TASK090_TeaHouseMesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.update(calc_edges=True)
    for polygon in mesh.polygons:
        polygon.use_smooth = False

    uv_layer = mesh.uv_layers.new(name="UVMap")
    for polygon, part in zip(mesh.polygons, face_parts):
        u0, v0, u1, v1 = UV_RECTS[part]
        uv_points = ((u0, v0), (u1, v0), (u1, v1), (u0, v1))
        for loop_index, uv in zip(polygon.loop_indices, uv_points):
            uv_layer.data[loop_index].uv = uv

    mesh.materials.append(material)
    obj = bpy.data.objects.new("building_tea_house_b_validation_01", mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    bevel = obj.modifiers.new("CleanEdgeSoftening", "BEVEL")
    bevel.width = 0.035
    bevel.segments = 2
    bevel.limit_method = "ANGLE"
    bevel.angle_limit = math.radians(30.0)
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    # Author the replacement at the Godot 1 unit = 1 meter building height
    # contract. The processor should not need a large runtime scale correction.
    obj.scale.z = 1.2
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return obj


def export_glb(obj, output_path: str) -> None:
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.splitext(output_path)[0] + ".blend")
    bpy.ops.export_scene.gltf(
        filepath=output_path,
        export_format="GLB",
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_keep_originals=False,
        export_apply=True,
        export_yup=True,
    )


def main() -> None:
    output_path = parse_output()
    clear_scene()
    material = make_material()
    obj = build_mesh(material)
    export_glb(obj, output_path)
    print("TASK090_SOURCE_GLB_GENERATED", output_path)


if __name__ == "__main__":
    main()
