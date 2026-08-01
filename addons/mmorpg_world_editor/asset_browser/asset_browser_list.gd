@tool
extends ItemList

var _drag_records: Array[Dictionary] = []

func set_drag_records(records: Array[Dictionary]) -> void:
	_drag_records = records

func _get_drag_data(position: Vector2):
	var item_index := get_item_at_position(position, true)
	if item_index < 0 or item_index >= _drag_records.size():
		return null
	var record: Dictionary = _drag_records[item_index]
	var preview := Label.new()
	preview.text = str(record.get("name", "Asset"))
	preview.modulate = Color(0.9, 0.86, 0.65)
	set_drag_preview(preview)
	return {
		"type": "mmorpg_asset",
		"path": str(record.get("path", "")),
		"asset_id": str(record.get("asset_id", "")),
		"name": str(record.get("name", "")),
		"category": str(record.get("category", ""))
	}
