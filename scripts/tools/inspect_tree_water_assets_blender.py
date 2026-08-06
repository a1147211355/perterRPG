import bpy
import json
import sys
from pathlib import Path


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_glb(path: Path):
    bpy.ops.import_scene.gltf(filepath=str(path))
    return [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]


def inspect_file(path: Path):
    reset_scene()
    meshes = import_glb(path)
    records = []
    for obj in meshes:
        bounds = [tuple(float(v) for v in corner) for corner in obj.bound_box]
        records.append({
            "name": obj.name,
            "vertices": len(obj.data.vertices),
            "triangles": sum(len(poly.vertices) - 2 for poly in obj.data.polygons),
            "dimensions": [float(v) for v in obj.dimensions],
            "bounds_min": [min(c[i] for c in bounds) for i in range(3)],
            "bounds_max": [max(c[i] for c in bounds) for i in range(3)],
            "materials": [mat.name for mat in obj.data.materials if mat],
        })
    return {"file": str(path), "objects": records}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        raise SystemExit("usage: blender --background --python inspect_tree_water_assets_blender.py -- <directory> <output.json>")
    source_dir = Path(args[0])
    output = Path(args[1]) if len(args) > 1 else source_dir / "blender_inspection.json"
    files = sorted(path for path in source_dir.glob("*.glb") if path.name.startswith(("vegetation_", "water_")))
    data = {"blender_version": bpy.app.version_string, "records": [inspect_file(path) for path in files]}
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    print("TREE_WATER_INSPECTION_PASS files=%d output=%s" % (len(files), output))


if __name__ == "__main__":
    main()
