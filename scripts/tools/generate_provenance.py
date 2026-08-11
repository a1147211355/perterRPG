"""Generate data/asset_pipeline/provenance/provenance.json (asset directory
reorganization mapping). One-shot migration tool: enumerates assets, assigns
categories (character/prop/env) and unique 4-char short ids, and records
old_path -> new_name mappings as the rollback basis for git mv steps.
"""

from __future__ import annotations

import json
import pathlib
import random
import re

random.seed(20260807)
ID_CHARS = "abcdefghjkmnpqrstuvwxyz23456789"  # exclude 0/o/1/l/i
used_ids: set[str] = set()


def new_id() -> str:
    while True:
        candidate = "".join(random.choice(ID_CHARS) for _ in range(4))
        if candidate not in used_ids:
            used_ids.add(candidate)
            return candidate


def role_from(name: str) -> str:
    stem = pathlib.Path(name).stem
    stem = re.sub(r"^TASK_\d+_", "", stem)
    stem = re.sub(r"^(TASK_)?ENV_", "", stem)
    for suffix in [r"_tpose_reference$", r"_reference$", r"_validation_01$",
                   r"_game_ready_lod\d+$", r"_game_ready$", r"_lod\d+$"]:
        stem = re.sub(suffix, "", stem)
    stem = re.sub(r"_+$", "", stem)
    return stem[:24] or "asset"


def category_of(name: str, path: str) -> str:
    upper = (name + " " + path).upper()
    if "TASK_108" in upper or "SHIELD" in upper:
        return "prop"
    if any(token in upper for token in [
        "TASK_106", "TASK_107", "TASK_109", "TASK_110", "TASK_111", "TASK_131",
        "CHARACTER", "PLAYER", "NPC",
    ]):
        return "character"
    return "env"


def emit(old_path: str, category: str, description: str) -> None:
    name = pathlib.Path(old_path).name
    role = role_from(name)
    rid = new_id()
    records.append({
        "short_id": rid,
        "role": role,
        "old_path": old_path,
        "new_path": None,
        "new_name": f"{role}_{rid}{pathlib.Path(old_path).suffix}",
        "task_source": re.match(r"(TASK_\d+)", name).group(1) if re.match(r"(TASK_\d+)", name) else "",
        "category": category,
        "description": description,
    })


records: list[dict] = []

for p in sorted(pathlib.Path("Assets_RAW/Source_Images").rglob("*.png")):
    rel = str(p).replace("\\", "/")
    emit(rel, category_of(p.name, rel), "参考图")

for p in sorted(pathlib.Path("Assets_RAW/Source_GLB").rglob("*.glb")):
    rel = str(p).replace("\\", "/")
    emit(rel, category_of(p.name, rel), "源 GLB")

for p in sorted(pathlib.Path("Assets_PROCESSING/Textures").rglob("*.png")):
    rel = str(p).replace("\\", "/")
    emit(rel, category_of(p.name, rel), "PBR 贴图")

for p in sorted(pathlib.Path("Assets_PROCESSING/GLB").rglob("*.glb")):
    rel = str(p).replace("\\", "/")
    emit(rel, category_of(p.name, rel), "处理 GLB")

for task_dir in sorted(pathlib.Path("Assets_Game").glob("TASK_*")):
    if not task_dir.is_dir():
        continue
    task_name = task_dir.name
    for asset_dir in sorted(task_dir.iterdir()):
        if not asset_dir.is_dir():
            continue
        rid = new_id()
        records.append({
            "short_id": rid,
            "role": asset_dir.name,
            "old_path": str(asset_dir).replace("\\", "/"),
            "new_path": None,
            "new_name": asset_dir.name,
            "task_source": task_name,
            "category": category_of(task_name + " " + asset_dir.name, str(asset_dir)),
            "description": "Game 资产（processor 输出）",
            "move_mode": "directory",
        })

out = {"schema": "asset_provenance_v1", "generated_at": "2026-08-07", "records": records}
pathlib.Path("data/asset_pipeline/provenance/provenance.json").write_text(
    json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8"
)
print("records:", len(records))
from collections import Counter
print("categories:", dict(Counter(r["category"] for r in records)))
print("ids unique:", len({r["short_id"] for r in records}) == len(records))
