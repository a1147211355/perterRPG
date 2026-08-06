"""Quality-preserving static GLB simplification executed inside Blender.

The script imports one static GLB, applies Blender's quadric-error collapse
modifier, preserves the imported material/UV layers and exports a new GLB.
It never overwrites the source and writes a machine-readable audit report.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import pathlib
import sys

import bpy
import bmesh
from mathutils import Vector


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1 :] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=pathlib.Path, required=True)
    parser.add_argument("--output", type=pathlib.Path, required=True)
    parser.add_argument("--report", type=pathlib.Path, required=True)
    parser.add_argument("--target-triangles", type=int, required=True)
    parser.add_argument("--mode", choices=("collapse", "unsubdivide", "dissolve"), default="collapse")
    parser.add_argument("--iterations", type=int, default=2)
    parser.add_argument("--angle-degrees", type=float, default=5.0)
    return parser.parse_args(argv)


def sha256(path: pathlib.Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def mesh_triangles(obj: bpy.types.Object) -> int:
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def scene_bounds(objects: list[bpy.types.Object]) -> list[float]:
    points = [obj.matrix_world @ Vector(corner) for obj in objects for corner in obj.bound_box]
    minima = [min(point[i] for point in points) for i in range(3)]
    maxima = [max(point[i] for point in points) for i in range(3)]
    return [maxima[i] - minima[i] for i in range(3)]


def main() -> int:
    args = parse_args()
    input_path = args.input.resolve()
    output_path = args.output.resolve()
    report_path = args.report.resolve()
    report = {
        "tool": "scripts/tools/quality_lod_blender.py",
        "backend": {
            "collapse": "blender_quadric_error_collapse",
            "unsubdivide": "blender_unsubdivide",
            "dissolve": "blender_planar_dissolve",
        }[args.mode],
        "blender_version": bpy.app.version_string,
        "input": str(input_path),
        "output": str(output_path),
        "target_triangles": args.target_triangles,
        "status": "failed",
        "errors": [],
        "warnings": [],
    }
    try:
        if input_path == output_path:
            raise ValueError("output must differ from the read-only source")
        if input_path.suffix.lower() != ".glb" or output_path.suffix.lower() != ".glb":
            raise ValueError("quality LOD backend requires GLB input and output")
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        bpy.ops.import_scene.gltf(filepath=str(input_path))
        meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
        if not meshes:
            raise ValueError("imported GLB contains no mesh")
        if any(obj.find_armature() is not None for obj in meshes):
            raise ValueError("skinned assets are outside this static quality backend")

        source_triangles = sum(mesh_triangles(obj) for obj in meshes)
        if source_triangles <= 0:
            raise ValueError("source has no triangles")
        source_bounds = scene_bounds(meshes)
        source_uv_layers = sum(len(obj.data.uv_layers) for obj in meshes)
        source_material_slots = sum(len(obj.material_slots) for obj in meshes)
        ratio = min(1.0, max(0.0001, args.target_triangles / source_triangles))

        for obj in meshes:
            object_triangles = mesh_triangles(obj)
            if object_triangles < 8:
                continue
            modifier = obj.modifiers.new(name="TASK092_QualityLOD", type="DECIMATE")
            if args.mode == "collapse":
                modifier.decimate_type = "COLLAPSE"
                modifier.ratio = ratio
                modifier.use_collapse_triangulate = True
                modifier.use_symmetry = False
            elif args.mode == "unsubdivide":
                modifier.decimate_type = "UNSUBDIV"
                modifier.iterations = max(1, args.iterations)
            else:
                modifier.decimate_type = "DISSOLVE"
                modifier.angle_limit = math.radians(max(0.0, args.angle_degrees))
                modifier.delimit = {"NORMAL", "MATERIAL", "SEAM", "SHARP", "UV"}
            bpy.context.view_layer.objects.active = obj
            obj.select_set(True)
            bpy.ops.object.modifier_apply(modifier=modifier.name)
            obj.select_set(False)
            # Collapse can leave zero-area slivers and stale imported split
            # normals. Clean degenerates and rebuild face orientation before
            # export so Godot does not render black speckles on roof tiles.
            mesh = obj.data
            bm = bmesh.new()
            bm.from_mesh(mesh)
            bmesh.ops.dissolve_degenerate(bm, dist=1.0e-8, edges=list(bm.edges))
            bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
            bm.to_mesh(mesh)
            bm.free()
            mesh.update()

        output_triangles = sum(mesh_triangles(obj) for obj in meshes)
        output_bounds = scene_bounds(meshes)
        output_uv_layers = sum(len(obj.data.uv_layers) for obj in meshes)
        output_material_slots = sum(len(obj.material_slots) for obj in meshes)
        bounds_delta = [output_bounds[i] - source_bounds[i] for i in range(3)]
        if output_uv_layers != source_uv_layers:
            raise ValueError("UV layer count changed during simplification")
        if output_material_slots != source_material_slots:
            raise ValueError("material slot count changed during simplification")
        if any(abs(delta) > max(1e-5, source_bounds[i] * 0.002) for i, delta in enumerate(bounds_delta)):
            report["warnings"].append({"code": "BOUNDS_DELTA", "delta": bounds_delta})

        output_path.parent.mkdir(parents=True, exist_ok=True)
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(
            filepath=str(output_path),
            export_format="GLB",
            use_selection=False,
            export_apply=False,
            export_materials="EXPORT",
            export_texcoords=True,
            export_normals=True,
            export_tangents=True,
            export_yup=True,
        )
        report.update(
            {
                "status": "completed",
                "source_sha256": sha256(input_path),
                "output_sha256": sha256(output_path),
                "source_bytes": input_path.stat().st_size,
                "output_bytes": output_path.stat().st_size,
                "source_triangles": source_triangles,
                "output_triangles": output_triangles,
                "ratio_requested": ratio,
                "mode": args.mode,
                "iterations": args.iterations if args.mode == "unsubdivide" else 0,
                "angle_degrees": args.angle_degrees if args.mode == "dissolve" else 0.0,
                "triangle_reduction_percent": round((1.0 - output_triangles / source_triangles) * 100.0, 4),
                "mesh_count": len(meshes),
                "uv_layers": output_uv_layers,
                "material_slots": output_material_slots,
                "source_bounds": source_bounds,
                "output_bounds": output_bounds,
                "bounds_delta": bounds_delta,
            }
        )
    except Exception as exc:
        report["errors"].append({"message": repr(exc)})
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False))
    return 0 if report["status"] == "completed" else 1


if __name__ == "__main__":
    raise SystemExit(main())
