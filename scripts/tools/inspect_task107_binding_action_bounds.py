"""Read-only Blender action bounds inspection for TASK_107 binding output."""

from __future__ import annotations

import argparse
import json
import pathlib
import sys

import bpy
from mathutils import Vector


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=pathlib.Path, required=True)
    parser.add_argument("--output", type=pathlib.Path, required=True)
    return parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])


def bounds(obj: bpy.types.Object, depsgraph: bpy.types.Depsgraph) -> dict:
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    try:
        values = [evaluated.matrix_world @ vertex.co for vertex in mesh.vertices]
        minimum = Vector((min(v[i] for v in values) for i in range(3)))
        maximum = Vector((max(v[i] for v in values) for i in range(3)))
        return {"min": list(minimum), "max": list(maximum), "size": list(maximum - minimum)}
    finally:
        evaluated.to_mesh_clear()


def main() -> int:
    args = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(args.input))
    armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH" and any(modifier.type == "ARMATURE" for modifier in obj.modifiers)]
    if len(armatures) != 1 or len(meshes) != 1:
        raise RuntimeError(f"expected one armature and one armature-deformed mesh, got {len(armatures)} / {len(meshes)}")
    armature = armatures[0]
    mesh = meshes[0]
    action_names = [action.name for action in bpy.data.actions]
    result = {"status": "completed", "input": str(args.input), "armature": armature.name, "mesh": mesh.name, "actions": action_names, "records": {}}
    scene = bpy.context.scene
    for requested in ["idle_Slot", "walk_Slot", "attack_Slot", "cast_Slot", "death_Slot"]:
        action = bpy.data.actions.get(requested)
        if action is None:
            result["records"][requested] = {"status": "missing"}
            continue
        if armature.animation_data is None:
            armature.animation_data_create()
        armature.animation_data.action = action
        scene.frame_start = int(action.frame_range[0])
        scene.frame_set(int((action.frame_range[0] + action.frame_range[1]) * 0.5))
        depsgraph = bpy.context.evaluated_depsgraph_get()
        result["records"][requested] = {"status": "completed", "frame": scene.frame_current, "bounds": bounds(mesh, depsgraph)}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(result, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
