"""Compare sampler structure: attack_Slot (broken) vs attack_remap_Slot 1 (working)."""
import json
import pathlib
import struct
import sys

def read_glb(path: pathlib.Path) -> tuple[dict, bytes]:
    raw = path.read_bytes()
    magic, version, length = struct.unpack_from("<III", raw, 0)
    offset = 12
    document = None
    while offset < length:
        chunk_length, chunk_type = struct.unpack_from("<II", raw, offset)
        chunk = raw[offset + 8 : offset + 8 + chunk_length]
        if chunk_type == 0x4E4F534A:
            document = json.loads(chunk.decode("utf-8"))
        offset += 8 + chunk_length
    return document or {}, b""

def main() -> int:
    path = pathlib.Path(r"E:\godot\project\peter-rpg\Assets_RAW\Source_GLB\TASK_107_fixed_outfit_player_a.glb")
    document, _ = read_glb(path)
    accessors = document.get("accessors", [])
    views = document.get("bufferViews", [])
    for animation in document.get("animations", []):
        name = str(animation.get("name", ""))
        if name not in ("attack_Slot", "attack_remap_Slot 1"):
            continue
        print("==", name)
        for sampler_index, sampler in enumerate(animation.get("samplers", [])):
            input_index = int(sampler.get("input", -1))
            output_index = int(sampler.get("output", -1))
            acc_in = accessors[input_index]
            acc_out = accessors[output_index]
            view_in = views[int(acc_in.get("bufferView", -1))] if acc_in.get("bufferView") is not None else None
            view_out = views[int(acc_out.get("bufferView", -1))] if acc_out.get("bufferView") is not None else None
            info = {
                "interpolation": sampler.get("interpolation"),
                "input_count": acc_in.get("count"),
                "input_min": acc_in.get("min"),
                "input_max": acc_in.get("max"),
                "input_normalized": acc_in.get("normalized", False),
                "input_view": {"byteOffset": view_in.get("byteOffset", 0), "byteLength": view_in.get("byteLength", 0), "byteStride": view_in.get("byteStride", 0)} if view_in else None,
                "output_count": acc_out.get("count"),
                "output_min": acc_out.get("min"),
                "output_max": acc_out.get("max"),
                "output_type": acc_out.get("type"),
                "output_view": {"byteOffset": view_out.get("byteOffset", 0), "byteLength": view_out.get("byteLength", 0)} if view_out else None,
            }
            if sampler_index < 4:
                print(" sampler", sampler_index, json.dumps(info))
    return 0

if __name__ == "__main__":
    sys.exit(main())
