extends Node3D

## Expanded starter village presentation scene.
## The scene owns placement, fixed-camera presentation and auditable collision
## proxies. Battle rules and persistent data remain in their existing modules.

@onready var camera: Camera3D = $Camera3D
@onready var player: CharacterBody3D = $Player
@onready var buildings: Node3D = $Buildings
@onready var village_dialogue: CanvasLayer = $VillageDialogue

const CAMERA_OFFSET := Vector3(-18.0, 24.0, -12.0)
const CAMERA_TARGET_OFFSET := Vector3(0.0, 1.5, 3.0)
const PLAYER_OCCLUSION_TARGET_OFFSET := Vector3(0.0, 1.2, 0.0)
const BUILDING_FADE_TRANSPARENCY := 0.72
const BUILDING_FADE_SPEED := 5.0
const BATTLE_TRIAL_SCENE_PATH := ""

var _building_visuals: Array[Node3D] = []

func _ready() -> void:
	if village_dialogue != null and village_dialogue.has_signal("battle_trial_requested"):
		village_dialogue.battle_trial_requested.connect(_on_battle_trial_requested)
	for child in buildings.get_children():
		if child is Node3D and not str(child.name).ends_with("Collision"):
			_building_visuals.append(child as Node3D)
	_update_camera()

func _on_battle_trial_requested() -> void:
	if BATTLE_TRIAL_SCENE_PATH.is_empty():
		push_warning("VILLAGE: battle trial presentation scene is not configured yet")
		return
	if not ResourceLoader.exists(BATTLE_TRIAL_SCENE_PATH):
		push_error("VILLAGE: battle trial scene is missing: " + BATTLE_TRIAL_SCENE_PATH)
		return
	var error := get_tree().change_scene_to_file(BATTLE_TRIAL_SCENE_PATH)
	if error != OK:
		push_error("VILLAGE: failed to enter battle trial scene, error=" + str(error))

func _process(delta: float) -> void:
	_update_camera()
	_update_building_occlusion(delta)

func _update_camera() -> void:
	if not is_instance_valid(player):
		return
	# Translate the camera with the player while preserving the original fixed
	# direction, height and FOV. The camera never rotates from player input.
	camera.global_position = player.global_position + CAMERA_OFFSET
	camera.look_at(player.global_position + CAMERA_TARGET_OFFSET, Vector3.UP)
	camera.current = true

func _update_building_occlusion(delta: float) -> void:
	var occluding_building := _find_occluding_building()
	for building in _building_visuals:
		if not is_instance_valid(building):
			continue
		var target_transparency := BUILDING_FADE_TRANSPARENCY if building == occluding_building else 0.0
		_set_building_transparency(building, target_transparency, delta)

func _find_occluding_building() -> Node3D:
	if not is_instance_valid(camera) or not is_instance_valid(player):
		return null
	var ray_start := camera.global_position
	var ray_end := player.global_position + PLAYER_OCCLUSION_TARGET_OFFSET
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.exclude = [player.get_rid()]
	query.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider := hit.get("collider") as Node
	return _resolve_building_visual(collider)

func _resolve_building_visual(collider: Node) -> Node3D:
	var current := collider
	while current != null and current != buildings:
		if current.get_parent() == buildings:
			var collision_name := str(current.name)
			if collision_name.ends_with("Collision"):
				var visual_name := collision_name.trim_suffix("Collision")
				return buildings.get_node_or_null(NodePath(visual_name)) as Node3D
			return current as Node3D
		current = current.get_parent()
	return null

func _set_building_transparency(building: Node3D, target: float, delta: float) -> void:
	for child in building.find_children("*", "GeometryInstance3D", true, false):
		var geometry := child as GeometryInstance3D
		if geometry != null:
			geometry.transparency = move_toward(geometry.transparency, target, BUILDING_FADE_SPEED * delta)
