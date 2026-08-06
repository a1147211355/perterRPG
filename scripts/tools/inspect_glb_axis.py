"""Print raw glTF POSITION bounds and node transforms for one GLB."""

from __future__ import annotations

import argparse
import json
import pathlib
import struct


COMPONENT_INFO = {
    5121: (1, "B"),
    5123: (2, "H"),
    5125: (4, "I"),
    5126: (4, "f"),
}


def read_glb(path: pathlib.Path) -> tuple[dict, bytes]:
    raw = path.read_bytes()
    _, version, length = struct.unpack_from("<III", raw, 0)
    if version != 2 or length > len(raw):
        raise ValueError("not a valid GLB v2")
    offset = 12
    document = None
    binary = b""
    while offset < length:
        chunk_length, chunk_type = struct.unpack_from("<II", raw, offset)
        chunk = raw[offset + 8: offset + 8 + chunk_length]
        if chunk_type == 0x4E4F534A:
            document = json.loads(chunk.decode("utf-8"))
        elif chunk_type == 0x004E4942:
            binary = chunk
        offset += 8 + chunk_length
    if document is None:
        raise ValueError("missing JSON chunk")
    return document, binary


def accessor_values(document: dict, binary: bytes, index: int) -> list[tuple[float, ...]]:
    accessor = document["accessors"][index]
    view = document["bufferViews"][accessor["bufferView"]]
    component_size, component_format = COMPONENT_INFO[accessor["componentType"]]
    type_count = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[accessor["type"]]
    stride = view.get("byteStride", component_size * type_count)
    start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    result = []
    for i in range(accessor["count"]):
        offset = start + i * stride
        values = struct.unpack_from("<" + component_format * type_count, binary, offset)
        result.append(values)
    return result


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=pathlib.Path)
    args = parser.parse_args()
    document, binary = read_glb(args.input)
    print("FILE", args.input)
    for mesh_index, mesh in enumerate(document.get("meshes", [])):
        for primitive_index, primitive in enumerate(mesh.get("primitives", [])):
            position_index = primitive.get("attributes", {}).get("POSITION")
            if position_index is None:
                continue
            values = accessor_values(document, binary, position_index)
            bounds = [[min(v[i] for v in values), max(v[i] for v in values)] for i in range(3)]
            print("MESH", mesh_index, "PRIMITIVE", primitive_index, "POSITION", position_index, "COUNT", len(values), "BOUNDS", bounds)
    print("NODES")
    for index, node in enumerate(document.get("nodes", [])):
        print(index, json.dumps({key: node[key] for key in ("name", "mesh", "skin", "translation", "rotation", "scale", "children") if key in node}, ensure_ascii=False))
    print("SKINS", len(document.get("skins", [])), "ANIMATIONS", [a.get("name", "") for a in document.get("animations", [])])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
