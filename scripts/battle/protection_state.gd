extends RefCounted
class_name ProtectionState

## Runtime protection created by an explicit protection skill.
## It is deliberately separate from SkillData so a Resource is never mutated
## during combat and group protection can cover more than one target.

var protection_id: String = ""
var source_runtime_id: String = ""
var target_runtime_id: String = ""
var protection_ratio: float = 0.0
var transfer_ratio: float = 0.0
var remaining_rounds: int = 0
var applied_round: int = 0
var resource_gain: int = 0


func _init(
	identifier: String,
	source_id: String,
	target_id: String,
	protected_ratio: float,
	transferred_ratio: float,
	duration: int,
	round_number: int,
	gain: int = 0
) -> void:
	protection_id = identifier
	source_runtime_id = source_id
	target_runtime_id = target_id
	protection_ratio = clampf(protected_ratio, 0.0, 1.0)
	transfer_ratio = clampf(transferred_ratio, 0.0, 1.0)
	remaining_rounds = maxi(0, duration)
	applied_round = round_number
	resource_gain = maxi(0, gain)


func is_active(round_number: int) -> bool:
	return remaining_rounds > 0 and round_number >= applied_round


func advance_round_end(round_number: int) -> bool:
	if remaining_rounds <= 0 or applied_round >= round_number:
		return remaining_rounds > 0
	remaining_rounds -= 1
	return remaining_rounds > 0
