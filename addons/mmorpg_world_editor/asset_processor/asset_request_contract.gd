@tool
extends RefCounted

## Per-asset execution contract for generated/reference-driven assets.
## The contract is an execution copy of one asset_generation_plan item. The
## processor must validate it before it scans or writes any Game Asset output.

const CONFIG_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_processor_config.gd")
const DEFAULT_PLAN_PATH := "res://data/world_editor/asset_generation_plan.json"

const REQUIRED_FIELDS := [
	"asset_id", "display_name", "semantic_category", "material_class",
	"metallic_policy", "roughness_range", "specular_range",
	"texture_channel_packing", "normal_map_convention", "processing_profile",
	"online_source_option", "source_glb_path", "reference_image_path",
	"source_dimensions_m", "target_dimensions_m", "forward_axis", "up_axis",
	"pivot_policy", "modular_connectors", "walkable_surfaces", "collision_profile",
	"lod_triangles", "lod_simplification_method", "texture_budget", "zones", "generation_rules",
	"forbidden_transformations", "acceptance_camera_profile",
]

static func load_and_validate(contract_path: String, source_path: String = "", plan_path: String = DEFAULT_PLAN_PATH) -> Dictionary:
	var result := {
		"ok": false,
		"status": "blocked",
		"contract_path": contract_path,
		"contract": {},
		"errors": [],
		"warnings": [],
		"contract_hash": "",
	}
	if contract_path.strip_edges().is_empty():
		result["errors"].append(_issue("ASSET_REQUEST_MISSING", contract_path, "per-asset asset_request.json is required before processor execution"))
		return result
	var contract := _read_json(contract_path)
	if contract.is_empty():
		result["errors"].append(_issue("ASSET_REQUEST_INVALID_JSON", contract_path, "asset_request.json is missing or not a JSON object"))
		return result
	result["contract"] = contract.duplicate(true)
	result["contract_hash"] = str(contract.hash())
	if str(contract.get("contract_schema", "")).begins_with("mmorpg_asset_request_fixed_outfit_character_v1"):
		return _validate_fixed_outfit_character_contract(contract_path, source_path, contract, result)
	if str(contract.get("contract_schema", "")).begins_with("mmorpg_asset_request_skeleton_action_base_v1"):
		return _validate_skeleton_action_base_contract(contract_path, source_path, contract, result)
	if str(contract.get("contract_schema", "")).begins_with("mmorpg_asset_request_character_humanoid_v1"):
		return _validate_character_humanoid_contract(contract_path, source_path, contract, result)
	if str(contract.get("contract_schema", "")).begins_with("mmorpg_asset_request_equipment_component_v1"):
		return _validate_equipment_component_contract(contract_path, source_path, contract, result)
	if str(contract.get("contract_schema", "")).begins_with("mmorpg_asset_request_equipment_weapon_v1"):
		return _validate_equipment_weapon_contract(contract_path, source_path, contract, result)
	if str(contract.get("contract_schema", "")).begins_with("mmorpg_asset_request_equipment_cloth_v1"):
		return _validate_equipment_cloth_contract(contract_path, source_path, contract, result)
	if str(contract.get("contract_schema", "")).begins_with("mmorpg_asset_request_environment_v1"):
		return _validate_environment_contract(contract_path, source_path, contract, result)
	for field_name in REQUIRED_FIELDS:
		if not contract.has(field_name):
			result["errors"].append(_issue("ASSET_REQUEST_REQUIRED_FIELD_MISSING", contract_path, "missing contract field: %s" % field_name))
	var asset_id := str(contract.get("asset_id", "")).strip_edges()
	var profile_name := str(contract.get("processing_profile", "")).strip_edges()
	var semantic_category := str(contract.get("semantic_category", "")).strip_edges()
	var source_glb_path := _normalize_path(str(contract.get("source_glb_path", "")))
	if asset_id.is_empty():
		result["errors"].append(_issue("ASSET_REQUEST_ASSET_ID_MISSING", contract_path, "stable asset_id cannot be empty"))
	if source_glb_path.is_empty():
		result["errors"].append(_issue("ASSET_REQUEST_SOURCE_PATH_MISSING", contract_path, "source_glb_path cannot be empty"))
	if not source_path.is_empty() and source_glb_path != _normalize_path(source_path):
		result["errors"].append(_issue("ASSET_REQUEST_SOURCE_PATH_MISMATCH", contract_path, "contract source_glb_path does not match imported GLB"))
	if not source_glb_path.is_empty() and not FileAccess.file_exists(ProjectSettings.globalize_path(source_glb_path)):
		result["errors"].append(_issue("ASSET_REQUEST_SOURCE_MISSING", source_glb_path, "contract source_glb_path does not exist"))
	var plan := _read_json(plan_path)
	var plan_item_id := str(contract.get("plan_item_id", asset_id)).strip_edges()
	var plan_item := _find_plan_item(plan, plan_item_id)
	if plan_item.is_empty():
		result["errors"].append(_issue("ASSET_REQUEST_PLAN_ITEM_MISSING", plan_path, "contract must match an item in asset_generation_plan.json: %s" % plan_item_id))
	else:
		if str(plan_item.get("item_id", "")) != asset_id:
			result["errors"].append(_issue("ASSET_REQUEST_ASSET_ID_MISMATCH", contract_path, "asset_id does not match plan item_id"))
		if str(plan_item.get("owner_task", "")) != "TASK_094":
			result["errors"].append(_issue("ASSET_REQUEST_TASK_MISMATCH", contract_path, "contract is outside TASK_094"))
		if str(plan_item.get("online_source_option", "")) != str(contract.get("online_source_option", "")):
			result["errors"].append(_issue("ASSET_REQUEST_SOURCE_OPTION_MISMATCH", contract_path, "online_source_option differs from the plan"))
		var plan_source_target: Dictionary = plan_item.get("source_target", {}) if plan_item.get("source_target", {}) is Dictionary else {}
		if str(plan_source_target.get("profile", "")) != profile_name and not profile_name.is_empty():
			result["errors"].append(_issue("ASSET_REQUEST_PROFILE_PLAN_MISMATCH", contract_path, "processing_profile differs from the plan execution profile"))
		var plan_lod: Dictionary = plan_item.get("lod_triangles", {}) if plan_item.get("lod_triangles", {}) is Dictionary else {}
		var contract_lod: Dictionary = contract.get("lod_triangles", {}) if contract.get("lod_triangles", {}) is Dictionary else {}
		for level in ["lod0", "lod1", "lod2"]:
			if int(plan_lod.get(level, -1)) != int(contract_lod.get(level, -2)):
				result["errors"].append(_issue("ASSET_REQUEST_LOD_MISMATCH", contract_path, "%s triangles differ from asset_generation_plan.json" % level))
		var plan_size: Dictionary = plan_item.get("size_m", {}) if plan_item.get("size_m", {}) is Dictionary else {}
		var target_dimensions: Array = contract.get("target_dimensions_m", []) if contract.get("target_dimensions_m", []) is Array else []
		var expected_dimensions := [float(plan_size.get("width", -1.0)), float(plan_size.get("height", -1.0)), float(plan_size.get("depth", -1.0))]
		if not _array_close(target_dimensions, expected_dimensions):
			result["errors"].append(_issue("ASSET_REQUEST_DIMENSIONS_MISMATCH", contract_path, "target_dimensions_m differs from the plan"))
	if semantic_category != "environment/terrain/cliff":
		result["errors"].append(_issue("ASSET_REQUEST_SEMANTIC_CONFLICT", contract_path, "current cliff contract must be environment/terrain/cliff"))
	if profile_name.is_empty() or not CONFIG_SCRIPT.CATEGORY_PROFILES.has(profile_name):
		result["errors"].append(_issue("ASSET_REQUEST_PROFILE_MISSING", contract_path, "processing_profile must be an exact registered profile; guessing is forbidden"))
	if profile_name == "prop":
		result["errors"].append(_issue("ASSET_REQUEST_FORBIDDEN_PROFILE", contract_path, "prop Profile is forbidden for this cliff"))
	if profile_name == "terrain_cliff" and int(CONFIG_SCRIPT.CATEGORY_PROFILES[profile_name].get("max_triangles", 0)) != 50000:
		result["errors"].append(_issue("ASSET_REQUEST_PROFILE_BUDGET_CONFLICT", contract_path, "terrain_cliff profile must preserve the 50k source LOD0 budget"))
	if profile_name == "terrain_cliff" and str(contract.get("lod_simplification_method", "")) != "blender_decimate_collapse_qem":
		result["errors"].append(_issue("ASSET_REQUEST_LOD_METHOD_MISSING", contract_path, "terrain_cliff LOD1/LOD2 require Blender Decimate/QEM topology-preserving simplification"))
	if profile_name != "" and str(contract.get("collision_profile", "")) != str(CONFIG_SCRIPT.CATEGORY_PROFILES.get(profile_name, {}).get("collision", "")):
		result["errors"].append(_issue("ASSET_REQUEST_COLLISION_PROFILE_CONFLICT", contract_path, "collision_profile must match the registered processing profile"))
	var material_class := str(contract.get("material_class", "")).strip_edges().to_lower()
	var metallic_policy := str(contract.get("metallic_policy", contract.get("non_metal", ""))).strip_edges().to_lower()
	if material_class != "natural_stone":
		result["errors"].append(_issue("ASSET_REQUEST_MATERIAL_CONFLICT", contract_path, "cliff material_class must be natural_stone"))
	if metallic_policy != "forced_zero" and not bool(contract.get("non_metal", false)):
		result["errors"].append(_issue("ASSET_REQUEST_METALLIC_POLICY_CONFLICT", contract_path, "non-metal cliff must use forced_zero metallic policy"))
	var roughness_range: Array = contract.get("roughness_range", []) if contract.get("roughness_range", []) is Array else []
	if roughness_range.size() != 2 or float(roughness_range[0]) < 0.65 or float(roughness_range[1]) > 0.9 or float(roughness_range[0]) > float(roughness_range[1]):
		result["errors"].append(_issue("ASSET_REQUEST_ROUGHNESS_RANGE_INVALID", contract_path, "roughness_range must stay within 0.65..0.9"))
	var specular_range: Array = contract.get("specular_range", []) if contract.get("specular_range", []) is Array else []
	if specular_range.size() != 2 or float(specular_range[0]) < 0.0 or float(specular_range[1]) > 1.0 or float(specular_range[0]) > float(specular_range[1]):
		result["errors"].append(_issue("ASSET_REQUEST_SPECULAR_RANGE_INVALID", contract_path, "specular_range must be legal low-to-mid non-metal values"))
	var packing: Dictionary = contract.get("texture_channel_packing", {}) if contract.get("texture_channel_packing", {}) is Dictionary else {}
	var mr: Dictionary = packing.get("metallic_roughness_texture", {}) if packing.get("metallic_roughness_texture", {}) is Dictionary else {}
	if str(mr.get("roughness", "")).to_upper() != "G" or str(mr.get("metallic", "")).to_upper() != "B":
		result["errors"].append(_issue("ASSET_REQUEST_TEXTURE_CHANNEL_CONFLICT", contract_path, "glTF Metallic-Roughness requires G=Roughness and B=Metallic"))
	var lod_values: Dictionary = contract.get("lod_triangles", {}) if contract.get("lod_triangles", {}) is Dictionary else {}
	if int(lod_values.get("lod0", 0)) > 50000 or int(lod_values.get("lod0", 0)) <= int(lod_values.get("lod1", 0)) or int(lod_values.get("lod1", 0)) <= int(lod_values.get("lod2", 0)):
		result["errors"].append(_issue("ASSET_REQUEST_LOD_POLICY_INVALID", contract_path, "cliff LOD must preserve 50k LOD0 and order lower budgets"))
	if not result["errors"].is_empty():
		return result
	result["ok"] = true
	result["status"] = "valid"
	result["asset_id"] = asset_id
	result["plan_item_id"] = plan_item_id
	result["processing_profile"] = profile_name
	result["material_policy"] = {
		"material_class": material_class,
		"non_metal": true,
		"metallic_policy": "forced_zero",
		"roughness_range": roughness_range,
		"specular_range": specular_range,
	}
	return result

static func _validate_fixed_outfit_character_contract(contract_path: String, source_path: String, contract: Dictionary, result: Dictionary) -> Dictionary:
	## TASK_107 uses a complete fixed-outfit character contract rather than the
	## legacy body-master schema. Keep its validation explicit so the processor
	## cannot silently fall back to a generic prop contract.
	var required_fields := [
		"task_id", "asset_id", "content_id", "source_dir", "source_glb_path", "reference_image_path",
		"reference_view", "reference_pose", "rig_rest_pose", "outfit_strategy", "equipment_visual_policy",
		"weapons_embedded", "hands_empty", "action_model", "target_skeleton_id", "hunyuan_option",
		"height_m", "height_tolerance_m", "shoulder_width_m", "foot_ground_y", "source_face_budget",
		"lod_triangles", "lod_simplification_method", "collision_profile", "texture_budget", "texture_semantics",
		"camera_profile", "acceptance_questions", "asset_processor", "expected_output_dir",
		"source_read_only", "variants_allowed", "model_generation_by_codex",
	]
	for field_name in required_fields:
		if not contract.has(field_name):
			result["errors"].append(_issue("FIXED_OUTFIT_REQUIRED_FIELD_MISSING", contract_path, "missing fixed-outfit contract field: %s" % field_name))
	var task_id := str(contract.get("task_id", "")).strip_edges()
	var asset_id := str(contract.get("asset_id", "")).strip_edges()
	var profile_name := str(contract.get("processing_profile", "")).strip_edges().to_lower()
	var contract_source := _normalize_path(str(contract.get("source_glb_path", "")))
	if task_id != "TASK_107":
		result["errors"].append(_issue("FIXED_OUTFIT_TASK_INVALID", contract_path, "fixed-outfit character contract must belong to TASK_107"))
	if asset_id != "art.validation.chapter01.fixed_outfit_player_a":
		result["errors"].append(_issue("FIXED_OUTFIT_ASSET_ID_INVALID", contract_path, "TASK_107 fixed outfit must use the registered player master asset_id"))
	if contract_source.is_empty():
		result["errors"].append(_issue("FIXED_OUTFIT_SOURCE_PATH_MISSING", contract_path, "source_glb_path cannot be empty"))
	if not source_path.is_empty() and contract_source != _normalize_path(source_path):
		result["errors"].append(_issue("FIXED_OUTFIT_SOURCE_PATH_MISMATCH", contract_path, "contract source_glb_path does not match imported GLB"))
	if not contract_source.is_empty() and not FileAccess.file_exists(ProjectSettings.globalize_path(contract_source)):
		result["errors"].append(_issue("FIXED_OUTFIT_SOURCE_MISSING", contract_source, "fixed-outfit source_glb_path does not exist"))
	if str(contract.get("hunyuan_option", "")).strip_edges() != "5万":
		result["errors"].append(_issue("FIXED_OUTFIT_HUNYUAN_OPTION_INVALID", contract_path, "TASK_107 first-pass fixed outfit must use the Hunyuan 5万 option"))
	if int(contract.get("source_face_budget", 0)) != 50000:
		result["errors"].append(_issue("FIXED_OUTFIT_SOURCE_FACE_BUDGET_INVALID", contract_path, "fixed-outfit source_face_budget must be exactly 50000"))
	if profile_name != "character_humanoid" or not CONFIG_SCRIPT.has_exact_profile(profile_name):
		result["errors"].append(_issue("FIXED_OUTFIT_PROFILE_INVALID", contract_path, "fixed-outfit contract must use the registered character_humanoid profile"))
	var lod_values: Dictionary = contract.get("lod_triangles", {}) if contract.get("lod_triangles", {}) is Dictionary else {}
	var lod0 := int(lod_values.get("lod0", 0))
	var lod1 := int(lod_values.get("lod1", 0))
	var lod2 := int(lod_values.get("lod2", 0))
	var profile_max := int(CONFIG_SCRIPT.profile_for(profile_name).get("max_triangles", 0)) if CONFIG_SCRIPT.has_exact_profile(profile_name) else 0
	if lod0 <= lod1 or lod1 <= lod2 or lod2 <= 0 or lod0 > profile_max:
		result["errors"].append(_issue("FIXED_OUTFIT_LOD_POLICY_INVALID", contract_path, "fixed-outfit LOD must be ordered and stay within the registered character profile budget"))
	if str(contract.get("lod_simplification_method", "")).strip_edges() != "character_deformation_safe_preserve":
		result["errors"].append(_issue("FIXED_OUTFIT_LOD_METHOD_INVALID", contract_path, "fixed-outfit LOD must use the rig-safe preservation gate"))
	var dimensions: Array = contract.get("dimensions_m", contract.get("target_dimensions_m", [])) if contract.get("dimensions_m", contract.get("target_dimensions_m", [])) is Array else []
	var target_dimensions: Array = contract.get("target_dimensions_m", dimensions) if contract.get("target_dimensions_m", dimensions) is Array else []
	if dimensions.size() != 3 or target_dimensions.size() != 3:
		result["errors"].append(_issue("FIXED_OUTFIT_DIMENSIONS_INVALID", contract_path, "dimensions_m and target_dimensions_m must contain width, height and depth"))
	else:
		for value in dimensions:
			if float(value) <= 0.0:
				result["errors"].append(_issue("FIXED_OUTFIT_DIMENSIONS_INVALID", contract_path, "source dimensions must be positive"))
		for value in target_dimensions:
			if float(value) <= 0.0:
				result["errors"].append(_issue("FIXED_OUTFIT_TARGET_DIMENSIONS_INVALID", contract_path, "target dimensions must be positive"))
		if abs(float(target_dimensions[1]) - float(contract.get("height_m", 0.0))) > float(contract.get("height_tolerance_m", 0.0)):
			result["errors"].append(_issue("FIXED_OUTFIT_HEIGHT_CONFLICT", contract_path, "height_m must agree with target_dimensions_m within height_tolerance_m"))
	if abs(float(contract.get("foot_ground_y", 1.0))) > 0.0001:
		result["errors"].append(_issue("FIXED_OUTFIT_GROUND_POLICY_INVALID", contract_path, "foot_ground_y must be zero"))
	if str(contract.get("reference_view", "")).strip_edges().to_lower() != "front" or str(contract.get("reference_pose", "")).strip_edges().to_lower() != "t_pose" or str(contract.get("rig_rest_pose", "")).strip_edges().to_lower() != "t_pose":
		result["errors"].append(_issue("FIXED_OUTFIT_TPOSE_GATE_INVALID", contract_path, "fixed-outfit character must use a front T-Pose reference and T-Pose rig rest pose"))
	if str(contract.get("outfit_strategy", "")).strip_edges() != "merged_fixed_outfit" or str(contract.get("equipment_visual_policy", "")).strip_edges() != "stats_only_except_weapon":
		result["errors"].append(_issue("FIXED_OUTFIT_VISUAL_POLICY_INVALID", contract_path, "fixed-outfit policy must be merged_fixed_outfit with stats-only non-weapon equipment"))
	if bool(contract.get("weapons_embedded", true)) or not bool(contract.get("hands_empty", false)) or not bool(contract.get("action_model", false)):
		result["errors"].append(_issue("FIXED_OUTFIT_HANDS_WEAPON_ACTION_INVALID", contract_path, "fixed-outfit source must be empty-handed, weapon-free and action-enabled"))
	if str(contract.get("target_skeleton_id", "")).strip_edges() != "rig.humanoid.chapter01.v1":
		result["errors"].append(_issue("FIXED_OUTFIT_SKELETON_INVALID", contract_path, "fixed-outfit character must target rig.humanoid.chapter01.v1"))
	if str(contract.get("collision_profile", "")).strip_edges() != "character_capsule_single_runtime_collision" or bool(contract.get("independent_clothing_collision", true)) or bool(contract.get("modular_outfit_runtime_allowed", true)):
		result["errors"].append(_issue("FIXED_OUTFIT_RUNTIME_POLICY_INVALID", contract_path, "fixed outfit must use one character capsule and no modular clothing runtime"))
	var texture_budget: Dictionary = contract.get("texture_budget", {}) if contract.get("texture_budget", {}) is Dictionary else {}
	if int(texture_budget.get("max_size", 0)) <= 0 or int(texture_budget.get("max_size", 0)) > 2048:
		result["errors"].append(_issue("FIXED_OUTFIT_TEXTURE_BUDGET_INVALID", contract_path, "fixed-outfit texture budget must be explicit and no larger than 2K"))
	var texture_semantics: Array = contract.get("texture_semantics", []) if contract.get("texture_semantics", []) is Array else []
	if texture_semantics.is_empty():
		result["errors"].append(_issue("FIXED_OUTFIT_TEXTURE_SEMANTICS_MISSING", contract_path, "fixed-outfit texture_semantics must be explicit"))
	var acceptance_questions: Array = contract.get("acceptance_questions", []) if contract.get("acceptance_questions", []) is Array else []
	if acceptance_questions.is_empty() or str(contract.get("asset_processor", "")).strip_edges() != "res://scripts/tools/asset_processor_batch_runner.gd":
		result["errors"].append(_issue("FIXED_OUTFIT_GATE_FIELDS_INVALID", contract_path, "fixed-outfit acceptance questions and Asset Processor runner are required"))
	if not bool(contract.get("source_read_only", false)) or bool(contract.get("variants_allowed", true)) or bool(contract.get("model_generation_by_codex", true)):
		result["errors"].append(_issue("FIXED_OUTFIT_SOURCE_POLICY_INVALID", contract_path, "source must remain read-only, no variants may start, and Codex must not generate the model"))
	if not result["errors"].is_empty():
		return result
	result["ok"] = true
	result["status"] = "valid"
	result["asset_id"] = asset_id
	result["processing_profile"] = profile_name
	result["material_policy"] = {}
	return result

static func _validate_skeleton_action_base_contract(contract_path: String, source_path: String, contract: Dictionary, result: Dictionary) -> Dictionary:
	## TASK_110 registers the standard rig and the base action library by
	## reusing an accepted read-only source GLB from a prior task. Unlike the
	## TASK_106/107 hardcoded schemas this validator permits mount-point
	## declarations and cross-task source references; it never claims a new
	## model was generated.
	var required_fields := [
		"task_id", "asset_id", "content_id", "source_dir", "source_glb_path", "reference_image_path",
		"hunyuan_option", "processing_profile", "source_face_budget", "lod_triangles",
		"dimensions_m", "target_dimensions_m", "height_m", "height_tolerance_m", "shoulder_width_m",
		"foot_ground_y", "skeleton_id", "skeleton_root_bone", "canonical_bone_aliases", "game_mount_points",
		"actions", "action_aliases",
		"texture_semantics", "camera_profile", "acceptance_questions", "asset_processor",
		"expected_output_dir", "source_read_only", "variants_allowed", "model_generation_by_codex",
	]
	for field_name in required_fields:
		if not contract.has(field_name):
			result["errors"].append(_issue("SKELETON_ACTION_REQUIRED_FIELD_MISSING", contract_path, "missing skeleton/action contract field: %s" % field_name))
	var task_id := str(contract.get("task_id", "")).strip_edges()
	var asset_id := str(contract.get("asset_id", "")).strip_edges()
	var profile_name := str(contract.get("processing_profile", "")).strip_edges().to_lower()
	var contract_source := _normalize_path(str(contract.get("source_glb_path", "")))
	# TASK_110 registers the standard rig/base action library; TASK_111
	# registers the six specialization action masters on the same skeleton
	# schema. Other tasks are not allowed to reuse this schema.
	if task_id not in ["TASK_110", "TASK_111"]:
		result["errors"].append(_issue("SKELETON_ACTION_TASK_INVALID", contract_path, "skeleton/action base contract must belong to TASK_110 or TASK_111"))
	if task_id == "TASK_110" and asset_id not in ["rig.humanoid.chapter01.v1", "art.validation.chapter01.humanoid_action_base"]:
		result["errors"].append(_issue("SKELETON_ACTION_ASSET_ID_INVALID", contract_path, "TASK_110 must register rig.humanoid.chapter01.v1 or art.validation.chapter01.humanoid_action_base"))
	if task_id == "TASK_111" and not asset_id.begins_with("art.validation.chapter01.action."):
		result["errors"].append(_issue("SKELETON_ACTION_ASSET_ID_INVALID", contract_path, "TASK_111 must register art.validation.chapter01.action.*_a action masters"))
	if contract_source.is_empty():
		result["errors"].append(_issue("SKELETON_ACTION_SOURCE_PATH_MISSING", contract_path, "source_glb_path cannot be empty"))
	elif not FileAccess.file_exists(ProjectSettings.globalize_path(contract_source)):
		result["errors"].append(_issue("SKELETON_ACTION_SOURCE_MISSING", contract_source, "referenced read-only source GLB does not exist"))
	if not source_path.is_empty() and contract_source != _normalize_path(source_path):
		result["errors"].append(_issue("SKELETON_ACTION_SOURCE_PATH_MISMATCH", contract_path, "contract source_glb_path does not match imported GLB"))
	var source_joints := _source_skin_joints(contract_source)
	if source_joints.is_empty() and not contract_source.is_empty() and FileAccess.file_exists(ProjectSettings.globalize_path(contract_source)):
		result["errors"].append(_issue("SKELETON_ACTION_SOURCE_JOINTS_UNREADABLE", contract_source, "source GLB skin joints could not be read; alias validation is impossible"))
	var skeleton_root := str(contract.get("skeleton_root_bone", "")).strip_edges()
	if skeleton_root.is_empty():
		result["errors"].append(_issue("SKELETON_ACTION_ROOT_BONE_MISSING", contract_path, "skeleton_root_bone cannot be empty"))
	elif not source_joints.is_empty() and not source_joints.has(skeleton_root):
		result["errors"].append(_issue("SKELETON_ACTION_ROOT_BONE_NOT_A_JOINT", contract_path, "skeleton_root_bone %s is not a real source skin joint" % skeleton_root))
	var canonical_aliases: Dictionary = contract.get("canonical_bone_aliases", {}) if contract.get("canonical_bone_aliases", {}) is Dictionary else {}
	if canonical_aliases.is_empty():
		result["errors"].append(_issue("SKELETON_ACTION_ALIASES_MISSING", contract_path, "canonical_bone_aliases must declare the canonical alias mapping"))
	else:
		for alias_name in canonical_aliases:
			var alias_value = canonical_aliases[alias_name]
			if not alias_value is Dictionary:
				result["errors"].append(_issue("SKELETON_ACTION_ALIAS_INVALID", contract_path, "alias %s must be an object with target/kind/semantic" % alias_name))
				continue
			var target := str(alias_value.get("target", "")).strip_edges()
			if target.is_empty():
				result["errors"].append(_issue("SKELETON_ACTION_ALIAS_TARGET_MISSING", contract_path, "alias %s has no target" % alias_name))
			elif not source_joints.is_empty() and not source_joints.has(target):
				result["errors"].append(_issue("SKELETON_ACTION_ALIAS_TARGET_NOT_A_JOINT", contract_path, "alias %s targets %s which is not a real source skin joint" % [alias_name, target]))
			if str(alias_value.get("semantic", "")).strip_edges().is_empty():
				result["errors"].append(_issue("SKELETON_ACTION_ALIAS_SEMANTIC_MISSING", contract_path, "alias %s must document its semantic meaning" % alias_name))
	var mounts_value = contract.get("game_mount_points", {})
	var mounts: Array = mounts_value.get("mounts", []) if mounts_value is Dictionary and mounts_value.get("mounts", []) is Array else []
	if mounts.is_empty():
		result["errors"].append(_issue("SKELETON_ACTION_MOUNT_POINTS_MISSING", contract_path, "game_mount_points.mounts must declare the weapon mount IDs and their real bones"))
	for mount in mounts:
		if not mount is Dictionary:
			continue
		var mount_id := str(mount.get("mount_id", "")).strip_edges()
		var mount_bone := str(mount.get("bone", "")).strip_edges()
		if mount_id.is_empty() or mount_bone.is_empty():
			result["errors"].append(_issue("SKELETON_ACTION_MOUNT_INVALID", contract_path, "each mount needs mount_id and a real bone"))
		elif not source_joints.is_empty() and not source_joints.has(mount_bone):
			result["errors"].append(_issue("SKELETON_ACTION_MOUNT_BONE_NOT_A_JOINT", contract_path, "mount %s maps to %s which is not a real source skin joint" % [mount_id, mount_bone]))
		if str(mount.get("bone_attachment", "")).strip_edges() != "BoneAttachment3D":
			result["errors"].append(_issue("SKELETON_ACTION_MOUNT_ATTACHMENT_INVALID", contract_path, "mount %s must map through BoneAttachment3D" % mount_id))
	if not source_joints.is_empty() and source_joints.has("Hips") and bool(contract.get("no_hips_bone_present", false)):
		result["errors"].append(_issue("SKELETON_ACTION_HIPS_CLAIM_CONFLICT", contract_path, "contract claims no Hips joint but the source skin contains one"))
	if not str(contract.get("reference_image_path", "")).is_empty() and not FileAccess.file_exists(ProjectSettings.globalize_path(str(contract.get("reference_image_path", "")))):
		result["errors"].append(_issue("SKELETON_ACTION_REFERENCE_MISSING", contract_path, "reference image path does not exist"))
	var texture_semantics: Array = contract.get("texture_semantics", []) if contract.get("texture_semantics", []) is Array else []
	if texture_semantics.is_empty():
		result["errors"].append(_issue("SKELETON_ACTION_TEXTURE_SEMANTICS_MISSING", contract_path, "texture_semantics must declare the character map roles"))
	var acceptance_questions: Array = contract.get("acceptance_questions", []) if contract.get("acceptance_questions", []) is Array else []
	if acceptance_questions.is_empty() or str(contract.get("asset_processor", "")).strip_edges() != "res://scripts/tools/asset_processor_batch_runner.gd":
		result["errors"].append(_issue("SKELETON_ACTION_GATE_FIELDS_INVALID", contract_path, "acceptance questions and Asset Processor runner are required"))
	if str(contract.get("expected_output_dir", "")).strip_edges().is_empty():
		result["errors"].append(_issue("SKELETON_ACTION_OUTPUT_DIR_MISSING", contract_path, "expected_output_dir is required"))
	if not bool(contract.get("source_read_only", false)) or bool(contract.get("variants_allowed", true)) or bool(contract.get("model_generation_by_codex", true)):
		result["errors"].append(_issue("SKELETON_ACTION_SOURCE_POLICY_INVALID", contract_path, "source must remain read-only, no variants may start, and Codex must not generate the model"))
	if not result["errors"].is_empty():
		return result
	result["ok"] = true
	result["status"] = "valid"
	result["asset_id"] = asset_id
	result["processing_profile"] = profile_name
	result["material_policy"] = {}
	return result

static func _validate_character_humanoid_contract(contract_path: String, source_path: String, contract: Dictionary, result: Dictionary) -> Dictionary:
	var required_fields := [
		"task_id", "asset_id", "content_id", "source_dir", "source_glb_path", "reference_image_path",
		"hunyuan_option", "processing_profile", "source_face_budget", "lod_triangles", "dimensions_m",
		"target_dimensions_m", "height_m", "height_tolerance_m", "shoulder_width_m", "foot_ground_y",
		"skeleton_id", "actions", "action_aliases", "texture_semantics", "camera_profile", "acceptance_questions",
		"asset_processor", "expected_output_dir", "source_read_only", "variants_allowed", "model_generation_by_codex",
	]
	for field_name in required_fields:
		if not contract.has(field_name):
			result["errors"].append(_issue("CHARACTER_ASSET_REQUEST_REQUIRED_FIELD_MISSING", contract_path, "missing character contract field: %s" % field_name))
	var asset_id := str(contract.get("asset_id", "")).strip_edges()
	var profile_name := str(contract.get("processing_profile", "")).strip_edges().to_lower()
	var contract_source := _normalize_path(str(contract.get("source_glb_path", "")))
	if asset_id.is_empty():
		result["errors"].append(_issue("CHARACTER_ASSET_ID_MISSING", contract_path, "stable character asset_id cannot be empty"))
	if contract_source.is_empty():
		result["errors"].append(_issue("CHARACTER_SOURCE_PATH_MISSING", contract_path, "source_glb_path cannot be empty"))
	if not source_path.is_empty() and contract_source != _normalize_path(source_path):
		result["errors"].append(_issue("CHARACTER_SOURCE_PATH_MISMATCH", contract_path, "contract source_glb_path does not match imported GLB"))
	if not contract_source.is_empty() and not FileAccess.file_exists(ProjectSettings.globalize_path(contract_source)):
		result["errors"].append(_issue("CHARACTER_SOURCE_MISSING", contract_source, "character source_glb_path does not exist"))
	if str(contract.get("hunyuan_option", "")).strip_edges() != "5万":
		result["errors"].append(_issue("CHARACTER_HUNYUAN_OPTION_INVALID", contract_path, "ordinary character masters must use the Hunyuan 5万 option"))
	if int(contract.get("source_face_budget", 0)) != 50000:
		result["errors"].append(_issue("CHARACTER_SOURCE_FACE_BUDGET_INVALID", contract_path, "character source_face_budget must be exactly 50000 for the first pass"))
	if profile_name.is_empty() or not CONFIG_SCRIPT.has_exact_profile(profile_name):
		result["errors"].append(_issue("CHARACTER_PROFILE_MISSING", contract_path, "processing_profile must be an exact registered character profile"))
	elif profile_name != "character_humanoid":
		result["errors"].append(_issue("CHARACTER_PROFILE_INVALID", contract_path, "TASK_106 must use the character_humanoid profile"))
	var lod_values: Dictionary = contract.get("lod_triangles", {}) if contract.get("lod_triangles", {}) is Dictionary else {}
	var lod0 := int(lod_values.get("lod0", 0))
	var lod1 := int(lod_values.get("lod1", 0))
	var lod2 := int(lod_values.get("lod2", 0))
	if lod0 <= lod1 or lod1 <= lod2 or lod2 <= 0 or lod0 > int(CONFIG_SCRIPT.profile_for(profile_name).get("max_triangles", 0)):
		result["errors"].append(_issue("CHARACTER_LOD_POLICY_INVALID", contract_path, "character LOD must be ordered and stay within the registered profile budget"))
	if str(contract.get("lod_simplification_method", "")).strip_edges() != "rig_safe_character_preserve":
		result["errors"].append(_issue("CHARACTER_LOD_METHOD_INVALID", contract_path, "character LOD must use the rig-safe preservation gate until a decimator is approved"))
	var dimensions: Array = contract.get("dimensions_m", []) if contract.get("dimensions_m", []) is Array else []
	var target_dimensions: Array = contract.get("target_dimensions_m", []) if contract.get("target_dimensions_m", []) is Array else []
	if dimensions.size() != 3 or target_dimensions.size() != 3 or not _array_close(dimensions, target_dimensions):
		result["errors"].append(_issue("CHARACTER_DIMENSIONS_INVALID", contract_path, "dimensions_m and target_dimensions_m must be the same three positive axes"))
	else:
		for value in dimensions:
			if float(value) <= 0.0:
				result["errors"].append(_issue("CHARACTER_DIMENSIONS_INVALID", contract_path, "character dimensions must be positive"))
		if abs(float(dimensions[1]) - float(contract.get("height_m", 0.0))) > float(contract.get("height_tolerance_m", 0.0)):
			result["errors"].append(_issue("CHARACTER_HEIGHT_CONFLICT", contract_path, "height_m must agree with target_dimensions_m within height_tolerance_m"))
	if abs(float(contract.get("foot_ground_y", 1.0))) > 0.0001:
		result["errors"].append(_issue("CHARACTER_GROUND_POLICY_INVALID", contract_path, "foot_ground_y must be zero in the contract"))
	var required_actions := ["idle", "walk", "run", "attack", "skill", "hit", "down"]
	var actions: Array = contract.get("actions", []) if contract.get("actions", []) is Array else []
	var aliases: Dictionary = contract.get("action_aliases", {}) if contract.get("action_aliases", {}) is Dictionary else {}
	for action in required_actions:
		if not actions.has(action):
			result["errors"].append(_issue("CHARACTER_ACTION_MISSING", contract_path, "required action is missing: %s" % action))
		var alias_value = aliases.get(action, [])
		if not alias_value is Array or alias_value.is_empty():
			result["errors"].append(_issue("CHARACTER_ACTION_ALIAS_MISSING", contract_path, "action_aliases must declare at least one source alias: %s" % action))
	var reference_view := str(contract.get("reference_view", "")).strip_edges().to_lower()
	var reference_pose := str(contract.get("reference_pose", "")).strip_edges().to_lower()
	if reference_view != "front":
		result["errors"].append(_issue("CHARACTER_REFERENCE_VIEW_INVALID", contract_path, "character modeling reference must be a strict front view"))
	if reference_pose not in ["light_a_pose", "t_pose"]:
		result["errors"].append(_issue("CHARACTER_REFERENCE_POSE_INVALID", contract_path, "character modeling reference must use light A-Pose or explicitly accepted T-Pose"))
	if not bool(contract.get("three_quarter_only_forbidden", false)):
		result["errors"].append(_issue("CHARACTER_REFERENCE_PROJECTION_INVALID", contract_path, "three-quarter-only character references are forbidden"))
	var base_requirements: Dictionary = contract.get("base_reference_requirements", {}) if contract.get("base_reference_requirements", {}) is Dictionary else {}
	for requirement in ["hands_empty", "full_body_visible", "adult_proportions", "simple_background", "clothing_weapons_artifacts_separate_assets"]:
		if not bool(base_requirements.get(requirement, false)):
			result["errors"].append(_issue("CHARACTER_REFERENCE_REQUIREMENT_MISSING", contract_path, "reference requirement must be true: %s" % requirement))
	var texture_semantics: Array = contract.get("texture_semantics", []) if contract.get("texture_semantics", []) is Array else []
	if texture_semantics.is_empty():
		result["errors"].append(_issue("CHARACTER_TEXTURE_SEMANTICS_MISSING", contract_path, "texture_semantics must declare the character map roles"))
	for semantic_value in texture_semantics:
		if not semantic_value is Dictionary:
			result["errors"].append(_issue("CHARACTER_TEXTURE_SEMANTICS_INVALID", contract_path, "each texture semantic entry must be an object"))
			continue
		var semantic: Dictionary = semantic_value
		if str(semantic.get("role", "")).strip_edges().is_empty() or int(semantic.get("max_size", 0)) <= 0 or int(semantic.get("max_size", 0)) > 2048:
			result["errors"].append(_issue("CHARACTER_TEXTURE_SEMANTICS_INVALID", contract_path, "texture role and max_size must be explicit and within the 2K character budget"))
	if str(contract.get("mount_points_status", "cancelled_for_task_106")) != "cancelled_for_task_106":
		result["errors"].append(_issue("CHARACTER_MOUNT_POINTS_NOT_CANCELLED", contract_path, "mount points are cancelled for TASK_106 and must not be a current gate"))
	if not bool(contract.get("source_read_only", false)) or bool(contract.get("variants_allowed", true)) or bool(contract.get("model_generation_by_codex", true)):
		result["errors"].append(_issue("CHARACTER_SOURCE_POLICY_INVALID", contract_path, "source must remain read-only, no variants may start, and Codex must not generate the model"))
	if not result["errors"].is_empty():
		return result
	result["ok"] = true
	result["status"] = "valid"
	result["asset_id"] = asset_id
	result["processing_profile"] = profile_name
	result["material_policy"] = {}
	return result

static func _validate_equipment_cloth_contract(contract_path: String, source_path: String, contract: Dictionary, result: Dictionary) -> Dictionary:
	var required_fields := [
		"task_id", "asset_id", "content_id", "source_dir", "source_glb_path", "hunyuan_option",
		"processing_profile", "source_face_budget", "lod_triangles", "target_dimensions_m", "height_m",
		"height_tolerance_m", "shoulder_width_m", "outer_clearance_m", "skeleton_id", "actions",
		"action_aliases", "reference_view", "reference_pose", "rig_rest_pose", "action_model",
		"base_reference_requirements", "texture_semantics", "camera_profile", "acceptance_questions",
		"asset_processor", "expected_output_dir", "source_read_only", "variants_allowed", "model_generation_by_codex",
	]
	for field_name in required_fields:
		if not contract.has(field_name):
			result["errors"].append(_issue("EQUIPMENT_ASSET_REQUEST_REQUIRED_FIELD_MISSING", contract_path, "missing equipment contract field: %s" % field_name))
	var task_id := str(contract.get("task_id", "")).strip_edges()
	var asset_id := str(contract.get("asset_id", "")).strip_edges()
	var profile_name := str(contract.get("processing_profile", "")).strip_edges().to_lower()
	var contract_source := _normalize_path(str(contract.get("source_glb_path", "")))
	if task_id != "TASK_107":
		result["errors"].append(_issue("EQUIPMENT_TASK_INVALID", contract_path, "equipment cloth contract must belong to TASK_107"))
	if asset_id != "art.validation.chapter01.shared_armor_set_a":
		result["errors"].append(_issue("EQUIPMENT_ASSET_ID_INVALID", contract_path, "TASK_107 master must use the registered shared armor asset_id"))
	if contract_source.is_empty():
		result["errors"].append(_issue("EQUIPMENT_SOURCE_PATH_MISSING", contract_path, "source_glb_path cannot be empty"))
	if not source_path.is_empty() and contract_source != _normalize_path(source_path):
		result["errors"].append(_issue("EQUIPMENT_SOURCE_PATH_MISMATCH", contract_path, "contract source_glb_path does not match imported GLB"))
	if not contract_source.is_empty() and not FileAccess.file_exists(ProjectSettings.globalize_path(contract_source)):
		result["errors"].append(_issue("EQUIPMENT_SOURCE_MISSING", contract_source, "equipment source_glb_path does not exist"))
	if str(contract.get("hunyuan_option", "")).strip_edges() != "5万":
		result["errors"].append(_issue("EQUIPMENT_HUNYUAN_OPTION_INVALID", contract_path, "TASK_107 first-pass equipment must use the Hunyuan 5万 option"))
	if int(contract.get("source_face_budget", 0)) != 50000:
		result["errors"].append(_issue("EQUIPMENT_SOURCE_FACE_BUDGET_INVALID", contract_path, "equipment source_face_budget must be exactly 50000"))
	if profile_name != "character_cloth" or not CONFIG_SCRIPT.has_exact_profile(profile_name):
		result["errors"].append(_issue("EQUIPMENT_PROFILE_INVALID", contract_path, "TASK_107 master must use the registered character_cloth profile"))
	var lod_values: Dictionary = contract.get("lod_triangles", {}) if contract.get("lod_triangles", {}) is Dictionary else {}
	var lod0 := int(lod_values.get("lod0", 0))
	var lod1 := int(lod_values.get("lod1", 0))
	var lod2 := int(lod_values.get("lod2", 0))
	if lod0 <= lod1 or lod1 <= lod2 or lod2 <= 0 or lod0 > int(CONFIG_SCRIPT.profile_for(profile_name).get("max_triangles", 0)):
		result["errors"].append(_issue("EQUIPMENT_LOD_POLICY_INVALID", contract_path, "equipment LOD must be ordered and stay within the registered profile budget"))
	if str(contract.get("lod_simplification_method", "")).strip_edges() != "cloth_deformation_safe_preserve":
		result["errors"].append(_issue("EQUIPMENT_LOD_METHOD_INVALID", contract_path, "cloth master must use the deformation-safe preservation gate"))
	var dimensions: Array = contract.get("target_dimensions_m", []) if contract.get("target_dimensions_m", []) is Array else []
	if dimensions.size() != 3:
		result["errors"].append(_issue("EQUIPMENT_DIMENSIONS_INVALID", contract_path, "target_dimensions_m must contain width, height and depth"))
	else:
		for value in dimensions:
			if float(value) <= 0.0:
				result["errors"].append(_issue("EQUIPMENT_DIMENSIONS_INVALID", contract_path, "equipment dimensions must be positive"))
		if abs(float(dimensions[1]) - float(contract.get("height_m", 0.0))) > float(contract.get("height_tolerance_m", 0.0)):
			result["errors"].append(_issue("EQUIPMENT_HEIGHT_CONFLICT", contract_path, "height_m must agree with target_dimensions_m within height_tolerance_m"))
	var actions: Array = contract.get("actions", []) if contract.get("actions", []) is Array else []
	var aliases: Dictionary = contract.get("action_aliases", {}) if contract.get("action_aliases", {}) is Dictionary else {}
	for action in ["idle", "walk", "run", "attack", "skill", "hit", "down"]:
		if not actions.has(action):
			result["errors"].append(_issue("EQUIPMENT_ACTION_MISSING", contract_path, "required action is missing: %s" % action))
		var alias_value = aliases.get(action, [])
		if not alias_value is Array or alias_value.is_empty():
			result["errors"].append(_issue("EQUIPMENT_ACTION_ALIAS_MISSING", contract_path, "action_aliases must declare a source alias: %s" % action))
	if str(contract.get("reference_view", "")).strip_edges().to_lower() != "front" or str(contract.get("reference_pose", "")).strip_edges().to_lower() != "t_pose" or str(contract.get("rig_rest_pose", "")).strip_edges().to_lower() != "t_pose" or not bool(contract.get("action_model", false)):
		result["errors"].append(_issue("EQUIPMENT_TPOSE_GATE_INVALID", contract_path, "animated clothing must use front T-Pose reference and rig rest pose"))
	var base_requirements: Dictionary = contract.get("base_reference_requirements", {}) if contract.get("base_reference_requirements", {}) is Dictionary else {}
	for requirement in ["hands_empty", "full_body_visible", "adult_proportions", "t_pose", "front_view", "simple_background", "body_and_clothing_separate"]:
		if not bool(base_requirements.get(requirement, false)):
			result["errors"].append(_issue("EQUIPMENT_REFERENCE_REQUIREMENT_MISSING", contract_path, "reference requirement must be true: %s" % requirement))
	var texture_semantics: Array = contract.get("texture_semantics", []) if contract.get("texture_semantics", []) is Array else []
	if texture_semantics.is_empty():
		result["errors"].append(_issue("EQUIPMENT_TEXTURE_SEMANTICS_MISSING", contract_path, "texture_semantics must declare cloth/leather/metal map roles"))
	if str(contract.get("full_bounds_policy", "")).strip_edges().is_empty():
		result["errors"].append(_issue("EQUIPMENT_BOUNDS_POLICY_MISSING", contract_path, "full_bounds_policy must preserve width/depth and separate shoulder width"))
	if not bool(contract.get("source_read_only", false)) or bool(contract.get("variants_allowed", true)) or bool(contract.get("model_generation_by_codex", true)):
		result["errors"].append(_issue("EQUIPMENT_SOURCE_POLICY_INVALID", contract_path, "source must remain read-only, no variants may start, and Codex must not generate the model"))
	if not result["errors"].is_empty():
		return result
	result["ok"] = true
	result["status"] = "valid"
	result["asset_id"] = asset_id
	result["processing_profile"] = profile_name
	result["material_policy"] = {}
	return result

static func _validate_equipment_weapon_contract(contract_path: String, source_path: String, contract: Dictionary, result: Dictionary) -> Dictionary:
	## TASK_108 weapon masters are isolated hard-surface assets. They never
	## carry a body, skin or independent game collision; the final mount and
	## action-follow gate is owned by TASK_112.
	var required_fields := [
		"task_id", "asset_id", "content_id", "equipment_kind", "source_dir",
		"source_glb_path", "source_glb_filename", "source_status", "reference_image_path",
		"reference_image_status", "reference_role", "reference_view", "reference_pose",
		"reference_must_exclude", "hunyuan_option", "processing_profile", "action_model",
		"skinning_required", "target_skeleton_id", "attachment_mode", "mount_point_candidates", "mount_point_bone_aliases",
		"source_axis_order", "axis_conversion", "semantic_dimensions_m",
		"action_follow_targets", "embedded_character", "target_dimensions_m", "source_face_budget",
		"lod_triangles", "lod_simplification_method", "physics_collision_policy",
		"generate_physics_collision", "collision_profile", "texture_budget", "texture_semantics",
		"camera_profile", "acceptance_questions", "asset_processor", "expected_output_dir",
		"source_read_only", "variants_allowed", "model_generation_by_codex", "execution_gate",
	]
	for field_name in required_fields:
		if not contract.has(field_name):
			result["errors"].append(_issue("EQUIPMENT_WEAPON_REQUIRED_FIELD_MISSING", contract_path, "missing weapon contract field: %s" % field_name))
	var task_id := str(contract.get("task_id", "")).strip_edges()
	var asset_id := str(contract.get("asset_id", "")).strip_edges()
	var profile_name := str(contract.get("processing_profile", "")).strip_edges().to_lower()
	var contract_source := _normalize_path(str(contract.get("source_glb_path", "")))
	var source_filename := str(contract.get("source_glb_filename", "")).strip_edges()
	if task_id != "TASK_108":
		result["errors"].append(_issue("EQUIPMENT_WEAPON_TASK_INVALID", contract_path, "weapon contract must belong to TASK_108"))
	if not asset_id.begins_with("art.validation.chapter01.xuange.equipment."):
		result["errors"].append(_issue("EQUIPMENT_WEAPON_ASSET_ID_INVALID", contract_path, "TASK_108 weapon asset_id must use the registered xuange equipment prefix"))
	# contract_source is normalized to lowercase; compare case-insensitively so
	# canonical TASK_###_<content_slug> filenames (with uppercase TASK_ prefix)
	# validate against the on-disk source path.
	if contract_source.is_empty() or source_filename.is_empty() or source_filename.to_lower() != contract_source.get_file():
		result["errors"].append(_issue("EQUIPMENT_WEAPON_SOURCE_FILENAME_INVALID", contract_path, "source_glb_filename must match source_glb_path"))
	if not source_path.is_empty() and contract_source != _normalize_path(source_path):
		result["errors"].append(_issue("EQUIPMENT_WEAPON_SOURCE_PATH_MISMATCH", contract_path, "contract source_glb_path does not match imported GLB"))
	if not contract_source.is_empty() and not FileAccess.file_exists(ProjectSettings.globalize_path(contract_source)):
		result["errors"].append(_issue("EQUIPMENT_WEAPON_SOURCE_MISSING", contract_source, "weapon source_glb_path does not exist"))
	var reference_path := _normalize_path(str(contract.get("reference_image_path", "")))
	if reference_path.is_empty() or not FileAccess.file_exists(ProjectSettings.globalize_path(reference_path)):
		result["errors"].append(_issue("EQUIPMENT_WEAPON_REFERENCE_MISSING", reference_path, "isolated weapon reference_image_path does not exist"))
	if str(contract.get("reference_image_status", "")).strip_edges() != "generated_by_codex" or str(contract.get("reference_role", "")).strip_edges() != "isolated_equipment_object":
		result["errors"].append(_issue("EQUIPMENT_WEAPON_REFERENCE_ROLE_INVALID", contract_path, "weapon reference must be a generated isolated equipment object"))
	if str(contract.get("reference_view", "")).strip_edges().to_lower() != "front" or str(contract.get("reference_pose", "")).strip_edges().to_lower() != "object_neutral":
		result["errors"].append(_issue("EQUIPMENT_WEAPON_REFERENCE_VIEW_INVALID", contract_path, "weapon reference must use a front object-neutral view"))
	var excluded: Array = contract.get("reference_must_exclude", []) if contract.get("reference_must_exclude", []) is Array else []
	for forbidden in ["human_body", "head", "face", "hair", "skin", "hands", "feet", "full_character", "other_equipment"]:
		if not excluded.has(forbidden):
			result["errors"].append(_issue("EQUIPMENT_WEAPON_REFERENCE_EXCLUSION_MISSING", contract_path, "reference_must_exclude must include: %s" % forbidden))
	if str(contract.get("hunyuan_option", "")).strip_edges() != "5万":
		result["errors"].append(_issue("EQUIPMENT_WEAPON_HUNYUAN_OPTION_INVALID", contract_path, "TASK_108 first-pass weapons must use Hunyuan 5万"))
	if int(contract.get("source_face_budget", 0)) != 50000:
		result["errors"].append(_issue("EQUIPMENT_WEAPON_SOURCE_FACE_BUDGET_INVALID", contract_path, "source_face_budget must be exactly 50000"))
	if profile_name != "equipment_hard_surface" or not CONFIG_SCRIPT.has_exact_profile(profile_name):
		result["errors"].append(_issue("EQUIPMENT_WEAPON_PROFILE_INVALID", contract_path, "weapon contract must use the registered equipment_hard_surface profile"))
	var lod_values: Dictionary = contract.get("lod_triangles", {}) if contract.get("lod_triangles", {}) is Dictionary else {}
	var lod0 := int(lod_values.get("lod0", 0))
	var lod1 := int(lod_values.get("lod1", 0))
	var lod2 := int(lod_values.get("lod2", 0))
	var profile_max := int(CONFIG_SCRIPT.profile_for(profile_name).get("max_triangles", 0)) if CONFIG_SCRIPT.has_exact_profile(profile_name) else 0
	if lod0 <= lod1 or lod1 <= lod2 or lod2 <= 0 or lod0 > profile_max:
		result["errors"].append(_issue("EQUIPMENT_WEAPON_LOD_POLICY_INVALID", contract_path, "weapon LOD must be ordered and stay within the equipment profile budget"))
	if str(contract.get("lod_simplification_method", "")).strip_edges() != "topology_preserving_qem":
		result["errors"].append(_issue("EQUIPMENT_WEAPON_LOD_METHOD_INVALID", contract_path, "hard-surface weapon LOD must use topology_preserving_qem"))
	var dimensions: Array = contract.get("target_dimensions_m", []) if contract.get("target_dimensions_m", []) is Array else []
	var semantic_dimensions: Array = contract.get("semantic_dimensions_m", []) if contract.get("semantic_dimensions_m", []) is Array else []
	if dimensions.size() != 3:
		result["errors"].append(_issue("EQUIPMENT_WEAPON_DIMENSIONS_INVALID", contract_path, "target_dimensions_m must contain width, height and depth"))
	else:
		for value in dimensions:
			if float(value) <= 0.0:
				result["errors"].append(_issue("EQUIPMENT_WEAPON_DIMENSIONS_INVALID", contract_path, "weapon dimensions must be positive"))
	if semantic_dimensions.size() != 3 or str(contract.get("source_axis_order", "")).strip_edges() != "x_width,y_depth,z_height_before_node_rotation" or str(contract.get("axis_conversion", "")).strip_edges() != "source_z_up_to_godot_y_up_node_rotation":
		result["errors"].append(_issue("EQUIPMENT_WEAPON_AXIS_POLICY_INVALID", contract_path, "weapon source axis order and semantic dimensions must explicitly declare the Z-up to Godot Y-up conversion"))
	else:
		for value in semantic_dimensions:
			if float(value) <= 0.0:
				result["errors"].append(_issue("EQUIPMENT_WEAPON_SEMANTIC_DIMENSIONS_INVALID", contract_path, "semantic weapon dimensions must be positive"))
	if bool(contract.get("action_model", true)) or bool(contract.get("skinning_required", true)) or bool(contract.get("embedded_character", true)):
		result["errors"].append(_issue("EQUIPMENT_WEAPON_EXPORT_POLICY_INVALID", contract_path, "weapon must be isolated, action_model=false and skinning_required=false"))
	if str(contract.get("target_skeleton_id", "")).strip_edges() != "rig.humanoid.chapter01.v1" or str(contract.get("attachment_mode", "")).strip_edges() != "bone_mount_point":
		result["errors"].append(_issue("EQUIPMENT_WEAPON_MOUNT_POLICY_INVALID", contract_path, "weapon must target rig.humanoid.chapter01.v1 through bone_mount_point"))
	var mount_points: Array = contract.get("mount_point_candidates", []) if contract.get("mount_point_candidates", []) is Array else []
	if mount_points.is_empty() or not mount_points.has("LeftHand"):
		result["errors"].append(_issue("EQUIPMENT_WEAPON_MOUNT_POINTS_INVALID", contract_path, "shield weapon must include LeftHand and may include Back/Waist fallback mounts"))
	var mount_aliases: Dictionary = contract.get("mount_point_bone_aliases", {}) if contract.get("mount_point_bone_aliases", {}) is Dictionary else {}
	if str(mount_aliases.get("LeftHand", "")).strip_edges().is_empty() or str(mount_aliases.get("Back", "")).strip_edges().is_empty() or str(mount_aliases.get("Waist", "")).strip_edges().is_empty():
		result["errors"].append(_issue("EQUIPMENT_WEAPON_MOUNT_ALIASES_INVALID", contract_path, "shield mount aliases must map LeftHand, Back and Waist to registered skeleton bones"))
	var action_targets: Array = contract.get("action_follow_targets", []) if contract.get("action_follow_targets", []) is Array else []
	for action_name in ["attack", "skill", "defend", "hit"]:
		if not action_targets.has(action_name):
			result["errors"].append(_issue("EQUIPMENT_WEAPON_ACTION_TARGETS_INVALID", contract_path, "action_follow_targets must include: %s" % action_name))
	if str(contract.get("physics_collision_policy", "")).strip_edges() != "wearable_bounds_only_no_independent_game_collision" or bool(contract.get("generate_physics_collision", true)) or str(contract.get("collision_profile", "")).strip_edges() != "wearable_bounds_only":
		result["errors"].append(_issue("EQUIPMENT_WEAPON_COLLISION_POLICY_INVALID", contract_path, "weapon must not generate independent game collision"))
	var texture_budget: Dictionary = contract.get("texture_budget", {}) if contract.get("texture_budget", {}) is Dictionary else {}
	if int(texture_budget.get("max_size", 0)) <= 0 or int(texture_budget.get("max_size", 0)) > 2048:
		result["errors"].append(_issue("EQUIPMENT_WEAPON_TEXTURE_BUDGET_INVALID", contract_path, "weapon texture budget must be explicit and no larger than 2K"))
	var texture_semantics: Array = contract.get("texture_semantics", []) if contract.get("texture_semantics", []) is Array else []
	if texture_semantics.is_empty():
		result["errors"].append(_issue("EQUIPMENT_WEAPON_TEXTURE_SEMANTICS_MISSING", contract_path, "weapon texture_semantics must be explicit"))
	var acceptance_questions: Array = contract.get("acceptance_questions", []) if contract.get("acceptance_questions", []) is Array else []
	if acceptance_questions.is_empty() or str(contract.get("asset_processor", "")).strip_edges() != "res://scripts/tools/asset_processor_batch_runner.gd":
		result["errors"].append(_issue("EQUIPMENT_WEAPON_GATE_FIELDS_INVALID", contract_path, "weapon acceptance questions and Asset Processor runner are required"))
	if not bool(contract.get("source_read_only", false)) or bool(contract.get("variants_allowed", true)) or bool(contract.get("model_generation_by_codex", true)):
		result["errors"].append(_issue("EQUIPMENT_WEAPON_SOURCE_POLICY_INVALID", contract_path, "source must remain read-only, no variants may start, and Codex must not generate the model"))
	if not result["errors"].is_empty():
		return result
	result["ok"] = true
	result["status"] = "valid"
	result["asset_id"] = asset_id
	result["processing_profile"] = profile_name
	result["material_policy"] = {}
	return result

static func _validate_equipment_component_contract(contract_path: String, source_path: String, contract: Dictionary, result: Dictionary) -> Dictionary:
	## TASK_107 component contracts deliberately describe one isolated wearable
	## mesh. They are separate from the legacy merged-cloth contract above so a
	## complete outfit can never be accepted as an independent equipment asset.
	var required_fields := [
		"task_id", "asset_id", "component_id", "component_kind", "content_id", "source_dir",
		"source_glb_path", "source_glb_filename", "source_status", "reference_image_path",
		"reference_image_status", "reference_role", "reference_view", "reference_pose",
		"reference_must_exclude", "hunyuan_option", "processing_profile", "action_model",
		"skinning_required", "target_skeleton_id", "target_body_id", "export_body_mesh",
		"wearable_mesh_only", "attachment_mode", "physics_collision_policy",
		"generate_physics_collision", "collision_profile", "target_dimensions_m",
		"source_face_budget", "lod_triangles", "lod_simplification_method", "texture_budget",
		"texture_semantics", "camera_profile", "acceptance_questions", "asset_processor",
		"expected_output_dir", "source_read_only", "variants_allowed", "model_generation_by_codex",
		"execution_gate",
	]
	for field_name in required_fields:
		if not contract.has(field_name):
			result["errors"].append(_issue("EQUIPMENT_COMPONENT_REQUIRED_FIELD_MISSING", contract_path, "missing component contract field: %s" % field_name))
	var task_id := str(contract.get("task_id", "")).strip_edges()
	var asset_id := str(contract.get("asset_id", "")).strip_edges()
	var component_id := str(contract.get("component_id", "")).strip_edges()
	var component_kind := str(contract.get("component_kind", "")).strip_edges().to_lower()
	var profile_name := str(contract.get("processing_profile", "")).strip_edges().to_lower()
	var contract_source := _normalize_path(str(contract.get("source_glb_path", "")))
	var source_filename := str(contract.get("source_glb_filename", "")).strip_edges()
	if task_id != "TASK_107":
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_TASK_INVALID", contract_path, "component contract must belong to TASK_107"))
	if not asset_id.begins_with("art.validation.chapter01.shared_armor_set_a."):
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_ASSET_ID_INVALID", contract_path, "component asset_id must use the registered shared armor prefix"))
	if component_id.is_empty() or not asset_id.ends_with("." + component_id):
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_ID_INVALID", contract_path, "component_id must be the final stable-id segment"))
	if component_kind not in ["deformable_cloth", "rigid_attachment"]:
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_KIND_INVALID", contract_path, "component_kind must be deformable_cloth or rigid_attachment"))
	if contract_source.is_empty():
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_SOURCE_PATH_MISSING", contract_path, "source_glb_path cannot be empty"))
	if source_filename.is_empty() or source_filename.to_lower() != contract_source.get_file():
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_SOURCE_FILENAME_INVALID", contract_path, "source_glb_filename must match source_glb_path"))
	if not source_path.is_empty() and contract_source != _normalize_path(source_path):
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_SOURCE_PATH_MISMATCH", contract_path, "contract source_glb_path does not match imported GLB"))
	if not contract_source.is_empty() and not FileAccess.file_exists(ProjectSettings.globalize_path(contract_source)):
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_SOURCE_MISSING", contract_source, "component source_glb_path does not exist"))
	var reference_path := _normalize_path(str(contract.get("reference_image_path", "")))
	if reference_path.is_empty() or not FileAccess.file_exists(ProjectSettings.globalize_path(reference_path)):
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_REFERENCE_MISSING", reference_path, "isolated component reference_image_path does not exist"))
	if str(contract.get("reference_image_status", "")).strip_edges() != "generated_by_codex" or str(contract.get("reference_role", "")).strip_edges() != "isolated_equipment_object":
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_REFERENCE_ROLE_INVALID", contract_path, "component reference must be a generated isolated equipment object"))
	if str(contract.get("reference_view", "")).strip_edges().to_lower() != "front" or str(contract.get("reference_pose", "")).strip_edges().to_lower() != "object_neutral":
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_REFERENCE_VIEW_INVALID", contract_path, "component reference must be a front object-neutral view"))
	var excluded: Array = contract.get("reference_must_exclude", []) if contract.get("reference_must_exclude", []) is Array else []
	for forbidden in ["human_body", "head", "face", "hair", "skin", "hands", "feet", "full_character", "other_equipment"]:
		if not excluded.has(forbidden):
			result["errors"].append(_issue("EQUIPMENT_COMPONENT_REFERENCE_EXCLUSION_MISSING", contract_path, "reference_must_exclude must include: %s" % forbidden))
	if str(contract.get("hunyuan_option", "")).strip_edges() != "5万":
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_HUNYUAN_OPTION_INVALID", contract_path, "TASK_107 first-pass components must use Hunyuan 5万"))
	if int(contract.get("source_face_budget", 0)) != 50000:
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_SOURCE_FACE_BUDGET_INVALID", contract_path, "source_face_budget must be exactly 50000"))
	if profile_name.is_empty() or not CONFIG_SCRIPT.has_exact_profile(profile_name):
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_PROFILE_MISSING", contract_path, "processing_profile must be an exact registered profile"))
	var expected_profile := "character_cloth" if component_kind == "deformable_cloth" else "equipment_hard_surface"
	if profile_name != expected_profile:
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_PROFILE_INVALID", contract_path, "component_kind and processing_profile do not match"))
	var lod_values: Dictionary = contract.get("lod_triangles", {}) if contract.get("lod_triangles", {}) is Dictionary else {}
	var lod0 := int(lod_values.get("lod0", 0))
	var lod1 := int(lod_values.get("lod1", 0))
	var lod2 := int(lod_values.get("lod2", 0))
	var profile_max := int(CONFIG_SCRIPT.profile_for(profile_name).get("max_triangles", 0)) if CONFIG_SCRIPT.has_exact_profile(profile_name) else 0
	if lod0 <= lod1 or lod1 <= lod2 or lod2 <= 0 or lod0 > profile_max:
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_LOD_POLICY_INVALID", contract_path, "component LOD must be ordered and stay within the registered profile budget"))
	var expected_method := "cloth_deformation_safe_preserve" if component_kind == "deformable_cloth" else "topology_preserving_qem"
	if str(contract.get("lod_simplification_method", "")).strip_edges() != expected_method:
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_LOD_METHOD_INVALID", contract_path, "component LOD method does not match its deformation/rigidity policy"))
	var dimensions: Array = contract.get("target_dimensions_m", []) if contract.get("target_dimensions_m", []) is Array else []
	if dimensions.size() != 3:
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_DIMENSIONS_INVALID", contract_path, "target_dimensions_m must contain width, height and depth"))
	else:
		for value in dimensions:
			if float(value) <= 0.0:
				result["errors"].append(_issue("EQUIPMENT_COMPONENT_DIMENSIONS_INVALID", contract_path, "component dimensions must be positive"))
	var action_model := bool(contract.get("action_model", true))
	var skinning_required := bool(contract.get("skinning_required", false))
	if action_model or bool(contract.get("export_body_mesh", true)) or not bool(contract.get("wearable_mesh_only", false)):
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_EXPORT_POLICY_INVALID", contract_path, "equipment must be action_model=false, export_body_mesh=false and wearable_mesh_only=true"))
	if component_kind == "deformable_cloth":
		if not skinning_required or str(contract.get("attachment_mode", "")) != "deformable_body_fit":
			result["errors"].append(_issue("EQUIPMENT_COMPONENT_CLOTH_BINDING_INVALID", contract_path, "deformable clothing must require skinning and deformable_body_fit"))
		if str(contract.get("target_skeleton_id", "")) != "rig.humanoid.chapter01.v1" or str(contract.get("target_body_id", "")) != "art.validation.chapter01.human_body_base":
			result["errors"].append(_issue("EQUIPMENT_COMPONENT_CLOTH_TARGET_INVALID", contract_path, "deformable clothing must target the registered TASK_106 body and skeleton"))
	else:
		if skinning_required or str(contract.get("attachment_mode", "")) != "bone_mount_point" or str(contract.get("attachment_point", "")).strip_edges().is_empty():
			result["errors"].append(_issue("EQUIPMENT_COMPONENT_RIGID_MOUNT_INVALID", contract_path, "rigid equipment must be unskinned and declare a bone mount point"))
	if str(contract.get("physics_collision_policy", "")) != "wearable_bounds_only_no_independent_game_collision" or bool(contract.get("generate_physics_collision", true)) or str(contract.get("collision_profile", "")) != "wearable_bounds_only":
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_COLLISION_POLICY_INVALID", contract_path, "equipment must not generate independent game collision; only wearable bounds are allowed"))
	var texture_budget: Dictionary = contract.get("texture_budget", {}) if contract.get("texture_budget", {}) is Dictionary else {}
	if int(texture_budget.get("max_size", 0)) <= 0 or int(texture_budget.get("max_size", 0)) > 2048:
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_TEXTURE_BUDGET_INVALID", contract_path, "component texture budget must be explicit and no larger than 2K"))
	var texture_semantics: Array = contract.get("texture_semantics", []) if contract.get("texture_semantics", []) is Array else []
	if texture_semantics.is_empty():
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_TEXTURE_SEMANTICS_MISSING", contract_path, "component texture_semantics must be explicit"))
	var acceptance_questions: Array = contract.get("acceptance_questions", []) if contract.get("acceptance_questions", []) is Array else []
	if acceptance_questions.is_empty() or str(contract.get("asset_processor", "")).strip_edges() != "res://scripts/tools/asset_processor_batch_runner.gd":
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_GATE_FIELDS_INVALID", contract_path, "component acceptance questions and Asset Processor runner are required"))
	if not bool(contract.get("source_read_only", false)) or bool(contract.get("variants_allowed", true)) or bool(contract.get("model_generation_by_codex", true)):
		result["errors"].append(_issue("EQUIPMENT_COMPONENT_SOURCE_POLICY_INVALID", contract_path, "source must remain read-only, no variants may start, and Codex must not generate the model"))
	if not result["errors"].is_empty():
		return result
	result["ok"] = true
	result["status"] = "valid"
	result["asset_id"] = asset_id
	result["processing_profile"] = profile_name
	result["material_policy"] = {}
	return result

static func _find_plan_item(plan: Dictionary, item_id: String) -> Dictionary:
	var items: Array = plan.get("items", []) if plan.get("items", []) is Array else []
	for value in items:
		if value is Dictionary and str(value.get("item_id", "")) == item_id:
			return value
	return {}

static func _read_json(path: String) -> Dictionary:
	var global_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(global_path):
		return {}
	var file := FileAccess.open(global_path, FileAccess.READ)
	if file == null:
		return {}
	var value = JSON.parse_string(file.get_as_text())
	file.close()
	return value if value is Dictionary else {}

static func _source_skin_joints(source_glb_path: String) -> Array[String]:
	## Read the GLB JSON chunk and return the real joint names of every skin.
	## Empty result means either the file is unreadable or it has no skin; the
	## caller must treat an empty list as a failed alias verification, never as
	## a pass.
	var global_path := ProjectSettings.globalize_path(source_glb_path)
	if not FileAccess.file_exists(global_path):
		return []
	var file := FileAccess.open(global_path, FileAccess.READ)
	if file == null:
		return []
	var raw := file.get_buffer(file.get_length())
	file.close()
	if raw.size() < 20:
		return []
	var offset := 12
	var document: Dictionary = {}
	while offset + 8 <= raw.size():
		var chunk_length := int(raw.decode_u32(offset))
		var chunk_type := int(raw.decode_u32(offset + 4))
		if chunk_type == 0x4E4F534A:
			var parsed = JSON.parse_string(raw.slice(offset + 8, offset + 8 + chunk_length).get_string_from_utf8())
			if parsed is Dictionary:
				document = parsed
			break
		offset += 8 + chunk_length
	var joints: Array[String] = []
	var nodes: Array = document.get("nodes", [])
	var skins: Array = document.get("skins", [])
	for skin in skins:
		if not skin is Dictionary:
			continue
		for joint_index_value in skin.get("joints", []):
			var joint_index := int(joint_index_value)
			if joint_index >= 0 and joint_index < nodes.size() and nodes[joint_index] is Dictionary:
				joints.append(str(nodes[joint_index].get("name", "")))
	return joints

static func _validate_environment_contract(contract_path: String, source_path: String, contract: Dictionary, result: Dictionary) -> Dictionary:
	## TASK_ENV environment assets (terrain/vegetation/structure/prop) follow the
	## ASSET_DIRECTORY_STANDARD layout: source GLB in Assets_RAW/Source_GLB/env/,
	## processor output in Assets_Game/env/<asset_id>/. The legacy TASK_094
	## generation plan is not consulted for these assets.
	var required_fields := [
		"task_id", "asset_id", "display_name", "semantic_category", "material_class",
		"non_metal", "metallic_policy", "roughness_range", "specular_range",
		"processing_profile", "source_glb_path", "source_glb_filename",
		"reference_image_path", "source_dimensions_m", "target_dimensions_m",
		"collision_profile", "lod_triangles", "lod_simplification_method",
		"texture_budget", "texture_semantics", "acceptance_camera_profile",
		"acceptance_questions", "asset_processor", "expected_output_dir",
		"source_read_only", "variants_allowed", "model_generation_by_codex",
	]
	for field_name in required_fields:
		if not contract.has(field_name):
			result["errors"].append(_issue("ENVIRONMENT_REQUIRED_FIELD_MISSING", contract_path, "missing environment contract field: %s" % field_name))
	var task_id := str(contract.get("task_id", "")).strip_edges()
	var asset_id := str(contract.get("asset_id", "")).strip_edges()
	var profile_name := str(contract.get("processing_profile", "")).strip_edges().to_lower()
	var contract_source := _normalize_path(str(contract.get("source_glb_path", "")))
	var source_filename := str(contract.get("source_glb_filename", "")).strip_edges()
	if not task_id.begins_with("TASK_ENV"):
		result["errors"].append(_issue("ENVIRONMENT_TASK_INVALID", contract_path, "environment contract task_id must begin with TASK_ENV"))
	if asset_id.is_empty() or asset_id.contains("/") or asset_id.contains("\\"):
		result["errors"].append(_issue("ENVIRONMENT_ASSET_ID_INVALID", contract_path, "environment asset_id must be a single-segment stable id"))
	if not contract_source.contains("/source_glb/env/") or contract_source.get_file() == "":
		result["errors"].append(_issue("ENVIRONMENT_SOURCE_DIR_INVALID", contract_path, "environment source GLB must live under Assets_RAW/Source_GLB/env/"))
	if source_filename.is_empty() or source_filename.to_lower() != contract_source.get_file():
		result["errors"].append(_issue("ENVIRONMENT_SOURCE_FILENAME_INVALID", contract_path, "source_glb_filename must match source_glb_path"))
	if not source_path.is_empty() and contract_source != _normalize_path(source_path):
		result["errors"].append(_issue("ENVIRONMENT_SOURCE_PATH_MISMATCH", contract_path, "contract source_glb_path does not match imported GLB"))
	if not contract_source.is_empty() and not FileAccess.file_exists(ProjectSettings.globalize_path(contract_source)):
		result["errors"].append(_issue("ENVIRONMENT_SOURCE_MISSING", contract_source, "environment source_glb_path does not exist"))
	var reference_path := _normalize_path(str(contract.get("reference_image_path", "")))
	if not reference_path.is_empty() and not FileAccess.file_exists(ProjectSettings.globalize_path(reference_path)):
		result["errors"].append(_issue("ENVIRONMENT_REFERENCE_MISSING", reference_path, "environment reference_image_path does not exist"))
	if not CONFIG_SCRIPT.has_exact_profile(profile_name) or profile_name not in ["terrain_cliff", "building", "tree", "prop"]:
		result["errors"].append(_issue("ENVIRONMENT_PROFILE_INVALID", contract_path, "environment contract must use a registered terrain_cliff/building/tree/prop profile"))
	var lod_values: Dictionary = contract.get("lod_triangles", {}) if contract.get("lod_triangles", {}) is Dictionary else {}
	var lod0 := int(lod_values.get("lod0", 0))
	var lod1 := int(lod_values.get("lod1", 0))
	var lod2 := int(lod_values.get("lod2", 0))
	var profile_max := int(CONFIG_SCRIPT.profile_for(profile_name).get("max_triangles", 0)) if CONFIG_SCRIPT.has_exact_profile(profile_name) else 0
	if lod0 <= lod1 or lod1 <= lod2 or lod2 <= 0 or lod0 > profile_max:
		result["errors"].append(_issue("ENVIRONMENT_LOD_POLICY_INVALID", contract_path, "environment LOD must be ordered and stay within the registered profile budget"))
	var expected_output := _normalize_path(str(contract.get("expected_output_dir", "")))
	if not expected_output.begins_with("res://assets_game/env/") or expected_output == "res://assets_game/env/":
		result["errors"].append(_issue("ENVIRONMENT_OUTPUT_DIR_INVALID", contract_path, "expected_output_dir must be Assets_Game/env/<asset_id>/"))
	if not bool(contract.get("source_read_only", false)) or bool(contract.get("variants_allowed", true)) or bool(contract.get("model_generation_by_codex", true)):
		result["errors"].append(_issue("ENVIRONMENT_SOURCE_POLICY_INVALID", contract_path, "environment source must remain read-only, no variants, no Codex model generation"))
	var acceptance_questions: Array = contract.get("acceptance_questions", []) if contract.get("acceptance_questions", []) is Array else []
	if acceptance_questions.is_empty() or str(contract.get("asset_processor", "")).strip_edges() != "res://scripts/tools/asset_processor_batch_runner.gd":
		result["errors"].append(_issue("ENVIRONMENT_GATE_FIELDS_INVALID", contract_path, "environment acceptance questions and Asset Processor runner are required"))
	if not result["errors"].is_empty():
		return result
	result["ok"] = true
	result["status"] = "valid"
	result["asset_id"] = asset_id
	result["processing_profile"] = profile_name
	result["material_policy"] = {
		"material_class": str(contract.get("material_class", "natural_stone")),
		"non_metal": true,
		"metallic_policy": "forced_zero",
		"roughness_range": contract.get("roughness_range", [0.65, 0.9]),
		"specular_range": contract.get("specular_range", [0.25, 0.5]),
	}
	return result

static func _normalize_path(path: String) -> String:
	return path.replace("\\", "/").strip_edges().trim_suffix("/").to_lower()

static func _array_close(left: Array, right: Array, epsilon: float = 0.0001) -> bool:
	if left.size() != right.size():
		return false
	for index in left.size():
		if abs(float(left[index]) - float(right[index])) > epsilon:
			return false
	return true

static func _issue(code: String, path: String, message: String) -> Dictionary:
	return {"code": code, "path": path, "message": message, "severity": "error"}
