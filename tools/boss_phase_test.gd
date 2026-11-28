extends SceneTree

func _initialize() -> void:
	SaveSystem.enabled = false
	var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.quest_manager.from_dict({"rewarded": true})
	scene._enter_dungeon()
	await process_frame
	# Dungeon có 2 phòng quái trước phòng boss: dọn sạch để mở phòng boss.
	for room in 2:
		for guard in scene.enemies.filter(func(e): return is_instance_valid(e) and bool(e.get_meta("dungeon_enemy", false))):
			guard.take_damage(99999.0, scene.player.global_position)
		await create_timer(1.0).timeout
	var bosses: Array = scene.enemies.filter(func(e): return is_instance_valid(e) and e.rank == "boss")
	if bosses.is_empty():
		push_error("boss room did not open")
		quit(1)
		return
	var boss: PrototypeEnemy = bosses[0]
	var phase_hits: Array[int] = []
	boss.phase_changed.connect(func(phase: int): phase_hits.append(phase))
	boss.take_damage(500.0, scene.player.global_position)
	await process_frame
	boss.take_damage(500.0, scene.player.global_position)
	await process_frame
	print("[boss_phase] phase=", boss.boss_phase, " events=", phase_hits, " attack=", boss.attack_damage)
	if boss.boss_phase < 3 or phase_hits.size() != 2:
		push_error("boss phases did not trigger at both thresholds")
		quit(1)
		return
	quit(0)
