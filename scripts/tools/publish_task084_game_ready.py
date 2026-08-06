"""Publish a verified TASK_084 batch into the validation GameReady folder.

The source GLBs are treated as read-only. The publisher prepares every new
file in a sibling staging directory, verifies the complete set, then replaces
only the old validation exports. Metadata, collision scenes and reports stay
in Assets_Game and reports/conversion; the validation folder contains GLBs
only so it remains easy to inspect and hand off.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import pathlib
import shutil
import struct
from datetime import datetime, timezone


def sha256(path: pathlib.Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def is_glb(path: pathlib.Path) -> bool:
    if path.stat().st_size < 12:
        return False
    with path.open("rb") as stream:
        magic, version, declared_length = struct.unpack("<4sII", stream.read(12))
    return magic == b"glTF" and version == 2 and declared_length <= path.stat().st_size


def file_record(path: pathlib.Path, root: pathlib.Path | None = None) -> dict:
    relative = path.relative_to(root).as_posix() if root is not None else path.as_posix()
    return {"path": relative, "bytes": path.stat().st_size, "sha256": sha256(path)}


def safe_target(path: pathlib.Path, expected_name: str) -> None:
    if path.name != expected_name:
        raise ValueError(f"refusing unexpected target directory: {path}")
    if not path.is_absolute():
        raise ValueError(f"paths must be absolute: {path}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=pathlib.Path, required=True)
    parser.add_argument("--stage", type=pathlib.Path, required=True)
    parser.add_argument("--target", type=pathlib.Path, required=True)
    parser.add_argument("--report", type=pathlib.Path, required=True)
    parser.add_argument("--remove-legacy-stage", type=pathlib.Path)
    args = parser.parse_args()

    source = args.source.resolve()
    stage = args.stage.resolve()
    target = args.target.resolve()
    report_path = args.report.resolve()
    safe_target(source, "source_glb")
    safe_target(target, "game_ready_glb")
    if stage.name != "_task084_task076":
        raise ValueError(f"refusing unexpected batch stage: {stage}")
    if args.remove_legacy_stage is not None:
        legacy_stage = args.remove_legacy_stage.resolve()
        if legacy_stage.name != "_processor_validation":
            raise ValueError(f"refusing unexpected legacy stage: {legacy_stage}")
    else:
        legacy_stage = None

    source_glbs = sorted(source.glob("*.glb"))
    if len(source_glbs) != 22:
        raise ValueError(f"expected 22 source GLBs, got {len(source_glbs)}")
    source_before = {path.name: file_record(path, source) for path in source_glbs}

    old_files = sorted(path for path in target.iterdir() if path.is_file())
    old_records = [file_record(path, target) for path in old_files]
    structured = sorted(target.glob("*_structured_game_ready_lod*.glb"))
    if len(structured) != 21:
        raise ValueError(f"expected 21 specialized tree/water GLBs, got {len(structured)}")

    staging = target.with_name(target.name + ".__task084_stage")
    if staging.exists():
        if staging.is_dir():
            shutil.rmtree(staging)
        else:
            staging.unlink()
    staging.mkdir(parents=True)

    published = []
    for source_path in source_glbs:
        stem = source_path.stem
        stage_dir = stage / stem
        stage_files = {
            "lod0": stage_dir / f"{stem}_game.glb",
            "lod1": stage_dir / f"{stem}_lod1.glb",
            "lod2": stage_dir / f"{stem}_lod2.glb",
        }
        for level, stage_path in stage_files.items():
            if not stage_path.is_file() or not is_glb(stage_path):
                raise ValueError(f"missing or invalid {level}: {stage_path}")
        destination_files = {
            "lod0": staging / f"{stem}_game_ready_lod0.glb",
            "lod1": staging / f"{stem}_game_ready_lod1.glb",
            "lod2": staging / f"{stem}_game_ready_lod2.glb",
        }
        for level, stage_path in stage_files.items():
            destination = destination_files[level]
            shutil.copy2(stage_path, destination)
            published.append({
                "source": source_path.relative_to(source).as_posix(),
                "level": level,
                "path": destination.name,
                "stage_path": stage_path.as_posix(),
                "bytes": destination.stat().st_size,
                "sha256": sha256(destination),
            })

    retained = []
    for structured_path in structured:
        destination = staging / structured_path.name
        shutil.copy2(structured_path, destination)
        retained.append({
            "path": destination.name,
            "source": structured_path.name,
            "bytes": destination.stat().st_size,
            "sha256": sha256(destination),
            "reason": "保留 TASK_082 树木/流水结构化验证语义与场景引用",
        })

    staged_files = sorted(staging.glob("*.glb"))
    if len(staged_files) != 87:
        raise ValueError(f"staged output count mismatch: {len(staged_files)}")

    for old_file in old_files:
        old_file.unlink()
    for staged_file in staged_files:
        shutil.move(str(staged_file), str(target / staged_file.name))
    staging.rmdir()

    removed_source = []
    for child in sorted(source.iterdir()):
        if child.is_file() and child.suffix.lower() != ".glb":
            removed_source.append(file_record(child, source))
            child.unlink()

    removed_legacy = []
    if legacy_stage is not None and legacy_stage.exists():
        for child in sorted(legacy_stage.rglob("*")):
            if child.is_file():
                removed_legacy.append(file_record(child, legacy_stage))
        shutil.rmtree(legacy_stage)

    source_after = {path.name: file_record(path, source) for path in sorted(source.glob("*.glb"))}
    if source_before != source_after:
        raise RuntimeError("source GLB inventory changed during publish")

    final_files = sorted(target.glob("*.glb"))
    final_bytes = sum(path.stat().st_size for path in final_files)
    report = {
        "schema": "mmorpg_task084_game_ready_publish",
        "status": "completed",
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "source": {
            "root": source.as_posix(),
            "model_count": len(source_after),
            "files": list(source_after.values()),
            "external_sidecars_removed": removed_source,
        },
        "old_target": {
            "root": target.as_posix(),
            "file_count": len(old_records),
            "bytes": sum(item["bytes"] for item in old_records),
            "files": old_records,
        },
        "new_target": {
            "root": target.as_posix(),
            "file_count": len(final_files),
            "bytes": final_bytes,
            "asset_processor_files": published,
            "retained_specialized_files": retained,
        },
        "legacy_stage_removed": removed_legacy,
        "notes": [
            "源 GLB 未覆盖，且发布前后 SHA-256 完全一致。",
            "普通模型由 TASK_084 Asset Processor 生成 LOD0/LOD1/LOD2。",
            "树木/流水结构化 GLB 继续保留，避免破坏现有验证场景的树干碰撞和水体区域语义。",
            "Asset Processor 的 asset_metadata.json、optimization_report.json、碰撞场景和 backend 报告保留在 Assets_Game/_task084_task076。",
        ],
    }
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({
        "status": report["status"],
        "source_glbs": len(source_after),
        "published_asset_processor_glbs": len(published),
        "retained_specialized_glbs": len(retained),
        "target_glbs": len(final_files),
        "target_bytes": final_bytes,
        "removed_source_sidecars": len(removed_source),
        "removed_legacy_files": len(removed_legacy),
        "report": report_path.as_posix(),
    }, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
