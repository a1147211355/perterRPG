extends RefCounted
class_name PartyState

var party_id: String = ""
var faction: String = ""
var members: Array[ActorState] = []


func _init(party_identifier: String, party_faction: String) -> void:
	party_id = party_identifier
	faction = party_faction


func add_member(member: ActorState) -> void:
	members.append(member)
	members.sort_custom(func(left: ActorState, right: ActorState) -> bool:
		return left.slot_index < right.slot_index
	)


func get_member_by_runtime_id(runtime_id: String) -> ActorState:
	for member in members:
		if member.runtime_id == runtime_id:
			return member
	return null


func get_living_members() -> Array[ActorState]:
	var living: Array[ActorState] = []
	for member in members:
		if member.is_alive():
			living.append(member)
	return living


func is_defeated() -> bool:
	return get_living_members().is_empty()
