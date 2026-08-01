"""Build the expanded TASK_056 Mixamo male/female action-only library.

The library is built in a fresh Blender file. The existing player character
assets and the original TASK_054 validation library are never overwritten.
TASK_054 supplies the original ten common actions; TASK_056 adds six combat
actions for each gender.
"""

from __future__ import annotations

import json
import traceback
from pathlib import Path

import bpy


PROJECT_ROOT = Path(__file__).resolve().parents[2]
BASE_ROOT = PROJECT_ROOT / "assets" / "3d" / "characters" / "external" / "mixamo_validation" / "TASK_054"
EXTRA_ROOT = PROJECT_ROOT / "assets" / "3d" / "characters" / "external" / "mixamo_validation" / "TASK_056"
OUTPUT_BLEND = EXTRA_ROOT / "mixamo_action_library_expanded.blend"
OUTPUT_REPORT = EXTRA_ROOT / "mixamo_action_library_expanded_report.json"

BASE_ACTION_ORDER = [
    "idle",
    "walk",
    "run",
    "attack",
    "defend",
    "cast",
    "hit",
    "death",
    "escape",
    "jump",
]
EXTRA_ACTION_ORDER = [
    "shoot",
    "shield_attack",
    "shield_defend",
    "charge_attack",
    "charge_cast",
    "heavy_attack",
]
ACTION_ORDER = BASE_ACTION_ORDER + EXTRA_ACTION_ORDER
IN_PLACE_ACTIONS = {"walk", "run", "jump"}
SOURCE_CHARACTERS = {"male": "Peasant Man", "female": "Peasant Girl"}
DOWNLOAD_FPS = 30


def _enable_mixamo_rig() -> dict:
    result = {"module": "bl_ext.user_default.mixamo_rig", "enabled": False, "error": None}
    try:
        import addon_utils

        addon_utils.enable(
            "bl_ext.user_default.mixamo_rig",
            default_set=True,
            persistent=True,
        )
        result["enabled"] = "mr" in dir(bpy.ops) and hasattr(bpy.ops.mr, "make_rig")
    except Exception as exc:
        result["error"] = repr(exc)
    return result


def _ensure_collection(name: str) -> bpy.types.Collection:
    collection = bpy.data.collections.get(name)
    if collection is None:
        collection = bpy.data.collections.new(name)
    if collection.name not in bpy.context.scene.collection.children:
        try:
            bpy.context.scene.collection.children.link(collection)
        except RuntimeError:
            pass
    return collection


def _move_to_collection(obj: bpy.types.Object, collection: bpy.types.Collection) -> None:
    for old_collection in list(obj.users_collection):
        old_collection.objects.unlink(obj)
    if obj.name not in collection.objects:
        collection.objects.link(obj)


def _remove_object(obj: bpy.types.Object) -> None:
    if obj is not None and obj.name in bpy.data.objects:
        bpy.data.objects.remove(obj, do_unlink=True)


def _import_fbx(filepath: Path) -> tuple[bpy.types.Object, list[bpy.types.Object]]:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(
        filepath=str(filepath),
        use_anim=True,
        use_custom_normals=True,
    )
    imported = [obj for obj in bpy.data.objects if obj not in before]
    armatures = [obj for obj in imported if obj.type == "ARMATURE"]
    if len(armatures) != 1:
        for obj in imported:
            _remove_object(obj)
        raise RuntimeError(f"Expected one armature in {filepath.name}, found {len(armatures)}")
    return armatures[0], imported


def _get_action(armature: bpy.types.Object, filepath: Path) -> bpy.types.Action:
    action = armature.animation_data.action if armature.animation_data else None
    if action is None:
        candidates = [
            candidate
            for candidate in bpy.data.actions
            if candidate.name.startswith("mixamo") or candidate.name == "Action"
        ]
        if candidates:
            action = candidates[-1]
    if action is None:
        raise RuntimeError(f"No animation action found in {filepath.name}")
    return action


def _delete_imported(imported: list[bpy.types.Object], keep: bpy.types.Object | None) -> None:
    for obj in imported:
        if obj != keep:
            _remove_object(obj)


def _fcurve_count(action: bpy.types.Action) -> int:
    if hasattr(action, "fcurves"):
        return len(action.fcurves)
    return sum(
        len(channelbag.fcurves)
        for layer in action.layers
        for strip in layer.strips
        for channelbag in strip.channelbags
    )


def _action_report(
    action: bpy.types.Action,
    source_task: str,
    source_file: str,
    in_place: bool,
    canonical_name: str,
) -> dict:
    frame_start, frame_end = action.frame_range
    action.use_fake_user = True
    action["task_056_source_task"] = source_task
    action["task_056_source_file"] = source_file
    action["task_056_in_place"] = in_place
    action["task_056_canonical_name"] = canonical_name
    return {
        "source_task": source_task,
        "source_file": source_file,
        "canonical_name": canonical_name,
        "datablock_name": action.name,
        "fps": DOWNLOAD_FPS,
        "frame_start": int(round(frame_start)),
        "frame_end": int(round(frame_end)),
        "frame_count": int(round(frame_end - frame_start + 1)),
        "fcurve_count": _fcurve_count(action),
        "in_place": in_place,
    }


def _select_armature(armature: bpy.types.Object) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    armature.select_set(True)
    bpy.context.view_layer.objects.active = armature


def _copy_action(
    gender: str,
    canonical_name: str,
    source_task: str,
    source_path: Path,
    source_armature: bpy.types.Object,
    action_report: dict[str, dict],
    actions: dict[str, bpy.types.Action],
) -> None:
    source_action = _get_action(source_armature, source_path)
    copied_action = source_action.copy()
    copied_action.name = f"{gender}_{canonical_name}"
    copied_action.use_fake_user = True
    copied_action["task_056_gender"] = gender
    actions[canonical_name] = copied_action
    action_report[canonical_name] = _action_report(
        copied_action,
        source_task,
        source_path.name,
        canonical_name in IN_PLACE_ACTIONS,
        canonical_name,
    )


def _build_gender(gender: str, library_collection: bpy.types.Collection) -> dict:
    base_dir = BASE_ROOT / gender
    extra_dir = EXTRA_ROOT / gender
    base_path = base_dir / "idle.fbx"
    if not base_path.exists():
        raise FileNotFoundError(base_path)

    target_armature, base_imported = _import_fbx(base_path)
    target_armature.name = f"Mixamo_{gender.title()}_ActionRig"
    target_armature.data.name = f"Mixamo_{gender.title()}_ActionSkeleton"
    _delete_imported(base_imported, target_armature)
    _move_to_collection(target_armature, library_collection)
    target_armature["task_056_gender"] = gender
    target_armature["task_056_source_character"] = SOURCE_CHARACTERS[gender]
    target_armature["task_056_action_only"] = True
    target_armature["task_056_plugin"] = "Mixamo Rig 1.2.2"

    actions: dict[str, bpy.types.Action] = {}
    action_report: dict[str, dict] = {}
    base_action = _get_action(target_armature, base_path)
    base_action.name = f"{gender}_idle"
    base_action.use_fake_user = True
    base_action["task_056_gender"] = gender
    actions["idle"] = base_action
    action_report["idle"] = _action_report(base_action, "TASK_054", base_path.name, False, "idle")

    for canonical_name in BASE_ACTION_ORDER[1:]:
        source_path = base_dir / f"{canonical_name}.fbx"
        if not source_path.exists():
            raise FileNotFoundError(source_path)
        source_armature, imported = _import_fbx(source_path)
        _copy_action(gender, canonical_name, "TASK_054", source_path, source_armature, action_report, actions)
        _delete_imported(imported, None)

    for canonical_name in EXTRA_ACTION_ORDER:
        source_path = extra_dir / f"{canonical_name}.fbx"
        if not source_path.exists():
            raise FileNotFoundError(source_path)
        source_armature, imported = _import_fbx(source_path)
        _copy_action(gender, canonical_name, "TASK_056", source_path, source_armature, action_report, actions)
        _delete_imported(imported, None)

    target_armature.animation_data_create()
    target_armature.animation_data.action = actions["idle"]
    target_armature["task_056_action_names"] = json.dumps(ACTION_ORDER, ensure_ascii=False)

    control_rig = {"attempted": False, "created": False, "error": None}
    _select_armature(target_armature)
    if hasattr(bpy.ops, "mr") and hasattr(bpy.ops.mr, "make_rig"):
        control_rig["attempted"] = True
        try:
            result = bpy.ops.mr.make_rig(bake_anim=False, ik_arms=True, ik_legs=True)
            control_rig["created"] = "FINISHED" in result
        except Exception as exc:
            control_rig["error"] = repr(exc)
    else:
        control_rig["error"] = "Mixamo Rig operator mr.make_rig is unavailable"

    target_armature.animation_data_create()
    target_armature.animation_data.action = actions["idle"]
    return {
        "gender": gender,
        "source_character": SOURCE_CHARACTERS[gender],
        "armature": target_armature.name,
        "bone_count": len(target_armature.data.bones),
        "bones_preview": [bone.name for bone in list(target_armature.data.bones)[:12]],
        "actions": action_report,
        "action_count": len(action_report),
        "control_rig": control_rig,
    }


def main() -> None:
    EXTRA_ROOT.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_status = _enable_mixamo_rig()
    library_collection = _ensure_collection("TASK_056_Mixamo_Action_Library")

    report = {
        "task": "TASK_056",
        "library_type": "expanded_action_only",
        "blender_version": bpy.app.version_string,
        "addon": addon_status,
        "base_task": "TASK_054",
        "base_action_order": BASE_ACTION_ORDER,
        "extra_action_order": EXTRA_ACTION_ORDER,
        "action_order": ACTION_ORDER,
        "action_datablock_naming": "<gender>_<canonical_name>",
        "download_format": "FBX Binary(.fbx)",
        "download_skin": "Without Skin",
        "download_fps": DOWNLOAD_FPS,
        "action_only": True,
        "source_license_note": "Downloaded by the user from Mixamo for this project validation library; do not redistribute raw Mixamo files.",
        "genders": {},
    }

    for gender in ("male", "female"):
        report["genders"][gender] = _build_gender(gender, library_collection)

    report["validation"] = {
        "expected_gender_count": 2,
        "expected_actions_per_gender": len(ACTION_ORDER),
        "passed": all(
            gender_data["action_count"] == len(ACTION_ORDER)
            and all(item["fcurve_count"] > 0 for item in gender_data["actions"].values())
            and gender_data["control_rig"]["created"]
            for gender_data in report["genders"].values()
        ),
    }

    report_text = json.dumps(report, ensure_ascii=False, indent=2)
    OUTPUT_REPORT.write_text(report_text, encoding="utf-8")
    text_block = bpy.data.texts.new("TASK_056_Action_Index.json")
    text_block.write(report_text)
    bpy.context.scene["task_056_action_library"] = True
    bpy.context.scene["task_056_report"] = str(OUTPUT_REPORT)
    try:
        bpy.ops.file.pack_all()
        report["packed_external_data"] = True
    except Exception as exc:
        report["packed_external_data"] = False
        report["pack_error"] = repr(exc)
    report_text = json.dumps(report, ensure_ascii=False, indent=2)
    OUTPUT_REPORT.write_text(report_text, encoding="utf-8")
    text_block.clear()
    text_block.write(report_text)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT_BLEND))
    print(report_text)
    print(f"TASK_056_OUTPUT={OUTPUT_BLEND}")
    print(f"TASK_056_REPORT={OUTPUT_REPORT}")


try:
    main()
except Exception:
    traceback.print_exc()
    raise
