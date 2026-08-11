#!/usr/bin/env python3
"""Generate TASK_ENV per-asset contracts for the 17 new env GLBs.

Each contract follows the mmorpg_asset_request_environment_v1 schema validated
by addons/mmorpg_world_editor/asset_processor/asset_request_contract.gd.
Source layout: Assets_RAW/Source_GLB/env/<role>_<id>.glb (ASSET_DIRECTORY_STANDARD).
"""
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCAN_DB = ROOT / "data/world_editor/asset_processor/asset_scan_database.json"
CONTRACT_ROOT = ROOT / "data/asset_pipeline/contracts"
PROVENANCE = ROOT / "data/asset_pipeline/provenance/provenance.json"
IMG_DIR = "res://Assets_RAW/Source_Images/env"

# asset basename -> profile (must be a registered profile; see ASSET_DIRECTORY_STANDARD)
PROFILE_BY_BASENAME = {
    "bamboo_8jdk.glb": "tree",
    "bed_39yf.glb": "prop",
    "broadleaf_tree_natural_mj9x.glb": "tree",
    "cracked_ground_fwwu.glb": "terrain_cliff",
    "ferry_dock_htej.glb": "building",
    "mud_qgta.glb": "terrain_cliff",
    "plaza_vezg.glb": "terrain_cliff",
    "shrub_feru.glb": "tree",
    "stone_paving_y87q.glb": "terrain_cliff",
    "wall_shum.glb": "building",
    "waste_field_b4nh.glb": "terrain_cliff",
    "waste_grass_low_nvk6.glb": "tree",
    "waste_rock_a_t8bq.glb": "terrain_cliff",
    "water_vat_tuf8.glb": "prop",
    "willow_tree_3y88.glb": "tree",
    "withered_tree_bjva.glb": "tree",
    "withered_waste_mzh4.glb": "terrain_cliff",
}

# standard scale per profile (generator _standard_scale_of semantic fallback)
SCALE_BY_PROFILE = {"tree": 8.0, "building": 5.0, "terrain_cliff": 2.0, "prop": 2.0}

LOD_BY_PROFILE = {
    "tree": {"lod0": 20000, "lod1": 10000, "lod2": 4000},
    "building": {"lod0": 50000, "lod1": 25000, "lod2": 10000},
    "terrain_cliff": {"lod0": 50000, "lod1": 25000, "lod2": 10000},
    "prop": {"lod0": 10000, "lod1": 5000, "lod2": 2000},
}

COLLISION_BY_PROFILE = {"tree": "capsule", "building": "mesh", "terrain_cliff": "mesh", "prop": "box"}
LOD_METHOD_BY_PROFILE = {
    "tree": "blender_decimate_collapse_qem",
    "building": "blender_decimate_collapse_qem",
    "terrain_cliff": "blender_decimate_collapse_qem",
    "prop": "blender_decimate_collapse_qem",
}
MATERIAL_BY_PROFILE = {
    "tree": "natural_vegetation",
    "building": "natural_wood_stone",
    "terrain_cliff": "natural_stone",
    "prop": "natural_wood_stone",
}
TEXTURE_BUDGET_BY_PROFILE = {
    "tree": {"max_size": 1024, "format": "PNG_or_WebP_compatible_PBR", "maps": ["base_color", "normal", "metallic_roughness"]},
    "building": {"max_size": 2048, "format": "PNG_or_WebP_compatible_PBR", "maps": ["base_color", "normal", "metallic_roughness"]},
    "terrain_cliff": {"max_size": 2048, "format": "PNG_or_WebP_compatible_PBR", "maps": ["base_color", "normal", "metallic_roughness"]},
    "prop": {"max_size": 1024, "format": "PNG_or_WebP_compatible_PBR", "maps": ["base_color", "normal", "metallic_roughness"]},
}

ACCEPTANCE_QUESTIONS = [
    "实际尺寸/比例符合 target_dimensions_m 并在参考图与模型之间一致",
    "接地正确（ground_offset_m 贴地，无悬浮/穿模）",
    "LOD0/LOD1/LOD2 三角面预算符合合同且远中近景视觉可接受",
    "材质贴图语义正确（非金属强制零金属度，粗糙度/高光范围合法）",
    "碰撞形状符合 profile 且不影响可行走面",
    "固定 45° 斜俯视镜头下完整入画、无破面/黑点/漂浮碎片",
]

CATEGORY_LABEL = {
    "tree": "植被",
    "building": "建筑",
    "terrain_cliff": "地形",
    "prop": "道具",
}

def main() -> None:
    scan = json.loads(SCAN_DB.read_text(encoding="utf-8"))
    models = {str(m.get("name", "")): m for m in scan.get("models", [])}
    provenance = json.loads(PROVENANCE.read_text(encoding="utf-8")).get("records", [])
    # map role -> reference image basename (GLB and image short ids differ per provenance)
    img_by_role: dict[str, str] = {}
    for rec in provenance:
        new_path = str(rec.get("new_path", ""))
        if "Source_Images/env" not in new_path.replace("\\", "/"):
            continue
        img_by_role[rec.get("role", "")] = new_path.replace("\\", "/").split("/")[-1]
    created = []
    skipped = []
    for basename, profile in PROFILE_BY_BASENAME.items():
        source_path = "res://Assets_RAW/Source_GLB/env/" + basename
        if not (ROOT / "Assets_RAW" / "Source_GLB" / "env" / basename).exists():
            skipped.append((basename, "source GLB missing"))
            continue
        stem = basename[:-4]
        ref_glb = models.get(stem, {})
        analysis = ref_glb.get("analysis", {})
        source_size = analysis.get("bounds", {}).get("size", [1.0, 1.0, 1.0])
        scale = SCALE_BY_PROFILE[profile]
        target_size = [round(s * scale, 3) for s in source_size]
        # reference image: GLB role matches the reference image role in provenance
        glb_role = next((r.get("role", "") for r in provenance if str(r.get("new_path", "")).replace("\\", "/").endswith("Source_GLB/env/" + basename)), "")
        ref_img = img_by_role.get(glb_role)
        if ref_img is None:
            skipped.append((basename, "no reference image for role %r" % glb_role))
            continue
        asset_id = "art.validation.environment." + stem
        contract = {
            "contract_schema": "mmorpg_asset_request_environment_v1",
            "contract_version": 1,
            "contract_status": "in_progress",
            "task_id": "TASK_ENV",
            "asset_id": asset_id,
            "display_name": stem,
            "semantic_category": "environment/" + profile,
            "material_class": MATERIAL_BY_PROFILE[profile],
            "non_metal": True,
            "metallic_policy": "forced_zero",
            "roughness_range": [0.65, 0.9],
            "specular_range": [0.25, 0.5],
            "processing_profile": profile,
            "source_glb_path": source_path,
            "source_glb_filename": basename,
            "reference_image_path": "%s/%s" % (IMG_DIR, ref_img),
            "source_dimensions_m": source_size,
            "target_dimensions_m": target_size,
            "collision_profile": COLLISION_BY_PROFILE[profile],
            "lod_triangles": LOD_BY_PROFILE[profile],
            "lod_simplification_method": LOD_METHOD_BY_PROFILE[profile],
            "texture_budget": TEXTURE_BUDGET_BY_PROFILE[profile],
            "texture_semantics": ["base_color", "normal", "metallic_roughness"],
            "acceptance_camera_profile": {
                "projection": "perspective",
                "horizontal_heading_degrees": 45,
                "downward_pitch_degrees": 35,
                "fov_degrees": 35,
            },
            "acceptance_questions": ACCEPTANCE_QUESTIONS,
            "asset_processor": "res://scripts/tools/asset_processor_batch_runner.gd",
            "expected_output_dir": "res://Assets_Game/env/%s/" % asset_id,
            "source_read_only": True,
            "variants_allowed": False,
            "model_generation_by_codex": False,
        }
        contract_dir = CONTRACT_ROOT / "TASK_ENV" / asset_id
        contract_dir.mkdir(parents=True, exist_ok=True)
        out = contract_dir / "asset_request.json"
        out.write_text(json.dumps(contract, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        created.append((basename, profile, str(out.relative_to(ROOT))))
    print("CREATED %d contracts" % len(created))
    for basename, profile, rel in created:
        print("  %s -> %s (%s)" % (basename, profile, rel))
    for basename, reason in skipped:
        print("  SKIPPED %s: %s" % (basename, reason))

if __name__ == "__main__":
    main()
