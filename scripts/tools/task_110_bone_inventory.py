"""TASK_110 read-only bone inventory for the TASK_107 master source."""
import json
import pathlib
import struct
import sys

SOURCE = pathlib.Path(r"E:\godot\project\peter-rpg\Assets_RAW\Source_GLB\TASK_107_fixed_outfit_player_a.glb")


def read_glb(path: pathlib.Path) -> tuple[dict, bytes]:
    raw = path.read_bytes()
    magic, version, length = struct.unpack_from("<III", raw, 0)
    assert magic == 0x46546C67 and version == 2 and length <= len(raw)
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
    document, _ = read_glb(SOURCE)
    nodes = document.get("nodes", [])
    node_names = [str(node.get("name", "")) for node in nodes]
    print("TOTAL_NODES", len(node_names))
    skins = document.get("skins", [])
    for skin_index, skin in enumerate(skins):
        joint_indices = [int(j) for j in skin.get("joints", [])]
        joint_names = [node_names[j] if 0 <= j < len(node_names) else "<missing>" for j in joint_indices]
        print("SKIN", skin_index, "joints", len(joint_indices), "skeleton", skin.get("skeleton"))
        print("JOINT_NAMES", json.dumps(joint_names, ensure_ascii=False, indent=1))
    wanted = ["Root", "Hips", "LeftHand", "RightHand", "Back", "Waist", "root.x", "hand.l", "hand.r", "spine_01.x", "spine_02.x", "spine_03.x"]
    present = [name for name in wanted if name in node_names]
    missing = [name for name in wanted if name not in node_names]
    print("WANTED_PRESENT", json.dumps(present, ensure_ascii=False))
    print("WANTED_MISSING", json.dumps(missing, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
