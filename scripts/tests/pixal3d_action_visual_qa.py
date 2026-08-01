"""Render one Pixal3D action pose for an external Blender project."""

import sys
from pathlib import Path

import bpy
from mathutils import Vector


def script_args() -> list[str]:
    if "--" not in sys.argv:
        return []
    return sys.argv[sys.argv.index("--") + 1 :]


def look_at(camera, target: Vector) -> None:
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()


def main() -> None:
    args = script_args()
    if len(args) != 4:
        raise SystemExit("usage: blender --background --python pixal3d_action_visual_qa.py -- PROJECT.blend ACTION FRAME OUTPUT.png")
    project_path, action_name, frame_text, output_path = args
    bpy.ops.wm.open_mainfile(filepath=str(Path(project_path).expanduser().resolve()))
    armature = next((obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"), None)
    action = bpy.data.actions.get(action_name)
    if armature is None or action is None:
        raise RuntimeError(f"Missing armature/action: {armature} / {action_name}")
    armature.animation_data_create()
    armature.animation_data.action = action
    scene = bpy.context.scene
    scene.frame_set(max(int(action.frame_start), min(int(frame_text), int(action.frame_end))))
    for obj in scene.objects:
        if obj.type == "MESH" and not obj.name.startswith(("COL_", "UCX_")):
            obj.hide_render = False

    bpy.ops.mesh.primitive_plane_add(size=8.0, location=(0.0, 0.0, -0.01))
    floor = bpy.context.object
    floor.name = "QA_Floor"
    floor.hide_render = False
    floor_material = bpy.data.materials.new("QA_Floor_Material")
    floor_material.diffuse_color = (0.12, 0.14, 0.16, 1.0)
    floor.data.materials.append(floor_material)

    bpy.ops.object.camera_add(location=(0.0, 3.8, 1.7))
    camera = bpy.context.object
    look_at(camera, Vector((0.0, 0.0, 1.0)))
    scene.camera = camera
    camera.data.lens = 70

    bpy.ops.object.light_add(type="AREA", location=(2.5, -3.0, 4.0))
    key = bpy.context.object
    key.data.energy = 900
    key.data.shape = "DISK"
    key.data.size = 4.0
    look_at(key, Vector((0.0, 0.0, 1.0)))
    bpy.ops.object.light_add(type="AREA", location=(-3.0, 1.0, 2.2))
    fill = bpy.context.object
    fill.data.energy = 450
    fill.data.size = 3.0
    look_at(fill, Vector((0.0, 0.0, 1.0)))

    engine_ids = {item.identifier for item in scene.render.bl_rna.properties["engine"].enum_items}
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engine_ids else next(iter(engine_ids))
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(Path(output_path).expanduser().resolve())
    world = scene.world or bpy.data.worlds.new("QA_World")
    scene.world = world
    world.color = (0.035, 0.04, 0.05)
    bpy.ops.render.render(write_still=True)
    print(f"PIXAL3D_ACTION_VISUAL_QA_PASS action={action_name} frame={scene.frame_current} output={scene.render.filepath}")


if __name__ == "__main__":
    main()
