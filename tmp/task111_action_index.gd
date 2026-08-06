extends SceneTree
## TASK_111: build action_index.json per asset from the source GLB animation
## names. Canonical mapping follows the TASK_107/TASK_110 precedent
## (skill->cast_Slot, down->death_Slot); unrecognized animations are listed as
## pending_review and never guessed.

const ASSETS := [
	["zhenyue", "art.validation.chapter01.action.zhenyue_a", ["idle", "walk", "run", "attack", "skill", "hit", "down", "defend", "charge"]],
	["pojun", "art.validation.chapter01.action.pojun_a", ["idle", "walk", "run", "attack", "skill", "hit", "down", "charge"]],
	["wulei", "art.validation.chapter01.action.wulei_a", ["idle", "walk", "run", "attack", "skill", "hit", "down", "cast"]],
	["xuanzhao", "art.validation.chapter01.action.xuanzhao_a", ["idle", "walk", "run", "attack", "skill", "hit", "down", "cast"]],
	["ciyou", "art.validation.chapter01.action.ciyou_a", ["idle", "walk", "run", "attack", "skill", "hit", "down", "heal", "cast"]],
	["zhenjie", "art.validation.chapter01.action.zhenjie_a", ["idle", "walk", "run", "attack", "skill", "hit", "down", "defend"]],
]

## canonical action -> preferred GLB animation (registered aliases)
const CANONICAL_ALIASES := {
	"idle": ["idle_Slot"],
	"walk": ["walk_Slot"],
	"run": ["run_Slot"],
	"attack": ["attack_Slot"],
	"skill": ["cast_Slot"],
	"hit": ["hit_Slot"],
	"down": ["death_Slot"],
	"defend": ["defend_Slot"],
	"cast": ["cast_Slot"],
	"charge": ["charge_attack_Slot"],
	"heal": [],  # no heal animation exists in the source library
}

func _glb_animations(path: String) -> Array[String]:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return []
	var bytes := file.get_buffer(file.get_length())
	file.close()
	# GLB header(12) + JSON chunk header(8) + JSON
	var json_len := bytes.decode_u32(12)
	var json_bytes := bytes.slice(20, 20 + json_len)
	var parsed: Variant = JSON.parse_string(json_bytes.get_string_from_utf8())
	var out: Array[String] = []
	if parsed is Dictionary:
		for anim in parsed.get("animations", []):
			if anim is Dictionary:
				out.append(str(anim.get("name", "?")))
	return out

func _write_json(path: String, value: Dictionary) -> void:
	var global := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(global.get_base_dir())
	var file := FileAccess.open(global, FileAccess.WRITE)
	file.store_string(JSON.stringify(value, "\t") + "\n")
	file.close()

func _init() -> void:
	var failures: Array[String] = []
	for entry in ASSETS:
		var slug: String = entry[0]
		var asset_id: String = entry[1]
		var contract_actions: Array = entry[2]
		var glb_path := "res://Assets_RAW/Source_GLB/TASK_111_%s_a.glb" % slug
		var global := ProjectSettings.globalize_path(glb_path)
		var anims := _glb_animations(global)
		if anims.is_empty():
			failures.append("%s: no animations parsed" % slug)
			continue
		# raw animation names from the GLB
		var raw_names := anims
		# canonical resolution: match raw *_Slot names (the non-remap variant)
		var resolved := {}
		for canonical_action in contract_actions:
			var candidates: Array = CANONICAL_ALIASES.get(canonical_action, [])
			var chosen := ""
			for candidate in candidates:
				if raw_names.has(candidate):
					chosen = candidate
					break
			resolved[canonical_action] = {
				"source_animation": chosen,
				"status": "resolved" if chosen != "" else "pending_review",
			}
		# pending_review: contract actions that could not be resolved, plus GLB
		# actions (slot-pair collapsed) that are not part of the contract action set
		var trimmed_seen := {}
		for name in raw_names:
			var t := name
			if t.ends_with("_remap_Slot 1"):
				t = t.trim_suffix("_remap_Slot 1")
			elif t.ends_with("_Slot"):
				t = t.trim_suffix("_Slot")
			trimmed_seen[t] = true
		var pending: Array[String] = []
		for canonical_action in contract_actions:
			if str(resolved[canonical_action].get("status", "")) == "pending_review":
				pending.append("%s (contract action has no source animation)" % canonical_action)
		# collapse source animations consumed by canonical mappings (e.g. death_Slot
		# consumed by down) so they are not reported as unmapped
		var consumed := {}
		for canonical_action in contract_actions:
			var src := str(resolved[canonical_action].get("source_animation", ""))
			if src != "":
				var t := src
				if t.ends_with("_remap_Slot 1"):
					t = t.trim_suffix("_remap_Slot 1")
				elif t.ends_with("_Slot"):
					t = t.trim_suffix("_Slot")
				consumed[t] = true
		for action in trimmed_seen:
			if not contract_actions.has(action) and not consumed.has(action):
				pending.append("%s (source animation not in contract action set)" % action)
		var index := {
			"schema": "task_111_action_index_v1",
			"asset_id": asset_id,
			"task_id": "TASK_111",
			"source_glb": glb_path,
			"source_animation_count": anims.size(),
			"animation_names": anims,
			"canonical_actions": resolved,
			"pending_review": pending,
			"note": "unrecognized animations are listed, never guessed; runtime verification in progress",
		}
		var index_path := "res://Assets_Game/TASK_111/%s/action_index.json" % asset_id
		_write_json(index_path, index)
		print("TASK111_INDEX %s anims=%d resolved=%d pending=%d -> %s" % [
			slug, anims.size(), resolved.size(), pending.size(), index_path])
		for p in pending:
			print("TASK111_INDEX   pending: %s" % p)
	print("TASK111_INDEX_DONE failures=%d" % failures.size())
	for f in failures:
		push_error(f)
	quit(0 if failures.is_empty() else 1)
