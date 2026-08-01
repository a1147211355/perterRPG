"""Export the player character collection from its standalone Blender source.

This small second pass exists because the Blender MCP bridge's glTF operator
does not reliably see active/selected objects in its restricted context.  Run
it through Blender MCP's glTF endpoint after isolating the collection, or run
it in a normal background Blender process for a direct GLB export.
"""

import bpy
import os


CHARACTER_COLLECTION = "CN_Player_Warrior_Brute_A"
GLB_PATH = "E:/godot/project/peter-rpg/assets/3d/characters/player/CN_Player_Warrior_Brute_A.glb"


collection = bpy.data.collections.get(CHARACTER_COLLECTION)
if collection is None:
    raise RuntimeError(f"Missing collection: {CHARACTER_COLLECTION}")

scene_root = bpy.context.scene.collection
for child in list(scene_root.children):
    if child != collection:
        scene_root.children.unlink(child)

for obj in bpy.context.view_layer.objects:
    obj.select_set(False)
for obj in collection.all_objects:
    obj.select_set(True)

armatures = [obj for obj in collection.all_objects if obj.type == "ARMATURE"]
if armatures:
    bpy.context.view_layer.objects.active = armatures[0]

os.makedirs(os.path.dirname(GLB_PATH), exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=GLB_PATH,
    export_format="GLB",
    use_selection=True,
    export_animations=True,
    export_animation_mode="ACTIONS",
    export_nla_strips=False,
)

__result__ = {
    "status": "success",
    "glb": GLB_PATH,
    "objects": len(list(collection.all_objects)),
    "bytes": os.path.getsize(GLB_PATH),
}
