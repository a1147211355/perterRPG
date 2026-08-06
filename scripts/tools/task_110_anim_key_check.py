"""Compare animation key counts: source GLB vs processed GLB (read-only)."""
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
    paths = {
        "source": pathlib.Path(r"E:\godot\project\peter-rpg\Assets_RAW\Source_GLB\TASK_107_fixed_outfit_player_a.glb"),
        "processed_lod0": pathlib.Path(r"E:\godot\project\peter-rpg\Assets_Game\TASK_110\fixed_outfit_player_a_source\fixed_outfit_player_a_source_game.glb"),
    }
    for label, path in paths.items():
        document, binary = read_glb(path)
        accessors = document.get("accessors", [])
        print("==", label, "animations:", len(document.get("animations", [])))
        for animation in document.get("animations", []):
            name = str(animation.get("name", ""))
            if name not in ("attack_Slot", "idle_Slot", "walk_Slot"):
                continue
            input_counts = []
            for sampler in animation.get("samplers", []):
                input_index = int(sampler.get("input", -1))
                if 0 <= input_index < len(accessors):
                    input_counts.append(int(accessors[input_index].get("count", 0)))
            print("  ", name, "sampler_input_counts=", sorted(set(input_counts)))
    return 0

if __name__ == "__main__":
    sys.exit(main())
