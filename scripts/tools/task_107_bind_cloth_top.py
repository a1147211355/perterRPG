"""Create a non-destructive TASK_107 cloth_top binding validation GLB.

The user-provided body and clothing GLBs are imported read-only.  The output
is a derived validation input outside both source/game asset roots.  It keeps
only the accepted TASK_106 armature and the cloth mesh, transfers weights from
the body by nearest-surface vertices, and exports all body actions for the
subsequent Asset Processor/Godot gates.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import pathlib
import sys
from collections import Counter

import bpy  # type: ignore
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree


BODY_RUNTIME_SCALE = Vector((0.667849, 1.480772, 1.657873))
TARGET_DIMENSIONS_GODOT = Vector((0.62, 0.72, 0.36))  # width, height, depth
TARGET_LOWER_Z_BODY_SPACE = 0.40
MAX_INFLUENCES = 4


def _parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--body", type=pathlib.Path, required=True)
    parser.add_argument("--cloth", type=pathlib.Path, required=True)
    parser.add_argument("--output", type=pathlib.Path, required=True)
    parser.add_argument("--report", type=pathlib.Path, required=True)
    parser.add_argument("--weight-mode", choices=["silhouette", "shoulder_only", "body_surface_nearest", "torso_only", "spine02_rigid", "root_rigid"], default="silhouette")
    return parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])


def _sha256(path: pathlib.Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _import(path: pathlib.Path) -> list[bpy.types.Object]:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    return [obj for obj in bpy.data.objects if obj not in before]


def _mesh_with_armature(objects: list[bpy.types.Object]) -> bpy.types.Object:
    for obj in objects:
        if obj.type == "MESH" and any(modifier.type == "ARMATURE" for modifier in obj.modifiers):
            return obj
    raise RuntimeError("TASK_106 body mesh with an ARMATURE modifier was not found")


def _armature(objects: list[bpy.types.Object]) -> bpy.types.Object:
    for obj in objects:
        if obj.type == "ARMATURE":
            return obj
    raise RuntimeError("TASK_106 armature was not found")


def _cloth_mesh(objects: list[bpy.types.Object]) -> bpy.types.Object:
    meshes = [obj for obj in objects if obj.type == "MESH"]
    if len(meshes) != 1:
        raise RuntimeError("cloth_top input must contain exactly one mesh")
    return meshes[0]


def _world_vertices(obj: bpy.types.Object) -> list[Vector]:
    return [obj.matrix_world @ vertex.co for vertex in obj.data.vertices]


def _bounds(values: list[Vector]) -> tuple[Vector, Vector]:
    if not values:
        raise RuntimeError("mesh has no vertices")
    minimum = Vector((min(value[i] for value in values) for i in range(3)))
    maximum = Vector((max(value[i] for value in values) for i in range(3)))
    return minimum, maximum


def _fit_cloth_to_contract(cloth: bpy.types.Object, body: bpy.types.Object) -> dict:
    source = _world_vertices(cloth)
    source_min, source_max = _bounds(source)
    source_size = source_max - source_min

    # Blender's imported body space is Z-up.  Convert the Godot contract's
    # width/height/depth into the same body-space axes before fitting.
    desired_body_space = Vector((
        TARGET_DIMENSIONS_GODOT.x / BODY_RUNTIME_SCALE.x,
        TARGET_DIMENSIONS_GODOT.z / BODY_RUNTIME_SCALE.z,
        TARGET_DIMENSIONS_GODOT.y / BODY_RUNTIME_SCALE.y,
    ))
    fit_scale = Vector((
        desired_body_space.x / source_size.x,
        desired_body_space.y / source_size.y,
        desired_body_space.z / source_size.z,
    ))
    source_center = Vector(((source_min.x + source_max.x) * 0.5, (source_min.y + source_max.y) * 0.5, 0.0))

    inverse = cloth.matrix_world.inverted()
    for vertex in cloth.data.vertices:
        original = cloth.matrix_world @ vertex.co
        fitted = Vector((
            (original.x - source_center.x) * fit_scale.x,
            (original.y - source_center.y) * fit_scale.y,
            (original.z - source_min.z) * fit_scale.z + TARGET_LOWER_Z_BODY_SPACE,
        ))
        vertex.co = inverse @ fitted
    cloth.data.update()

    fitted_world = _world_vertices(cloth)
    fitted_min, fitted_max = _bounds(fitted_world)
    return {
        "source_bounds_body_space": {"min": list(source_min), "max": list(source_max), "size": list(source_size)},
        "desired_dimensions_body_space": list(desired_body_space),
        "fit_scale_xyz": list(fit_scale),
        "target_lower_z_body_space": TARGET_LOWER_Z_BODY_SPACE,
        "fitted_bounds_body_space": {"min": list(fitted_min), "max": list(fitted_max), "size": list(fitted_max - fitted_min)},
        "runtime_scale_xyz": list(BODY_RUNTIME_SCALE),
        "target_dimensions_godot_w_h_d": list(TARGET_DIMENSIONS_GODOT),
    }


def _transfer_nearest_weights(body_mesh: bpy.types.Object, cloth: bpy.types.Object, armature: bpy.types.Object) -> dict:
    # A shirt cannot safely inherit arbitrary hand/finger/leg weights from a
    # nearest vertex.  Use the accepted body-space silhouette to assign torso
    # and sleeve roles, keeping the output stable through the body actions.
    # The body mesh remains the fitting reference and is never exported.
    bone_names = {bone.name for bone in armature.data.bones if bone.use_deform}
    group_by_name: dict[str, bpy.types.VertexGroup] = {}
    for name in sorted(bone_names):
        group_by_name[name] = cloth.vertex_groups.new(name=name)

    influence_counts: Counter[int] = Counter()
    source_vertices = _world_vertices(cloth)
    source_min, source_max = _bounds(source_vertices)
    z_span = max(source_max.z - source_min.z, 1.0e-6)
    role_histogram: Counter[str] = Counter()
    for cloth_index, position in enumerate(source_vertices):
        normalized_z = max(0.0, min(1.0, (position.z - source_min.z) / z_span))
        if abs(position.x) <= 0.30:
            torso_segments = [
                (0.00, 0.25, "root.x", "spine_01.x"),
                (0.25, 0.55, "spine_02.x", "spine_03.x"),
                (0.55, 0.80, "spine_03.x", "neck.x"),
                (0.80, 1.01, "neck.x", "neck.x"),
            ]
            start, end, first, second = next(segment for segment in torso_segments if start_leq(normalized_z, segment[1]))
            fraction = 0.0 if end <= start else max(0.0, min(1.0, (normalized_z - start) / (end - start)))
            combined = {first: 1.0 - 0.25 * fraction, second: 0.25 * fraction}
            role_histogram["torso"] += 1
        else:
            side = "l" if position.x > 0.0 else "r"
            shoulder_name = "shoulder.%s" % side
            arm_name = "arm_stretch.%s" % side
            shoulder_weight = max(0.0, min(1.0, (normalized_z - 0.15) / 0.55))
            combined = {shoulder_name: shoulder_weight, arm_name: 1.0 - shoulder_weight}
            role_histogram["sleeve_%s" % side] += 1
        selected = [(name, value) for name, value in combined.items() if name in group_by_name and value > 0.0]
        if not selected:
            selected = [("spine_02.x", 1.0)] if "spine_02.x" in group_by_name else [(next(iter(group_by_name)), 1.0)]
        selected = selected[:MAX_INFLUENCES]
        total = sum(value for _, value in selected) or 1.0
        for group_name, value in selected:
            group_by_name[group_name].add([cloth_index], value / total, "REPLACE")
        influence_counts[len(selected)] += 1

    modifier = cloth.modifiers.new(name="TASK107ClothTopArmatureDeform", type="ARMATURE")
    modifier.object = armature
    # Godot/glTF uses linear blend skinning.  Do not use Blender's dual
    # quaternion preserve-volume mode for the validation export, otherwise
    # Blender's preview and Godot's runtime deformation diverge.
    modifier.use_deform_preserve_volume = False
    cloth.parent = armature
    cloth.matrix_parent_inverse = armature.matrix_world.inverted()
    return {
        "method": "body_silhouette_torso_sleeve_weight_transfer",
        "body_vertex_count": len(body_mesh.data.vertices),
        "cloth_vertex_count": len(cloth.data.vertices),
        "deform_bone_count": len(bone_names),
        "cloth_vertex_groups": len(cloth.vertex_groups),
        "influence_count_histogram": {str(key): value for key, value in sorted(influence_counts.items())},
        "role_histogram": dict(sorted(role_histogram.items())),
        "max_influences_per_vertex": MAX_INFLUENCES,
    }


def _transfer_spine02_rigid_weights(cloth: bpy.types.Object, armature: bpy.types.Object, bone_name: str = "spine_02.x") -> dict:
    """Control export: bind the entire shirt rigidly to spine_02.x.

    This is only a diagnostic control.  It helps distinguish a bad exported
    skin/inverse-bind relationship from a bad cloth weight distribution.
    """
    bone_names = {bone.name for bone in armature.data.bones if bone.use_deform}
    group_by_name = {name: cloth.vertex_groups.new(name=name) for name in sorted(bone_names)}
    group = group_by_name.get(bone_name)
    if group is None:
        raise RuntimeError("diagnostic control requires %s" % bone_name)
    group.add(list(range(len(cloth.data.vertices))), 1.0, "REPLACE")
    modifier = cloth.modifiers.new(name="TASK107ClothTopArmatureDeform", type="ARMATURE")
    modifier.object = armature
    modifier.use_deform_preserve_volume = False
    cloth.parent = armature
    cloth.matrix_parent_inverse = armature.matrix_world.inverted()
    return {
        "method": "diagnostic_%s_rigid_control" % bone_name,
        "body_vertex_count": 0,
        "cloth_vertex_count": len(cloth.data.vertices),
        "deform_bone_count": len(bone_names),
        "cloth_vertex_groups": len(cloth.vertex_groups),
        "influence_count_histogram": {"1": len(cloth.data.vertices)},
        "role_histogram": {bone_name: len(cloth.data.vertices)},
        "max_influences_per_vertex": 1,
    }


def _transfer_body_surface_weights(body_mesh: bpy.types.Object, cloth: bpy.types.Object, armature: bpy.types.Object) -> dict:
    """Copy only upper-body deformation weights from nearby body surface points."""
    allowed_names = {
        "root.x", "spine_01.x", "spine_02.x", "spine_03.x", "neck.x",
        "shoulder.l", "arm_stretch.l", "arm_twist.l", "forearm_stretch.l", "forearm_twist.l", "hand.l",
        "shoulder.r", "arm_stretch.r", "arm_twist.r", "forearm_stretch.r", "forearm_twist.r", "hand.r",
    }
    deform_names = {bone.name for bone in armature.data.bones if bone.use_deform}
    group_by_name = {name: cloth.vertex_groups.new(name=name) for name in sorted(deform_names)}
    body_world = _world_vertices(body_mesh)
    tree = KDTree(len(body_world))
    for index, position in enumerate(body_world):
        tree.insert(position, index)
    tree.balance()
    body_group_names = {group.index: group.name for group in body_mesh.vertex_groups}
    influence_counts: Counter[int] = Counter()
    role_histogram: Counter[str] = Counter()
    cloth_world = _world_vertices(cloth)
    for cloth_index, position in enumerate(cloth_world):
        accumulated: dict[str, float] = {}
        for body_position, body_index, distance in tree.find_n(position, 12):
            vertex = body_mesh.data.vertices[body_index]
            distance_weight = 1.0 / max(float(distance), 0.002)
            for group_ref in vertex.groups:
                group_name = body_group_names.get(group_ref.group, "")
                if group_name in allowed_names and group_name in group_by_name:
                    accumulated[group_name] = accumulated.get(group_name, 0.0) + float(group_ref.weight) * distance_weight
        selected = sorted(accumulated.items(), key=lambda item: item[1], reverse=True)[:MAX_INFLUENCES]
        if not selected:
            fallback = "spine_02.x" if "spine_02.x" in group_by_name else next(iter(group_by_name))
            selected = [(fallback, 1.0)]
        total = sum(value for _, value in selected) or 1.0
        for group_name, value in selected:
            group_by_name[group_name].add([cloth_index], value / total, "REPLACE")
        influence_counts[len(selected)] += 1
        role_histogram[selected[0][0]] += 1
    modifier = cloth.modifiers.new(name="TASK107ClothTopArmatureDeform", type="ARMATURE")
    modifier.object = armature
    modifier.use_deform_preserve_volume = False
    cloth.parent = armature
    cloth.matrix_parent_inverse = armature.matrix_world.inverted()
    return {
        "method": "body_surface_nearest_upper_body_weights",
        "body_vertex_count": len(body_mesh.data.vertices),
        "cloth_vertex_count": len(cloth.data.vertices),
        "deform_bone_count": len(deform_names),
        "cloth_vertex_groups": len(cloth.vertex_groups),
        "influence_count_histogram": {str(key): value for key, value in sorted(influence_counts.items())},
        "role_histogram": dict(sorted(role_histogram.items())),
        "max_influences_per_vertex": MAX_INFLUENCES,
        "allowed_weight_bones": sorted(allowed_names),
    }


def _transfer_torso_only_weights(cloth: bpy.types.Object, armature: bpy.types.Object) -> dict:
    """Diagnostic safe envelope: keep the shirt on the torso chain only."""
    bone_names = {bone.name for bone in armature.data.bones if bone.use_deform}
    group_by_name = {name: cloth.vertex_groups.new(name=name) for name in sorted(bone_names)}
    source_vertices = _world_vertices(cloth)
    source_min, source_max = _bounds(source_vertices)
    z_span = max(source_max.z - source_min.z, 1.0e-6)
    segments = [
        (0.00, 0.25, "root.x", "spine_01.x"),
        (0.25, 0.55, "spine_02.x", "spine_03.x"),
        (0.55, 0.80, "spine_03.x", "neck.x"),
        (0.80, 1.01, "neck.x", "neck.x"),
    ]
    for index, position in enumerate(source_vertices):
        normalized_z = max(0.0, min(1.0, (position.z - source_min.z) / z_span))
        start, end, first, second = next(segment for segment in segments if start_leq(normalized_z, segment[1]))
        fraction = 0.0 if end <= start else max(0.0, min(1.0, (normalized_z - start) / (end - start)))
        selected = [(first, 1.0 - 0.25 * fraction), (second, 0.25 * fraction)]
        selected = [(name, value) for name, value in selected if name in group_by_name and value > 0.0]
        total = sum(value for _, value in selected) or 1.0
        for group_name, value in selected:
            group_by_name[group_name].add([index], value / total, "REPLACE")
    modifier = cloth.modifiers.new(name="TASK107ClothTopArmatureDeform", type="ARMATURE")
    modifier.object = armature
    modifier.use_deform_preserve_volume = False
    cloth.parent = armature
    cloth.matrix_parent_inverse = armature.matrix_world.inverted()
    return {
        "method": "diagnostic_torso_only_safe_envelope",
        "body_vertex_count": 0,
        "cloth_vertex_count": len(cloth.data.vertices),
        "deform_bone_count": len(bone_names),
        "cloth_vertex_groups": len(cloth.vertex_groups),
        "influence_count_histogram": {"1_or_2": len(cloth.data.vertices)},
        "role_histogram": {"torso_chain_only": len(cloth.data.vertices)},
        "max_influences_per_vertex": 2,
    }


def _transfer_shoulder_only_weights(cloth: bpy.types.Object, armature: bpy.types.Object) -> dict:
    """Diagnostic envelope: retain torso roles, attach outer sleeve mass to shoulders only."""
    bone_names = {bone.name for bone in armature.data.bones if bone.use_deform}
    group_by_name = {name: cloth.vertex_groups.new(name=name) for name in sorted(bone_names)}
    source_vertices = _world_vertices(cloth)
    source_min, source_max = _bounds(source_vertices)
    z_span = max(source_max.z - source_min.z, 1.0e-6)
    torso_segments = [
        (0.00, 0.25, "root.x", "spine_01.x"),
        (0.25, 0.55, "spine_02.x", "spine_03.x"),
        (0.55, 0.80, "spine_03.x", "neck.x"),
        (0.80, 1.01, "neck.x", "neck.x"),
    ]
    for index, position in enumerate(source_vertices):
        normalized_z = max(0.0, min(1.0, (position.z - source_min.z) / z_span))
        if abs(position.x) > 0.30:
            shoulder = "shoulder.l" if position.x > 0.0 else "shoulder.r"
            selected = [(shoulder, 1.0)]
        else:
            start, end, first, second = next(segment for segment in torso_segments if start_leq(normalized_z, segment[1]))
            fraction = 0.0 if end <= start else max(0.0, min(1.0, (normalized_z - start) / (end - start)))
            selected = [(first, 1.0 - 0.25 * fraction), (second, 0.25 * fraction)]
        total = sum(value for name, value in selected if name in group_by_name) or 1.0
        for group_name, value in selected:
            if group_name in group_by_name:
                group_by_name[group_name].add([index], value / total, "REPLACE")
    modifier = cloth.modifiers.new(name="TASK107ClothTopArmatureDeform", type="ARMATURE")
    modifier.object = armature
    modifier.use_deform_preserve_volume = False
    cloth.parent = armature
    cloth.matrix_parent_inverse = armature.matrix_world.inverted()
    return {
        "method": "diagnostic_torso_and_shoulder_only_envelope",
        "body_vertex_count": 0,
        "cloth_vertex_count": len(cloth.data.vertices),
        "deform_bone_count": len(bone_names),
        "cloth_vertex_groups": len(cloth.vertex_groups),
        "influence_count_histogram": {"1_or_2": len(cloth.data.vertices)},
        "role_histogram": {"torso_and_shoulder_only": len(cloth.data.vertices)},
        "max_influences_per_vertex": 2,
    }


def start_leq(value: float, end: float) -> bool:
    return value <= end


def _remove_non_validation_objects(armature: bpy.types.Object, cloth: bpy.types.Object) -> None:
    for obj in list(bpy.context.scene.objects):
        if obj not in {armature, cloth}:
            bpy.data.objects.remove(obj, do_unlink=True)


def _export(path: pathlib.Path, armature: bpy.types.Object, cloth: bpy.types.Object) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    armature.select_set(True)
    cloth.select_set(True)
    bpy.context.view_layer.objects.active = armature
    common = {
        "filepath": str(path),
        "export_format": "GLB",
        "use_selection": True,
        "export_materials": "EXPORT",
        "export_animations": True,
        "export_animation_mode": "ACTIONS",
        "export_nla_strips": False,
        "export_skins": True,
        "export_def_bones": True,
        "export_yup": True,
        "export_cameras": False,
        "export_lights": False,
        "export_normals": True,
        "export_tangents": True,
        "export_texcoords": True,
        "export_attributes": True,
    }
    try:
        bpy.ops.export_scene.gltf(**common)
    except TypeError:
        for key in ("export_skins", "export_def_bones", "export_attributes", "export_tangents"):
            common.pop(key, None)
        bpy.ops.export_scene.gltf(**common)


def main() -> int:
    args = _parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.report.parent.mkdir(parents=True, exist_ok=True)
    report: dict = {
        "schema": "task_107_cloth_top_binding_validation_v1",
        "task_id": "TASK_107",
        "component_id": "cloth_top",
        "status": "failed",
        "body_input": str(args.body),
        "cloth_input": str(args.cloth),
        "output": str(args.output),
        "source_hashes": {},
        "warnings": [],
        "errors": [],
    }
    try:
        if not args.body.exists() or not args.cloth.exists():
            raise FileNotFoundError("binding inputs are missing")
        report["source_hashes"] = {"body": _sha256(args.body), "cloth": _sha256(args.cloth)}
        bpy.ops.wm.read_factory_settings(use_empty=True)
        body_objects = _import(args.body)
        cloth_objects = _import(args.cloth)
        body_mesh = _mesh_with_armature(body_objects)
        armature = _armature(body_objects)
        cloth = _cloth_mesh(cloth_objects)
        # glTF imports may leave the source armature with its last action
        # selected.  Fit and bind in the authoritative rest pose; the imported
        # actions remain in bpy.data.actions and are exported below.
        armature.data.pose_position = "REST"
        if armature.animation_data is not None:
            armature.animation_data.action = None
        bpy.context.scene.frame_set(0)
        body_mesh_name = body_mesh.name
        fit_report = _fit_cloth_to_contract(cloth, body_mesh)
        if args.weight_mode == "spine02_rigid":
            weight_report = _transfer_spine02_rigid_weights(cloth, armature)
        elif args.weight_mode == "root_rigid":
            weight_report = _transfer_spine02_rigid_weights(cloth, armature, "root.x")
        elif args.weight_mode == "body_surface_nearest":
            weight_report = _transfer_body_surface_weights(body_mesh, cloth, armature)
        elif args.weight_mode == "torso_only":
            weight_report = _transfer_torso_only_weights(cloth, armature)
        elif args.weight_mode == "shoulder_only":
            weight_report = _transfer_shoulder_only_weights(cloth, armature)
        else:
            weight_report = _transfer_nearest_weights(body_mesh, cloth, armature)
        _remove_non_validation_objects(armature, cloth)
        armature.name = "rig_humanoid_chapter01_v1"
        cloth.name = "cloth_top_binding_validation"
        _export(args.output, armature, cloth)
        report.update({
            "status": "completed_binding_validation_export",
            "weight_mode": args.weight_mode,
            "binding": fit_report,
            "weights": weight_report,
            "exported_objects": [cloth.name, armature.name],
            "body_mesh_exported": False,
            "body_mesh_source_object_removed": body_mesh_name,
            "physics_collision_generated": False,
            "wearable_bounds_only": True,
            "skinning_status": "present_pending_processor_and_godot_binding_gate",
            "skeleton_id": "rig.humanoid.chapter01.v1",
            "blender_version": bpy.app.version_string,
        })
        report["warnings"].extend([
            "This is a derived binding-validation GLB; the user-provided Raw GLBs remain untouched.",
            "Weight transfer is a technical preflight, not a retopology/bake approval.",
            "Final acceptance still requires Asset Processor, Godot import, fixed-oblique body-fit and action review.",
        ])
    except Exception as exc:  # pragma: no cover - Blender process boundary
        report["errors"].append(f"{type(exc).__name__}: {exc}")
        report["blender_version"] = bpy.app.version_string
    args.report.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False))
    return 0 if report["status"] == "completed_binding_validation_export" else 1


if __name__ == "__main__":
    raise SystemExit(main())
