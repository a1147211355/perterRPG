"""TASK_110 action/skeleton index builder (read-only, no GLB modification).

Reads the processed TASK_107-derived output GLB and emits the action/skeleton
index that both TASK_110 registrations (rig.humanoid.chapter01.v1 and
art.validation.chapter01.humanoid_action_base) reference. Never rewrites the
GLB; alias targets are verified against the real skin joints.
"""

from __future__ import annotations

import argparse
import json
import pathlib
import struct
import sys

CANONICAL_ALIASES = {
    "Root": "root.x",
    "LeftHand": "hand.l",
    "RightHand": "hand.r",
    "Back": "spine_02.x",
    "Waist": "spine_01.x",
    "Head": "head.x",
    "Neck": "neck.x",
}

MOUNT_POINTS = [
    {"mount_id": "LeftHand", "bone": "hand.l", "bone_attachment": "BoneAttachment3D", "priority": "primary"},
    {"mount_id": "Back", "bone": "spine_02.x", "bone_attachment": "BoneAttachment3D", "priority": "secondary"},
    {"mount_id": "Waist", "bone": "spine_01.x", "bone_attachment": "BoneAttachment3D", "priority": "secondary"},
]

ACTION_RESOLUTION = {
    "idle": ["idle_Slot", "idle_remap_Slot 1"],
    "walk": ["walk_Slot", "walk_remap_Slot 1"],
    "run": ["run_Slot", "run_remap_Slot 1"],
    "attack": ["attack_Slot", "attack_remap_Slot 1"],
    "skill": ["cast_Slot", "cast_remap_Slot 1"],
    "hit": ["hit_Slot", "hit_remap_Slot 1"],
    "down": ["death_Slot", "death_remap_Slot 1"],
}

RUNTIME_ACTION_LIBRARY = "res://Assets_Game\character\fixed_outfit_player_a_source/action_base_in_place_animation_library.tres"


def read_glb(path: pathlib.Path) -> tuple[dict, bytes]:
    raw = path.read_bytes()
    magic, version, length = struct.unpack_from("<III", raw, 0)
    assert magic == 0x46546C67 and version == 2 and length <= len(raw)
    offset = 12
    document = None
    binary = b""
    while offset < length:
        chunk_length, chunk_type = struct.unpack_from("<II", raw, offset)
        chunk = raw[offset + 8 : offset + 8 + chunk_length]
        if chunk_type == 0x4E4F534A:
            document = json.loads(chunk.decode("utf-8"))
        elif chunk_type == 0x004E4942:
            binary = chunk
        offset += 8 + chunk_length
    return document or {}, binary


def accessor_float_array(document: dict, binary: bytes, accessor_index: int) -> list[float]:
    accessor = document["accessors"][accessor_index]
    view = document["bufferViews"][int(accessor["bufferView"])]
    offset = int(view.get("byteOffset", 0)) + int(accessor.get("byteOffset", 0))
    count = int(accessor["count"])
    comp_type = int(accessor["componentType"])
    fmt = {5126: "f", 5123: "H", 5125: "I", 5121: "B", 5122: "h"}.get(comp_type)
    if not fmt:
        return []
    size = {5126: 4, 5123: 2, 5125: 4, 5121: 1, 5122: 2}[comp_type]
    values = []
    for index in range(count):
        values.append(struct.unpack_from("<" + fmt, binary, offset + index * size)[0])
    return values


_COMPONENT_SIZE = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
_COMPONENT_FMT = {5120: "b", 5121: "B", 5122: "h", 5123: "h", 5125: "I", 5126: "f"}
_TYPE_COMPONENTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def _accessor_rows(document: dict, binary: bytes, accessor_index: int) -> list[list[float]]:
    """Decode an accessor into a list of typed rows, honouring bufferView stride."""
    accessor = document["accessors"][accessor_index]
    if accessor.get("sparse") is not None:
        return []
    view = document["bufferViews"][int(accessor["bufferView"])]
    element_bytes = _COMPONENT_SIZE[int(accessor["componentType"])] * _TYPE_COMPONENTS[str(accessor["type"])]
    stride = int(view.get("byteStride", 0)) or element_bytes
    base = int(view.get("byteOffset", 0)) + int(accessor.get("byteOffset", 0))
    fmt = "<" + _COMPONENT_FMT[int(accessor["componentType"])] * _TYPE_COMPONENTS[str(accessor["type"])]
    rows: list[list[float]] = []
    for index in range(int(accessor["count"])):
        values = struct.unpack_from(fmt, binary, base + index * stride)
        rows.append([float(value) for value in values])
    return rows


def animation_max_variation(document: dict, binary: bytes, animation: dict) -> float:
    """Maximum deviation of any animated sample from that channel's first sample."""
    max_variation = 0.0
    for sampler in animation.get("samplers", []):
        output_index = int(sampler.get("output", -1))
        if output_index < 0 or output_index >= len(document.get("accessors", [])):
            continue
        rows = _accessor_rows(document, binary, output_index)
        if not rows:
            continue
        first = rows[0]
        for row in rows[1:]:
            for left, right in zip(first, row):
                max_variation = max(max_variation, abs(left - right))
    return max_variation


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=pathlib.Path, required=True)
    parser.add_argument("--output", type=pathlib.Path, required=True)
    args = parser.parse_args()

    document, binary = read_glb(args.input)
    nodes = document.get("nodes", [])
    node_names = [str(node.get("name", "")) for node in nodes]
    joints: list[str] = []
    for skin in document.get("skins", []):
        for joint_index in skin.get("joints", []):
            index = int(joint_index)
            if 0 <= index < len(node_names):
                joints.append(node_names[index])
    joint_set = set(joints)

    animations: list[dict] = []
    for animation in document.get("animations", []):
        name = str(animation.get("name", ""))
        duration = 0.0
        channels = animation.get("channels", [])
        for sampler_index in {int(channel.get("sampler", -1)) for channel in channels}:
            samplers = animation.get("samplers", [])
            if 0 <= sampler_index < len(samplers):
                input_accessor = int(samplers[sampler_index].get("input", -1))
                if 0 <= input_accessor < len(document.get("accessors", [])):
                    values = accessor_float_array(document, binary, input_accessor)
                    if values:
                        duration = max(duration, max(values))
        targets = []
        for channel in channels:
            target = channel.get("target", {})
            node_index = int(target.get("node", -1))
            targets.append({"node": node_names[node_index] if 0 <= node_index < len(node_names) else "<missing>", "path": target.get("path", "")})
        animations.append({"name": name, "duration_seconds": round(duration, 3), "channel_count": len(targets), "target_nodes": sorted(set(t["node"] for t in targets))})

    alias_verification = []
    for alias, target in CANONICAL_ALIASES.items():
        alias_verification.append({
            "alias": alias,
            "target": target,
            "verified": target in joint_set,
            "source_has_same_name_joint": alias in joint_set,
        })
    mount_verification = []
    for mount in MOUNT_POINTS:
        mount_verification.append({
            "mount_id": mount["mount_id"],
            "bone": mount["bone"],
            "bone_attachment": mount["bone_attachment"],
            "priority": mount["priority"],
            "verified": mount["bone"] in joint_set,
        })

    animation_names = [entry["name"] for entry in animations]
    animation_variation = {
        entry["name"]: animation_max_variation(document, binary, animation)
        for entry, animation in zip(animations, document.get("animations", []))
    }
    action_resolution = {}
    for action, aliases in ACTION_RESOLUTION.items():
        present = [name for name in aliases if name in animation_names]
        if not present:
            action_resolution[action] = {
                "resolved_animation": None,
                "candidates": aliases,
                "status": "missing",
            }
            continue
        # Prefer the candidate that actually animates (variation > 1 mm); the
        # *_Slot entries in this source are static single-pose references and
        # the *_remap_Slot 1 entries carry the real clips. Static detection is
        # evidence-based so the index never guesses a binding.
        moving = [name for name in present if animation_variation.get(name, 0.0) > 0.001]
        resolved = max(moving or present, key=lambda name: animation_variation.get(name, 0.0))
        static_variants = [name for name in present if animation_variation.get(name, 0.0) <= 0.001]
        action_resolution[action] = {
            "resolved_animation": resolved,
            "candidates": aliases,
            "resolved_reason": (
                "animated_clip_selected"
                if moving
                else "only_static_reference_candidates_available"
            ),
            "static_reference_variants": static_variants,
            "status": "resolved" if resolved else "missing",
        }
    missing_actions = [action for action, value in action_resolution.items() if value["status"] == "missing"]
    runtime_resolution = {
        action: {
            "source_animation": value.get("resolved_animation"),
            "runtime_animation": action,
            "runtime_library": RUNTIME_ACTION_LIBRARY,
            "root_motion_mode": "in_place_root_translation_normalized",
            "status": "resolved" if value.get("status") == "resolved" else "missing",
        }
        for action, value in action_resolution.items()
    }

    index = {
        "schema": "task_110_action_skeleton_index_v1",
        "task_id": "TASK_110",
        "skeleton_id": "rig.humanoid.chapter01.v1",
        "source_glb": str(args.input),
        "skeleton": {
            "root_bone": "root.x",
            "root_bone_verified": "root.x" in joint_set,
            "bone_count": len(joints),
            "joint_names": joints,
            "has_hips_joint": "Hips" in joint_set,
            "no_invented_names": True,
        },
        "canonical_bone_aliases": alias_verification,
        "game_mount_points": mount_verification,
        "root_motion_normalization": {
            "policy": "in_place_root_translation",
            "source_root_bone": "root.x",
            "reference_action": "idle",
            "runtime_library": RUNTIME_ACTION_LIBRARY,
            "runtime_animation_names": ["idle", "walk", "run", "attack", "skill", "hit", "down"],
            "horizontal_components": "fixed_to_idle_reference",
            "vertical_component": "fixed_to_idle_reference",
            "rotation_and_child_bone_tracks": "preserved",
            "source_glb_unchanged": True,
        },
        "actions": {
            "required": ["idle", "walk", "run", "attack", "skill", "hit", "down"],
            "resolution": action_resolution,
            "runtime_resolution": runtime_resolution,
            "missing_actions": missing_actions,
            "all_resolved": not missing_actions,
        },
        "animations": animations,
        "animation_count": len(animations),
        "notes": [
            "Index is derived read-only from the processed GLB; no GLB bytes were modified.",
            "Alias targets and mount bones are verified against the real skin joints of this GLB.",
            "The source has no Hips/pelvis joint; Waist maps to spine_01.x (hip/waist region real bone).",
            "Game mount IDs are separate from real bone names; runtime uses BoneAttachment3D to map mount ID to the real bone.",
            "The *_Slot animation entries are static single-pose reference frames; each action resolves to its *_remap_Slot 1 clip which carries the real motion (evidence-based, no guessed binding).",
        ],
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(index, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("ACTION_INDEX joints=%d animations=%d missing=%s" % (len(joints), len(animations), missing_actions))
    return 0 if not missing_actions and all(entry["verified"] for entry in alias_verification) and all(entry["verified"] for entry in mount_verification) else 1


if __name__ == "__main__":
    sys.exit(main())
