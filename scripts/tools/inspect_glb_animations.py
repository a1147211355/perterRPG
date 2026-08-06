"""Print compact glTF animation channel targets for a GLB."""

from __future__ import annotations

import argparse
import json
import pathlib
import struct


def read_document(path: pathlib.Path) -> dict:
    raw = path.read_bytes()
    _, version, length = struct.unpack_from("<III", raw, 0)
    if version != 2 or length > len(raw):
        raise ValueError("not a GLB v2")
    offset = 12
    document = None
    while offset < length:
        chunk_length, chunk_type = struct.unpack_from("<II", raw, offset)
        chunk = raw[offset + 8:offset + 8 + chunk_length]
        if chunk_type == 0x4E4F534A:
            document = json.loads(chunk.decode("utf-8"))
        offset += 8 + chunk_length
    return document or {}


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=pathlib.Path)
    args = parser.parse_args()
    document = read_document(args.input)
    nodes = document.get("nodes", [])
    print("FILE", args.input)
    print("NODES", len(nodes), "SKINS", len(document.get("skins", [])), "ANIMATIONS", len(document.get("animations", [])))
    for animation in document.get("animations", []):
        targets = []
        for sampler_index in [channel.get("sampler") for channel in animation.get("channels", [])]:
            _ = sampler_index
        for channel in animation.get("channels", []):
            target = channel.get("target", {})
            node_index = target.get("node", -1)
            node_name = nodes[node_index].get("name", "") if 0 <= node_index < len(nodes) else "<missing>"
            targets.append({"node": node_index, "name": node_name, "path": target.get("path", "")})
        print(animation.get("name", ""), "channels", len(targets), "sample", targets[:8])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
