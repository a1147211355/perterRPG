extends Node3D
class_name Battle3DScene

## Independent 3D battle presentation slice.
## This script only maps combat state/events to 3D views. It does not own rules,
## damage, target validation, or persistent data.

## New art is injected through the scene after the visual reset. Until then,
## actor views keep their selection/status logic with an empty ArtSlot node.
@export var character_model_scene: PackedScene

## Validation baseline: both factions use a deliberately wide, staggered line.
## The depth offsets are visual spacing only; they are not a formation,
## front/back rule, or position-based combat rule. The stagger keeps the fixed
## camera from presenting every model as one flat horizontal queue.
const PLAYER_DISTANCES := [2.2, 3.7, 5.2, 6.7, 8.2]
const PLAYER_DEPTHS := [-1.05, 0.70, -0.20, 0.70, -1.05]
const ENEMY_DISTANCES := [2.8, 4.6, 6.4]
const ENEMY_DEPTHS := [0.85, -0.85, 0.85]

const PLAYER_COLORS := {
	"tank": Color(0.88, 0.66, 0.22, 1.0),
	"warrior": Color(0.38, 0.72, 0.42, 1.0),
	"mage": Color(0.42, 0.58, 0.95, 1.0),
	"support": Color(0.82, 0.56, 0.88, 1.0),
}
const ENEMY_COLOR := Color(0.84, 0.25, 0.22, 1.0)

@onready var coordinator: BattleCoordinator = $BattleCoordinator
@onready var battle_screen: BattleScreen = $BattleScreen
@onready var battle_camera: Camera3D = $BattleCamera
@onready var actors_root: Node3D = $Actors
@onready var player_slots: Node3D = $FormationAnchors/PlayerSlots
@onready var enemy_slots: Node3D = $FormationAnchors/EnemySlots

var actor_views: Dictionary = {}
var _arena_right := Vector3.RIGHT
var _arena_depth := Vector3(0.0, 0.0, -1.0)
var _player_center := Vector3.ZERO
var _enemy_center := Vector3.ZERO
var _marked_runtime_id := ""
var _active_actions: Dictionary = {}
var _action_tweens: Dictionary = {}


func _ready() -> void:
	_setup_camera_basis()
	_setup_formation_anchors()
	if not coordinator.command_submitted.is_connected(_on_command_submitted):
		coordinator.command_submitted.connect(_on_command_submitted)
	if not coordinator.state_changed.is_connected(_on_state_changed):
		coordinator.state_changed.connect(_on_state_changed)
	if not coordinator.event_emitted.is_connected(_on_event_emitted):
		coordinator.event_emitted.connect(_on_event_emitted)
	if not coordinator.battle_ended.is_connected(_on_battle_ended):
		coordinator.battle_ended.connect(_on_battle_ended)
	if battle_screen.has_signal("flee_preview_requested") and not battle_screen.flee_preview_requested.is_connected(_on_flee_preview_requested):
		battle_screen.flee_preview_requested.connect(_on_flee_preview_requested)
	battle_screen.setup(coordinator)
	coordinator.start_battle()
	_sync_actor_views()


func _setup_camera_basis() -> void:
	battle_camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)
	_arena_right = Vector3(battle_camera.global_transform.basis.x.x, 0.0, battle_camera.global_transform.basis.x.z).normalized()
	_arena_depth = Vector3(-battle_camera.global_position.x, 0.0, -battle_camera.global_position.z).normalized()
	if _arena_right.length_squared() < 0.5:
		_arena_right = Vector3.RIGHT
	if _arena_depth.length_squared() < 0.5:
		_arena_depth = Vector3(0.0, 0.0, -1.0)


func _setup_formation_anchors() -> void:
	for index in range(PLAYER_DISTANCES.size()):
		var slot := player_slots.get_node_or_null("Slot%02d" % index) as Marker3D
		if slot != null:
			slot.position = _arena_right * float(PLAYER_DISTANCES[index]) + _arena_depth * float(PLAYER_DEPTHS[index])
	for index in range(ENEMY_DISTANCES.size()):
		var slot := enemy_slots.get_node_or_null("Slot%02d" % index) as Marker3D
		if slot != null:
			slot.position = -_arena_right * float(ENEMY_DISTANCES[index]) + _arena_depth * float(ENEMY_DEPTHS[index])
	_player_center = _average_slot_position(player_slots)
	_enemy_center = _average_slot_position(enemy_slots)


func _average_slot_position(container: Node3D) -> Vector3:
	var total := Vector3.ZERO
	var count := 0
	for child in container.get_children():
		var marker := child as Marker3D
		if marker == null:
			continue
		total += marker.position
		count += 1
	return total / float(maxi(count, 1))


func _sync_actor_views() -> void:
	if coordinator.session == null:
		return
	var actors: Array = []
	actors.append_array(coordinator.get_player_actors())
	actors.append_array(coordinator.get_enemy_actors())
	for actor_value in actors:
		var actor := actor_value as ActorState
		if actor == null:
			continue
		var view := actor_views.get(actor.runtime_id) as Node3D
		if view == null:
			view = _create_actor_view(actor)
			actor_views[actor.runtime_id] = view
		_update_actor_view(actor, view)


func _create_actor_view(actor: ActorState) -> Node3D:
	var view := Node3D.new()
	view.name = "ActorView_%s" % actor.runtime_id.replace(".", "_")
	actors_root.add_child(view)

	var visual_pivot := Node3D.new()
	visual_pivot.name = "ModelPivot"
	view.add_child(visual_pivot)
	var visual := Node3D.new()
	visual.name = "ArtSlot"
	if character_model_scene != null:
		var model_instance := character_model_scene.instantiate() as Node3D
		if model_instance != null:
			visual = model_instance
			visual.name = "HumanModel"
	visual.position = Vector3(0.0, -0.12, 0.0)
	visual.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	visual.scale = Vector3.ONE * _model_scale_for(actor)
	visual_pivot.add_child(visual)
	_apply_faction_material(visual, _base_color_for(actor))
	var animation_player := visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player != null and animation_player.has_animation("idle"):
		animation_player.play("idle")

	var selection_ring := MeshInstance3D.new()
	selection_ring.name = "SelectionRing"
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.82
	ring_mesh.bottom_radius = 0.82
	ring_mesh.height = 0.035
	ring_mesh.radial_segments = 32
	selection_ring.mesh = ring_mesh
	selection_ring.position = Vector3(0.0, 0.025, 0.0)
	selection_ring.material_override = _make_material(_base_color_for(actor), 0.42)
	selection_ring.visible = false
	view.add_child(selection_ring)

	var nameplate := Label3D.new()
	nameplate.name = "Nameplate"
	nameplate.position = Vector3(0.0, 3.28, 0.0)
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.no_depth_test = true
	nameplate.font_size = 30
	nameplate.outline_size = 8
	nameplate.modulate = _base_color_for(actor)
	view.add_child(nameplate)

	var status_label := Label3D.new()
	status_label.name = "StatusLabel"
	status_label.position = Vector3(0.0, 2.88, 0.0)
	status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status_label.no_depth_test = true
	status_label.font_size = 22
	status_label.outline_size = 6
	status_label.modulate = Color(0.94, 0.97, 0.93, 1.0)
	view.add_child(status_label)

	var action_label := Label3D.new()
	action_label.name = "ActionLabel"
	action_label.position = Vector3(0.0, 3.72, 0.0)
	action_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	action_label.no_depth_test = true
	action_label.font_size = 26
	action_label.outline_size = 7
	action_label.visible = false
	view.add_child(action_label)
	return view


func _update_actor_view(actor: ActorState, view: Node3D) -> void:
	var slots := player_slots if actor.faction == "player" else enemy_slots
	var slot := slots.get_node_or_null("Slot%02d" % actor.slot_index) as Marker3D
	if slot != null:
		view.position = slot.position
	var look_target := _enemy_center if actor.faction == "player" else _player_center
	view.look_at(look_target + Vector3(0.0, 0.55, 0.0), Vector3.UP)

	var nameplate := view.get_node_or_null("Nameplate") as Label3D
	if nameplate != null:
		nameplate.text = actor.data.display_name
		nameplate.modulate = _base_color_for(actor) if actor.is_alive() else Color(0.42, 0.45, 0.48, 1.0)
	var status_label := view.get_node_or_null("StatusLabel") as Label3D
	if status_label != null:
		var status := actor.get_status_text()
		status_label.text = "HP %d/%d  MP %d/%d%s" % [actor.current_hp, actor.data.max_hp, actor.current_mp, actor.data.max_mp, ("  " + status) if status != "" else ""]
		status_label.modulate = Color(0.94, 0.97, 0.93, 1.0) if actor.is_alive() else Color(0.55, 0.58, 0.60, 1.0)
	var selection_ring := view.get_node_or_null("SelectionRing") as MeshInstance3D
	if selection_ring != null:
		selection_ring.visible = actor.runtime_id == _marked_runtime_id and actor.is_alive()
	var visual_pivot := view.get_node_or_null("ModelPivot") as Node3D
	var active_action := str(_active_actions.get(actor.runtime_id, ""))
	if visual_pivot != null:
		if not actor.is_alive() and active_action.is_empty():
			_set_neutral_pose(visual_pivot, true)
		elif actor.defending:
			_set_defense_pose(visual_pivot)
		elif active_action.is_empty():
			_set_neutral_pose(visual_pivot, false)
	var visual := view.get_node_or_null("ModelPivot/HumanModel") as Node3D
	if visual != null:
		visual.visible = true
		_apply_faction_material(visual, _base_color_for(actor) if actor.is_alive() else Color(0.25, 0.27, 0.30, 1.0))


func _base_color_for(actor: ActorState) -> Color:
	if actor.faction == "enemy":
		return ENEMY_COLOR
	return PLAYER_COLORS.get(actor.data.role_id, Color(0.62, 0.72, 0.82, 1.0)) as Color


func _model_scale_for(actor: ActorState) -> float:
	if actor.faction == "enemy":
		return 0.84
	match actor.data.role_id:
		"tank":
			return 1.02
		"warrior":
			return 0.96
		"mage":
			return 0.88
		"support":
			return 0.90
		_:
			return 0.92


func _apply_faction_material(root: Node3D, color: Color) -> void:
	for child in root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := child as GeometryInstance3D
		if geometry == null:
			continue
		var material := geometry.material_override as StandardMaterial3D
		if material == null:
			material = _make_material(color, 0.0)
			geometry.material_override = material
		else:
			material.albedo_color = color


func _make_material(color: Color, emission_energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	material.metallic = 0.12
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission_energy
	return material


func _on_state_changed(_snapshot: Dictionary) -> void:
	_sync_actor_views()


func _on_command_submitted(command: BattleCommand) -> void:
	_marked_runtime_id = command.target_runtime_id if command.target_runtime_id != "" else command.actor_runtime_id
	_sync_actor_views()


func _on_event_emitted(event: Dictionary) -> void:
	var event_type := str(event.get("type", ""))
	var actor_id := str(event.get("actor_runtime_id", ""))
	var target_id := str(event.get("target_runtime_id", ""))
	match event_type:
		"action", "break_armor", "delayed_action":
			_play_attack_action(actor_id, target_id)
		"defend":
			_play_defend_action(actor_id)
		"guard":
			_play_protection_effect(target_id, Color(0.96, 0.70, 0.22, 1.0))
		"group_guard":
			for player in coordinator.get_player_actors():
				_play_protection_effect(player.runtime_id, Color(0.43, 0.72, 1.0, 1.0))
		"delayed_started":
			_show_timed_action_label(actor_id, "蓄势", Color(0.82, 0.54, 1.0, 1.0), 0.72)
		"delayed_interrupted":
			_show_timed_action_label(target_id, "施法中断", Color(1.0, 0.34, 0.28, 1.0), 0.82)
		"damage":
			_play_hit_reaction(target_id)
	_sync_actor_views()


func _on_battle_ended(result: int) -> void:
	_marked_runtime_id = ""
	_sync_actor_views()
	if battle_screen.phase_label != null:
		battle_screen.phase_label.text = "战斗阶段：" + ("胜利" if result == BattleSession.BattleResult.PLAYER_WIN else "失败")


func _on_flee_preview_requested() -> void:
	var actors: Array = []
	actors.append_array(coordinator.get_player_actors())
	actors.append_array(coordinator.get_enemy_actors())
	for actor_value in actors:
		var actor := actor_value as ActorState
		if actor != null and actor.is_alive():
			_play_flee_action(actor.runtime_id)


func _play_attack_action(actor_id: String, target_id: String) -> void:
	if not _begin_action(actor_id, "attack"):
		return
	var view := actor_views.get(actor_id) as Node3D
	if view == null:
		_finish_action(actor_id)
		return
	var target_view := actor_views.get(target_id) as Node3D
	var start_position := view.position
	var direction := -view.global_transform.basis.z
	if target_view != null:
		direction = target_view.global_position - view.global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		direction = -view.global_transform.basis.z
	direction.y = 0.0
	direction = direction.normalized()
	var hit_position := start_position + direction * 0.78
	var visual_pivot := view.get_node_or_null("ModelPivot") as Node3D
	_play_model_animation(view, "walk", 1.8)
	_show_action_label(view, "攻击", Color(1.0, 0.72, 0.36, 1.0))
	var tween := create_tween()
	_action_tweens[actor_id] = tween
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(view, "position", hit_position, 0.12)
	if visual_pivot != null:
		tween.parallel().tween_property(visual_pivot, "rotation_degrees", Vector3(-10.0, 0.0, 0.0), 0.12)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(view, "position", start_position, 0.18)
	if visual_pivot != null:
		tween.parallel().tween_property(visual_pivot, "rotation_degrees", Vector3.ZERO, 0.18)
	tween.tween_callback(Callable(self, "_finish_action").bind(actor_id))


func _play_defend_action(actor_id: String) -> void:
	if not _begin_action(actor_id, "defend"):
		return
	var view := actor_views.get(actor_id) as Node3D
	if view == null:
		_finish_action(actor_id)
		return
	var visual_pivot := view.get_node_or_null("ModelPivot") as Node3D
	_play_model_animation(view, "idle", 0.72)
	_show_action_label(view, "防御", Color(0.52, 0.82, 1.0, 1.0))
	var tween := create_tween()
	_action_tweens[actor_id] = tween
	if visual_pivot != null:
		tween.tween_property(visual_pivot, "position", Vector3(0.0, -0.16, 0.0), 0.14)
		tween.parallel().tween_property(visual_pivot, "rotation_degrees", Vector3(-8.0, 0.0, 0.0), 0.14)
		tween.parallel().tween_property(visual_pivot, "scale", Vector3(0.94, 0.98, 0.94), 0.14)
	tween.tween_interval(0.26)
	tween.tween_callback(Callable(self, "_finish_action").bind(actor_id))


func _play_flee_action(actor_id: String) -> void:
	if not _begin_action(actor_id, "flee"):
		return
	var view := actor_views.get(actor_id) as Node3D
	var actor := coordinator.get_actor(actor_id)
	if view == null or actor == null:
		_finish_action(actor_id)
		return
	var outward := _arena_right if actor.faction == "player" else -_arena_right
	var start_position := view.position
	var retreat_position := start_position + outward * 3.2
	_play_model_animation(view, "walk", 1.45)
	_show_action_label(view, "逃跑", Color(0.96, 0.78, 0.46, 1.0))
	var tween := create_tween()
	_action_tweens[actor_id] = tween
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(view, "position", retreat_position, 0.48)
	tween.tween_interval(0.16)
	tween.tween_property(view, "position", start_position, 0.48)
	tween.tween_callback(Callable(self, "_finish_action").bind(actor_id))


func _play_hit_reaction(target_id: String) -> void:
	if target_id.is_empty() or _active_actions.has(target_id):
		return
	var view := actor_views.get(target_id) as Node3D
	if view == null:
		return
	var original_scale := view.scale
	var tween := create_tween()
	tween.tween_property(view, "scale", original_scale * 1.08, 0.08)
	tween.tween_property(view, "scale", original_scale, 0.14)


func _play_protection_effect(runtime_id: String, color: Color) -> void:
	var view := actor_views.get(runtime_id) as Node3D
	if view == null:
		return
	var ring := MeshInstance3D.new()
	ring.name = "ProtectionValidationFx"
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.92
	ring_mesh.bottom_radius = 0.92
	ring_mesh.height = 0.045
	ring_mesh.radial_segments = 32
	ring.mesh = ring_mesh
	ring.position = Vector3(0.0, 0.06, 0.0)
	var ring_material := _make_material(color, 1.4)
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = ring_material
	ring.scale = Vector3(0.35, 1.0, 0.35)
	view.add_child(ring)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "scale", Vector3(1.2, 1.0, 1.2), 0.28)
	tween.parallel().tween_property(ring_material, "albedo_color", Color(color.r, color.g, color.b, 0.0), 0.72)
	tween.tween_callback(Callable(ring, "queue_free"))


func _show_timed_action_label(runtime_id: String, text_value: String, color: Color, duration: float) -> void:
	var view := actor_views.get(runtime_id) as Node3D
	if view == null:
		return
	var label := view.get_node_or_null("ActionLabel") as Label3D
	if label == null:
		return
	label.text = text_value
	label.modulate = color
	label.visible = true
	var tween := create_tween()
	tween.tween_interval(maxf(0.1, duration))
	tween.tween_callback(func() -> void:
		if is_instance_valid(label) and label.text == text_value:
			label.visible = false
	)


func _begin_action(actor_id: String, action_name: String) -> bool:
	if actor_id.is_empty() or not actor_views.has(actor_id) or _active_actions.has(actor_id):
		return false
	_active_actions[actor_id] = action_name
	return true


func _finish_action(actor_id: String) -> void:
	_action_tweens.erase(actor_id)
	_active_actions.erase(actor_id)
	var view := actor_views.get(actor_id) as Node3D
	var actor := coordinator.get_actor(actor_id)
	if view == null or actor == null:
		return
	var visual_pivot := view.get_node_or_null("ModelPivot") as Node3D
	if actor.defending:
		_set_defense_pose(visual_pivot)
	else:
		_set_neutral_pose(visual_pivot, not actor.is_alive())
	_play_model_animation(view, "idle", 1.0)
	_hide_action_label(view)
	_sync_actor_views()


func _set_neutral_pose(visual_pivot: Node3D, defeated: bool) -> void:
	if visual_pivot == null:
		return
	visual_pivot.position = Vector3.ZERO
	visual_pivot.rotation_degrees = Vector3(-68.0, 0.0, 0.0) if defeated else Vector3.ZERO
	visual_pivot.scale = Vector3.ONE


func _set_defense_pose(visual_pivot: Node3D) -> void:
	if visual_pivot == null:
		return
	visual_pivot.position = Vector3(0.0, -0.16, 0.0)
	visual_pivot.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	visual_pivot.scale = Vector3(0.94, 0.98, 0.94)


func _play_model_animation(view: Node3D, animation_name: String, speed_scale: float) -> void:
	var visual := view.get_node_or_null("ModelPivot/HumanModel") as Node3D
	if visual == null:
		return
	var animation_player := visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player == null:
		return
	if animation_player.has_animation(animation_name):
		animation_player.speed_scale = speed_scale
		animation_player.play(animation_name)
	elif animation_player.has_animation("idle"):
		animation_player.speed_scale = 1.0
		animation_player.play("idle")


func _show_action_label(view: Node3D, text_value: String, color: Color) -> void:
	var label := view.get_node_or_null("ActionLabel") as Label3D
	if label == null:
		return
	label.text = text_value
	label.modulate = color
	label.visible = true


func _hide_action_label(view: Node3D) -> void:
	var label := view.get_node_or_null("ActionLabel") as Label3D
	if label != null:
		label.visible = false
