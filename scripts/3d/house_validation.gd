extends Node3D

## Validation-only presentation scene for the first Blender house asset.
## The camera is intentionally fixed and does not follow the player yet.

@onready var camera: Camera3D = $Camera3D

func _ready() -> void:
	camera.look_at(Vector3(0.0, 1.8, 0.0), Vector3.UP)
