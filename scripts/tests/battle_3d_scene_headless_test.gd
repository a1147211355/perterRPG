# PAUSED（2026-08-06）：本测试引用的 res://scenes/battle/debug_5v3_battle_3d.tscn 已被 TASK_074 清理，旧 3D 战斗表现层回归待新场景重建后恢复（见 PROJECT_STATUS）；当前不运行不删除，保留恢复路径。
# 不视为活动回归：运行会因场景缺失失败，属预期。
extends SceneTree


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var packed := load("res://scenes/battle/debug_5v3_battle_3d.tscn") as PackedScene
	if packed == null:
		_fail("3D 战斗场景资源无法加载")
		return
	var scene := packed.instantiate() as Node3D
	if scene == null:
		_fail("3D 战斗场景实例化失败")
		return
	root.add_child(scene)
	await process_frame
	await process_frame

	var coordinator := scene.get_node_or_null("BattleCoordinator") as BattleCoordinator
	var camera := scene.get_node_or_null("BattleCamera") as Camera3D
	var actors_root := scene.get_node_or_null("Actors") as Node3D
	var player_slots := scene.get_node_or_null("FormationAnchors/PlayerSlots") as Node3D
	var enemy_slots := scene.get_node_or_null("FormationAnchors/EnemySlots") as Node3D
	if coordinator == null or coordinator.session == null or camera == null or actors_root == null or player_slots == null or enemy_slots == null:
		_fail("3D 战斗场景核心节点或战斗会话缺失")
		return
	if coordinator.get_player_actors().size() != 5 or coordinator.get_enemy_actors().size() != 3:
		_fail("3D 战斗场景不是五对三")
		return
	if actors_root.get_child_count() != 8:
		_fail("3D 战斗场景没有生成八个真人模型视图")
		return

	var enemy_screen_x := 0.0
	var player_screen_x := 0.0
	var enemy_slot_screen_x: Array[float] = []
	var enemy_slot_screen_y: Array[float] = []
	var player_slot_screen_x: Array[float] = []
	var player_slot_screen_y: Array[float] = []
	for index in range(3):
		var enemy_slot := enemy_slots.get_node_or_null("Slot%02d" % index) as Marker3D
		if enemy_slot == null:
			_fail("敌方站位锚点缺失")
			return
		var enemy_screen_position := camera.unproject_position(enemy_slot.global_position)
		var enemy_x := enemy_screen_position.x
		enemy_screen_x += enemy_x
		enemy_slot_screen_x.append(enemy_x)
		enemy_slot_screen_y.append(enemy_screen_position.y)
	for index in range(5):
		var player_slot := player_slots.get_node_or_null("Slot%02d" % index) as Marker3D
		if player_slot == null:
			_fail("我方站位锚点缺失")
			return
		var player_screen_position := camera.unproject_position(player_slot.global_position)
		var player_x := player_screen_position.x
		player_screen_x += player_x
		player_slot_screen_x.append(player_x)
		player_slot_screen_y.append(player_screen_position.y)
	enemy_screen_x /= 3.0
	player_screen_x /= 5.0
	if enemy_screen_x >= player_screen_x:
		_fail("屏幕左右关系错误：敌方没有稳定位于左侧")
		return
	var viewport_rect := camera.get_viewport().get_visible_rect()
	for screen_x in enemy_slot_screen_x:
		if screen_x < viewport_rect.position.x + 40.0 or screen_x > viewport_rect.end.x - 40.0:
			_fail("敌方槽位贴近或超出屏幕边界")
			return
	for screen_x in player_slot_screen_x:
		if screen_x < viewport_rect.position.x + 40.0 or screen_x > viewport_rect.end.x - 40.0:
			_fail("我方槽位贴近或超出屏幕边界")
			return
	if _screen_span(enemy_slot_screen_y) < 24.0:
		_fail("敌方槽位纵深跨度过小，仍然接近同一水平线")
		return
	if _screen_span(player_slot_screen_y) < 24.0:
		_fail("我方槽位纵深跨度过小，仍然接近同一水平线")
		return
	for index in range(1, enemy_slot_screen_x.size()):
		if enemy_slot_screen_x[index] >= enemy_slot_screen_x[index - 1]:
			_fail("敌方槽位屏幕顺序错误：没有从中心向左展开")
			return
		if enemy_slot_screen_x[index - 1] - enemy_slot_screen_x[index] < 58.0:
			_fail("敌方横列间距过小，仍然存在挤在一起的问题")
			return
	for index in range(1, player_slot_screen_x.size()):
		if player_slot_screen_x[index] <= player_slot_screen_x[index - 1]:
			_fail("我方槽位屏幕顺序错误：没有从中心向右展开")
			return
		if player_slot_screen_x[index] - player_slot_screen_x[index - 1] < 58.0:
			_fail("我方五人横列间距过小，仍然存在挤在一起的问题")
			return

	for view_value in actors_root.get_children():
		var view := view_value as Node3D
		if view == null or view.get_node_or_null("ModelPivot/HumanModel") == null \
			or view.get_node_or_null("Nameplate") == null \
			or view.get_node_or_null("StatusLabel") == null:
			_fail("真人模型视图缺少模型、姓名或状态节点")
			return
		if view.find_children("*", "GeometryInstance3D", true, false).is_empty():
			_fail("真人模型视图没有可渲染的 3D 几何体")
			return

	var battle_screen := scene.get_node_or_null("BattleScreen") as Control
	if battle_screen == null or battle_screen.find_child("EnemyStatusPanel", true, false) == null \
		or battle_screen.find_child("PlayerStatusPanel", true, false) == null \
		or battle_screen.find_child("CommandPanel", true, false) == null:
		_fail("3D 战斗 UI 叠层缺少敌我状态或指令面板")
		return

	print("BATTLE_3D_SCENE_TEST_PASS")
	print("actors=%d enemy_screen_x=%.1f player_screen_x=%.1f enemy_slots=%s enemy_y=%s player_slots=%s player_y=%s" % [actors_root.get_child_count(), enemy_screen_x, player_screen_x, str(enemy_slot_screen_x), str(enemy_slot_screen_y), str(player_slot_screen_x), str(player_slot_screen_y)])
	scene.queue_free()
	quit(0)


func _screen_span(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var minimum := values[0]
	var maximum := values[0]
	for value in values:
		minimum = minf(minimum, value)
		maximum = maxf(maximum, value)
	return maximum - minimum


func _fail(message: String) -> void:
	push_error("battle_3d_scene_headless_test: " + message)
	quit(1)
