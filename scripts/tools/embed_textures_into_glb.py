"""Embed legacy PNG textures back into restored game_ready GLBs.

After disaster recovery from .godot/imported caches, restored GLBs contain
geometry and materials but no textures (headless GLTF export drops ctex).
This reads the original PNG exports from legacy_retired/task084_source_texture_exports
and embeds them as PNG bufferViews, wiring material texture references.

Usage: python scripts/tools/embed_textures_into_glb.py [glb_dir]
"""

from __future__ import annotations

import json
import pathlib
import struct
import sys

from optimize_validation_glb import read_glb

MAGIC = 0x46546C67
CHUNK_JSON = 0x4E4F534A
CHUNK_BIN = 0x004E4942
TEXTURE_DIR = pathlib.Path("tmp/test_assets/task_076/legacy_retired/task084_source_texture_exports")
TEXTURE_BASE = "texture_pbr_20250901"


def _align4(size: int) -> int:
    return (size + 3) & ~3


def _asset_prefix(glb_name: str) -> str:
    stem = glb_name.removesuffix(".glb")
    for marker in ("_game_ready_lod", "_game_ready"):
        if marker in stem:
            stem = stem.split(marker)[0]
    return stem.removesuffix("_structured")


def _find_textures(prefix: str) -> dict[str, bytes]:
    """Return {'base_color'|'normal'|'metallic_roughness': png_bytes}."""
    found: dict[str, bytes] = {}
    for suffix, key in (
        ("", "base_color"),
        ("_normal", "normal"),
        ("_metallic-texture_" + TEXTURE_BASE + "_roughness", "metallic_roughness"),
    ):
        candidate = TEXTURE_DIR / f"{prefix}_{TEXTURE_BASE}{suffix}.png"
        if candidate.exists():
            found[key] = candidate.read_bytes()
    return found


def embed(path: pathlib.Path) -> int:
    source = read_glb(path)
    document = source.document
    binary = bytearray(source.binary)
    textures = document.get("textures", [])
    materials = document.get("materials", [])
    if not materials:
        return 0
    prefix = _asset_prefix(path.name)
    found = _find_textures(prefix)
    images = document.get("images", [])
    # 清理历史遗留：删除无 bufferView 的 uri 引用 image（早期流程导出的 sidecar 引用，
    # 文件已不存在，Godot 加载 GLB 时解析失败），并重映射 textures.source。
    kept_images: list[dict] = []
    image_remap: dict[int, int] = {}
    for index, image in enumerate(images):
        if isinstance(image, dict) and "bufferView" in image:
            image_remap[index] = len(kept_images)
            kept_images.append(image)
    if len(kept_images) != len(images):
        remapped_textures: list[dict] = []
        for tex in textures:
            if not isinstance(tex, dict):
                continue
            source = tex.get("source")
            if isinstance(source, int) and source in image_remap:
                tex["source"] = image_remap[source]
                remapped_textures.append(tex)
        images = kept_images
        textures = remapped_textures
    if not found:
        # 无 legacy 贴图也要写回（可能清理了 uri image）
        document["images"] = images
        document["textures"] = textures
        return _write_glb(path, document, binary)
    for key in ("base_color", "normal", "metallic_roughness"):
        if key not in found:
            continue
        data = found[key]
        view_index = len(document.get("bufferViews", []))
        document.setdefault("bufferViews", []).append(
            {"buffer": 0, "byteOffset": _align4(len(binary)), "byteLength": len(data)}
        )
        binary.extend(data)
        binary.extend(b"\x00" * (_align4(len(binary)) - len(binary)))
        image_index = len(images)
        images.append({"bufferView": view_index, "mimeType": "image/png", "name": f"{prefix}_{key}"})
        texture_index = len(textures)
        textures.append({"source": image_index, "sampler": 0})
        material = materials[0]
        pbr = material.setdefault("pbrMetallicRoughness", {})
        if key == "base_color":
            pbr["baseColorTexture"] = {"index": texture_index}
            pbr.pop("baseColorFactor", None)
        elif key == "metallic_roughness":
            pbr["metallicRoughnessTexture"] = {"index": texture_index}
        elif key == "normal":
            material["normalTexture"] = {"index": texture_index}
    document["images"] = images
    document["textures"] = textures
    document.setdefault("samplers", [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}])
    for buffer in document.get("buffers", []):
        buffer["byteLength"] = len(binary)
    return _write_glb(path, document, binary)


def _write_glb(path: pathlib.Path, document: dict, binary: bytearray) -> int:
    """Write document + binary as a standard GLB (JSON chunk 4-byte aligned)."""
    json_bytes = json.dumps(document, ensure_ascii=False).encode("utf-8")
    json_bytes += b"\x20" * ((-len(json_bytes)) % 4)
    json_chunk = struct.pack("<I", len(json_bytes)) + struct.pack("<I", CHUNK_JSON) + json_bytes
    bin_chunk = struct.pack("<I", len(binary)) + struct.pack("<I", CHUNK_BIN) + bytes(binary)
    total = 12 + len(json_chunk) + len(bin_chunk)
    path.write_bytes(struct.pack("<III", MAGIC, 2, total) + json_chunk + bin_chunk)
    return 1


def main() -> int:
    target_dir = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(
        "tmp/test_assets/task_076/game_ready_glb"
    )
    embedded = 0
    files = 0
    for path in sorted(target_dir.glob("*.glb")):
        try:
            count = embed(path)
        except Exception as exc:  # noqa: BLE001
            print(f"FAIL {path.name}: {exc}")
            continue
        if count:
            files += 1
            embedded += count
    print(f"DONE files_updated={files} textures_embedded={embedded}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
