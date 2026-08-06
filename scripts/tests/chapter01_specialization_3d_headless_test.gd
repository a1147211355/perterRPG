extends SceneTree

const SCENE_PATH := "res://scenes/battle/chapter01_specialization_validation_5v3_3d.tscn"
const EXPECTED_SPECS := [
	"spec.xuange.zhenyue",
	"spec.xuange.pojun",
	"spec.tianlu.wulei",
	"spec.tianlu.xuanzhao",
	"spec.lingqi.ciyou",
]


func _initialize() -> void:
	call_deferred("_run_test")


func _run_test() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		_fail("第一章专精验证 3D 场景无法加载")
		return
	var scene := packed.instantiate() as Node3D
	if scene == null:
		_fail("第一章专精验证 3D 场景实例化失败")
		return
	root.add_child(scene)
	await process_frame
	await process_frame

	var battle_scene := scene.get_node_or_null("Chapter01SpecializationBattlePresentation") as Node3D
	var coordinator := scene.get_node_or_null("Chapter01SpecializationBattlePresentation/BattleCoordinator") as BattleCoordinator
	if battle_scene == null or coordinator == null or coordinator.session == null:
		_fail("第一章专精验证 3D 子场景或战斗会话缺失")
		return
	if coordinator.encounter_path != "res://data/encounters/chapter01_specialization_validation_5v3.json":
		_fail("3D 场景没有使用第一章专精验证 encounter")
		return
	if coordinator.get_player_actors().size() != 5 or coordinator.get_enemy_actors().size() != 3:
		_fail("第一章专精验证 3D 场景不是五对三")
		return
	for index in range(EXPECTED_SPECS.size()):
		var actor := coordinator.get_player_actors()[index]
		if actor.data.specialization_id != EXPECTED_SPECS[index]:
			_fail("3D 场景角色专精顺序错误: " + actor.data.specialization_id)
			return

	var actors_root := battle_scene.get_node_or_null("Actors") as Node3D
	var battle_screen := battle_scene.get_node_or_null("BattleScreen") as Control
	if actors_root == null or actors_root.get_child_count() != 8:
		_fail("第一章专精验证 3D 场景没有生成八个角色视图")
		return
	if battle_screen == null or battle_screen.find_child("CommandPanel", true, false) == null:
		_fail("第一章专精验证 3D 场景缺少指令面板")
		return

	print("CHAPTER01_SPECIALIZATION_3D_TEST_PASS")
	print("actors=%d encounter=%s" % [actors_root.get_child_count(), coordinator.encounter_path])
	scene.queue_free()
	quit(0)


func _fail(message: String) -> void:
	push_error("chapter01_specialization_3d_headless_test: " + message)
	quit(1)
