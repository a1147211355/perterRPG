"""External backend used by the Godot Asset Processor.

This adapter is deliberately conservative: static assets use the existing
single-mesh writer and formal Blender QEM simplifier. Character masters use a
separate document-preserving path that keeps skins, joint/weight accessors and
animation channels intact while resizing embedded textures. It does not claim
to author character LOD topology; preserved skinned geometry is reported as a
review gate until a rig-safe decimator is available.

Speed optimization contract (TASK_130):

- Batch LOD mode: one backend call may serve all LOD levels. Static QEM levels
  share a single Blender session (one import, one decimate+export per level).
  Skinned/preserved levels are processed once and the remaining levels are
  byte-identical copies.
- Single SHA256 per backend call: the source hash is computed exactly once and
  reused for every level report.
- Incremental cache: a marker keyed by source hash + processing spec is written
  next to the outputs; a later identical call skips all expensive work and
  replays the stored per-level reports.
- Timing: every report records per-stage and per-level wall time so batch runs
  can be machine-verified and compared.

Single-level mode remains fully supported with the same report schema; the new
fields (timing, cache, copied_from_lod0) are additive only. In batch mode each
level still gets its own report file with exactly the same schema, so existing
consumers that read per-level report files are unchanged.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import time

from optimize_validation_glb import (
    accessor_array,
    apply_material_policy,
    optimize_embedded_images,
    optimize_one,
    read_glb,
    rewrite_glb_preserving_document,
    triangle_count,
)


QEM_SCRIPT = pathlib.Path(__file__).with_name("blender_qem_decimate.py")
QEM_METHOD = "blender_decimate_collapse_qem"
# The `equipment_hard_surface` profile and TASK_108 contract author
# `topology_preserving_qem` to describe the same formal Blender Decimate/Collapse
# simplifier (delimit NORMAL/MATERIAL/SEAM/UV). Accept it as an alias so
# contract-bound equipment LOD runs take the QEM path instead of silently
# falling back to the legacy vertex-cluster simplifier (TASK_108 remediation).
QEM_METHOD_ALIASES = (QEM_METHOD, "topology_preserving_qem")


def _uses_qem(method: str) -> bool:
    return str(method).strip().lower() in QEM_METHOD_ALIASES


def _blender_executable() -> str:
    configured = os.environ.get("ASSET_PROCESSOR_BLENDER", "").strip()
    if configured:
        return configured
    discovered = shutil.which("blender")
    if discovered:
        return discovered
    candidates = [
        pathlib.Path(r"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"),
        pathlib.Path(r"C:\Program Files\Blender Foundation\Blender 4.3\blender.exe"),
    ]
    for candidate in candidates:
        if candidate.exists():
            return str(candidate)
    return ""


def _run_qem_batch(input_path: pathlib.Path, levels: list[dict], temp_dir: pathlib.Path) -> tuple[dict, dict]:
    """Run one Blender session for every QEM level requested.

    Returns (qem_batch_report, per_level_reports). The batch report keeps the
    session evidence (import_count=1, blender_session=1, per-level timing);
    per-level reports keep the exact fields the single-mode simplifier used.
    """
    blender = _blender_executable()
    if not blender:
        raise RuntimeError("topology-preserving LOD requires Blender; set ASSET_PROCESSOR_BLENDER or install Blender")
    if not QEM_SCRIPT.exists():
        raise RuntimeError(f"missing formal LOD simplifier: {QEM_SCRIPT}")
    qem_report_path = temp_dir / "qem_batch_report.json"
    command = [
        blender,
        "--background",
        "--python",
        str(QEM_SCRIPT),
        "--",
        "--input",
        str(input_path),
        "--report",
        str(qem_report_path),
    ]
    for level in levels:
        command.extend(["--lod-output", str(level["qem_path"]), "--lod-target", str(max(1, int(level["target"])))])
    process = subprocess.run(
        command,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=600,
    )
    qem_report: dict = {}
    if qem_report_path.exists():
        qem_report = json.loads(qem_report_path.read_text(encoding="utf-8"))
    if process.returncode != 0 or qem_report.get("status") != "completed":
        detail = qem_report.get("errors", []) if qem_report else (process.stderr or "")[-4000:]
        raise RuntimeError(f"formal Blender QEM batch simplification failed: {detail}")
    qem_report["blender_executable"] = blender
    qem_report["stdout_tail"] = (process.stdout or "")[-2000:]
    qem_report["stderr_tail"] = (process.stderr or "")[-2000:]
    per_level: dict[str, dict] = {}
    for level in levels:
        stored = None
        for entry in qem_report.get("levels", []):
            if isinstance(entry, dict) and pathlib.Path(str(entry.get("output", ""))) == level["qem_path"]:
                stored = entry
                break
        if stored is None:
            raise RuntimeError("Blender QEM batch report is missing a requested level")
        stored.setdefault("warnings", [])
        stored.setdefault("errors", [])
        stored.setdefault("topology_preservation", {})
        stored.setdefault("output_triangles", 0)
        stored.setdefault("source_triangles", 0)
        stored.setdefault("target_reached", False)
        stored.setdefault("geometry_mode", QEM_METHOD)
        # Keep the per-level simplifier record self-describing exactly like the
        # historical single-target script report.
        stored["tool"] = "scripts/tools/blender_qem_decimate.py"
        stored["method"] = QEM_METHOD
        stored["input"] = str(input_path)
        stored["output"] = str(level["qem_path"])
        stored["target_triangles"] = int(level["target"])
        per_level[str(level["target"])] = stored
    return qem_report, per_level


def _parse_range(value: str, fallback: list[float]) -> list[float]:
    try:
        parts = [float(part.strip()) for part in value.split(",")]
        return parts if len(parts) == 2 else fallback
    except ValueError:
        return fallback


def _spec_sha256(levels: list[dict], args: argparse.Namespace, material_policy: dict) -> str:
    canonical = {
        "levels": [
            {"target": int(level["target"]), "output": level["output"].name, "preserve": bool(level["preserve"])}
            for level in levels
        ],
        "max_texture_size": int(args.max_texture_size),
        "texture_quality": float(args.texture_quality),
        "geometry_method": str(args.geometry_method),
        "rig_safe_character": bool(args.rig_safe_character),
        "material_policy": material_policy,
    }
    return hashlib.sha256(json.dumps(canonical, sort_keys=True, ensure_ascii=False).encode("utf-8")).hexdigest()


def _level_spec(args: argparse.Namespace) -> list[dict]:
    levels = [
        {
            "output": args.output.resolve(),
            "target": int(args.target_triangles),
            "report": args.report.resolve(),
            "preserve": bool(args.preserve_geometry),
        }
    ]
    for index, extra_output in enumerate(args.extra_lod_output):
        extra_target = args.extra_lod_target[index] if index < len(args.extra_lod_target) else args.target_triangles
        extra_report = args.extra_lod_report[index] if index < len(args.extra_lod_report) else args.report
        extra_preserve = str(args.extra_lod_preserve[index]).strip().lower() in ("1", "true", "yes") if index < len(args.extra_lod_preserve) else False
        levels.append({
            "output": extra_output.resolve(),
            "target": int(extra_target),
            "report": extra_report.resolve(),
            "preserve": bool(extra_preserve),
        })
    return levels


def _read_report(path: pathlib.Path) -> dict:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
        return value if isinstance(value, dict) else {}
    except Exception:
        return {}


def _write_report(path: pathlib.Path, report: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=pathlib.Path, required=True)
    parser.add_argument("--output", type=pathlib.Path, required=True)
    parser.add_argument("--report", type=pathlib.Path, required=True)
    parser.add_argument("--target-triangles", type=int, required=True)
    parser.add_argument("--extra-lod-output", action="append", type=pathlib.Path, default=[])
    parser.add_argument("--extra-lod-target", action="append", type=int, default=[])
    parser.add_argument("--extra-lod-report", action="append", type=pathlib.Path, default=[])
    parser.add_argument("--extra-lod-preserve", action="append", type=str, default=[])
    parser.add_argument("--cache-marker", type=pathlib.Path)
    parser.add_argument("--max-texture-size", type=int, default=0)
    parser.add_argument("--texture-quality", type=float, default=0.82)
    parser.add_argument("--preserve-geometry", action="store_true")
    parser.add_argument("--geometry-method", default="")
    parser.add_argument("--material-non-metal", action="store_true")
    parser.add_argument("--metallic-policy", default="")
    parser.add_argument("--roughness-range", default="0.65,0.9")
    parser.add_argument("--specular-range", default="0.25,0.5")
    parser.add_argument("--rig-safe-character", action="store_true")
    args = parser.parse_args()

    started_at = time.perf_counter()
    batch_mode = bool(args.extra_lod_output)
    input_path = args.input.resolve()
    levels = _level_spec(args)
    for level in levels:
        if "preserve" not in level:
            level["preserve"] = False
    material_policy = {
        "non_metal": bool(args.material_non_metal),
        "metallic_policy": args.metallic_policy,
        "roughness_range": _parse_range(args.roughness_range, [0.65, 0.9]),
        "specular_range": _parse_range(args.specular_range, [0.25, 0.5]),
    }
    if not material_policy["non_metal"] and not material_policy["metallic_policy"]:
        material_policy = {}
    spec_hash = _spec_sha256(levels, args, material_policy)
    level_names = [level["output"].name for level in levels]

    envelope: dict = {
        "tool": "scripts/tools/asset_processor_backend.py",
        "input": str(input_path),
        "output": str(levels[0]["output"]),
        "target_triangles": int(levels[0]["target"]),
        "max_texture_size": int(args.max_texture_size),
        "texture_quality": float(args.texture_quality),
        "preserve_geometry": bool(args.preserve_geometry),
        "geometry_method": str(args.geometry_method),
        "rig_safe_character": bool(args.rig_safe_character),
        "material_policy": material_policy,
        "batch": batch_mode,
        "levels_requested": len(levels),
        "status": "failed",
        "errors": [],
        "warnings": [],
        "timing": {},
        "source_sha256": "",
        "cache": {"hit": False},
    }
    try:
        if input_path == levels[0]["output"]:
            raise ValueError("output must be different from input; source files are read-only")
        if input_path.suffix.lower() != ".glb":
            raise ValueError("only GLB is supported by the built-in backend")
        read_started = time.perf_counter()
        source_bytes = input_path.read_bytes()
        source_sha256 = hashlib.sha256(source_bytes).hexdigest()
        read_ms = int((time.perf_counter() - read_started) * 1000)
        envelope["source_sha256"] = source_sha256
        source = read_glb(input_path)
        material_gate = apply_material_policy(source, material_policy)
        is_rigged = bool(source.document.get("animations") or source.document.get("skins"))
        cloth_deformation_safe = args.geometry_method == "cloth_deformation_safe_preserve"
        if is_rigged and not args.rig_safe_character:
            raise ValueError("animated/skinned GLB requires --rig-safe-character")
        if len(source.document.get("meshes", [])) != 1 or len(source.document["meshes"][0].get("primitives", [])) != 1:
            raise ValueError("built-in backend accepts one mesh with one primitive")
        primitive = source.document["meshes"][0]["primitives"][0]
        index_values = accessor_array(source, int(primitive["indices"])).reshape(-1)
        source_triangles = triangle_count(index_values, int(primitive.get("mode", 4)))
        source_vertices = int(accessor_array(source, int(primitive["attributes"]["POSITION"])).shape[0])

        marker_path = args.cache_marker.resolve() if args.cache_marker else None
        marker = _read_report(marker_path) if marker_path else {}
        cache_hit = bool(marker) and marker.get("source_sha256") == source_sha256 and marker.get("spec_sha256") == spec_hash
        if cache_hit:
            for entry in marker.get("levels", []):
                if not isinstance(entry, dict) or not entry.get("output") or not entry.get("report"):
                    cache_hit = False
                    break
                if not pathlib.Path(entry["report"]).exists() or not pathlib.Path(entry["output"]).exists():
                    cache_hit = False
                    break
        if cache_hit:
            stored_reports: list[dict] = []
            for entry in marker["levels"]:
                stored_reports.append(_read_report(pathlib.Path(entry["report"])))
            envelope["cache"] = {"hit": True, "skipped_levels": level_names, "source_sha256": source_sha256, "spec_sha256": spec_hash}
            envelope["levels"] = stored_reports
            envelope["status"] = "completed"
            envelope["timing"] = {"total_ms": int((time.perf_counter() - started_at) * 1000), "cache_hit_ms": 1}
            print(json.dumps(envelope, ensure_ascii=False), flush=True)
            return 0

        use_single_pass = is_rigged or cloth_deformation_safe or all(level["preserve"] for level in levels)
        per_level_reports: list[dict] = []
        shared_payloads: dict[int, tuple[bytes, str]] | None = None
        texture_records: list[dict] = []
        texture_warnings: list[dict] = []
        texture_ms = 0
        blender_batch_ms = 0
        qem_batch_report: dict = {}
        lod0_output_hash = ""

        if use_single_pass:
            # One full pass for LOD0; every other level is a byte-identical copy.
            # Report semantics stay identical to the historical three-call run:
            # each level still carries the same preserved record and warnings.
            optimize_started = time.perf_counter()
            if is_rigged or cloth_deformation_safe:
                image_payloads, texture_records, texture_warnings = optimize_embedded_images(
                    source,
                    args.max_texture_size,
                    args.texture_quality,
                    material_policy,
                )
                levels[0]["output"].parent.mkdir(parents=True, exist_ok=True)
                levels[0]["output"].write_bytes(rewrite_glb_preserving_document(source, image_payloads))
                texture_ms = int((time.perf_counter() - optimize_started) * 1000)
                rig_warning = {
                    "code": "SKINNED_LOD_GEOMETRY_PRESERVED" if is_rigged else "CLOTH_LOD_GEOMETRY_PRESERVED",
                    "severity": "review_required",
                    "message": (
                        "Skins and animation channels were preserved; topology reduction for character LOD remains a separate rig-safe review gate."
                        if is_rigged
                        else "Deformation-safe clothing topology was preserved; skin binding to rig.humanoid.chapter01.v1 remains a required downstream gate."
                    ),
                    "target_triangles": int(levels[0]["target"]),
                    "output_triangles": source_triangles,
                    "skinning_status": "present" if is_rigged else "pending_binding",
                }
                lod0_output_hash = hashlib.sha256(levels[0]["output"].read_bytes()).hexdigest()
                base_record = {
                    "input": input_path.name,
                    "output": levels[0]["output"].name,
                    "category": "character_humanoid" if is_rigged else "character_cloth",
                    "source_bytes": len(source_bytes),
                    "output_bytes": levels[0]["output"].stat().st_size,
                    "source_sha256": source_sha256,
                    "output_sha256": lod0_output_hash,
                    "source_triangles": source_triangles,
                    "output_triangles": source_triangles,
                    "source_vertices": source_vertices,
                    "output_vertices": source_vertices,
                    "target_triangles": int(levels[0]["target"]),
                    "geometry_mode": "preserved_skinned_source_geometry" if is_rigged else "preserved_clothing_source_geometry",
                    "rig_safe_document_preserved": is_rigged,
                    "cloth_deformation_safe_preserved": cloth_deformation_safe,
                    "skinning_status": "present" if is_rigged else "pending_binding",
                    "skeleton_count": len(source.document.get("skins", [])),
                    "animation_count": len(source.document.get("animations", [])),
                    "animation_names": [str(animation.get("name", "")) for animation in source.document.get("animations", []) if isinstance(animation, dict)],
                    "material_gate": material_gate,
                    "texture_records": texture_records,
                    "texture_warnings": texture_warnings,
                    "lod_geometry_warning": rig_warning,
                    "status": "review_required",
                }
                for level_index, level in enumerate(levels):
                    if level_index > 0:
                        level["output"].parent.mkdir(parents=True, exist_ok=True)
                        shutil.copyfile(levels[0]["output"], level["output"])
                        record = dict(base_record)
                        record["output"] = level["output"].name
                        record["target_triangles"] = int(level["target"])
                        record["output_sha256"] = lod0_output_hash
                    else:
                        record = base_record
                    level_report = {
                        "tool": "scripts/tools/asset_processor_backend.py",
                        "input": str(input_path),
                        "output": str(level["output"]),
                        "target_triangles": int(level["target"]),
                        "max_texture_size": int(args.max_texture_size),
                        "texture_quality": float(args.texture_quality),
                        "preserve_geometry": True,
                        "geometry_method": str(args.geometry_method),
                        "rig_safe_character": True,
                        "material_policy": material_policy,
                        "record": record,
                        "warnings": list(texture_warnings) + [rig_warning],
                        "errors": [],
                        "status": "completed",
                        "source_sha256": source_sha256,
                        "output_sha256": lod0_output_hash,
                        "copied_from_lod0": level_index > 0,
                        "timing": {"texture_optimize_ms": texture_ms, "level_ms": 0},
                    }
                    _write_report(level["report"], level_report)
                    per_level_reports.append(level_report)
            else:
                # Static preserve-all path: write once, copy the rest.
                optimize_started = time.perf_counter()
                image_payloads, texture_records, texture_warnings = optimize_embedded_images(
                    source,
                    args.max_texture_size,
                    args.texture_quality,
                    material_policy,
                )
                texture_ms = int((time.perf_counter() - optimize_started) * 1000)
                levels[0]["output"].parent.mkdir(parents=True, exist_ok=True)
                result = optimize_one(
                    input_path,
                    levels[0]["output"],
                    target_triangles=int(levels[0]["target"]),
                    image_payloads=image_payloads,
                    preserve_geometry=True,
                    material_policy=material_policy,
                )
                result["source_sha256"] = source_sha256
                lod0_output_hash = hashlib.sha256(levels[0]["output"].read_bytes()).hexdigest()
                result["output_sha256"] = lod0_output_hash
                for level_index, level in enumerate(levels):
                    if level_index > 0:
                        level["output"].parent.mkdir(parents=True, exist_ok=True)
                        shutil.copyfile(levels[0]["output"], level["output"])
                        level_result = dict(result)
                        level_result["output"] = level["output"].name
                        level_result["target_triangles"] = int(level["target"])
                        level_result["output_sha256"] = lod0_output_hash
                        record = level_result
                    else:
                        record = result
                    level_report = _static_level_report(
                        input_path, level, dict(record), material_gate, texture_records, texture_warnings,
                        source_sha256, source_triangles, copied_from_lod0=level_index > 0, args=args,
                        material_policy=material_policy,
                    )
                    _write_report(level["report"], level_report)
                    per_level_reports.append(level_report)
        else:
            # Static multi-LOD path: QEM levels share one Blender session.
            non_metal = bool(material_policy.get("non_metal", False)) or str(material_policy.get("metallic_policy", "")).lower() == "forced_zero"
            qem_levels: list[dict] = []
            for level_index, level in enumerate(levels):
                needs_reduction = not level["preserve"] and int(level["target"]) < source_triangles
                if needs_reduction and non_metal and not _uses_qem(args.geometry_method):
                    raise ValueError("contract-bound non-metal LOD requires geometry-method=blender_decimate_collapse_qem (or topology_preserving_qem)")
                if needs_reduction and _uses_qem(args.geometry_method):
                    qem_levels.append({"target": int(level["target"])})
            with tempfile.TemporaryDirectory(prefix="asset_processor_lod_") as temporary:
                temporary_path = pathlib.Path(temporary)
                if qem_levels:
                    for qem_level in qem_levels:
                        qem_level["qem_path"] = temporary_path / ("qem_%d.glb" % qem_level["target"])
                    qem_started = time.perf_counter()
                    qem_batch_report, qem_per_level = _run_qem_batch(input_path, qem_levels, temporary_path)
                    blender_batch_ms = int((time.perf_counter() - qem_started) * 1000)
                for level_index, level in enumerate(levels):
                    level_started = time.perf_counter()
                    target = int(level["target"])
                    working_input = input_path
                    simplifier_report: dict = {}
                    preserve_for_writer = level["preserve"] or target >= source_triangles
                    if _uses_qem(args.geometry_method) and not level["preserve"] and target < source_triangles:
                        working_input = next(entry["qem_path"] for entry in qem_levels if int(entry["target"]) == target)
                        simplifier_report = qem_per_level.get(str(target), {})
                        preserve_for_writer = True
                    optimize_started = time.perf_counter()
                    working_source = read_glb(working_input)
                    if shared_payloads is None:
                        shared_payloads, texture_records, texture_warnings = optimize_embedded_images(
                            working_source,
                            args.max_texture_size,
                            args.texture_quality,
                            material_policy,
                        )
                    else:
                        # QEM levels share the identical texture set; reuse the
                        # payloads computed from the first level's output.
                        _, texture_records, texture_warnings = optimize_embedded_images(
                            working_source,
                            args.max_texture_size,
                            args.texture_quality,
                            material_policy,
                        )
                    texture_ms += int((time.perf_counter() - optimize_started) * 1000)
                    level["output"].parent.mkdir(parents=True, exist_ok=True)
                    result = optimize_one(
                        working_input,
                        level["output"],
                        target_triangles=target,
                        image_payloads=shared_payloads,
                        preserve_geometry=preserve_for_writer,
                        material_policy=material_policy,
                    )
                    if simplifier_report:
                        result["geometry_mode"] = QEM_METHOD
                        result["geometry_simplifier"] = simplifier_report
                        result["source_triangles_before_simplifier"] = source_triangles
                    result["source_sha256"] = source_sha256
                    result["output_sha256"] = hashlib.sha256(level["output"].read_bytes()).hexdigest()
                    if any(str(warning.get("severity", "")) == "review_required" for warning in texture_warnings):
                        material_gate["status"] = "review_required"
                        material_gate.setdefault("violations", []).extend(texture_warnings)
                    level_report = _static_level_report(
                        input_path, level, result, material_gate, texture_records, texture_warnings,
                        source_sha256, source_triangles, copied_from_lod0=False, args=args,
                        material_policy=material_policy,
                    )
                    if simplifier_report:
                        level_report["geometry_simplifier"] = simplifier_report
                    level_report["timing"] = {
                        "level_ms": int((time.perf_counter() - level_started) * 1000),
                        "texture_optimize_ms": texture_ms,
                    }
                    _write_report(level["report"], level_report)
                    per_level_reports.append(level_report)

        session_timing = {
            "total_ms": int((time.perf_counter() - started_at) * 1000),
            "read_source_ms": read_ms,
            "blender_batch_ms": blender_batch_ms,
            "texture_optimize_ms": texture_ms,
            "source_sha256": source_sha256,
        }
        if marker_path:
            marker_record = {
                "source_sha256": source_sha256,
                "spec_sha256": spec_hash,
                "created_at": time.strftime("%Y-%m-%dT%H:%M:%S"),
                "levels": [
                    {"output": str(level["output"]), "report": str(level["report"])}
                    for level in levels
                ],
            }
            _write_report(marker_path, marker_record)
        all_completed = len(per_level_reports) == len(levels) and all(report.get("status") == "completed" for report in per_level_reports)
        envelope["levels"] = per_level_reports
        envelope["timing"] = session_timing
        envelope["cache"] = {"hit": False, "source_sha256": source_sha256, "spec_sha256": spec_hash}
        if qem_batch_report:
            envelope["blender_session"] = {
                "session_count": 1,
                "import_count": 1,
                "levels_in_session": len(qem_levels),
                "report": qem_batch_report,
            }
        envelope["status"] = "completed" if all_completed else "failed"
        if not all_completed:
            for report in per_level_reports:
                for error in report.get("errors", []):
                    envelope["errors"].append({"message": "level %s: %s" % [report.get("output", ""), error]})
        print(json.dumps(envelope, ensure_ascii=False), flush=True)
        return 0 if all_completed else 1
    except Exception as exc:  # reports are part of the contract
        envelope["errors"].append({"message": repr(exc)})
        print(json.dumps(envelope, ensure_ascii=False), flush=True)
        return 1


def _static_level_report(
    input_path: pathlib.Path,
    level: dict,
    result: dict,
    material_gate: dict,
    texture_records: list,
    texture_warnings: list,
    source_sha256: str,
    source_triangles: int,
    copied_from_lod0: bool,
    args: argparse.Namespace,
    material_policy: dict,
) -> dict:
    result["material_gate"] = material_gate
    result["texture_records"] = texture_records
    result["texture_warnings"] = texture_warnings
    report = {
        "tool": "scripts/tools/asset_processor_backend.py",
        "input": str(input_path),
        "output": str(level["output"]),
        "target_triangles": int(level["target"]),
        "max_texture_size": int(args.max_texture_size),
        "texture_quality": float(args.texture_quality),
        "preserve_geometry": bool(level["preserve"]),
        "geometry_method": str(args.geometry_method),
        "rig_safe_character": bool(args.rig_safe_character),
        "material_policy": material_policy,
        "record": result,
        "warnings": list(texture_warnings),
        "errors": [],
        "status": "completed",
        "source_sha256": source_sha256,
        "output_sha256": result.get("output_sha256", ""),
        "copied_from_lod0": copied_from_lod0,
        "source_triangles_before": source_triangles,
        "timing": {"level_ms": 0, "texture_optimize_ms": 0},
    }
    return report


if __name__ == "__main__":
    sys.exit(main())
