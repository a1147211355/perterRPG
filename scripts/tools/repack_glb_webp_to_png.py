"""Re-encode embedded WebP images inside GLB files as PNG.

Godot's glTF importer does not load embedded WebP images, which leaves
materials untextured (white models). This rewrites every `image/webp`
bufferView payload to `image/png` and rebuilds the GLB binary chunk with
fresh byte offsets (4-byte aligned).

Usage: python scripts/tools/repack_glb_webp_to_png.py [directory|file ...]
"""

from __future__ import annotations

import io
import json
import pathlib
import struct
import sys

from PIL import Image

from optimize_validation_glb import read_glb

MAGIC = 0x46546C67  # "glTF"
CHUNK_JSON = 0x4E4F534A  # "JSON"
CHUNK_BIN = 0x004E4942  # "BIN\0"


def _align4(size: int) -> int:
    return (size + 3) & ~3


def repack(path: pathlib.Path) -> int:
    """Return number of images re-encoded (0 if none/unchanged)."""
    source = read_glb(path)
    document = source.document
    binary = source.binary
    images = document.get("images", [])
    buffer_views = document.get("bufferViews", [])
    changed = 0
    needs_work = False
    for im in images:
        if not isinstance(im, dict) or "bufferView" not in im:
            continue
        view = buffer_views[int(im["bufferView"])]
        if im.get("mimeType") == "image/webp" or "mimeType" in view:
            needs_work = True
            break
    if not needs_work:
        return 0

    # 1) Decode every bufferView payload; re-encode webp payloads as PNG.
    image_payloads: list[bytes] = []
    for im in images:
        if not isinstance(im, dict) or "bufferView" not in im:
            image_payloads.append(b"")
            continue
        view_index = int(im["bufferView"])
        view = buffer_views[view_index]
        start = int(view.get("byteOffset", 0))
        data = binary[start : start + int(view["byteLength"])]
        if im.get("mimeType") == "image/webp":
            decoded = Image.open(io.BytesIO(data))
            out = io.BytesIO()
            decoded.save(out, format="PNG")
            data = out.getvalue()
            im["mimeType"] = "image/png"
            changed += 1
        image_payloads.append(data)

    # 2) Snapshot every bufferView payload from the old binary.
    all_payloads: list[bytes] = []
    for view in buffer_views:
        start = int(view.get("byteOffset", 0))
        all_payloads.append(binary[start : start + int(view.get("byteLength", 0))])

    # 3) Rebuild binary chunk: image bufferViews first, then the rest.
    image_views: dict[int, bytes] = {}
    for index, im in enumerate(images):
        if isinstance(im, dict) and "bufferView" in im:
            image_views[int(im["bufferView"])] = image_payloads[index]
    offsets_by_view: dict[int, int] = {}
    new_binary = bytearray()

    def alloc(data: bytes) -> int:
        offset = _align4(len(new_binary))
        new_binary.extend(data)
        new_binary.extend(b"\x00" * (_align4(len(new_binary)) - len(new_binary)))
        return offset

    for view_index, data in image_views.items():
        offsets_by_view[view_index] = alloc(data)
    for view_index in range(len(buffer_views)):
        if view_index in offsets_by_view:
            continue
        offsets_by_view[view_index] = alloc(all_payloads[view_index])

    # 4) Update bufferView offsets/lengths and buffer size.
    for view_index, view in enumerate(buffer_views):
        view["byteOffset"] = offsets_by_view[view_index]
        if view_index in image_views:
            view["byteLength"] = len(image_views[view_index])
            # Blender writes mimeType into bufferView (non-standard); stale webp
            # here makes Godot decode PNG bytes as webp and fail. Remove it.
            view.pop("mimeType", None)
        else:
            view["byteLength"] = len(all_payloads[view_index])
    for buffer in document.get("buffers", []):
        buffer["byteLength"] = len(new_binary)

    # 5) Reassemble GLB. JSON chunk data must itself be 4-byte aligned (pad with
    # trailing spaces, folded into the chunk size); Godot does not skip
    # inter-chunk padding, so chunks must be aligned natively.
    json_bytes = json.dumps(document, ensure_ascii=False).encode("utf-8")
    json_bytes += b"\x20" * ((-len(json_bytes)) % 4)
    json_chunk = struct.pack("<I", len(json_bytes)) + struct.pack("<I", CHUNK_JSON) + json_bytes
    bin_chunk = struct.pack("<I", len(new_binary)) + struct.pack("<I", CHUNK_BIN) + bytes(new_binary)
    total = 12 + len(json_chunk) + len(bin_chunk)
    header = struct.pack("<III", MAGIC, 2, total)
    path.write_bytes(header + json_chunk + bin_chunk)
    return changed


def main() -> int:
    targets: list[pathlib.Path] = []
    for arg in sys.argv[1:]:
        p = pathlib.Path(arg)
        if p.is_dir():
            targets.extend(sorted(p.glob("*.glb")))
        elif p.is_file() and p.suffix.lower() == ".glb":
            targets.append(p)
    total_changed = 0
    for target in targets:
        try:
            changed = repack(target)
        except Exception as exc:  # noqa: BLE001 - report and continue
            print(f"FAIL {target}: {exc}")
            continue
        if changed:
            total_changed += changed
            print(f"REPACKED {target.name}: {changed} image(s)")
    print(f"DONE total_images_repacked={total_changed} files={len(targets)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
