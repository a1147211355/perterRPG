@tool
extends Node3D

@export var lod_distances_m: PackedFloat32Array = PackedFloat32Array([0.0, 30.0, 80.0])
@export var update_interval := 0.15

var _elapsed := 0.0
var _last_level := -1

func get_active_lod() -> int:
	return 0 if _last_level < 0 else _last_level

func get_active_lod_name() -> String:
	return "LOD%d" % get_active_lod()

func _ready() -> void:
	_apply_lod()

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < update_interval:
		return
	_elapsed = 0.0
	_apply_lod()

func _apply_lod() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		if _last_level < 0:
			_set_level(0)
		return
	var distance := global_position.distance_to(camera.global_position)
	var level := 0
	for index in range(1, lod_distances_m.size()):
		if distance >= lod_distances_m[index]:
			level = index
	if level != _last_level:
		_set_level(level)

func _set_level(level: int) -> void:
	_last_level = level
	for index in range(3):
		var child := get_node_or_null(NodePath("LOD%d" % index))
		if child != null:
			child.visible = index == level
