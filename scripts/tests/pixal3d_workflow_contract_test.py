"""Static contract checks for the project-owned Pixal3D main workflow."""

from __future__ import annotations

import json
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]
WORKFLOW = PROJECT_ROOT / "workflow" / "pixal3d_game_asset_workflow.json"
APPEND_WORKFLOW = PROJECT_ROOT / "workflow" / "pixal3d_character_actions_append_workflow.json"
MANUAL_BINDING_WORKFLOW = PROJECT_ROOT / "workflow" / "pixal3d_manual_binding_finalize_workflow.json"
CUSTOM_NODE = Path(r"C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\custom_nodes\Pixal3D-ComfyUI\nodes.py")
BLENDER_SCRIPT = CUSTOM_NODE.parent / "blender" / "game_asset_package.py"
RUNTIME = CUSTOM_NODE.parent / "pixal3d_comfy" / "runtime.py"
PROJECTION_MIXIN = CUSTOM_NODE.parent / "pixal3d" / "trainers" / "flow_matching" / "mixins" / "image_conditioned_proj.py"


def main() -> None:
    data = json.loads(WORKFLOW.read_text(encoding="utf-8"))
    nodes = {int(node["id"]): node for node in data["nodes"]}
    assert nodes[5]["widgets_values"][3] == "模型后自动贴图", "main workflow must default to the complete path"
    assert nodes[5]["widgets_values"][1] == "质量测试 1（1536/2K）", "main workflow must start from the first progressive quality profile"
    assert nodes[7]["widgets_values"][1] == "单模型", "candidate_label must remain the single-model compatibility label"
    assert nodes[7]["widgets_values"][2] is False, "ImageToGeometry force_offload must default to false"
    assert nodes[8]["title"] == "原始几何诊断（可能开放，不用于最终交付）", "raw geometry preview must be labelled diagnostic"
    assert nodes[5]["widgets_values"][4] == "东方WOW（非Q版）", "generation preset must default to the non-chibi WOW style"
    assert nodes[5]["widgets_values"][5] == "材质清晰（低噪声）", "main workflow must default to the low-noise material clarity texture style"
    assert nodes[12]["widgets_values"][5] == "自动绑定（逐网格）", "main workflow must default to automatic character binding"
    assert nodes[12]["widgets_values"][6] == "完整动作包", "main workflow must default to the complete character action set"
    assert nodes[13]["inputs"][2]["link"] == 18, "final Preview3D must receive GameReady GLB"
    assert nodes[13]["title"] == "GameReady 模型（含动作，右键导出）", "final Preview3D title must expose the export target"
    assert nodes[11]["title"] == "封闭主模型预览（贴图 GLB）", "textured preview must be labelled as the closed master"
    assert nodes[15]["inputs"][2]["link"] == 19, "collision Preview3D must receive collision GLB"
    assert nodes[16]["type"] == "Pixal3DExportPackageIndex", "package index node is missing"
    assert nodes[4]["inputs"][3]["name"] == "source_directory", "GameInput must expose the original source directory hint"
    assert nodes[4]["widgets_values"][0] == r"E:\godot\assets\pngs", "main workflow must default source output to the project image directory"
    assert nodes[7]["outputs"][1]["links"] is None, "raw GLB path must remain available without feeding Preview3D"
    assert nodes[7]["outputs"][2]["links"] == [10], "raw Preview3D must receive the managed resource reference"
    assert nodes[10]["outputs"][0]["links"] == [15], "textured GLB path must feed GameReady"
    assert nodes[10]["outputs"][1]["links"] == [14], "textured Preview3D must receive the managed resource reference"
    assert nodes[12]["outputs"][0]["links"] == [20], "GameReady GLB path must feed the package index"
    assert nodes[12]["outputs"][4]["links"] == [18], "final Preview3D must receive the managed resource reference"
    assert nodes[12]["outputs"][5]["links"] == [19], "collision Preview3D must receive the managed resource reference"
    assert nodes[16]["inputs"][4]["name"] == "preset", "package index must receive the selected preset"
    assert nodes[4]["outputs"][1]["name"] == "output_context", "GameInput must expose the source output context"
    assert nodes[7]["inputs"][3]["name"] == "output_context", "geometry stage must receive the source output context"
    assert nodes[10]["inputs"][2]["name"] == "output_context", "textured master export must receive the source output context"
    assert nodes[12]["inputs"][2]["name"] == "output_context", "GameReady export must receive the source output context"
    assert nodes[16]["inputs"][5]["name"] == "output_context", "package index must receive the source output context"

    preset_targets = {
        link[3]
        for link in data["links"]
        if link[1] == 5 and link[2] == 0 and link[5] == "PIXAL3D_PRESET"
    }
    assert preset_targets == {4, 7, 9, 10, 12, 16}, "preset must drive every generation and reporting stage"

    links = {int(link[0]): link for link in data["links"]}
    for link_id, link in links.items():
        _, source_id, source_slot, target_id, target_slot, _ = link
        assert source_id in nodes and target_id in nodes, f"link {link_id} points to a missing node"
        assert source_slot < len(nodes[source_id].get("outputs", [])), f"link {link_id} source slot is invalid"
        assert target_slot < len(nodes[target_id].get("inputs", [])), f"link {link_id} target slot is invalid"

    append_data = json.loads(APPEND_WORKFLOW.read_text(encoding="utf-8"))
    append_nodes = {int(node["id"]): node for node in append_data["nodes"]}
    assert append_nodes[3]["type"] == "Preview3D", "append-actions workflow needs a model preview"
    assert append_nodes[3]["inputs"][2]["link"] == 1, "append-actions preview must receive updated GLB"
    assert append_nodes[2]["outputs"][3]["name"] == "preview_ref", "append-actions preview must use a managed resource reference"

    manual_data = json.loads(MANUAL_BINDING_WORKFLOW.read_text(encoding="utf-8"))
    manual_nodes = {int(node["id"]): node for node in manual_data["nodes"]}
    assert manual_nodes[2]["type"] == "Pixal3DManualBindingFinalize", "manual binding finalizer workflow is missing"
    assert manual_nodes[2]["widgets_values"][0] == "", "manual binding finalizer must start with an empty bound project path"
    assert manual_nodes[2]["outputs"][0]["links"] == [1, 5], "manual final GLB must feed package index and Preview3D"
    assert manual_nodes[3]["inputs"][0]["link"] == 1, "manual final GLB must feed the package index"
    assert manual_nodes[4]["inputs"][2]["link"] == 5, "manual final preview must use the managed preview reference"
    manual_links = {int(link[0]): link for link in manual_data["links"]}
    for link_id, link in manual_links.items():
        _, source_id, source_slot, target_id, target_slot, _ = link
        assert source_id in manual_nodes and target_id in manual_nodes, f"manual link {link_id} points to a missing node"
        assert source_slot < len(manual_nodes[source_id].get("outputs", [])), f"manual link {link_id} source slot is invalid"
        assert target_slot < len(manual_nodes[target_id].get("inputs", [])), f"manual link {link_id} target slot is invalid"

    custom_node_text = CUSTOM_NODE.read_text(encoding="utf-8")
    assert "class Pixal3DExportPackageIndex" in custom_node_text, "package index node is not installed"
    assert "class Pixal3DManualBindingFinalize" in custom_node_text, "manual binding finalizer node is not installed"
    assert '"finalize_manual"' in custom_node_text, "manual binding finalizer mode is missing"
    assert "bound_project_file" in custom_node_text, "manual binding finalizer input is missing"
    assert "binding_report" in custom_node_text, "manual binding report output is missing"
    assert '"process_mode": "模型后自动贴图"' in custom_node_text, "custom-node default still stops after geometry"
    assert '"candidate_label": (["单模型", False], {"default": "单模型"' in custom_node_text, "candidate_label must default to single-model text and accept legacy false"
    for profile in (
        "质量测试 1（1536/2K）",
        "质量测试 2（1536/3K）",
        "质量优先（较慢）",
        "极限测试（1536/4K+）",
        "极限测试 A（保细节）",
        "极限测试 B（贴图增强）",
        "极限测试 C（综合增强）",
    ):
        assert f'"{profile}"' in custom_node_text, f"missing progressive profile: {profile}"
    assert '"pipeline_type": "1536_cascade"' in custom_node_text, "quality profiles must enable the higher-resolution cascade"
    assert '"texture_size": 4096' in custom_node_text, "quality profiles must include a 4K export texture tier"
    assert '"texture_guidance": 1.5' in custom_node_text, "texture-enhancement profile is missing"
    assert '"texture_guidance": 2.0' in custom_node_text, "combined-enhancement profile is missing"
    assert 'TEXTURE_STYLE_PROFILES' in custom_node_text, "texture style profiles are missing"
    assert '材质清晰（低噪声）' in custom_node_text, "low-noise material clarity style is missing"
    assert '材质清晰（强约束）' in custom_node_text, "strong material clarity style is missing"
    assert 'texture_smoothing_strength' in custom_node_text, "texture smoothing parameters are missing"
    assert 'texture_color_compression' in custom_node_text, "texture color compression parameter is missing"
    assert '"preview_decimation_target": 150000' in custom_node_text, "extreme preview must keep a higher detail budget than final export"
    assert 'preview_decimation_target' in custom_node_text and 'preview_triangles=' in custom_node_text, "preview/final triangle budgets must be recorded separately"
    assert '"game_decimation_target": 120000' in custom_node_text, "high-poly profile must have a separate game topology budget"
    assert 'GAME_RUNTIME_TRIANGLE_BUDGETS' in custom_node_text, "game delivery must use asset-type runtime budgets"
    for budget in (80000, 60000, 40000, 90000, 30000):
        assert str(budget) in custom_node_text, f"missing industry runtime triangle budget: {budget}"
    assert 'game_target_triangles=' in custom_node_text, "resolved game topology budget must be visible"
    assert 'PIXAL3D_OUTPUT_CONTEXT' in custom_node_text, "source output context type is missing"
    assert 'def _preview_3d_reference' in custom_node_text, "Preview3D resource reference helper is missing"
    assert 'from urllib.parse import parse_qs, urlparse' in custom_node_text, "Preview3D reference normalization is missing"
    assert 'parse_qs(parsed.query)' in custom_node_text, "legacy Preview3D URLs must be normalized"
    assert 'return f"{relative.as_posix()} [{resource_type}]"' in custom_node_text, "managed Preview3D references must use frontend annotations"
    assert 'return f"{relative.as_posix()} [temp]"' in custom_node_text, "cached Preview3D references must use the temp annotation"
    assert 'preview_ref' in custom_node_text, "export nodes must expose separate preview references"
    assert '_allocate_source_output_context' in custom_node_text, "source output version allocator is missing"
    assert 'DEFAULT_SOURCE_IMAGE_DIRECTORIES' in custom_node_text, "project source-image directory fallback is missing"
    assert 'PIXAL3D_SOURCE_IMAGE_DIRS' in custom_node_text, "source-image directory override is missing"
    assert 'def _external_source_candidates' in custom_node_text, "external source-image lookup is missing"
    assert 'source_directory' in custom_node_text and 'E:\\godot\\assets\\pngs' in custom_node_text, "GameInput source directory hint is missing"
    assert 'version_label' in custom_node_text, "versioned source output metadata is missing"
    assert 'source_image_path' in custom_node_text and 'output_directory' in custom_node_text, "source output metadata is incomplete"
    assert '"remesh": True' in custom_node_text, "quality profiles must keep final assets on the closed-volume path"
    assert '"remesh_band"' in custom_node_text and '"remesh_project"' in custom_node_text, "closed-volume repair parameters are missing"
    assert "def _profile_parameters" in custom_node_text, "resolved profile parameters must be recorded"
    assert "def _run_geometry_with_memory_fallback" in custom_node_text, "geometry CUDA-OOM fallback is missing"
    assert "def _run_texture_with_memory_fallback" in custom_node_text, "texture CUDA-OOM fallback is missing"
    assert '"_runtime_override"' in custom_node_text, "runtime memory overrides must reach later workflow stages"
    assert '"cuda_oom"' in custom_node_text, "memory fallback diagnostics must record the CUDA-OOM reason"
    assert '"texture_guidance"' in custom_node_text and '"remesh"' in custom_node_text, "quality manifest must record visual-detail switches"
    assert "closed-volume repair" in custom_node_text, "final export must describe the closed-volume repair path"
    assert "_mesh_report.json" in custom_node_text, "mesh topology report output is missing"
    assert "--quality-profile" in custom_node_text, "GameReady manifest must receive the selected profile"
    assert "--guidance" in custom_node_text and "--texture-guidance" in custom_node_text, "GameReady manifest must receive guidance parameters"
    assert "--remesh" in custom_node_text, "GameReady manifest must receive the remesh state"
    assert "binding_mode" in custom_node_text, "GameReady must expose manual binding mode"
    assert '"东方WOW（非Q版）": "standard"' in custom_node_text, "GameReady must expose the non-chibi WOW character profile"
    assert "东方Q版（绑定优化）" in custom_node_text, "GameReady must expose the Q-style character rig profile"
    assert '"character_style"' in custom_node_text and 'values.get("character_style"' in custom_node_text, "generation preset must carry the selected character style into GameReady"
    assert "不绑定骨骼（仅 GLB）" in custom_node_text, "GameReady must expose static unbound character mode"
    assert "自动绑定（逐网格）" in custom_node_text, "GameReady must expose automatic binding mode"
    assert '"static"' in custom_node_text, "Blender package must support static character export"
    assert '"不生成动作": []' in custom_node_text, "GameReady must preserve a no-actions option"
    assert '"完整动作包"' in custom_node_text, "GameReady must preserve the complete action package"
    assert "手动绑定（只生成 Blender 工程）" in custom_node_text, "manual binding option is missing"
    assert '"generation_profile"' in custom_node_text, "package index must record the selected profile"
    assert '"output_context": output_context' in custom_node_text, "package index must record the source output context"

    blender_text = BLENDER_SCRIPT.read_text(encoding="utf-8")
    assert "def _has_usable_armature_deform" in blender_text, "per-mesh binding validation is missing"
    assert "partial_spatial_fallback" in blender_text, "partial binding diagnostics are missing"
    assert "def _bone_region_penalty" in blender_text, "region-constrained fallback weights are missing"
    assert '"motion_source": "procedural_validation_v2"' in blender_text, "motion source must be explicit in the manifest"
    assert "def action_motion_diagnostics" in blender_text, "motion diagnostics are missing"
    assert "def create_runtime_action_aliases" in blender_text, "Godot runtime action aliases are missing"
    assert '"manual_binding_required"' in blender_text, "manual binding status is missing"
    assert "def finalize_manual_asset" in blender_text, "manual binding finalization script is missing"
    assert "def choose_manual_armature" in blender_text, "manual armature selection is missing"
    assert "def manual_binding_report" in blender_text, "manual binding validation report is missing"
    assert "manual_final.glb" in blender_text, "manual final GLB output is missing"
    assert "manual_binding_confirmed" in blender_text, "manual binding confirmation is missing"
    assert '"static_unbound"' in blender_text, "static character binding status is missing"
    assert '"collision_mode": args.collision_mode if not character else "none"' in blender_text, "characters must not receive collision output"
    assert "--binding-mode" in blender_text or "binding-mode" in blender_text, "Blender package script must accept binding mode"
    assert "--character-style" in blender_text, "Blender package script must accept the character rig profile"
    assert '"chibi_q"' in blender_text, "Blender package script must support the Q-style rig profile"
    assert "chibi_q_v1" in blender_text, "Q-style rig metadata is missing"
    assert "character_style" in blender_text, "character style must be recorded in the manifest"
    assert "--remesh" in blender_text, "Blender package script must record the remesh state"
    assert "--guidance" in blender_text and "--texture-guidance" in blender_text, "Blender package script must accept guidance parameters"
    assert '"detail_strategy": "voxel_remesh" if remesh_enabled else "preserve_mesh_detail"' in blender_text, "manifest must describe the detail strategy"
    assert '"generation"' in blender_text, "manifest must record the resolved generation parameters"
    assert "def mesh_topology_report" in blender_text, "Blender GameReady topology report is missing"
    assert '"mesh_report"' in blender_text, "Blender manifest must expose the mesh topology report"
    assert "read_input_mesh_report" in blender_text, "Blender GameReady must preserve the source topology gate"
    assert "input_pixal3d_source_topology" in blender_text, "GameReady topology basis must be explicit"
    assert "preserved_high_poly_master" in blender_text, "high-poly source master strategy is missing"
    assert "smart_decimate_silhouette_preserving" in blender_text, "smart game topology strategy is missing"
    assert "master_triangles" in blender_text, "manifest must expose preserved master triangle count"
    assert "def export_material_textures" in blender_text, "textured master must export external texture files"
    assert "def save_geometry_master" in blender_text, "geometry master export is missing"
    assert "geometry_master.blend" in blender_text, "geometry master path is missing"
    assert "textured_master.blend" in blender_text, "textured master path is missing"
    assert '"source_master"' in blender_text, "manifest must expose source master files"
    assert '"source_master"' in custom_node_text, "package index/UI must expose source master files"
    runtime_text = RUNTIME.read_text(encoding="utf-8")
    projection_text = PROJECTION_MIXIN.read_text(encoding="utf-8")
    assert '"naf_fallback_mode"] = "strict" if naf_mode == "strict" else "edge_interpolate_lr"' in runtime_text, "missing edge-guided NAF fallback"
    assert "def _interpolate_lr_projection" in projection_text, "interpolated HR projection fallback is missing"
    assert '"edge_interpolate_lr"' in projection_text, "edge-guided HR fallback is not wired"
    assert '"preview_repair": preview_repair' in runtime_text, "preview repair diagnostics are not recorded"
    assert '"preview_repair_topology": preview_repair_topology' in runtime_text, "preview repair topology diagnostics are not recorded"
    assert '"smooth_double_sided_closed_surface_diagnostic"' in runtime_text, "closed diagnostic preview mode is missing"
    assert 'output_directory: str | Path | None = None' in runtime_text, "GLB exporters must accept an explicit source output directory"
    postprocess_text = (CUSTOM_NODE.parent / "pixal3d_comfy" / "postprocess.py").read_text(encoding="utf-8")
    assert 'def _clean_base_color_texture' in postprocess_text, "material clarity base-color cleanup is missing"
    assert 'cv2.bilateralFilter' in postprocess_text, "texture cleanup must preserve material edges with a bilateral filter"
    assert 'texture_style' in postprocess_text and 'texture_scalar_smoothing_strength' in postprocess_text, "texture style must reach baked material maps"
    assert '--texture-style' in blender_text and '"texture_style": args.texture_style' in blender_text, "GameReady manifest must record the selected texture style"
    print(f"PIXAL3D_WORKFLOW_CONTRACT_TEST_PASS nodes={len(nodes)} links={len(links)} append_nodes={len(append_nodes)}")


if __name__ == "__main__":
    main()
