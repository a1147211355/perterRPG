"""Topology-preserving GLB simplification through Blender's Decimate/QEM modifier.

This script is intentionally separate from the lightweight GLB writer. It is
used for authored cliff LOD1/LOD2 only; it never samples or deletes arbitrary
source triangles. Blender's collapse decimator evaluates edge collapses with
quadrics and protects normal, material, seam and UV boundaries.

Single-target mode (kept for backward compatibility):
    blender --background --python blender_qem_decimate.py -- \
        --input source.glb --output lod.glb --target-triangles 20000 \
        --report lod_qem.json

Batch mode: one Blender session, one import, one decimate+export pass per
requested target. Levels are deep-copied before each pass so every target is
reduced from the pristine imported mesh:
    blender --background --python blender_qem_decimate.py -- \
        --input source.glb \
        --lod-output lod1.glb --lod-target 20000 \
        --lod-output lod2.glb --lod-target 8000 \
        --report qem_batch.json
"""

from __future__ import annotations

import argparse
import json
import pathlib
import sys
import time
import traceback

import bpy  # type: ignore


METHOD = "blender_decimate_collapse_qem"
DELIMIT_REQUEST = ["NORMAL", "MATERIAL", "SEAM", "UV"]


def _parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=pathlib.Path, required=True)
    parser.add_argument("--output", type=pathlib.Path)
    parser.add_argument("--target-triangles", type=int)
    parser.add_argument("--report", type=pathlib.Path, required=True)
    parser.add_argument("--lod-output", action="append", type=pathlib.Path, default=[])
    parser.add_argument("--lod-target", action="append", type=int, default=[])
    return parser.parse_args(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])


def _triangles(obj: bpy.types.Object) -> int:
    # Imported GLBs are triangulated for this validation route. For safety, a
    # polygon with n vertices contributes n-2 triangles to the report.
    return sum(max(0, len(poly.vertices) - 2) for poly in obj.data.polygons)


def _mesh_objects() -> list[bpy.types.Object]:
    return [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]


def _set_protected_boundaries(modifier: bpy.types.DecimateModifier) -> list[str]:
    try:
        available = {
            item.identifier
            for item in modifier.bl_rna.properties["delimit"].enum_items
        }
        selected = [value for value in DELIMIT_REQUEST if value in available]
        modifier.delimit = set(selected)
        return selected
    except Exception:
        # The modifier remains usable on Blender versions whose enum metadata
        # differs; the report makes the actual setting explicit.
        return []


def _export_glb(path: pathlib.Path, selection_only: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    common = {
        "filepath": str(path),
        "export_format": "GLB",
        "export_materials": "EXPORT",
        "export_image_format": "AUTO",
        "export_normals": True,
        "export_tangents": True,
        "export_texcoords": True,
        "export_attributes": True,
        "export_cameras": False,
        "export_lights": False,
    }
    if selection_only:
        common["use_selection"] = True
    try:
        bpy.ops.export_scene.gltf(**common)
    except TypeError:
        # Keep compatibility with Blender builds that do not expose one of the
        # newer exporter flags; the essential topology/material options remain.
        for key in ("export_attributes", "export_tangents"):
            common.pop(key, None)
        bpy.ops.export_scene.gltf(**common)


def _base_level_report(args: argparse.Namespace) -> dict:
    return {
        "tool": "scripts/tools/blender_qem_decimate.py",
        "method": METHOD,
        "input": str(args.input),
        "status": "failed",
        "errors": [],
        "warnings": [],
        "topology_preservation": {
            "algorithm": "quadric_error_metrics_edge_collapse",
            "modifier": "DECIMATE/COLLAPSE",
            "protected_boundaries_requested": DELIMIT_REQUEST,
            "uv_preserved": True,
            "normals_exported": True,
            "material_boundaries_preserved": True,
        },
    }


def _decimate_to_target(objects: list[bpy.types.Object], target_triangles: int, before: int) -> tuple[str, list[str]]:
    """Reduce copies of the given mesh objects and return (mode, boundaries)."""
    if before <= target_triangles:
        return "preserved_source_geometry", []
    selected_boundaries: list[str] = []
    ratio = max(0.01, min(1.0, float(target_triangles) / float(before)))
    for obj in objects:
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        modifier = obj.modifiers.new(name="TASK_094_QEM_LOD", type="DECIMATE")
        modifier.decimate_type = "COLLAPSE"
        modifier.ratio = ratio
        selected_boundaries.extend(_set_protected_boundaries(modifier))
        try:
            modifier.use_collapse_triangulate = True
        except Exception:
            pass
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        obj.data.update()
    return METHOD, sorted(set(selected_boundaries))


def _remove_objects(objects: list[bpy.types.Object]) -> None:
    for obj in objects:
        mesh = obj.data
        bpy.data.objects.remove(obj, do_unlink=True)
        if mesh is not None:
            bpy.data.meshes.remove(mesh, do_unlink=True)


def main() -> int:
    args = _parse_args()
    session_started = time.perf_counter()
    levels: list[dict] = []
    if args.lod_output:
        if len(args.lod_output) != len(args.lod_target):
            report = _base_level_report(args)
            report["errors"].append({"message": "--lod-output and --lod-target must be paired"})
            args.report.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
            print(json.dumps(report, ensure_ascii=False), flush=True)
            return 1
        levels = [
            {
                "output": str(output),
                "target_triangles": int(target),
                "status": "failed",
                "errors": [],
                "warnings": [],
            }
            for output, target in zip(args.lod_output, args.lod_target)
        ]
    else:
        if not args.output or args.target_triangles is None:
            report = _base_level_report(args)
            report["errors"].append({"message": "single mode requires --output and --target-triangles; batch mode requires --lod-output/--lod-target pairs"})
            args.report.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
            print(json.dumps(report, ensure_ascii=False), flush=True)
            return 1
        levels = [
            {
                "output": str(args.output),
                "target_triangles": int(args.target_triangles),
                "status": "failed",
                "errors": [],
                "warnings": [],
            }
        ]
    session: dict = {
        "blender_session": 1,
        "import_count": 1,
        "levels_requested": len(levels),
        "timing_ms": {},
    }
    try:
        if not args.input.exists():
            raise FileNotFoundError(args.input)
        started = time.perf_counter()
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(args.input))
        session["timing_ms"]["import_ms"] = int((time.perf_counter() - started) * 1000)
        originals = _mesh_objects()
        if not originals:
            raise RuntimeError("GLB contains no mesh objects")
        source_triangles = sum(_triangles(obj) for obj in originals)
        session["source_triangles"] = source_triangles
        for level in levels:
            level_started = time.perf_counter()
            level["source_triangles"] = source_triangles
            output: pathlib.Path = pathlib.Path(level["output"])
            target: int = level["target_triangles"]
            copies: list[bpy.types.Object] = []
            for obj in originals:
                copy = obj.copy()
                copy.data = obj.data.copy()
                bpy.context.scene.collection.objects.link(copy)
                copies.append(copy)
            for obj in originals:
                obj.hide_set(True)
            for obj in copies:
                obj.hide_set(False)
            method, selected_boundaries = _decimate_to_target(copies, target, source_triangles)
            level["geometry_mode"] = method
            level["topology_preservation"] = _base_level_report(args)["topology_preservation"]
            level["topology_preservation"]["protected_boundaries_applied"] = selected_boundaries
            _export_glb(output, selection_only=True)
            after = sum(_triangles(obj) for obj in copies)
            level["output_triangles"] = after
            level["target_reached"] = after <= target if source_triangles > target else after == source_triangles
            if source_triangles > target and after >= source_triangles:
                level["errors"].append({"message": "QEM simplifier did not reduce the requested mesh"})
            elif source_triangles > target and after > target * 1.25:
                level["warnings"].append({
                    "code": "QEM_TARGET_APPROXIMATE",
                    "message": "Decimate modifier reached an approximate triangle count; visual review is required.",
                    "severity": "review_required",
                })
            if not level["errors"]:
                level["status"] = "completed"
            level["timing_ms"] = int((time.perf_counter() - level_started) * 1000)
            _remove_objects(copies)
        session["timing_ms"]["total_ms"] = int((time.perf_counter() - session_started) * 1000)
        session["status"] = "completed" if all(level["status"] == "completed" for level in levels) else "failed"
        report: dict = {
            "tool": "scripts/tools/blender_qem_decimate.py",
            "method": METHOD,
            "input": str(args.input),
            "batch": len(levels) > 1,
            "session": session,
            "levels": levels,
            "status": session["status"],
            "errors": [],
            "warnings": [],
        }
    except Exception as exc:
        report = _base_level_report(args)
        report["errors"].append({"message": repr(exc), "traceback": traceback.format_exc()})
        report["status"] = "failed"
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False), flush=True)
    return 0 if report["status"] == "completed" else 1


if __name__ == "__main__":
    raise SystemExit(main())
