import bpy
import json
import math
import sys
from mathutils import Vector
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
TASK_DIR = ROOT / "assets" / "source" / "environment" / "validation" / "task_076"
OUTPUT_DIR = TASK_DIR / "game_ready_glb"
REPORT_PATH = TASK_DIR / "reports" / "conversion" / "TASK_082_tree_water_structured_conversion.json"

TREE_SOURCES = {
    "vegetation_bamboo_cluster_a_validation_01": "bamboo",
    "vegetation_broadleaf_tree_a_validation_01": "broadleaf",
    "vegetation_willow_tree_a_validation_01": "willow",
    "vegetation_withered_tree_a_validation_01": "withered",
}

WATER_SOURCES = {
    "water_stream_segment_a_validation_01": "segment",
    "water_stream_bend_bank_a_validation_01": "bend",
    "water_waterfall_edge_a_validation_01": "waterfall",
}

LOD_LEVELS = (0, 1, 2)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def link_object(obj, parent=None):
    bpy.context.collection.objects.link(obj)
    if parent is not None:
        obj.parent = parent
    return obj


def make_material(name, color, roughness=0.8, metallic=0.0):
    material = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    principled = nodes.get("Principled BSDF")
    principled.inputs["Base Color"].default_value = (*color, 1.0)
    principled.inputs["Roughness"].default_value = roughness
    principled.inputs["Metallic"].default_value = metallic
    return material


def assign_material(obj, material):
    obj.data.materials.clear()
    obj.data.materials.append(material)
    return obj


def add_cylinder_between(name, start, end, radius, material, parent, vertices=8):
    start = Vector(start)
    end = Vector(end)
    direction = end - start
    obj = bpy.data.meshes.new(name + "Mesh")
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=direction.length, location=(start + end) * 0.5)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Vector((0.0, 0.0, 1.0)).rotation_difference(direction.normalized())
    obj.parent = parent
    assign_material(obj, material)
    return obj


def add_cylinder(name, radius, depth, location, material, parent, vertices=8):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    assign_material(obj, material)
    return obj


def add_ico(name, location, scale, material, parent, subdivisions=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1.0, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.parent = parent
    assign_material(obj, material)
    return obj


def add_box(name, location, dimensions, material, parent, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.parent = parent
    assign_material(obj, material)
    if bevel > 0.0:
        modifier = obj.modifiers.new("SoftLowPolyEdges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 1
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    return obj


def add_grid_plane(name, points, material, parent):
    mesh = bpy.data.meshes.new(name + "Mesh")
    vertices = [(float(point.x), float(point.y), float(point.z)) for point in points]
    faces = []
    for index in range(len(points) - 1):
        faces.append((index, index + 1, index + 1 + len(points), index + len(points)))
    # The caller passes two parallel rows: row A followed by row B.
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    assign_material(obj, material)
    return obj


def add_strip(name, row_a, row_b, material, parent):
    if len(row_a) != len(row_b) or len(row_a) < 2:
        raise ValueError("strip needs two rows of at least two points")
    mesh = bpy.data.meshes.new(name + "Mesh")
    vertices = [(float(point.x), float(point.y), float(point.z)) for point in row_a + row_b]
    faces = []
    count = len(row_a)
    for index in range(count - 1):
        faces.append((index, index + 1, count + index + 1, count + index))
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    assign_material(obj, material)
    return obj


def add_plane(name, corners, material, parent):
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata([(float(point.x), float(point.y), float(point.z)) for point in corners], [], [(0, 1, 2, 3)])
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    assign_material(obj, material)
    return obj


def make_root(name, asset_id, source_path, kind, lod):
    root = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(root)
    root["asset_id"] = asset_id
    root["status"] = "validation"
    root["source_reference"] = str(source_path)
    root["runtime_kind"] = kind
    root["lod_level"] = lod
    root["collision_policy"] = "trunk_only" if kind == "tree" else "area_query_non_walkable"
    return root


def tree_materials(variant):
    trunk = make_material("M_%s_Trunk" % variant, (0.25, 0.14, 0.07), 0.9)
    if variant == "bamboo":
        branch = make_material("M_Bamboo_Culm", (0.20, 0.43, 0.15), 0.76)
        foliage = make_material("M_Bamboo_Leaves", (0.29, 0.55, 0.18), 0.78)
        foliage_alt = make_material("M_Bamboo_Leaves_Light", (0.42, 0.65, 0.24), 0.78)
    elif variant == "willow":
        branch = make_material("M_Willow_Branch", (0.28, 0.20, 0.12), 0.86)
        foliage = make_material("M_Willow_Leaves", (0.31, 0.49, 0.20), 0.80)
        foliage_alt = make_material("M_Willow_Leaves_Light", (0.45, 0.62, 0.28), 0.80)
    elif variant == "withered":
        branch = make_material("M_Withered_Branch", (0.24, 0.16, 0.10), 0.92)
        foliage = make_material("M_Withered_Leaves", (0.40, 0.33, 0.18), 0.90)
        foliage_alt = make_material("M_Withered_Leaves_Light", (0.53, 0.43, 0.21), 0.90)
    else:
        branch = make_material("M_Broadleaf_Branch", (0.30, 0.18, 0.10), 0.88)
        foliage = make_material("M_Broadleaf_Leaves", (0.21, 0.40, 0.16), 0.80)
        foliage_alt = make_material("M_Broadleaf_Leaves_Light", (0.34, 0.54, 0.22), 0.80)
    return trunk, branch, foliage, foliage_alt


def build_tree(variant, asset_id, source_path, lod):
    reset_scene()
    root = make_root("TreeRoot", asset_id, source_path, "tree", lod)
    trunk, branch, foliage, foliage_alt = tree_materials(variant)
    branch_vertices = 6 if lod >= 1 else 8
    foliage_subdivisions = 1 if lod <= 1 else 0
    if variant == "bamboo":
        culm_count = 3 if lod == 0 else 2 if lod == 1 else 1
        for index in range(culm_count):
            x = (index - (culm_count - 1) * 0.5) * 0.34
            height = 3.0 - abs(index - (culm_count - 1) * 0.5) * 0.18
            culm = add_cylinder("BambooCulm_%02d" % index, 0.095, height, (x, 0.0, height * 0.5), branch, root, branch_vertices)
            culm["part"] = "trunk_branch"
            for node_index in range(1, 5 if lod == 0 else 4 if lod == 1 else 3):
                ring = add_cylinder("BambooNode_%02d_%02d" % (index, node_index), 0.108, 0.045, (x, 0.0, height * node_index / 5.0), foliage_alt, root, branch_vertices)
                ring["part"] = "trunk_branch"
        leaf_count = 6 if lod == 0 else 4 if lod == 1 else 2
        for index in range(leaf_count):
            angle = math.radians(index * (360.0 / leaf_count))
            loc = (math.cos(angle) * 0.42, math.sin(angle) * 0.32, 2.25 + 0.12 * (index % 2))
            leaf = add_ico("FoliageCluster_%02d" % index, loc, (0.48, 0.14, 0.10), foliage if index % 2 else foliage_alt, root, foliage_subdivisions)
            leaf["part"] = "foliage_cluster"
    else:
        trunk_obj = add_cylinder("TreeTrunk", 0.24, 2.75, (0.0, 0.0, 1.375), trunk, root, branch_vertices)
        trunk_obj["part"] = "trunk_branch"
        if lod == 0:
            branch_specs = [
                ((0.0, 0.0, 1.65), (0.88, 0.10, 2.65)),
                ((0.0, 0.0, 1.95), (-0.78, 0.15, 2.58)),
                ((0.0, 0.0, 2.25), (0.18, 0.78, 2.95)),
            ]
        elif lod == 1:
            branch_specs = [
                ((0.0, 0.0, 1.75), (0.78, 0.12, 2.55)),
                ((0.0, 0.0, 2.10), (-0.65, 0.10, 2.48)),
            ]
        else:
            branch_specs = [((0.0, 0.0, 1.85), (0.62, 0.0, 2.45))]
        if variant == "willow":
            branch_specs = [
                ((0.0, 0.0, 1.8), (0.82, 0.0, 2.50)),
                ((0.0, 0.0, 2.1), (-0.78, 0.08, 2.42)),
            ][:len(branch_specs)]
        elif variant == "withered":
            branch_specs = [
                ((0.0, 0.0, 1.75), (0.85, 0.05, 2.75)),
                ((0.0, 0.0, 2.10), (-0.76, 0.08, 2.62)),
            ][:len(branch_specs)]
        for index, (start, end) in enumerate(branch_specs):
            branch_obj = add_cylinder_between("MainBranch_%02d" % index, start, end, 0.105, branch, root, branch_vertices)
            branch_obj["part"] = "trunk_branch"

        if variant == "withered":
            foliage_count = 2 if lod == 0 else 1 if lod == 1 else 0
        elif variant == "willow":
            foliage_count = 6 if lod == 0 else 4 if lod == 1 else 2
        else:
            foliage_count = 5 if lod == 0 else 3 if lod == 1 else 1
        for index in range(foliage_count):
            angle = math.radians(index * (360.0 / max(foliage_count, 1)))
            if variant == "willow":
                loc = (math.cos(angle) * 0.72, math.sin(angle) * 0.56, 2.58 - 0.10 * (index % 3))
                scale = (0.42, 0.25, 0.78)
            elif variant == "withered":
                loc = (math.cos(angle) * 0.68, math.sin(angle) * 0.40, 2.70)
                scale = (0.28, 0.20, 0.34)
            else:
                loc = (math.cos(angle) * 0.48, math.sin(angle) * 0.40, 2.72 + 0.10 * (index % 2))
                scale = (0.70 if index == 0 else 0.55, 0.56, 0.58)
            leaf = add_ico("FoliageCluster_%02d" % index, loc, scale, foliage if index % 2 else foliage_alt, root, foliage_subdivisions)
            leaf["part"] = "foliage_cluster"

    return root


def water_materials():
    riverbed = make_material("M_Riverbed", (0.29, 0.26, 0.19), 0.92)
    bank = make_material("M_BankEdge", (0.45, 0.34, 0.22), 0.88)
    water = make_material("M_WaterSurface", (0.08, 0.32, 0.38), 0.25, 0.05)
    foam = make_material("M_Foam", (0.68, 0.82, 0.75), 0.45)
    waterfall = make_material("M_WaterfallSheet", (0.12, 0.42, 0.47), 0.28, 0.02)
    return riverbed, bank, water, foam, waterfall


def build_water(kind, asset_id, source_path, lod):
    reset_scene()
    root = make_root("WaterModule", asset_id, source_path, "water", lod)
    riverbed, bank, water, foam, waterfall = water_materials()
    samples = 9 if lod == 0 else 5 if lod == 1 else 3
    if kind == "bend":
        center_radius = 4.0
        inner_water = 2.8
        outer_water = 5.2
        inner_bank = 2.35
        outer_bank = 5.65
        water_inner, water_outer, bed_inner, bed_outer, bank_inner, bank_outer = [], [], [], [], [], []
        foam_inner, foam_outer = [], []
        for index in range(samples):
            angle = math.radians(index * 90.0 / (samples - 1))
            radial = Vector((math.cos(angle), math.sin(angle), 0.0))
            water_inner.append(radial * inner_water + Vector((0.0, 0.0, 0.10)))
            water_outer.append(radial * outer_water + Vector((0.0, 0.0, 0.10)))
            bed_inner.append(radial * (inner_water - 0.25) + Vector((0.0, 0.0, -0.08)))
            bed_outer.append(radial * (outer_water + 0.25) + Vector((0.0, 0.0, -0.08)))
            bank_inner.append(radial * inner_bank + Vector((0.0, 0.0, 0.18)))
            bank_outer.append(radial * outer_bank + Vector((0.0, 0.0, 0.18)))
            foam_inner.append(radial * (inner_water + 0.04) + Vector((0.0, 0.0, 0.17)))
            foam_outer.append(radial * (outer_water - 0.04) + Vector((0.0, 0.0, 0.17)))
        add_strip("Riverbed", bed_inner, bed_outer, riverbed, root)["part"] = "riverbed"
        add_strip("WaterSurface", water_inner, water_outer, water, root)["part"] = "water_surface"
        add_strip("BankEdge_Inner", bank_inner, bed_inner, bank, root)["part"] = "bank_edge"
        add_strip("BankEdge_Outer", bed_outer, bank_outer, bank, root)["part"] = "bank_edge"
        for index in range(samples - 1):
            add_strip("FoamInner_%02d" % index, [foam_inner[index], foam_inner[index + 1]], [water_inner[index], water_inner[index + 1]], foam, root)["part"] = "foam"
    elif kind == "waterfall":
        add_box("Riverbed", (0.0, 0.0, -0.08), (5.0, 2.8, 0.22), riverbed, root, 0.08)["part"] = "riverbed"
        add_box("BankEdge_L", (0.0, -1.75, 0.22), (5.0, 0.45, 0.55), bank, root, 0.08)["part"] = "bank_edge"
        add_box("BankEdge_R", (0.0, 1.75, 0.22), (5.0, 0.45, 0.55), bank, root, 0.08)["part"] = "bank_edge"
        add_plane("WaterSurface", [Vector((-2.5, -1.35, 0.10)), Vector((2.5, -1.35, 0.10)), Vector((2.5, 1.35, 0.10)), Vector((-2.5, 1.35, 0.10))], water, root)["part"] = "water_surface"
        add_plane("WaterfallSheet", [Vector((-2.0, 1.20, 0.18)), Vector((2.0, 1.20, 0.18)), Vector((2.0, 1.20, -2.2)), Vector((-2.0, 1.20, -2.2))], waterfall, root)["part"] = "waterfall_sheet"
        if lod < 2:
            add_plane("FoamPool", [Vector((-2.0, 0.55, 0.16)), Vector((2.0, 0.55, 0.16)), Vector((2.0, 1.05, 0.16)), Vector((-2.0, 1.05, 0.16))], foam, root)["part"] = "foam"
    else:
        length = 8.0
        width = 3.0
        add_box("Riverbed", (0.0, 0.0, -0.08), (length, width + 0.5, 0.22), riverbed, root, 0.08)["part"] = "riverbed"
        add_box("BankEdge_L", (0.0, -(width * 0.5 + 0.42), 0.22), (length, 0.45, 0.55), bank, root, 0.08)["part"] = "bank_edge"
        add_box("BankEdge_R", (0.0, width * 0.5 + 0.42, 0.22), (length, 0.45, 0.55), bank, root, 0.08)["part"] = "bank_edge"
        add_plane("WaterSurface", [Vector((-length * 0.5, -width * 0.5, 0.10)), Vector((length * 0.5, -width * 0.5, 0.10)), Vector((length * 0.5, width * 0.5, 0.10)), Vector((-length * 0.5, width * 0.5, 0.10))], water, root)["part"] = "water_surface"
        if lod < 2:
            add_plane("FoamEdge_L", [Vector((-length * 0.5, -width * 0.5, 0.16)), Vector((length * 0.5, -width * 0.5, 0.16)), Vector((length * 0.5, -width * 0.5 + 0.18, 0.16)), Vector((-length * 0.5, -width * 0.5 + 0.18, 0.16))], foam, root)["part"] = "foam"
            add_plane("FoamEdge_R", [Vector((-length * 0.5, width * 0.5 - 0.18, 0.16)), Vector((length * 0.5, width * 0.5 - 0.18, 0.16)), Vector((length * 0.5, width * 0.5, 0.16)), Vector((-length * 0.5, width * 0.5, 0.16))], foam, root)["part"] = "foam"
    return root


def select_hierarchy(root):
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for obj in root.children_recursive:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = root


def export_glb(path, root):
    select_hierarchy(root)
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
        export_texcoords=True,
        export_normals=True,
        export_animations=False,
        export_cameras=False,
        export_lights=False,
    )


def mesh_stats(root):
    meshes = [obj for obj in root.children_recursive if obj.type == "MESH"]
    return {
        "mesh_objects": len(meshes),
        "vertices": sum(len(obj.data.vertices) for obj in meshes),
        "triangles": sum(sum(len(poly.vertices) - 2 for poly in obj.data.polygons) for obj in meshes),
        "parts": sorted({str(obj.get("part", "")) for obj in meshes if obj.get("part")}),
    }


def build_outputs():
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    records = []
    for slug, variant in TREE_SOURCES.items():
        source_path = TASK_DIR / "game_ready_glb" / (slug + "_game_ready_lod0.glb")
        for lod in LOD_LEVELS:
            root = build_tree(variant, "art.validation.environment.%s.structured" % slug, source_path, lod)
            output = OUTPUT_DIR / (slug + "_structured_game_ready_lod%d.glb" % lod)
            stats = mesh_stats(root)
            export_glb(output, root)
            records.append({"asset_id": "art.validation.environment.%s.structured" % slug, "kind": "tree", "variant": variant, "lod": lod, "source": str(source_path.relative_to(ROOT)).replace("\\", "/"), "output": str(output.relative_to(ROOT)).replace("\\", "/"), "status": "review_required", "stats": stats, "file_bytes": output.stat().st_size})
    for slug, variant in WATER_SOURCES.items():
        source_path = TASK_DIR / "game_ready_glb" / (slug + "_game_ready_lod0.glb")
        for lod in LOD_LEVELS:
            root = build_water(variant, "art.validation.environment.%s.structured" % slug, source_path, lod)
            output = OUTPUT_DIR / (slug + "_structured_game_ready_lod%d.glb" % lod)
            stats = mesh_stats(root)
            export_glb(output, root)
            records.append({"asset_id": "art.validation.environment.%s.structured" % slug, "kind": "water", "variant": variant, "lod": lod, "source": str(source_path.relative_to(ROOT)).replace("\\", "/"), "output": str(output.relative_to(ROOT)).replace("\\", "/"), "status": "review_required", "stats": stats, "file_bytes": output.stat().st_size})
    REPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    REPORT_PATH.write_text(json.dumps({"blender_version": bpy.app.version_string, "status": "review_required", "records": records}, ensure_ascii=False, indent=2), encoding="utf-8")
    print("TREE_WATER_STRUCTURED_CONVERSION_PASS records=%d report=%s" % (len(records), REPORT_PATH))


def main():
    build_outputs()


if __name__ == "__main__":
    main()
