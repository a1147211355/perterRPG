extends Node3D

## Fixed-camera starter village vertical slice.
## This scene owns presentation and collision proxies only; battle rules and
## persistent data stay in their existing reusable modules.

@onready var camera: Camera3D = $Camera3D

const CAMERA_TARGET := Vector3(0.0, 1.2, 1.0)

func _ready() -> void:
	# The camera never follows or rotates from player input in this slice.
	camera.look_at(CAMERA_TARGET, Vector3.UP)
	camera.current = true
