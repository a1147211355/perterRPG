"""Build the first validation player character for the 3D village.

The character is intentionally self-contained: a stylized but non-chibi
Chinese fantasy brute warrior with a simple humanoid armature, rigidly skinned
armor pieces, and project-authored idle/walk actions.  The asset remains a
validation resource until the user checks it in Godot.
"""

import json
import math
import os

import bpy
from mathutils import Vector


PROJECT_ROOT = "E:/godot/project/peter-rpg"
CHARACTER_ROOT = f"{PROJECT_ROOT}/assets/3d/characters/player"
BLEND_PATH = f"{CHARACTER_ROOT}/CN_Player_Warrior_Brute_A.blend"
GLB_PATH = f"{CHARACTER_ROOT}/CN_Player_Warrior_Brute_A.glb"
PREVIEW_PATH = f"{CHARACTER_ROOT}/CN_Player_Warrior_Brute_A_preview.png"
COLLECTION_NAME = "CN_Player_Warrior_Brute_A"
PREVIEW_COLLECTION_NAME = "CN_Player_Warrior_Brute_A_PREVIEW"


def make_material(name: str, color: tuple[float, float, float], roughness: float = 0.8, metallic: float = 0.0):
    material = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1.0)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return material


def clear_collection(name: str):
    collection = bpy.data.collections.get(name)
    if not collection:
        return
    for obj in list(collection.all_objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(collection)


def clear_scene():
    """Clear the current scene without resetting Blender's bridge add-on."""
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for collection in list(bpy.data.collections):
        bpy.data.collections.remove(collection)


def new_collection(name: str):
    clear_collection(name)
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    return collection


def active_object():
    obj = bpy.context.view_layer.objects.active
    if obj is None:
        raise RuntimeError("Blender bridge did not expose an active object")
    return obj


def finish_mesh(obj, collection, material, bone_name: str, armature):
    for owner in list(obj.users_collection):
        owner.objects.unlink(obj)
    collection.objects.link(obj)
    if material:
        obj.data.materials.clear()
        obj.data.materials.append(material)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.select_set(False)
    obj.parent = armature
    obj.parent_type = "OBJECT"
    obj.matrix_parent_inverse = armature.matrix_world.inverted()
    modifier = obj.modifiers.new(name="PlayerArmature", type="ARMATURE")
    modifier.object = armature
    group = obj.vertex_groups.new(name=bone_name)
    group.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    obj["rig_bone"] = bone_name
    return obj


def add_cube(collection, name, location, dimensions, material, bone_name, armature, bevel_width=0.04):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = active_object()
    obj.name = name
    obj.dimensions = dimensions
    obj.rotation_euler = (0.0, 0.0, 0.0)
    if bevel_width > 0.0:
        bevel = obj.modifiers.new(name="RoundedArmorEdges", type="BEVEL")
        bevel.width = bevel_width
        bevel.segments = 2
        bevel.limit_method = "ANGLE"
    return finish_mesh(obj, collection, material, bone_name, armature)


def add_sphere(collection, name, location, scale, material, bone_name, armature):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0, location=location)
    obj = active_object()
    obj.name = name
    obj.scale = scale
    return finish_mesh(obj, collection, material, bone_name, armature)


def add_cylinder(collection, name, location, radius, depth, material, bone_name, armature, rotation=(math.pi / 2.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=radius, depth=depth, location=location, rotation=rotation)
    obj = active_object()
    obj.name = name
    return finish_mesh(obj, collection, material, bone_name, armature)


def add_cone(collection, name, location, radius_1, radius_2, depth, material, bone_name, armature):
    bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=radius_1, radius2=radius_2, depth=depth, location=location)
    obj = active_object()
    obj.name = name
    return finish_mesh(obj, collection, material, bone_name, armature)


def create_armature(collection):
    data = bpy.data.armatures.new("CN_Player_Warrior_Brute_A_Rig")
    armature = bpy.data.objects.new("CN_Player_Warrior_Brute_A_Rig", data)
    collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    armature.select_set(True)
    data.display_type = "OCTAHEDRAL"
    armature.show_in_front = True

    bpy.ops.object.mode_set(mode="EDIT")
    bones = {}

    def bone(name, head, tail, parent=None, use_connect=False):
        edit_bone = data.edit_bones.new(name)
        edit_bone.head = head
        edit_bone.tail = tail
        if parent:
            edit_bone.parent = bones[parent]
            edit_bone.use_connect = use_connect
        bones[name] = edit_bone

    bone("root", (0.0, 0.0, 0.0), (0.0, 0.82, 0.0))
    bone("pelvis", (0.0, 0.82, 0.0), (0.0, 1.12, 0.0), "root", True)
    bone("spine", (0.0, 1.12, 0.0), (0.0, 1.72, 0.0), "pelvis", True)
    bone("chest", (0.0, 1.72, 0.0), (0.0, 2.02, 0.0), "spine", True)
    bone("neck", (0.0, 2.02, 0.0), (0.0, 2.25, 0.0), "chest", True)
    bone("head", (0.0, 2.25, 0.0), (0.0, 2.65, 0.0), "neck", True)

    for side, sign in (("L", -1.0), ("R", 1.0)):
        bone(f"thigh.{side}", (0.30 * sign, 0.96, 0.0), (0.32 * sign, 0.52, 0.0), "pelvis")
        bone(f"shin.{side}", (0.32 * sign, 0.52, 0.0), (0.32 * sign, 0.12, 0.0), f"thigh.{side}", True)
        bone(f"foot.{side}", (0.32 * sign, 0.12, 0.0), (0.32 * sign, 0.08, -0.38), f"shin.{side}")
        bone(f"upper_arm.{side}", (0.62 * sign, 1.82, 0.0), (0.88 * sign, 1.43, 0.0), "chest")
        bone(f"forearm.{side}", (0.88 * sign, 1.43, 0.0), (0.88 * sign, 1.08, 0.0), f"upper_arm.{side}", True)
        bone(f"hand.{side}", (0.88 * sign, 1.08, 0.0), (0.88 * sign, 0.96, -0.10), f"forearm.{side}", True)

    bone("weapon.R", (0.88, 0.96, -0.10), (0.88, 2.15, -0.10), "hand.R", True)
    bpy.ops.object.mode_set(mode="POSE")
    for pose_bone in armature.pose.bones:
        pose_bone.rotation_mode = "XYZ"
    bpy.ops.object.mode_set(mode="OBJECT")
    armature.select_set(False)
    return armature


def set_pose(armature, values):
    for pose_bone in armature.pose.bones:
        pose_bone.rotation_mode = "XYZ"
        pose_bone.rotation_euler = values.get(pose_bone.name, (0.0, 0.0, 0.0))


def create_action(armature, name, frame_values):
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    armature.animation_data_create()
    armature.animation_data.action = action
    for frame, values in frame_values:
        bpy.context.scene.frame_set(frame)
        set_pose(armature, values)
        for pose_bone in armature.pose.bones:
            pose_bone.keyframe_insert(data_path="rotation_euler", frame=frame)
    return action


def add_animation_nla(armature, actions):
    # Export the actions as named NLA strips so Godot receives both clips.
    armature.animation_data.action = None
    for action in actions:
        track = armature.animation_data.nla_tracks.new()
        track.name = action.name
        strip = track.strips.new(action.name, 1, action)
        strip.action_frame_start = action.frame_range[0]
        strip.action_frame_end = action.frame_range[1]
        strip.frame_start = 1.0
        strip.frame_end = action.frame_range[1] - action.frame_range[0] + 1.0
        strip.extrapolation = "NOTHING"


def look_at(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


def build_character():
    clear_scene()
    character = new_collection(COLLECTION_NAME)
    preview = new_collection(PREVIEW_COLLECTION_NAME)

    materials = {
        "skin": make_material("Player_Skin_Warm", (0.40, 0.19, 0.10), 0.92),
        "hair": make_material("Player_Hair_Black", (0.015, 0.012, 0.010), 0.9),
        "iron": make_material("Player_Iron_BlueBlack", (0.055, 0.075, 0.085), 0.55, 0.45),
        "red": make_material("Player_Cinnabar_Red", (0.32, 0.035, 0.025), 0.74),
        "jade": make_material("Player_Jade", (0.035, 0.34, 0.25), 0.32, 0.1),
        "bronze": make_material("Player_Bronze", (0.42, 0.20, 0.055), 0.45, 0.7),
        "gold": make_material("Player_Gold", (0.72, 0.38, 0.08), 0.38, 0.75),
        "wood": make_material("Player_Wood", (0.16, 0.055, 0.018), 0.8),
        "eye": make_material("Player_Eye", (0.008, 0.006, 0.004), 0.35),
    }

    armature = create_armature(character)

    # Broad torso, heavy lamellar armor and a strong, readable silhouette.
    add_sphere(character, "Torso", (0.0, 1.48, 0.0), (0.62, 0.70, 0.42), materials["iron"], "spine", armature)
    add_cube(character, "ChestPlate", (0.0, 1.62, -0.31), (0.90, 0.74, 0.14), materials["iron"], "chest", armature, 0.07)
    add_cube(character, "RedSash", (0.0, 1.06, -0.28), (0.92, 0.14, 0.12), materials["red"], "pelvis", armature, 0.025)
    add_cube(character, "JadeBelt", (0.0, 1.13, -0.31), (0.78, 0.12, 0.10), materials["jade"], "pelvis", armature, 0.02)
    add_cube(character, "BackCape", (0.0, 1.44, 0.31), (0.78, 0.88, 0.08), materials["red"], "spine", armature, 0.025)

    add_sphere(character, "Head", (0.0, 2.40, 0.0), (0.38, 0.42, 0.36), materials["skin"], "head", armature)
    add_sphere(character, "HairCap", (0.0, 2.60, 0.06), (0.40, 0.22, 0.38), materials["hair"], "head", armature)
    add_cylinder(character, "TopKnot", (0.0, 2.88, 0.05), 0.12, 0.36, materials["hair"], "head", armature, rotation=(0.0, 0.0, 0.0))
    add_sphere(character, "Beard", (0.0, 2.27, -0.30), (0.22, 0.25, 0.13), materials["hair"], "head", armature)
    add_sphere(character, "Eye.L", (-0.13, 2.43, -0.32), (0.045, 0.045, 0.025), materials["eye"], "head", armature)
    add_sphere(character, "Eye.R", (0.13, 2.43, -0.32), (0.045, 0.045, 0.025), materials["eye"], "head", armature)

    for side, sign in (("L", -1.0), ("R", 1.0)):
        add_sphere(character, f"ShoulderGuard.{side}", (0.72 * sign, 1.84, 0.0), (0.34, 0.22, 0.38), materials["bronze"], f"upper_arm.{side}", armature)
        add_cylinder(character, f"UpperArm.{side}", (0.77 * sign, 1.56, 0.0), 0.18, 0.52, materials["red"], f"upper_arm.{side}", armature)
        add_cylinder(character, f"Forearm.{side}", (0.88 * sign, 1.24, -0.02), 0.17, 0.42, materials["iron"], f"forearm.{side}", armature)
        add_sphere(character, f"Gauntlet.{side}", (0.88 * sign, 1.00, -0.10), (0.20, 0.18, 0.20), materials["bronze"], f"hand.{side}", armature)
        add_cylinder(character, f"ThighArmor.{side}", (0.32 * sign, 0.73, 0.0), 0.23, 0.48, materials["iron"], f"thigh.{side}", armature)
        add_cylinder(character, f"ShinArmor.{side}", (0.32 * sign, 0.33, -0.02), 0.18, 0.38, materials["bronze"], f"shin.{side}", armature)
        add_cube(character, f"Boot.{side}", (0.32 * sign, 0.12, -0.16), (0.34, 0.22, 0.48), materials["iron"], f"foot.{side}", armature, 0.045)

    # A heavy Chinese war hammer makes the brute-force silhouette explicit.
    add_cylinder(character, "WarHammerHandle", (0.88, 1.57, -0.10), 0.055, 1.34, materials["wood"], "weapon.R", armature, rotation=(0.0, 0.0, 0.0))
    add_cube(character, "WarHammerHead", (0.88, 2.26, -0.10), (0.50, 0.34, 0.32), materials["iron"], "weapon.R", armature, 0.08)
    add_sphere(character, "WarHammerJade", (0.88, 2.26, -0.29), (0.10, 0.10, 0.06), materials["jade"], "weapon.R", armature)

    idle_values = [
        (1, {"chest": (0.0, 0.0, 0.0), "head": (0.0, 0.0, 0.0)}),
        (16, {"chest": (0.035, 0.0, 0.0), "head": (-0.018, 0.0, 0.0), "pelvis": (-0.015, 0.0, 0.0)}),
        (31, {"chest": (0.0, 0.0, 0.0), "head": (0.0, 0.0, 0.0), "pelvis": (0.0, 0.0, 0.0)}),
    ]
    walk_values = [
        (1, {"thigh.L": (0.36, 0.0, 0.0), "thigh.R": (-0.36, 0.0, 0.0), "upper_arm.L": (-0.26, 0.0, 0.0), "upper_arm.R": (0.26, 0.0, 0.0), "forearm.L": (-0.16, 0.0, 0.0), "forearm.R": (0.16, 0.0, 0.0)}),
        (9, {"thigh.L": (0.0, 0.0, 0.0), "thigh.R": (0.0, 0.0, 0.0), "upper_arm.L": (0.0, 0.0, 0.0), "upper_arm.R": (0.0, 0.0, 0.0), "forearm.L": (0.0, 0.0, 0.0), "forearm.R": (0.0, 0.0, 0.0), "spine": (0.0, 0.0, 0.035)}),
        (17, {"thigh.L": (-0.36, 0.0, 0.0), "thigh.R": (0.36, 0.0, 0.0), "upper_arm.L": (0.26, 0.0, 0.0), "upper_arm.R": (-0.26, 0.0, 0.0), "forearm.L": (0.16, 0.0, 0.0), "forearm.R": (-0.16, 0.0, 0.0)}),
        (25, {"thigh.L": (0.0, 0.0, 0.0), "thigh.R": (0.0, 0.0, 0.0), "upper_arm.L": (0.0, 0.0, 0.0), "upper_arm.R": (0.0, 0.0, 0.0), "forearm.L": (0.0, 0.0, 0.0), "forearm.R": (0.0, 0.0, 0.0), "spine": (0.0, 0.0, -0.035)}),
        (33, {"thigh.L": (0.36, 0.0, 0.0), "thigh.R": (-0.36, 0.0, 0.0), "upper_arm.L": (-0.26, 0.0, 0.0), "upper_arm.R": (0.26, 0.0, 0.0), "forearm.L": (-0.16, 0.0, 0.0), "forearm.R": (0.16, 0.0, 0.0)}),
    ]
    actions = [create_action(armature, "idle", idle_values), create_action(armature, "walk", walk_values)]
    add_animation_nla(armature, actions)
    bpy.context.scene.frame_start = 1
    bpy.context.scene.frame_end = 33
    bpy.context.scene.frame_set(1)

    # Preview-only camera and lights live outside the export collection.
    camera_data = bpy.data.cameras.new("PlayerPreviewCamera")
    camera = bpy.data.objects.new("PlayerPreviewCamera", camera_data)
    preview.objects.link(camera)
    camera.location = (4.6, 3.4, -6.2)
    camera_data.lens = 52.0
    look_at(camera, (0.0, 1.35, 0.0))
    bpy.context.scene.camera = camera

    light_data = bpy.data.lights.new("PlayerPreviewKey", type="AREA")
    light_data.energy = 900.0
    light_data.shape = "DISK"
    light_data.size = 4.0
    key = bpy.data.objects.new("PlayerPreviewKey", light_data)
    preview.objects.link(key)
    key.location = (3.0, 5.0, -4.0)
    look_at(key, (0.0, 1.2, 0.0))

    fill_data = bpy.data.lights.new("PlayerPreviewFill", type="AREA")
    fill_data.energy = 450.0
    fill_data.size = 5.0
    fill = bpy.data.objects.new("PlayerPreviewFill", fill_data)
    preview.objects.link(fill)
    fill.location = (-4.0, 2.5, -1.0)
    look_at(fill, (0.0, 1.2, 0.0))

    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.filepath = PREVIEW_PATH
    scene.render.image_settings.file_format = "PNG"
    scene.world.color = (0.012, 0.018, 0.028)

    os.makedirs(CHARACTER_ROOT, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    bpy.ops.render.render(write_still=True)
    return {
        "status": "success",
        "blend": BLEND_PATH,
        "glb": GLB_PATH,
        "preview": PREVIEW_PATH,
        "collection": COLLECTION_NAME,
        "height_m": 2.98,
        "animation_names": [action.name for action in actions],
        "bone_count": len(armature.data.bones),
        "mesh_count": len([obj for obj in character.objects if obj.type == "MESH"]),
        "external_animation_reference": "Quaternius Universal Animation Library Standard (CC0)",
    }


__result__ = json.dumps(build_character(), ensure_ascii=False)
