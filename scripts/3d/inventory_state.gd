extends RefCounted
class_name InventoryState

## Runtime inventory state. It owns quantities only and never modifies UI.

signal changed(snapshot: Dictionary)

var capacity: int = 24
var _catalog: Dictionary = {}
var _items: Dictionary = {}


func _init(item_catalog: Dictionary, item_capacity: int = 24) -> void:
	_catalog = item_catalog
	capacity = maxi(1, item_capacity)


func add_item(item_id: String, quantity: int) -> Dictionary:
	var requested := maxi(0, quantity)
	if requested == 0:
		return {"success": false, "added": 0, "remaining": 0, "item_id": item_id}
	var item_data := _catalog.get(item_id) as ItemData
	if item_data == null:
		return {"success": false, "added": 0, "remaining": requested, "item_id": item_id}

	var current := int(_items.get(item_id, 0))
	if current == 0 and _items.size() >= capacity:
		return {"success": false, "added": 0, "remaining": requested, "item_id": item_id}

	var stack_limit := maxi(1, item_data.max_stack)
	var added := mini(requested, stack_limit - current)
	if added <= 0:
		return {"success": false, "added": 0, "remaining": requested, "item_id": item_id}

	_items[item_id] = current + added
	var result := {
		"success": true,
		"added": added,
		"remaining": requested - added,
		"item_id": item_id,
	}
	changed.emit(get_snapshot())
	return result


func remove_item(item_id: String, quantity: int) -> Dictionary:
	var requested := maxi(0, quantity)
	var current := int(_items.get(item_id, 0))
	if requested == 0 or current < requested:
		return {"success": false, "removed": 0, "remaining": current, "item_id": item_id}

	var remaining := current - requested
	if remaining == 0:
		_items.erase(item_id)
	else:
		_items[item_id] = remaining
	var result := {
		"success": true,
		"removed": requested,
		"remaining": remaining,
		"item_id": item_id,
	}
	changed.emit(get_snapshot())
	return result


func get_item_count(item_id: String) -> int:
	return int(_items.get(item_id, 0))


func has_item(item_id: String, quantity: int = 1) -> bool:
	return get_item_count(item_id) >= maxi(1, quantity)


func get_snapshot() -> Dictionary:
	var item_rows: Array = []
	for item_id in _items.keys():
		var item_data := _catalog.get(item_id) as ItemData
		if item_data == null:
			continue
		item_rows.append({
			"item_id": item_data.item_id,
			"display_name": item_data.display_name,
			"category": item_data.category,
			"description": item_data.description,
			"quantity": int(_items.get(item_id, 0)),
			"max_stack": item_data.max_stack,
			"value": item_data.value,
		})
	item_rows.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("display_name", "")) < str(right.get("display_name", ""))
	)
	return {
		"capacity": capacity,
		"used_slots": _items.size(),
		"items": item_rows,
	}
