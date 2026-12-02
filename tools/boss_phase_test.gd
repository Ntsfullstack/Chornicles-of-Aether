extends SceneTree

const Route := preload("res://tools/dungeon_test_route.gd")

func _initialize() -> void:
	SaveSystem.enabled = false
	var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.quest_manager.from_dict({"rewarded": true})
	scene._enter_dungeon()
	await process_frame
	Route.clear_guards(scene)
	Route.enter_large_room(scene)
	Route.clear_guards(scene)
	Route.enter_boss_room(scene)
	var bosses: Array = scene.enemies.filter(func(e): return is_instance_valid(e) and e.rank == "boss")
	if bosses.is_empty():
		push_error("boss room did not open")
		quit(1)
		return
	var boss: PrototypeEnemy = bosses[0]
	var phase_hits: Array[int] = []
	boss.phase_changed.connect(func(phase: int): phase_hits.append(phase))
	# Đẩy máu boss qua đúng hai ngưỡng (65% và 30%) theo tỉ lệ, không theo lượng cố định.
	boss._apply_damage(boss.health - boss.maximum_health * 0.6, false)
	await process_frame
	boss._apply_damage(boss.health - boss.maximum_health * 0.25, false)
	await process_frame
	print("[boss_phase] phase=", boss.boss_phase, " events=", phase_hits, " attack=", boss.attack_damage)
	if boss.boss_phase < 3 or phase_hits.size() != 2:
		push_error("boss phases did not trigger at both thresholds")
		quit(1)
		return
	quit(0)
