"""Read-only model/texture audit for any asset folder.

The Godot Asset Processor uses the same facts after import. This CLI is useful
for auditing raw or already-exported GLB folders before Godot opens them and
for producing a before/after report without touching source files.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import pathlib
import struct

from PIL import Image

from optimize_validation_glb import TYPE_COMPONENTS, accessor_array, read_glb


def category_for(path: pathlib.Path) -> str:
    text = path.as_posix().lower()
    if any(value in text for value in ("building", "house", "bridge")):
        return "building"
    if any(value in text for value in ("character", "player", "npc", "enemy")):
        return "character"
    if any(value in text for value in ("tree", "vegetation", "bamboo", "willow")):
        return "tree"
    if any(value in text for value in ("water", "river", "stream")):
        return "water"
    return "prop"


def role_for(text: str) -> str:
    text = text.lower()
    if any(value in text for value in ("normal", "nrm", "bump")):
        return "normal"
    if any(value in text for value in ("rough", "gloss")):
        return "roughness"
    if "metal" in text:
        return "metallic"
    if any(value in text for value in ("ao", "occlusion")):
        return "ao"
    return "base_color"


def accessor_bounds(document: dict, accessor_index: int) -> tuple[list[float], list[float]]:
    accessor = document.get("accessors", [])[accessor_index]
    return list(accessor.get("min", [])), list(accessor.get("max", []))


def _quat_rot(q_xyzw: list[float]) -> list[list[float]]:
    """glTF quaternion (x, y, z, w) -> row-major 3x3 rotation matrix."""
    x, y, z, w = (float(v) for v in q_xyzw)
    length = (x * x + y * y + z * z + w * w) ** 0.5
    if length < 1e-12:
        return [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
    x, y, z, w = x / length, y / length, z / length, w / length
    return [
        [1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y)],
        [2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x)],
        [2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)],
    ]


def _mat4_identity() -> list[list[float]]:
    return [[1.0, 0.0, 0.0, 0.0], [0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 0.0], [0.0, 0.0, 0.0, 1.0]]


def _mat4_mul(left: list[list[float]], right: list[list[float]]) -> list[list[float]]:
    return [
        [sum(left[r][k] * right[k][c] for k in range(4)) for c in range(4)]
        for r in range(4)
    ]


def _node_local(document: dict, node_index: int) -> list[list[float]]:
    """Local TRS/matrix transform of a glTF node (row-major 4x4, column-major source)."""
    nodes = document.get("nodes", [])
    if node_index < 0 or node_index >= len(nodes):
        return _mat4_identity()
    node = nodes[node_index]
    matrix = node.get("matrix")
    if matrix is not None and len(matrix) == 16:
        # glTF stores matrices column-major: M[r][c] = m[c*4 + r]
        return [[float(matrix[c * 4 + r]) for c in range(4)] for r in range(4)]
    translation = [float(v) for v in node.get("translation", [0.0, 0.0, 0.0])]
    scale = [float(v) for v in node.get("scale", [1.0, 1.0, 1.0])]
    rotation = _quat_rot(node.get("rotation", [0.0, 0.0, 0.0, 1.0]))
    m = _mat4_identity()
    for r in range(3):
        for c in range(3):
            m[r][c] = rotation[r][c] * scale[c]
        m[r][3] = translation[r]
    return m


def _world_bounds(document: dict) -> tuple[list[float], list[float]]:
    """Aggregate world-space AABB over all mesh nodes (node transforms applied).

    POSITION accessors live in mesh-local space; glTF nodes may rotate/scale/
    translate them (e.g. Z-up to Y-up root rotation). The 8 AABB corners of
    each accessor are transformed by the accumulated node matrix, so bounds
    are in the same space Godot renders them in.
    """
    minimum = [float("inf")] * 3
    maximum = [float("-inf")] * 3
    seen: set[int] = set()
    nodes = document.get("nodes", [])
    scenes = document.get("scenes", [])
    roots: list[int] = []
    for scene in scenes:
        for root in scene.get("nodes", []):
            if root not in roots:
                roots.append(root)
    if not roots and nodes:
        roots = list(range(len(nodes)))

    def visit(node_index: int, parent: list[list[float]]) -> None:
        if node_index in seen:
            return
        seen.add(node_index)
        if node_index < 0 or node_index >= len(nodes):
            return
        node = nodes[node_index]
        local = _node_local(document, node_index)
        world = _mat4_mul(parent, local)
        mesh_index = node.get("mesh")
        if isinstance(mesh_index, int) and 0 <= mesh_index < len(document.get("meshes", [])):
            mesh = document["meshes"][mesh_index]
            for primitive in mesh.get("primitives", []):
                attributes = primitive.get("attributes", {})
                position_index = attributes.get("POSITION")
                if position_index is None:
                    continue
                mins, maxs = accessor_bounds(document, position_index)
                if len(mins) != 3 or len(maxs) != 3:
                    continue
                for corner in (
                    (mins[0], mins[1], mins[2]),
                    (maxs[0], mins[1], mins[2]),
                    (mins[0], maxs[1], mins[2]),
                    (mins[0], mins[1], maxs[2]),
                    (maxs[0], maxs[1], mins[2]),
                    (maxs[0], mins[1], maxs[2]),
                    (mins[0], maxs[1], maxs[2]),
                    (maxs[0], maxs[1], maxs[2]),
                ):
                    world_corner = [
                        world[0][0] * corner[0] + world[0][1] * corner[1] + world[0][2] * corner[2] + world[0][3],
                        world[1][0] * corner[0] + world[1][1] * corner[1] + world[1][2] * corner[2] + world[1][3],
                        world[2][0] * corner[0] + world[2][1] * corner[1] + world[2][2] * corner[2] + world[2][3],
                    ]
                    for axis in range(3):
                        minimum[axis] = min(minimum[axis], world_corner[axis])
                        maximum[axis] = max(maximum[axis], world_corner[axis])
        for child in node.get("children", []):
            visit(child, world)

    for root in roots:
        visit(root, _mat4_identity())
    if minimum[0] == float("inf"):
        return [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]
    return minimum, maximum


def inspect_glb(path: pathlib.Path) -> dict:
    source = read_glb(path)
    document = source.document
    triangles = 0
    vertices = 0
    surfaces = 0
    has_uv = False
    has_normals = False
    for mesh in document.get("meshes", []):
        for primitive in mesh.get("primitives", []):
            surfaces += 1
            attributes = primitive.get("attributes", {})
            has_uv = has_uv or "TEXCOORD_0" in attributes
            has_normals = has_normals or "NORMAL" in attributes
            position_index = attributes.get("POSITION")
            if position_index is not None:
                vertices += int(document.get("accessors", [])[position_index].get("count", 0))
            index_count = int(document.get("accessors", [])[primitive["indices"]].get("count", 0)) if "indices" in primitive else 0
            count = index_count or int(document.get("accessors", [])[position_index].get("count", 0)) if position_index is not None else 0
            mode = int(primitive.get("mode", 4))
            triangles += count // 3 if mode == 4 else max(0, count - 2) if mode in (5, 6) else 0
    # 世界空间 AABB：节点变换（旋转/缩放/平移）已计入，与 Godot 渲染尺寸一致。
    # 旧版本输出的是 POSITION 局部空间 min/max；语义变更后旧 scan 数据需重扫。
    minimum, maximum = _world_bounds(document)
    if minimum[0] == float("inf"):
        minimum = [0.0, 0.0, 0.0]
        maximum = [0.0, 0.0, 0.0]
    image_records = []
    embedded_texture_bytes = 0
    for image_index, image in enumerate(document.get("images", [])):
        image_bytes = b""
        if "bufferView" in image:
            view = document.get("bufferViews", [])[int(image["bufferView"])]
            start = int(view.get("byteOffset", 0))
            image_bytes = source.binary[start : start + int(view["byteLength"])]
            embedded_texture_bytes += len(image_bytes)
        width = height = 0
        image_format = image.get("mimeType", "unknown")
        has_alpha = False
        if image_bytes:
            try:
                loaded = Image.open(io.BytesIO(image_bytes))
                width, height = loaded.size
                image_format = loaded.format or image_format
                has_alpha = "A" in loaded.getbands()
            except Exception:
                pass
        image_records.append({
            "index": image_index,
            "name": image.get("name", "image_%d" % image_index),
            "role": role_for(str(image.get("name", ""))),
            "width": width,
            "height": height,
            "bytes": len(image_bytes),
            "format": image_format,
            "embedded": bool(image_bytes),
            "has_alpha": has_alpha,
        })
    if minimum[0] == float("inf"):
        minimum = [0.0, 0.0, 0.0]
        maximum = [0.0, 0.0, 0.0]
    dimensions = [maximum[index] - minimum[index] for index in range(3)]
    largest = max(image_records, key=lambda value: value["width"] * value["height"], default={"width": 0, "height": 0, "bytes": 0})
    bone_count = sum(len(skin.get("joints", [])) for skin in document.get("skins", []))
    return {
        "name": path.name,
        "path": path.as_posix(),
        "category": category_for(path),
        "bytes": path.stat().st_size,
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "meshes": len(document.get("meshes", [])),
        "primitives": surfaces,
        "vertices": vertices,
        "triangles": triangles,
        "faces": triangles,
        "materials": len(document.get("materials", [])),
        "textures": len(document.get("textures", [])),
        "images": image_records,
        "embedded_texture_bytes": embedded_texture_bytes,
        "largest_texture": {"width": largest.get("width", 0), "height": largest.get("height", 0), "bytes": largest.get("bytes", 0)},
        "dimensions_m": dimensions,
        "bounds_min_m": minimum,
        "bounds_max_m": maximum,
        "animations": len(document.get("animations", [])),
        "skins": len(document.get("skins", [])),
        "bones": bone_count,
        "has_uv": has_uv,
        "has_normals": has_normals,
        "lod_detected": "lod" in path.stem.lower(),
    }


def inspect_texture(path: pathlib.Path) -> dict:
    width = height = 0
    has_alpha = False
    try:
        image = Image.open(path)
        width, height = image.size
        has_alpha = "A" in image.getbands()
    except Exception:
        pass
    return {
        "name": path.name,
        "path": path.as_posix(),
        "bytes": path.stat().st_size,
        "width": width,
        "height": height,
        "format": path.suffix.lower().lstrip("."),
        "has_alpha": has_alpha,
        "role": role_for(path.stem),
    }


def inspect_folder(folder: pathlib.Path) -> dict:
    models = [inspect_glb(path) for path in sorted(folder.rglob("*.glb"))]
    textures = [inspect_texture(path) for path in sorted(folder.rglob("*")) if path.suffix.lower() in {".png", ".jpg", ".jpeg", ".tga", ".webp"}]
    return {
        "root": folder.as_posix(),
        "models": models,
        "textures": textures,
        "summary": {
            "model_count": len(models),
            "texture_count": len(textures),
            "bytes": sum(item["bytes"] for item in models),
            "triangles": sum(item["triangles"] for item in models),
            "vertices": sum(item["vertices"] for item in models),
            "materials": sum(item["materials"] for item in models),
            "embedded_texture_bytes": sum(item["embedded_texture_bytes"] for item in models),
        },
    }


def compare(source: dict, output: dict) -> list[dict]:
    source_by_stem = {pathlib.Path(item["name"]).stem: item for item in source.get("models", [])}
    comparisons = []
    for item in output.get("models", []):
        stem = pathlib.Path(item["name"]).stem.replace("_game_ready_lod0", "")
        source_item = source_by_stem.get(stem)
        if source_item is None:
            continue
        comparisons.append({
            "source": source_item["name"],
            "output": item["name"],
            "source_bytes": source_item["bytes"],
            "output_bytes": item["bytes"],
            "source_triangles": source_item["triangles"],
            "output_triangles": item["triangles"],
            "bytes_reduction_percent": round((1.0 - item["bytes"] / source_item["bytes"]) * 100.0, 2) if source_item["bytes"] else 0.0,
            "triangles_reduction_percent": round((1.0 - item["triangles"] / source_item["triangles"]) * 100.0, 2) if source_item["triangles"] else 0.0,
        })
    return comparisons


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input-dir", type=pathlib.Path, required=True)
    parser.add_argument("--output", type=pathlib.Path, required=True)
    parser.add_argument("--source-dir", type=pathlib.Path)
    args = parser.parse_args()
    report = {"tool": "scripts/tools/audit_asset_folder.py", "input": inspect_folder(args.input_dir)}
    if args.source_dir:
        report["source"] = inspect_folder(args.source_dir)
        report["comparisons"] = compare(report["source"], report["input"])
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({"output": str(args.output), "summary": report["input"]["summary"], "comparisons": len(report.get("comparisons", []))}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
