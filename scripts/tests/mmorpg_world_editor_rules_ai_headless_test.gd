extends SceneTree

const SCHEMA_SCRIPT := preload("res://addons/mmorpg_world_editor/rules/world_design_schema.gd")
const EXECUTOR_SCRIPT := preload("res://addons/mmorpg_world_editor/rules/world_rule_executor.gd")

func _init() -> void:
	var executor = EXECUTOR_SCRIPT.new()
	var rule_set := {
		"rule_set_id": "test.village",
		"version": 1,
		"seed": 424242,
		"terrain": {"generator": "rolling_village", "parameters": {"amplitude_m": 2.0}},
		"operations": [
			{"op": "emit_prefab", "id_prefix": "house", "count": 2, "position": [-4.0, 0.0, 0.0], "step": [8.0, 0.0, 0.0], "template": {"kind": "prefab", "prefab_id": "village.house.small"}},
			{"op": "grid", "id_prefix": "tree.grid", "rows": 2, "columns": 2, "origin": [-8.0, 0.0, 8.0], "spacing": [4.0, 0.0, 4.0], "template": {"kind": "asset", "asset_id": "tree.bamboo", "asset_path": "res://Assets/Trees/Bamboo.glb"}},
			{"op": "scatter", "id_prefix": "rock", "count": 5, "bounds": [-20.0, -20.0, 20.0, 20.0], "min_distance_m": 3.0, "template": {"kind": "asset", "asset_id": "rock.stone"}},
			{"op": "emit_gameplay", "id_prefix": "spawn", "count": 1, "position": [0.0, 0.0, 0.0], "template": {"kind": "npc_spawn", "chunk_key": "Chunk_0_0", "properties": {"spawn_table_id": "village.resident"}}}
		]
	}
	var context := {"available_prefab_ids": ["village.house.small"], "available_asset_ids": ["tree.bamboo", "rock.stone"]}
	var first: Dictionary = executor.preview(rule_set, context)
	var second: Dictionary = executor.preview(rule_set, context)
	_assert_true(bool(first.get("ok", false)), "external rule set should preview")
	_assert_true(first["status"] == "preview" and not bool(first["committed"]), "rule output should remain preview")
	_assert_true(JSON.stringify(first) == JSON.stringify(second), "same seed should produce deterministic output")
	_assert_true(first["objects"].size() == 11, "prefab, grid and scatter operations should emit expected objects")
	_assert_true(first["gameplay"].size() == 1, "gameplay operation should emit one record")
	var missing_reference: Dictionary = executor.preview(rule_set, {"available_prefab_ids": [], "available_asset_ids": []})
	_assert_true(not bool(missing_reference.get("ok", true)), "missing references should reject execution")
	_assert_true(_has_code(missing_reference.get("errors", []), "RULE_PREFAB_REFERENCE_MISSING"), "missing prefab should have stable code")
	var schema = SCHEMA_SCRIPT.new()
	var executable: Dictionary = schema.validate_rule_set({"rule_set_id": "unsafe", "operations": [], "script": "res://evil.gd"})
	_assert_true(not bool(executable.get("ok", true)), "executable fields should be rejected")
	_assert_true(_has_code(executable.get("errors", []), "WORLD_DESIGN_EXECUTABLE_FIELD"), "executable field should have stable code")

	var ai_design := {
		"design_id": "ai.sanhe_market.001",
		"map_id": "map.chapter01.sanhe_market",
		"seed": 13579,
		"terrain": {"generator": "rolling_village", "parameters": {"amplitude_m": 2.5}},
		"zones": [{"zone_id": "core", "tags": ["village", "safe"]}],
		"prefab_placements": [{"prefab_id": "village.house.small", "position": [2.0, 0.0, 3.0], "chunk_key": "Chunk_0_0"}],
		"asset_placements": [{"asset_id": "tree.bamboo", "asset_path": "res://Assets/Trees/Bamboo.glb", "position": [8.0, 0.0, 3.0], "chunk_key": "Chunk_0_0"}],
		"gameplay": [{"gameplay_id": "ai.spawn.001", "kind": "monster_spawn_area", "chunk_key": "Chunk_0_0", "shape": "circle", "position": [10.0, 0.0, 10.0], "radius": 6.0, "properties": {"spawn_table_id": "forest.beast"}}],
		"constraints": {"max_draw_calls": 200}
	}
	var ai_preview: Dictionary = executor.preview_ai_design(ai_design, context)
	_assert_true(bool(ai_preview.get("ok", false)), "AI design should preview")
	_assert_true(ai_preview["objects"].size() == 2 and ai_preview["gameplay"].size() == 1, "AI design should emit prefab, asset and gameplay")
	var not_confirmed: Dictionary = executor.commit_preview(ai_preview, false)
	_assert_true(not bool(not_confirmed.get("committed", false)), "unconfirmed AI plan must not commit")
	var confirmed: Dictionary = executor.commit_preview(ai_preview, true)
	_assert_true(bool(confirmed.get("committed", false)) and not bool(confirmed.get("formal_map_write", true)), "confirmed plan should return a handoff without writing formal map")
	print("MMORPG_WORLD_EDITOR_RULES_AI_TEST_PASS objects=%d gameplay=%d" % [first["objects"].size(), ai_preview["gameplay"].size()])
	quit()

func _assert_true(value: bool, message: String) -> void:
	if not value:
		push_error("ASSERT FAILED: " + message)
		quit(1)

func _has_code(issues: Array, code: String) -> bool:
	for issue in issues:
		if issue is Dictionary and str(issue.get("code", "")) == code:
			return true
	return false
