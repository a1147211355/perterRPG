extends RefCounted
class_name PartySystem


func create_player_party(party_config: Dictionary, actor_data_by_id: Dictionary) -> PartyState:
	return _create_party(party_config, actor_data_by_id, "player")


func create_enemy_party(enemy_config: Dictionary, actor_data_by_id: Dictionary) -> PartyState:
	var party_id := str(enemy_config.get("party_id", "party.debug_enemy"))
	var count := maxi(0, int(enemy_config.get("count", 0)))
	var slot_start := int(enemy_config.get("slot_start", 0))
	var actor_id := str(enemy_config.get("actor_id", ""))
	var actor_data := actor_data_by_id.get(actor_id) as ActorData
	var party := PartyState.new(party_id, "enemy")

	if actor_data == null:
		push_error("PartySystem: missing enemy actor data: " + actor_id)
		return party

	for index in range(count):
		var runtime_id := "%s_%02d" % [party_id, index]
		party.add_member(ActorState.new(actor_data, runtime_id, "enemy", slot_start + index))
	return party


func _create_party(party_config: Dictionary, actor_data_by_id: Dictionary, faction: String) -> PartyState:
	var party_id := str(party_config.get("party_id", "party.debug"))
	var party := PartyState.new(party_id, faction)
	var slots: Array = party_config.get("slots", [])

	for slot_config in slots:
		if typeof(slot_config) != TYPE_DICTIONARY:
			push_error("PartySystem: invalid slot config in " + party_id)
			continue
		var slot_index := int(slot_config.get("slot_index", party.members.size()))
		var actor_id := str(slot_config.get("actor_id", ""))
		var actor_data := actor_data_by_id.get(actor_id) as ActorData
		if actor_data == null:
			push_error("PartySystem: missing actor data: " + actor_id)
			continue
		var runtime_id := "%s_%02d" % [party_id, slot_index]
		party.add_member(ActorState.new(actor_data, runtime_id, faction, slot_index))

	return party
