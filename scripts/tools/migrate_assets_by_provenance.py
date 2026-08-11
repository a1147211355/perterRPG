"""Migrate assets according to data/asset_pipeline/provenance/provenance.json.

Reads the provenance mapping (old_path -> category/new_name) and performs
git mv for each record. Directory-level records (Assets_Game) move the whole
<asset_id>/ directory; file-level records (images/GLB/textures) move and
rename the file. Updates provenance new_path after each move.

Usage: python scripts/tools/migrate_assets_by_provenance.py
"""

from __future__ import annotations

import json
import pathlib
import shutil

PROVENANCE = pathlib.Path("data/asset_pipeline/provenance/provenance.json")
TARGET_ROOTS = {
    "参考图": "Assets_RAW/Source_Images",
    "源 GLB": "Assets_RAW/Source_GLB",
    "PBR 贴图": "Assets_PROCESSING/Textures",
    "处理 GLB": "Assets_PROCESSING/GLB",
    "Game 资产（processor 输出）": "Assets_Game",
}


def move_path(src: str, dst: str) -> bool:
    """Move file or directory (assets are gitignored, so plain filesystem move;
    provenance.json keeps the old_path/new_path mapping for rollback)."""
    try:
        shutil.move(src, dst)
        return True
    except OSError as exc:
        print(f"MOVE_FAIL {src} -> {dst}: {exc}")
        return False


def main() -> int:
    data = json.loads(PROVENANCE.read_text(encoding="utf-8"))
    records: list[dict] = data["records"]
    moved = 0
    failed: list[str] = []
    for record in records:
        old = record["old_path"]
        category = record["category"]
        new_name = record["new_name"]
        description = record.get("description", "")
        root = TARGET_ROOTS.get(description)
        if root is None:
            failed.append(f"{old}: unknown description {description}")
            continue
        target_dir = pathlib.Path(root) / category
        target_dir.mkdir(parents=True, exist_ok=True)
        new_path = str(target_dir / new_name)
        if record.get("move_mode") == "directory":
            # 目录级移动：new_name 保持 asset_id 名
            new_path = str(target_dir / pathlib.Path(old).name)
        if move_path(old, new_path):
            record["new_path"] = new_path
            moved += 1
        else:
            failed.append(old)
    PROVENANCE.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"MIGRATED {moved} / {len(records)}")
    if failed:
        print("FAILED:")
        for f in failed:
            print("  ", f)
    return 0 if not failed else 1


if __name__ == "__main__":
    raise SystemExit(main())
