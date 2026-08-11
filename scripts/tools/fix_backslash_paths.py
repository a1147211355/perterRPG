#!/usr/bin/env python3
"""Fix backslash res:// paths in GameReady tscn files (Windows path joins
leaked into ext_resource paths, which Godot cannot parse)."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]

def main() -> None:
    targets = []
    for arg in sys.argv[1:]:
        targets.append(pathlib.Path(arg))
    if not targets:
        targets = list((ROOT / "Assets_Game").rglob("*.tscn"))
    fixed = []
    for p in targets:
        if not p.exists():
            continue
        text = p.read_text(encoding="utf-8")
        if "\\" not in text:
            continue
        # 仅把 res:// 路径段内的反斜杠换为正斜杠（ext_resource path 属性等）
        new_text = re.sub(r'res://[^"\s]*', lambda m: m.group(0).replace("\\", "/"), text)
        p.write_text(new_text, encoding="utf-8")
        fixed.append(str(p.relative_to(ROOT)))
    print("FIXED %d files" % len(fixed))
    for f in fixed:
        print("  %s" % f)

if __name__ == "__main__":
    main()
