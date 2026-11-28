extends SceneTree
## Review luồng mới: splash, menu, story, chọn nhân vật, HUD nhiệm vụ, boss telegraph.
func _initialize() -> void:
	SaveSystem.enabled = false
	_run.call_deferred()
func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	await create_timer(1.0).timeout
	await _shot(out.path_join("1_splash.png"))
	await create_timer(2.2).timeout
	await _shot(out.path_join("2_menu.png"))
	entry._begin_onboarding()
	await create_timer(0.8).timeout
	await _shot(out.path_join("3_story.png"))
	entry._show_character_select()
	await create_timer(1.2).timeout
	await _shot(out.path_join("4_select.png"))
	entry.queue_free()
	await create_timer(0.3).timeout
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	await create_timer(2.0).timeout
	await _shot(out.path_join("5_hud.png"))
	s.player.global_position = Vector3(-14, 0.6, 14)
	await create_timer(1.5).timeout
	await _shot(out.path_join("6_hud_moved.png"))
	s.quest_manager.from_dict({"rewarded": true})
	if s.has_method("_enter_dungeon"):
		s._enter_dungeon()
	await create_timer(1.0).timeout
	for room in 2:
		for g in s.enemies.filter(func(e): return is_instance_valid(e) and bool(e.get_meta("dungeon_enemy", false))):
			g.take_damage(99999.0, s.player.global_position)
		await create_timer(1.2).timeout
	await create_timer(2.5).timeout
	await _shot(out.path_join("7_boss_a.png"))
	await create_timer(1.0).timeout
	await _shot(out.path_join("8_boss_b.png"))
	var boss = s.enemies.filter(func(e): return is_instance_valid(e) and e.rank == "boss")
	if not boss.is_empty():
		boss[0].take_damage(boss[0].maximum_health * 0.7, s.player.global_position)
	await create_timer(3.0).timeout
	await _shot(out.path_join("9_boss_phase3.png"))
	await create_timer(1.2).timeout
	await _shot(out.path_join("10_boss_phase3b.png"))
	quit()
