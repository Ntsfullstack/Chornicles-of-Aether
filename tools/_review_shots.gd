extends SceneTree
## Chụp các màn mới để review: splash, story, chọn nhân vật, dungeon/boss.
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
	await create_timer(1.5).timeout
	await _shot(out.path_join("1_splash.png"))
	entry._begin_onboarding()
	await create_timer(1.0).timeout
	await _shot(out.path_join("2_story.png"))
	entry._show_character_select()
	await create_timer(1.5).timeout
	await _shot(out.path_join("3_select.png"))
	entry.queue_free()
	await create_timer(0.3).timeout
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	await create_timer(1.0).timeout
	s.quest_manager.from_dict({"rewarded": true})
	s._enter_dungeon()
	await create_timer(1.5).timeout
	await _shot(out.path_join("4_dungeon_room1.png"))
	for room in 2:
		for g in s.enemies.filter(func(e): return is_instance_valid(e) and bool(e.get_meta("dungeon_enemy", false))):
			g.take_damage(99999.0, s.player.global_position)
		await create_timer(1.0).timeout
	await create_timer(1.0).timeout
	await _shot(out.path_join("5_boss.png"))
	quit()
