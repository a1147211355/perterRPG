extends CharacterBody3D

## First playable 3D player slice for the expanded village.
## The camera remains fixed-angle; only the character and camera position move.

@export var move_speed: float = 4.8
@export var run_speed: float = 8.0
@export var acceleration: float = 22.0
@export var gravity: float = 18.0
@export var jump_velocity: float = 7.0
@export var click_move_arrival_distance: float = 0.45
@export var run_animation_speed_scale: float = 1.25

var _animation_player: AnimationPlayer
var _current_animation := ""
var _camera: Camera3D
var _is_running := false
var _jump_was_pressed := false
var _toggle_run_was_pressed := false
var _click_move_target := Vector3.ZERO
var _has_click_move_target := false

func _ready() -> void:
	_camera = get_parent().get_node_or_null("Camera3D") as Camera3D
	_animation_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _animation_player == null:
		push_warning("Player animation player was not found in the imported character GLB")
	else:
		_ensure_run_animation()
		_play_animation("idle")

func _physics_process(delta: float) -> void:
	_update_run_toggle()
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_direction := _get_move_direction(input_vector)
	if input_vector.length_squared() > 0.01:
		_has_click_move_target = false
	else:
		move_direction = _get_click_move_direction()
	if move_direction.length_squared() > 1.0:
		move_direction = move_direction.normalized()

	var target_speed := run_speed if _is_running else move_speed
	var target_velocity := move_direction * target_speed
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

	var jump_pressed := Input.is_action_pressed("jump")
	var jump_started := jump_pressed and not _jump_was_pressed
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
		if jump_started:
			velocity.y = jump_velocity
	else:
		velocity.y -= gravity * delta
	_jump_was_pressed = jump_pressed

	move_and_slide()
	_update_facing(move_direction)
	_update_animation()

func _update_run_toggle() -> void:
	var toggle_pressed := Input.is_action_pressed("toggle_run")
	if toggle_pressed and not _toggle_run_was_pressed:
		_is_running = not _is_running
	_toggle_run_was_pressed = toggle_pressed

func is_running() -> bool:
	return _is_running

func has_click_move_target() -> bool:
	return _has_click_move_target

func set_click_move_target(world_position: Vector3) -> void:
	_click_move_target = world_position
	_has_click_move_target = true

func _update_facing(move_direction: Vector3) -> void:
	if move_direction.length_squared() < 0.0001:
		return
	# The character's forward axis is local -Z. This keeps the visual facing
	# direction aligned with the actual world movement vector.
	rotation.y = atan2(-move_direction.x, -move_direction.z)

func _get_move_direction(input_vector: Vector2) -> Vector3:
	if _camera == null:
		return Vector3(input_vector.x, 0.0, input_vector.y)

	var camera_forward := -_camera.global_transform.basis.z
	camera_forward.y = 0.0
	if camera_forward.length_squared() < 0.0001:
		return Vector3(input_vector.x, 0.0, input_vector.y)
	camera_forward = camera_forward.normalized()

	var camera_right := _camera.global_transform.basis.x
	camera_right.y = 0.0
	if camera_right.length_squared() < 0.0001:
		return Vector3(input_vector.x, 0.0, input_vector.y)
	camera_right = camera_right.normalized()

	# Input.get_vector returns forward as a negative Y value. Convert it to
	# camera-relative XZ movement so W follows the camera's screen-forward axis.
	return camera_right * input_vector.x - camera_forward * input_vector.y

func _get_click_move_direction() -> Vector3:
	if not _has_click_move_target:
		return Vector3.ZERO
	var target_offset := _click_move_target - global_position
	target_offset.y = 0.0
	if target_offset.length() <= click_move_arrival_distance:
		_has_click_move_target = false
		return Vector3.ZERO
	return target_offset.normalized()

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	if _camera == null:
		return

	var ray_start := _camera.project_ray_origin(mouse_event.position)
	var ray_end := ray_start + _camera.project_ray_normal(mouse_event.position) * 200.0
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collision_mask = 5
	query.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider := hit.get("collider") as Node
	if not _is_click_move_surface(collider):
		return
	_click_move_target = Vector3(hit.get("position"))
	_has_click_move_target = true
	get_viewport().set_input_as_handled()

func _is_click_move_surface(collider: Node) -> bool:
	if collider == null:
		return false
	return not _has_ancestor_named(collider, "Buildings") \
		and not _has_ancestor_named(collider, "Waterways") \
		and not _has_ancestor_named(collider, "NPCs")

func _has_ancestor_named(node: Node, ancestor_name: String) -> bool:
	var current := node
	while current != null:
		if str(current.name) == ancestor_name:
			return true
		current = current.get_parent()
	return false

func _update_animation() -> void:
	if _animation_player == null:
		return
	var is_moving := Vector2(velocity.x, velocity.z).length_squared() > 0.04
	if not is_moving:
		_animation_player.speed_scale = 1.0
		_play_animation("idle")
		return
	var movement_animation := "run" if _is_running and _animation_player.has_animation("run") else "walk"
	_animation_player.speed_scale = run_animation_speed_scale if _is_running else 1.0
	_play_animation(movement_animation)

func _ensure_run_animation() -> void:
	if _animation_player.has_animation("run"):
		return
	var animation_library := _animation_player.get_animation_library("")
	if animation_library == null or not animation_library.has_animation("walk"):
		return
	var run_animation := animation_library.get_animation("walk").duplicate() as Animation
	if run_animation == null:
		return
	animation_library.add_animation("run", run_animation)

func _play_animation(animation_name: String) -> void:
	if _animation_player == null or not _animation_player.has_animation(animation_name):
		return
	if _current_animation == animation_name and _animation_player.is_playing():
		return
	_current_animation = animation_name
	_animation_player.play(animation_name)
