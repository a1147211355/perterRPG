extends Node
class_name InventorySystem

## Scene-facing adapter for the player's runtime inventory.

signal inventory_changed(snapshot: Dictionary)

const SMALL_TONIC_ID := "item.consumable.small_tonic"
const RICE_SEED_ID := "item.material.rice_seed"

@export var slot_capacity: int = 24

var _inventory: InventoryState


func _ready() -> void:
	var catalog: Dictionary = {}
	var small_tonic := preload("res://data/items/small_tonic.tres") as ItemData
	var rice_seed := preload("res://data/items/rice_seed.tres") as ItemData
	if small_tonic != null:
		catalog[small_tonic.item_id] = small_tonic
	if rice_seed != null:
		catalog[rice_seed.item_id] = rice_seed
	_inventory = InventoryState.new(catalog, slot_capacity)
	_inventory.changed.connect(_on_inventory_changed)
	_inventory.add_item(SMALL_TONIC_ID, 1)
	_emit_changed()


func get_inventory_snapshot() -> Dictionary:
	return _inventory.get_snapshot() if _inventory != null else {"capacity": slot_capacity, "used_slots": 0, "items": []}


func add_item(item_id: String, quantity: int) -> Dictionary:
	if _inventory == null:
		return {"success": false, "added": 0, "remaining": quantity, "item_id": item_id}
	return _inventory.add_item(item_id, quantity)


func remove_item(item_id: String, quantity: int) -> Dictionary:
	if _inventory == null:
		return {"success": false, "removed": 0, "remaining": 0, "item_id": item_id}
	return _inventory.remove_item(item_id, quantity)


func get_item_count(item_id: String) -> int:
	return _inventory.get_item_count(item_id) if _inventory != null else 0


func has_item(item_id: String, quantity: int = 1) -> bool:
	return _inventory != null and _inventory.has_item(item_id, quantity)


func _on_inventory_changed(snapshot: Dictionary) -> void:
	inventory_changed.emit(snapshot)


func _emit_changed() -> void:
	if _inventory != null:
		inventory_changed.emit(_inventory.get_snapshot())
