extends Resource
class_name ItemData

## Static item definition. Quantity and ownership live in InventoryState.

@export var item_id: String = ""
@export var display_name: String = "物品"
@export var category: String = "材料"
@export_multiline var description: String = ""
@export var max_stack: int = 99
@export var value: int = 0
