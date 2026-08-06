"""Print one GLB structural audit as JSON without importing it into Godot."""

from __future__ import annotations

import argparse
import json
import pathlib

from audit_asset_folder import inspect_glb


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=pathlib.Path, required=True)
    args = parser.parse_args()
    print(json.dumps(inspect_glb(args.input), ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
