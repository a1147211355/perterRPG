"""Print compact skin/joint/weight data for a GLB."""

from __future__ import annotations

import argparse
import json
import pathlib
import struct


COMPONENTS = {5121: (1, "B"), 5123: (2, "H"), 5125: (4, "I"), 5126: (4, "f")}
TYPE_COUNTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT2": 4, "MAT3": 9, "MAT4": 16}


def read(path: pathlib.Path) -> tuple[dict, bytes]:
    raw = path.read_bytes()
    _, version, length = struct.unpack_from("<III", raw, 0)
    if version != 2 or length > len(raw):
        raise ValueError("not GLB v2")
    document = None
    binary = b""
    offset = 12
    while offset < length:
        chunk_length, chunk_type = struct.unpack_from("<II", raw, offset)
        chunk = raw[offset + 8:offset + 8 + chunk_length]
        if chunk_type == 0x4E4F534A:
            document = json.loads(chunk.decode("utf-8"))
        elif chunk_type == 0x004E4942:
            binary = chunk
        offset += 8 + chunk_length
    return document or {}, binary


def values(document: dict, binary: bytes, index: int, limit: int = 8) -> list[tuple]:
    accessor = document["accessors"][index]
    view = document["bufferViews"][accessor["bufferView"]]
    size, fmt = COMPONENTS[accessor["componentType"]]
    count = TYPE_COUNTS[accessor["type"]]
    stride = view.get("byteStride", size * count)
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    output = []
    for i in range(min(accessor["count"], limit)):
        offset = start + i * stride
        output.append(struct.unpack_from("<" + fmt * count, binary, offset))
    return output


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=pathlib.Path)
    args = parser.parse_args()
    document, binary = read(args.input)
    nodes = document.get("nodes", [])
    print("FILE", args.input)
    for skin_index, skin in enumerate(document.get("skins", [])):
        print("SKIN", skin_index, "keys", sorted(skin.keys()), "skeleton", skin.get("skeleton"), "joints", len(skin.get("joints", [])), [nodes[index].get("name", "") for index in skin.get("joints", [])])
        if "inverseBindMatrices" in skin:
            print("IBM_SAMPLE", values(document, binary, skin["inverseBindMatrices"], 2))
    for mesh_index, mesh in enumerate(document.get("meshes", [])):
        for primitive_index, primitive in enumerate(mesh.get("primitives", [])):
            attrs = primitive.get("attributes", {})
            print("PRIMITIVE", mesh_index, primitive_index, "skin", primitive.get("skin"), "attrs", {key: attrs.get(key) for key in ["POSITION", "JOINTS_0", "WEIGHTS_0"]})
            for key in ["JOINTS_0", "WEIGHTS_0"]:
                if key in attrs:
                    print(key, values(document, binary, attrs[key], 5))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
