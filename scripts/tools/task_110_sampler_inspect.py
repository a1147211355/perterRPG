"""Inspect attack_Slot animation sampler structure in the source GLB."""
import json
import pathlib
import struct
import sys

def read_glb(path: pathlib.Path) -> tuple[dict, bytes]:
    raw = path.read_bytes()
    magic, version, length = struct.unpack_from("<III", raw, 0)
    offset = 12
    document = None
    binary = b""
    while offset < length:
        chunk_length, chunk_type = struct.unpack_from("<II", raw, offset)
        chunk = raw[offset + 8 : offset + 8 + chunk_length]
        if chunk_type == 0x4E4F534A:
            document = json.loads(chunk.decode("utf-8"))
        elif chunk_type == 0x004E4942:
            binary = chunk
        offset += 8 + chunk_length
    return document or {}, binary

def main() -> int:
    path = pathlib.Path(r"E:\godot\project\peter-rpg\Assets_RAW\Source_GLB\TASK_107_fixed_outfit_player_a.glb")
    document, binary = read_glb(path)
    accessors = document.get("accessors", [])
    views = document.get("bufferViews", [])
    for animation in document.get("animations", []):
        if animation.get("name") != "attack_Slot":
            continue
        for sampler_index, sampler in enumerate(animation.get("samplers", [])):
            input_index = int(sampler.get("input", -1))
            output_index = int(sampler.get("output", -1))
            interpolation = sampler.get("interpolation", "?")
            if sampler_index > 2:
                break
            for label, accessor_index in (("input", input_index), ("output", output_index)):
                acc = accessors[accessor_index]
                view = views[int(acc.get("bufferView", -1))] if acc.get("bufferView") is not None else None
                print("sampler", sampler_index, interpolation, label,
                      "count", acc.get("count"), "type", acc.get("type"),
                      "view", ({"byteOffset": view.get("byteOffset", 0), "byteLength": view.get("byteLength"), "byteStride": view.get("byteStride", 0), "target": view.get("target")} if view else None))
    print("buffer count", len(document.get("buffers", [])))
    print("total accessors", len(accessors), "total views", len(views))
    return 0

if __name__ == "__main__":
    sys.exit(main())
