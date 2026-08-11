"""Rewrite path references across the project after asset directory migration.

Reads data/asset_pipeline/provenance/provenance.json (old_path -> new_path)
plus a fixed mapping for test assets (assets/source/... -> tmp/test_assets/),
and rewrites every text file (code/config/docs/tests) that references old
paths. Skips .godot/, tmp/, the provenance file itself and binary files.

Usage: python scripts/tools/rewrite_asset_paths.py
"""

from __future__ import annotations

import json
import re
import pathlib

PROVENANCE = pathlib.Path("data/asset_pipeline/provenance/provenance.json")
ROOT = pathlib.Path(".")
SKIP_DIRS = {".godot", "tmp", "provenance", "archive"}
SKIP_FILES = {
    "provenance.json", "migrate_assets_by_provenance.py", "rewrite_asset_paths.py",
    "generate_provenance.py",
}
TEXT_EXTENSIONS = {
    ".gd", ".py", ".json", ".md", ".sh", ".tres", ".tscn", ".txt", ".cfg",
    ".cs", ".yml", ".yaml", ".xml", ".import", ".godot",
}

# Fixed mappings for test assets moved to tmp/test_assets/ (not in provenance).
FIXED_MAPPINGS = [
    ("assets/source/environment/validation/task_076", "tmp/test_assets/task_076"),
    ("assets/source/environment/validation/task_075", "tmp/test_assets/task_075"),
    ("assets/source/environment/validation/task_090", "tmp/test_assets/task_090"),
    ("assets/source/environment/validation/task_094", "tmp/test_assets/task_094"),
    ("assets/source/characters/character.player_avatar", "tmp/test_assets/character.player_avatar"),
    ("assets/animation_sources", "tmp/test_assets/animation_sources"),
    ("assets/3d", "tmp/test_assets/3d"),
    ("Assets_RAW/Source_Images/character_done", "Assets_RAW/Source_Images/character"),
    ("Assets_RAW/Source_Images/env_done", "Assets_RAW/Source_Images/env"),
    ("Assets_RAW/Source_GLB/ENV", "Assets_RAW/Source_GLB/env"),
]


def load_mappings() -> list[tuple[str, str]]:
    data = json.loads(PROVENANCE.read_text(encoding="utf-8"))
    mappings = []
    for record in data["records"]:
        old = record["old_path"]
        new = record.get("new_path")
        if new:
            mappings.append((old, new))
    mappings.extend(FIXED_MAPPINGS)
    # Longest first to avoid partial matches.
    mappings.sort(key=lambda pair: -len(pair[0]))
    return mappings


def rewrite_file(path: pathlib.Path, mappings: list[tuple[str, str]]) -> int:
    try:
        text = path.read_text(encoding="utf-8")
    except (UnicodeDecodeError, OSError):
        return 0
    original = text
    for old, new in mappings:
        # res://-prefixed form first.
        text = text.replace("res://" + old, "res://" + new)
        # Boundary-guarded bare form: must not match a suffix inside a longer
        # path (e.g. assets/3d inside test_assets/3d).
        pattern = re.compile(r"(?<![A-Za-z0-9_])" + re.escape(old) + r"(?![A-Za-z0-9_])")
        text = pattern.sub(lambda _match: new, text)
    if text != original:
        path.write_text(text, encoding="utf-8")
        return 1
    return 0


def main() -> int:
    mappings = load_mappings()
    print(f"mappings: {len(mappings)}")
    changed = 0
    scanned = 0
    for path in sorted(ROOT.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(ROOT)
        if any(part in SKIP_DIRS for part in rel.parts):
            continue
        if path.name in SKIP_FILES:
            continue
        if path.suffix.lower() not in TEXT_EXTENSIONS:
            continue
        scanned += 1
        changed += rewrite_file(path, mappings)
    print(f"scanned {scanned} files, rewrote {changed}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
