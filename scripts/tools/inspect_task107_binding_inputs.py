"""Read-only Blender inspection for TASK_107 clothing binding inputs.

This script does not write or modify either source GLB.  It records object
transforms, world-space bounds, vertex-group/skeleton information, and bone
rest bounds so a binding validation can be planned against the accepted
TASK_106 body master.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import sys

import bpy
from mathutils import Vector


def _bounds(obj: bpy.types.Object) -> dict:
    corners = [obj.matrix_world @ Vector(corner) for corner in obj.bound_box]
    minimum = [min(v[i] for v in corners) for i in range(3)]
    maximum = [max(v[i] for v in corners) for i in range(3)]
    return {
        "min": minimum,
        "max": maximum,
        "size": [maximum[i] - minimum[i] for i in range(3)],
    }


def _object_record(obj: bpy.types.Object) -> dict:
    record = {
        "name": obj.name,
        "type": obj.type,
        "parent": obj.parent.name if obj.parent else "",
        "location": list(obj.location),
        "rotation_euler": list(obj.rotation_euler),
        "scale": list(obj.scale),
        "dimensions": list(obj.dimensions),
        "bounds_world": _bounds(obj),
    }
    if obj.type == "MESH":
        world_vertices = [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]
        z_values = [vertex.z for vertex in world_vertices]
        z_min = min(z_values) if z_values else 0.0
        z_max = max(z_values) if z_values else 0.0
        bins = []
        for index in range(10):
            lo = z_min + (z_max - z_min) * index / 10.0
            hi = z_min + (z_max - z_min) * (index + 1) / 10.0
            sample = [vertex for vertex in world_vertices if lo <= vertex.z <= hi]
            if sample:
                bins.append({
                    "z_range": [lo, hi],
                    "count": len(sample),
                    "x_range": [min(v.x for v in sample), max(v.x for v in sample)],
                    "y_range": [min(v.y for v in sample), max(v.y for v in sample)],
                })
        record["vertex_z_profile"] = bins
        record.update({
            "vertices": len(obj.data.vertices),
            "polygons": len(obj.data.polygons),
            "materials": [m.name if m else "" for m in obj.data.materials],
            "vertex_groups": [group.name for group in obj.vertex_groups],
            "modifiers": [modifier.type for modifier in obj.modifiers],
        })
    if obj.type == "ARMATURE":
        record["bones"] = [
            {
                "name": bone.name,
                "parent": bone.parent.name if bone.parent else "",
                "head": list(bone.head_local),
                "tail": list(bone.tail_local),
                "use_deform": bone.use_deform,
            }
            for bone in obj.data.bones
        ]
        record["animation_data_action"] = (
            obj.animation_data.action.name if obj.animation_data and obj.animation_data.action else ""
        )
    return record


def _import(path: pathlib.Path, collection_name: str) -> dict:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    imported = [obj for obj in bpy.data.objects if obj not in before]
    collection = bpy.data.collections.new(collection_name)
    bpy.context.scene.collection.children.link(collection)
    for obj in imported:
        for parent in list(obj.users_collection):
            parent.objects.unlink(obj)
        collection.objects.link(obj)
    return {
        "path": str(path),
        "objects": [_object_record(obj) for obj in imported],
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--body", type=pathlib.Path, required=True)
    parser.add_argument("--cloth", type=pathlib.Path, required=True)
    parser.add_argument("--output", type=pathlib.Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])

    bpy.ops.wm.read_factory_settings(use_empty=True)
    result = {
        "status": "completed_read_only_inspection",
        "body": _import(args.body, "TASK_106_body_input"),
        "cloth": _import(args.cloth, "TASK_107_cloth_top_input"),
        "blender_version": bpy.app.version_string,
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(result, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
