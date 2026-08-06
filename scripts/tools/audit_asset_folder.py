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


def inspect_glb(path: pathlib.Path) -> dict:
    source = read_glb(path)
    document = source.document
    triangles = 0
    vertices = 0
    surfaces = 0
    has_uv = False
    has_normals = False
    minimum = [float("inf")] * 3
    maximum = [float("-inf")] * 3
    for mesh in document.get("meshes", []):
        for primitive in mesh.get("primitives", []):
            surfaces += 1
            attributes = primitive.get("attributes", {})
            has_uv = has_uv or "TEXCOORD_0" in attributes
            has_normals = has_normals or "NORMAL" in attributes
            position_index = attributes.get("POSITION")
            if position_index is not None:
                vertices += int(document.get("accessors", [])[position_index].get("count", 0))
                mins, maxs = accessor_bounds(document, position_index)
                if len(mins) == 3 and len(maxs) == 3:
                    minimum = [min(a, b) for a, b in zip(minimum, mins)]
                    maximum = [max(a, b) for a, b in zip(maximum, maxs)]
            index_count = int(document.get("accessors", [])[primitive["indices"]].get("count", 0)) if "indices" in primitive else 0
            count = index_count or int(document.get("accessors", [])[position_index].get("count", 0)) if position_index is not None else 0
            mode = int(primitive.get("mode", 4))
            triangles += count // 3 if mode == 4 else max(0, count - 2) if mode in (5, 6) else 0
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
