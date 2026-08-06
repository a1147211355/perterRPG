extends RefCounted

## TASK_131 canonical semantic digest of the TASK_110 action_index.json.
##
## action_index.json is shared generated metadata owned by the TASK_110 review
## lane; its full bytes may legitimately gain audit fields while TASK_110 is
## under review. TASK_131 therefore gates only the stable semantic subset it
## actually consumes:
##   schema, task_id, skeleton_id, source_glb, the seven canonical action names,
##   each canonical action's resolved_animation, and each resolved animation's
##   duration_seconds from the animations array.
## The digest is a SHA-256 over a deterministic flat "key=value" serialization
## (sorted dotted keys, fixed action order, %.6f floats). This is the SINGLE
## implementation used by the baseline tool, the derive script and the contract
## test, so there is no cross-implementation drift.

const CANONICAL_ACTIONS := ["idle", "walk", "run", "attack", "skill", "hit", "down"]

static func extract_subset(index: Dictionary) -> Dictionary:
	var resolution: Dictionary = index.get("actions", {}).get("resolution", {}) if index.get("actions", {}) is Dictionary else {}
	var animations: Array = index.get("animations", []) if index.get("animations", []) is Array else []
	var durations := {}
	for animation in animations:
		if animation is Dictionary:
			durations[str(animation.get("name", ""))] = float(animation.get("duration_seconds", -1.0))
	var resolved := {}
	for action in CANONICAL_ACTIONS:
		var entry = resolution.get(action, {})
		resolved[action] = str(entry.get("resolved_animation", "")) if entry is Dictionary else ""
	return {
		"schema": str(index.get("schema", "")),
		"task_id": str(index.get("task_id", "")),
		"skeleton_id": str(index.get("skeleton_id", "")),
		"source_glb": str(index.get("source_glb", "")),
		"actions": CANONICAL_ACTIONS.duplicate(),
		"resolution": resolved,
		"durations": durations,
	}

static func canonical_string(subset: Dictionary) -> String:
	var lines: Array[String] = []
	_flatten(subset, "", lines)
	lines.sort()
	return "\n".join(lines) + "\n"

static func _flatten(value, prefix: String, lines: Array[String]) -> void:
	if value is Dictionary:
		var keys: Array = value.keys()
		keys.sort()
		for key in keys:
			var child_prefix: String = key if prefix.is_empty() else prefix + "." + key
			_flatten(value[key], child_prefix, lines)
	elif value is Array:
		for i in value.size():
			_flatten(value[i], "%s.%d" % [prefix, i], lines)
	else:
		lines.append("%s=%s" % [prefix, _format(value)])

static func _format(value) -> String:
	if value is float:
		if absf(value - roundf(value)) < 0.0000001:
			return str(int(round(value)))
		return "%.6f" % value
	if value is int:
		return str(value)
	if value is bool:
		return "true" if value else "false"
	return str(value)

static func digest(subset: Dictionary) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(canonical_string(subset).to_utf8_buffer())
	return ctx.finish().hex_encode()
