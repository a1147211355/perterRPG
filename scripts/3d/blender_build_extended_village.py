"""Build the second validation asset family for the expanded Chinese fantasy village.

Run through Blender MCP with the existing starter asset library as the input blend.
Every generated collection is exported as an independent GLB and also kept in a
separate extended Blender library.
"""

import bpy
import json
import math
import os
from mathutils import Vector


PROJECT_ROOT = "E:/godot/project/peter-rpg"
ASSET_ROOT = f"{PROJECT_ROOT}/assets/3d/village"
EXTENDED_LIBRARY = f"{ASSET_ROOT}/CN_Village_Extended_Asset_Library.blend"


def material(name: str, color: tuple[float, float, float], roughness: float = 0.82, metallic: float = 0.0):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def clear_collection(name: str):
    collection = bpy.data.collections.get(name)
    if not collection:
        return
    for obj in list(collection.all_objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(collection)


def new_collection(name: str):
    clear_collection(name)
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    return collection


def move_to_collection(obj, collection):
    for owner in list(obj.users_collection):
        owner.objects.unlink(obj)
    collection.objects.link(obj)


def set_material(obj, mat):
    if obj.data and hasattr(obj.data, "materials"):
        obj.data.materials.clear()
        obj.data.materials.append(mat)


def bevel(obj, width: float = 0.06, segments: int = 2):
    if width <= 0:
        return
    modifier = obj.modifiers.new(name="SoftEdge", type="BEVEL")
    modifier.width = width
    modifier.segments = segments
    modifier.limit_method = "ANGLE"


def add_cube(collection, name, location, dimensions, mat, rotation=(0.0, 0.0, 0.0), edge=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.rotation_euler = rotation
    set_material(obj, mat)
    bevel(obj, edge)
    move_to_collection(obj, collection)
    return obj


def add_cylinder(collection, name, location, radius, depth, mat, vertices=16, rotation=(0.0, 0.0, 0.0), edge=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location)
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.rotation_euler = rotation
    set_material(obj, mat)
    bevel(obj, edge)
    move_to_collection(obj, collection)
    return obj


def add_ico(collection, name, location, dimensions, mat):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0, location=location)
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    set_material(obj, mat)
    move_to_collection(obj, collection)
    return obj


def roof_pair(collection, prefix, width, depth, roof_z, roof_mat, edge_mat, ridge_mat):
    angle = math.radians(20.0)
    half_piece = width * 0.52
    left = add_cube(
        collection,
        f"{prefix}_Roof_L",
        (-width * 0.24, 0.0, roof_z),
        (half_piece, depth, 0.34),
        roof_mat,
        rotation=(0.0, -angle, 0.0),
        edge=0.06,
    )
    right = add_cube(
        collection,
        f"{prefix}_Roof_R",
        (width * 0.24, 0.0, roof_z),
        (half_piece, depth, 0.34),
        roof_mat,
        rotation=(0.0, angle, 0.0),
        edge=0.06,
    )
    add_cube(collection, f"{prefix}_Roof_Ridge", (0.0, 0.0, roof_z + 0.58), (0.38, depth + 0.24, 0.4), ridge_mat, edge=0.05)
    add_cube(collection, f"{prefix}_Roof_Edge_Front", (0.0, -depth * 0.51, roof_z - 0.08), (width + 0.9, 0.18, 0.22), edge_mat, edge=0.04)
    return left, right


def building_shell(collection, prefix, width, depth, wall_mat, wood_mat, roof_mat, roof_edge_mat, door_mat, accent_mat, roof_z=4.0):
    add_cube(collection, f"{prefix}_Foundation", (0.0, 0.0, 0.18), (width, depth, 0.36), material("MAT_CN_Village_Stone_Light", (0.52, 0.55, 0.52)), edge=0.12)
    add_cube(collection, f"{prefix}_Plinth", (0.0, 0.0, 0.48), (width - 0.55, depth - 0.55, 0.25), material("MAT_CN_Village_Stone_Warm", (0.38, 0.37, 0.32)), edge=0.06)
    add_cube(collection, f"{prefix}_Body", (0.0, 0.0, 1.85), (width - 0.9, depth - 0.85, 2.7), wall_mat, edge=0.04)

    for x in (-width * 0.42, width * 0.42):
        for y in (-depth * 0.42, depth * 0.42):
            add_cube(collection, f"{prefix}_Post_{x}_{y}", (x, y, 1.9), (0.28, 0.28, 2.8), wood_mat, edge=0.04)
    for y in (-depth * 0.46, depth * 0.46):
        add_cube(collection, f"{prefix}_Beam_{y}", (0.0, y, 3.1), (width - 0.55, 0.25, 0.26), wood_mat, edge=0.04)

    add_cube(collection, f"{prefix}_Door", (0.0, -depth * 0.445, 1.48), (1.45, 0.12, 1.95), door_mat, edge=0.03)
    add_cube(collection, f"{prefix}_DoorHeader", (0.0, -depth * 0.47, 2.55), (1.9, 0.16, 0.2), wood_mat, edge=0.03)
    for x in (-width * 0.25, width * 0.25):
        add_cube(collection, f"{prefix}_Window_{x}", (x, -depth * 0.455, 1.95), (1.05, 0.08, 0.78), accent_mat, edge=0.03)
        add_cube(collection, f"{prefix}_WindowFrameV_{x}", (x, -depth * 0.49, 1.95), (0.08, 0.1, 0.9), wood_mat, edge=0.02)
        add_cube(collection, f"{prefix}_WindowFrameH_{x}", (x, -depth * 0.49, 1.95), (1.15, 0.1, 0.08), wood_mat, edge=0.02)

    add_cube(collection, f"{prefix}_Porch", (0.0, -depth * 0.53, 0.62), (3.3, 1.0, 0.18), wood_mat, edge=0.04)
    add_cube(collection, f"{prefix}_PorchRoof", (0.0, -depth * 0.56, 2.75), (3.8, 1.15, 0.2), roof_mat, edge=0.05)
    add_cube(collection, f"{prefix}_Sign", (0.0, -depth * 0.51, 3.0), (2.1, 0.1, 0.42), accent_mat, edge=0.03)
    roof_pair(collection, prefix, width + 1.5, depth + 1.35, roof_z, roof_mat, roof_edge_mat, roof_mat)


def make_residence_b(collection):
    building_shell(
        collection,
        "CN_Village_Building_Residence_B",
        8.6,
        6.8,
        material("MAT_CN_Village_Wall_Residence_B", (0.63, 0.45, 0.31)),
        material("MAT_CN_Village_Wood_RedBrown", (0.25, 0.09, 0.045)),
        material("MAT_CN_Village_Roof_GreenSlate", (0.08, 0.24, 0.23)),
        material("MAT_CN_Village_Roof_Edge_Gold", (0.56, 0.34, 0.08), metallic=0.18),
        material("MAT_CN_Village_Door_DeepRed", (0.30, 0.055, 0.035)),
        material("MAT_CN_Village_Window_Amber", (0.48, 0.27, 0.08), roughness=0.5),
        roof_z=4.05,
    )


def make_teahouse(collection):
    wall = material("MAT_CN_Village_Wall_TeaHouse", (0.77, 0.62, 0.40))
    wood = material("MAT_CN_Village_Wood_TeaHouse", (0.28, 0.12, 0.055))
    roof = material("MAT_CN_Village_Roof_TeaGreen", (0.06, 0.29, 0.27))
    edge = material("MAT_CN_Village_Roof_TeaEdge", (0.77, 0.55, 0.18), metallic=0.12)
    door = material("MAT_CN_Village_Door_TeaRed", (0.46, 0.07, 0.035))
    window = material("MAT_CN_Village_Window_TeaAmber", (0.62, 0.36, 0.12), roughness=0.45)
    building_shell(collection, "CN_Village_Building_TeaHouse", 10.2, 7.5, wall, wood, roof, edge, door, window, roof_z=4.2)
    for x in (-3.7, -1.25, 1.25, 3.7):
        add_cylinder(collection, f"CN_Village_Building_TeaHouse_VerandaPillar_{x}", (x, -4.25, 1.75), 0.13, 2.7, wood, vertices=12, edge=0.03)
    add_cube(collection, "CN_Village_Building_TeaHouse_TeaCounter", (0.0, -3.88, 1.0), (4.6, 0.55, 0.85), wood, edge=0.06)
    add_cube(collection, "CN_Village_Building_TeaHouse_CounterTop", (0.0, -3.9, 1.48), (4.9, 0.7, 0.16), edge, edge=0.03)
    add_cube(collection, "CN_Village_Building_TeaHouse_Sign", (0.0, -3.88, 3.25), (2.8, 0.1, 0.55), edge, edge=0.03)


def make_warehouse(collection):
    wall = material("MAT_CN_Village_Wall_Warehouse", (0.42, 0.30, 0.22))
    wood = material("MAT_CN_Village_Wood_Warehouse", (0.18, 0.075, 0.03))
    roof = material("MAT_CN_Village_Roof_Warehouse", (0.09, 0.13, 0.19))
    edge = material("MAT_CN_Village_Roof_WarehouseEdge", (0.32, 0.25, 0.17))
    door = material("MAT_CN_Village_Door_Warehouse", (0.17, 0.08, 0.035))
    window = material("MAT_CN_Village_Window_Warehouse", (0.13, 0.20, 0.21))
    building_shell(collection, "CN_Village_Building_Warehouse", 12.4, 8.8, wall, wood, roof, edge, door, window, roof_z=4.35)
    add_cube(collection, "CN_Village_Building_Warehouse_LargeDoor", (0.0, -4.0, 1.55), (3.9, 0.16, 2.35), door, edge=0.04)
    add_cube(collection, "CN_Village_Building_Warehouse_DoorHeader", (0.0, -4.12, 2.85), (4.5, 0.2, 0.3), wood, edge=0.03)
    for x in (-4.1, 4.1):
        add_cube(collection, f"CN_Village_Building_Warehouse_SideAwning_{x}", (x, 0.0, 2.55), (1.2, 5.2, 0.18), roof, edge=0.04)
    for x, y in [(-3.6, 3.3), (3.6, 3.3), (-4.2, 2.1), (4.2, 2.1)]:
        add_cube(collection, f"CN_Village_Building_Warehouse_Crate_{x}_{y}", (x, y, 0.45), (1.1, 1.0, 0.85), edge, edge=0.05)


def make_shrine(collection):
    wall = material("MAT_CN_Village_Wall_Shrine", (0.44, 0.19, 0.14))
    red = material("MAT_CN_Village_Wood_ShrineRed", (0.34, 0.035, 0.025))
    roof = material("MAT_CN_Village_Roof_Shrine", (0.12, 0.12, 0.18))
    edge = material("MAT_CN_Village_Roof_ShrineGold", (0.86, 0.50, 0.10), metallic=0.22)
    door = material("MAT_CN_Village_Door_Shrine", (0.16, 0.025, 0.02))
    window = material("MAT_CN_Village_Window_Shrine", (0.12, 0.31, 0.25))
    building_shell(collection, "CN_Village_Building_Shrine", 8.8, 6.9, wall, red, roof, edge, door, window, roof_z=4.2)
    add_cube(collection, "CN_Village_Building_Shrine_Signboard", (0.0, -3.62, 3.32), (2.7, 0.14, 0.6), edge, edge=0.03)
    add_cube(collection, "CN_Village_Building_Shrine_Step", (0.0, -3.95, 0.46), (3.2, 0.9, 0.18), edge, edge=0.04)
    for x in (-2.8, 2.8):
        add_cylinder(collection, f"CN_Village_Building_Shrine_FlagPole_{x}", (x, -3.6, 2.1), 0.07, 4.1, red, vertices=12)
        add_cube(collection, f"CN_Village_Building_Shrine_Flag_{x}", (x + 0.5, -3.6, 3.2), (0.9, 0.08, 0.55), edge, edge=0.02)


def make_extended_terrain(collection):
    grass = material("MAT_CN_Village_Grass_Extended", (0.19, 0.34, 0.18))
    grass_light = material("MAT_CN_Village_Grass_Meadow", (0.28, 0.45, 0.22))
    dirt = material("MAT_CN_Village_Path_Dirt", (0.33, 0.24, 0.15))
    stone = material("MAT_CN_Village_Path_Stone_Extended", (0.48, 0.50, 0.48))
    stone_edge = material("MAT_CN_Village_Stone_Border", (0.28, 0.30, 0.28))
    add_cube(collection, "CN_Village_Terrain_Extended_Base_A_GrassIsland", (0.0, 0.0, -0.28), (100.0, 70.0, 0.56), grass, edge=0.18)
    add_cube(collection, "CN_Village_Terrain_Extended_Base_A_MainRoad", (0.0, 0.0, 0.06), (8.0, 70.0, 0.12), dirt, edge=0.04)
    add_cube(collection, "CN_Village_Terrain_Extended_Base_A_CrossRoad", (0.0, -3.0, 0.10), (86.0, 7.0, 0.14), dirt, edge=0.04)
    add_cube(collection, "CN_Village_Terrain_Extended_Base_A_CentralPlaza", (0.0, -2.0, 0.18), (22.0, 17.0, 0.18), stone, edge=0.12)
    add_cube(collection, "CN_Village_Terrain_Extended_Base_A_NorthMeadow", (-29.0, 22.0, 0.05), (30.0, 18.0, 0.1), grass_light, edge=0.08)
    add_cube(collection, "CN_Village_Terrain_Extended_Base_A_WestMeadow", (-38.0, -15.0, 0.05), (18.0, 28.0, 0.1), grass_light, edge=0.08)
    for x in (-47.0, 47.0):
        add_cube(collection, f"CN_Village_Terrain_Extended_Base_A_Boundary_{x}", (x, 0.0, 0.22), (0.45, 70.0, 0.44), stone_edge, edge=0.08)
    for y in (-33.0, 33.0):
        add_cube(collection, f"CN_Village_Terrain_Extended_Base_A_Boundary_{y}", (0.0, y, 0.22), (100.0, 0.45, 0.44), stone_edge, edge=0.08)
    for x, y in [(-20, 10), (20, 10), (-28, -25), (30, -23), (42, 24), (-42, 24)]:
        add_cube(collection, f"CN_Village_Terrain_Extended_Base_A_StonePatch_{x}_{y}", (x, y, 0.13), (7.0, 4.0, 0.12), stone, edge=0.08)


def make_grass_patch(collection):
    grass = material("MAT_CN_Village_Grass_Patch", (0.23, 0.42, 0.18))
    grass_dark = material("MAT_CN_Village_Grass_Tuft_Dark", (0.10, 0.25, 0.09))
    grass_light = material("MAT_CN_Village_Grass_Tuft_Light", (0.45, 0.62, 0.20))
    add_cube(collection, "CN_Village_Terrain_GrassPatch_A_Base", (0.0, 0.0, 0.02), (20.0, 15.0, 0.12), grass, edge=0.1)
    for i, (x, y, scale) in enumerate([(-7, -4, 1.0), (-2, 3, 0.8), (4, -2, 1.2), (7, 4, 0.9), (0, -6, 0.7), (-6, 6, 0.7)]):
        add_cylinder(collection, f"CN_Village_Terrain_GrassPatch_A_Tuft_{i}", (x, y, 0.28), 0.18 * scale, 0.55 * scale, grass_dark, vertices=8, rotation=(0.0, math.radians(-15 + i * 6), 0.0))
        add_ico(collection, f"CN_Village_Terrain_GrassPatch_A_Leaf_{i}", (x + 0.12, y, 0.55 * scale), (0.28 * scale, 0.16 * scale, 0.75 * scale), grass_light)


def make_stream(collection):
    bank = material("MAT_CN_Village_StreamBank", (0.24, 0.36, 0.19))
    bank_stone = material("MAT_CN_Village_StreamStone", (0.38, 0.40, 0.36))
    water = material("MAT_CN_Village_Water_Stream", (0.05, 0.35, 0.47), roughness=0.28)
    water_light = material("MAT_CN_Village_Water_StreamLight", (0.12, 0.55, 0.62), roughness=0.22)
    add_cube(collection, "CN_Village_Water_StreamSegment_A_BankBase", (0.0, 0.0, 0.02), (34.0, 8.4, 0.16), bank, edge=0.12)
    add_cube(collection, "CN_Village_Water_StreamSegment_A_Water", (0.0, 0.0, 0.16), (33.4, 4.8, 0.10), water, edge=0.18)
    add_cube(collection, "CN_Village_Water_StreamSegment_A_FlowRibbon", (0.0, -0.65, 0.225), (29.0, 0.42, 0.035), water_light, edge=0.12)
    add_cube(collection, "CN_Village_Water_StreamSegment_A_FlowRibbon2", (-4.0, 0.75, 0.23), (20.0, 0.28, 0.035), water_light, edge=0.1)
    for i, x in enumerate((-13.5, -8.5, 6.2, 12.8)):
        for side in (-1, 1):
            add_ico(collection, f"CN_Village_Water_StreamSegment_A_Rock_{i}_{side}", (x, side * 3.35, 0.28), (1.0, 0.75, 0.55), bank_stone)


def make_pond(collection):
    bank = material("MAT_CN_Village_PondBank", (0.27, 0.40, 0.20))
    bank_stone = material("MAT_CN_Village_PondStone", (0.42, 0.44, 0.39))
    water = material("MAT_CN_Village_Water_Pond", (0.035, 0.25, 0.40), roughness=0.24)
    water_light = material("MAT_CN_Village_Water_PondLight", (0.10, 0.48, 0.58), roughness=0.2)
    outer = add_cylinder(collection, "CN_Village_Water_Pond_A_Bank", (0.0, 0.0, 0.08), 1.0, 0.22, bank, vertices=48, edge=0.1)
    outer.dimensions = (23.0, 15.0, 0.22)
    bpy.context.view_layer.objects.active = outer
    outer.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    inner = add_cylinder(collection, "CN_Village_Water_Pond_A_Water", (0.0, 0.0, 0.23), 1.0, 0.08, water, vertices=48, edge=0.08)
    inner.dimensions = (20.8, 12.8, 0.08)
    bpy.context.view_layer.objects.active = inner
    inner.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    add_cube(collection, "CN_Village_Water_Pond_A_Glint", (-2.0, -1.2, 0.285), (7.0, 0.22, 0.035), water_light, edge=0.1)
    for i, (x, y) in enumerate([(-8, -2.8), (-6, 4.8), (3, 6.1), (8.2, 1.5), (7.5, -4.0), (-1, -6.0)]):
        add_ico(collection, f"CN_Village_Water_Pond_A_Rock_{i}", (x, y, 0.3), (1.2, 0.9, 0.62), bank_stone)


def make_wood_bridge(collection):
    wood = material("MAT_CN_Village_WoodBridge_Warm", (0.28, 0.10, 0.035))
    wood_light = material("MAT_CN_Village_WoodBridge_Rail", (0.48, 0.23, 0.07))
    roof = material("MAT_CN_Village_Roof_WoodBridge", (0.09, 0.18, 0.20))
    stone = material("MAT_CN_Village_WoodBridge_Stone", (0.42, 0.42, 0.36))
    add_cube(collection, "CN_Village_Structure_WoodBridge_A_Deck", (0.0, 0.0, 0.68), (6.0, 8.0, 0.42), wood, edge=0.08)
    for x in (-2.6, 2.6):
        add_cube(collection, f"CN_Village_Structure_WoodBridge_A_Rail_{x}", (x, 0.0, 1.65), (0.22, 8.1, 0.18), wood_light, edge=0.04)
        for y in (-3.2, -1.0, 1.0, 3.2):
            add_cylinder(collection, f"CN_Village_Structure_WoodBridge_A_Post_{x}_{y}", (x, y, 1.15), 0.13, 1.6, wood, vertices=12, edge=0.03)
    add_cube(collection, "CN_Village_Structure_WoodBridge_A_RoofBeam", (0.0, 0.0, 3.55), (5.8, 8.3, 0.22), wood, edge=0.04)
    roof_pair(collection, "CN_Village_Structure_WoodBridge_A", 6.8, 8.8, 3.75, roof, wood_light, roof)
    for x in (-2.8, 2.8):
        add_ico(collection, f"CN_Village_Structure_WoodBridge_A_StoneFoot_{x}", (x, 0.0, 0.24), (0.9, 7.0, 0.48), stone)


def make_reeds(collection):
    stem = material("MAT_CN_Village_ReedStem", (0.24, 0.34, 0.08))
    leaf = material("MAT_CN_Village_ReedLeaf", (0.48, 0.58, 0.14))
    for i, (x, y, lean) in enumerate([(-1.0, 0.0, -10), (0.0, 0.3, 4), (1.0, -0.2, 12), (2.0, 0.4, -5), (-2.0, -0.4, 8)]):
        add_cylinder(collection, f"CN_Village_Nature_Reed_A_Stem_{i}", (x, y, 1.0), 0.055, 2.0, stem, vertices=8, rotation=(math.radians(lean), math.radians(lean * 0.35), 0.0))
        add_cube(collection, f"CN_Village_Nature_Reed_A_Leaf_{i}", (x + 0.1, y, 1.78), (0.12, 0.65, 0.9), leaf, rotation=(math.radians(lean), 0.0, math.radians(lean * 0.5)), edge=0.02)


def collection_bounds(collection):
    meshes = [obj for obj in collection.all_objects if obj.type == "MESH"]
    if not meshes:
        return [0.0, 0.0, 0.0]
    minimum = Vector((1e9, 1e9, 1e9))
    maximum = Vector((-1e9, -1e9, -1e9))
    for obj in meshes:
        for corner in obj.bound_box:
            point = obj.matrix_world @ Vector(corner)
            minimum.x = min(minimum.x, point.x)
            minimum.y = min(minimum.y, point.y)
            minimum.z = min(minimum.z, point.z)
            maximum.x = max(maximum.x, point.x)
            maximum.y = max(maximum.y, point.y)
            maximum.z = max(maximum.z, point.z)
    return [round(value, 3) for value in (maximum - minimum)]


def export_collection(collection, relative_path):
    output_path = f"{ASSET_ROOT}/{relative_path}"
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    selected = [obj for obj in collection.all_objects if obj.type == "MESH"]
    for obj in selected:
        obj.select_set(True)
    if selected:
        bpy.context.view_layer.objects.active = selected[0]
    bpy.ops.export_scene.gltf(
        filepath=output_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    bpy.ops.object.select_all(action="DESELECT")
    return output_path


generated = [
    "CN_Village_Terrain_Extended_Base_A",
    "CN_Village_Terrain_GrassPatch_A",
    "CN_Village_Water_StreamSegment_A",
    "CN_Village_Water_Pond_A",
    "CN_Village_Structure_WoodBridge_A",
    "CN_Village_Building_Residence_B",
    "CN_Village_Building_TeaHouse_A",
    "CN_Village_Building_Warehouse_A",
    "CN_Village_Building_Shrine_A",
    "CN_Village_Nature_Reed_A",
]
collections = {name: new_collection(name) for name in generated}

make_extended_terrain(collections["CN_Village_Terrain_Extended_Base_A"])
make_grass_patch(collections["CN_Village_Terrain_GrassPatch_A"])
make_stream(collections["CN_Village_Water_StreamSegment_A"])
make_pond(collections["CN_Village_Water_Pond_A"])
make_wood_bridge(collections["CN_Village_Structure_WoodBridge_A"])
make_residence_b(collections["CN_Village_Building_Residence_B"])
make_teahouse(collections["CN_Village_Building_TeaHouse_A"])
make_warehouse(collections["CN_Village_Building_Warehouse_A"])
make_shrine(collections["CN_Village_Building_Shrine_A"])
make_reeds(collections["CN_Village_Nature_Reed_A"])

exports = {
    "CN_Village_Terrain_Extended_Base_A": "terrain/CN_Village_Terrain_Extended_Base_A.glb",
    "CN_Village_Terrain_GrassPatch_A": "terrain/CN_Village_Terrain_GrassPatch_A.glb",
    "CN_Village_Water_StreamSegment_A": "terrain/CN_Village_Water_StreamSegment_A.glb",
    "CN_Village_Water_Pond_A": "terrain/CN_Village_Water_Pond_A.glb",
    "CN_Village_Structure_WoodBridge_A": "structures/CN_Village_Structure_WoodBridge_A.glb",
    "CN_Village_Building_Residence_B": "houses/CN_Village_Building_Residence_B.glb",
    "CN_Village_Building_TeaHouse_A": "houses/CN_Village_Building_TeaHouse_A.glb",
    "CN_Village_Building_Warehouse_A": "houses/CN_Village_Building_Warehouse_A.glb",
    "CN_Village_Building_Shrine_A": "houses/CN_Village_Building_Shrine_A.glb",
    "CN_Village_Nature_Reed_A": "nature/CN_Village_Nature_Reed_A.glb",
}
asset_files = {name: f"{ASSET_ROOT}/{path}" for name, path in exports.items()}

blend_exports = {
    "CN_Village_Terrain_Extended_Base_A": "terrain/CN_Village_Terrain_Extended_Base_A.blend",
    "CN_Village_Terrain_GrassPatch_A": "terrain/CN_Village_Terrain_GrassPatch_A.blend",
    "CN_Village_Water_StreamSegment_A": "terrain/CN_Village_Water_StreamSegment_A.blend",
    "CN_Village_Water_Pond_A": "terrain/CN_Village_Water_Pond_A.blend",
    "CN_Village_Structure_WoodBridge_A": "structures/CN_Village_Structure_WoodBridge_A.blend",
    "CN_Village_Building_Residence_B": "houses/CN_Village_Building_Residence_B.blend",
    "CN_Village_Building_TeaHouse_A": "houses/CN_Village_Building_TeaHouse_A.blend",
    "CN_Village_Building_Warehouse_A": "houses/CN_Village_Building_Warehouse_A.blend",
    "CN_Village_Building_Shrine_A": "houses/CN_Village_Building_Shrine_A.blend",
    "CN_Village_Nature_Reed_A": "nature/CN_Village_Nature_Reed_A.blend",
}
blend_files = {name: f"{ASSET_ROOT}/{path}" for name, path in blend_exports.items()}


def save_individual_blend_sources(paths: dict[str, str]):
    """Save each generated collection as a standalone Blender source file.

    The live Blender bridge does not reliably expose context.object/selected_objects,
    so this uses collection linking only and leaves GLB export to the MCP endpoint.
    """
    scene_root = bpy.context.scene.collection
    original_children = list(scene_root.children)
    for collection_name, output_path in paths.items():
        target = bpy.data.collections.get(collection_name)
        if target is None:
            raise RuntimeError(f"missing generated collection: {collection_name}")
        for child in list(scene_root.children):
            if child != target:
                scene_root.children.unlink(child)
        os.makedirs(os.path.dirname(output_path), exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=output_path)
        linked_names = {child.name for child in scene_root.children}
        for child in original_children:
            if child.name not in linked_names:
                scene_root.children.link(child)
    bpy.ops.wm.save_as_mainfile(filepath=EXTENDED_LIBRARY)

# GLB export is intentionally performed by the Blender MCP export endpoint after
# each collection is isolated. This avoids relying on a desktop-only context
# attribute inside Blender 5.2's glTF operator when this script runs via bridge.
bpy.ops.wm.save_as_mainfile(filepath=EXTENDED_LIBRARY)
save_individual_blend_sources(blend_files)

__result__ = json.dumps(
    {
        "status": "success",
        "asset_count": len(asset_files),
        "extended_library": EXTENDED_LIBRARY,
        "source_blends": blend_files,
        "assets": {
            name: {"file": asset_files[name], "dimensions_m": collection_bounds(collections[name])}
            for name in asset_files
        },
        "area_m2": 7000.0,
        "style": "WOW-inspired Chinese fantasy 3D, non-chibi, pure Chinese elements",
    },
    ensure_ascii=False,
)
