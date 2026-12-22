extends SceneTree
## Chụp Phòng Tập (CẦN cửa sổ): godot --path . --resolution 1920x1080 --script res://tools/_review_training.gd -- <thư_mục_ảnh>

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://training_review"
	DirAccess.make_dir_recursive_absolute(out)
	SaveSystem.path = OS.get_temp_dir().path_join("fantasty-training-review.json")
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	entry._finish_splash()
	await create_timer(0.5).timeout
	await _shot(out + "/0_menu.png")
	(entry.layer.get_child(0) as MainMenu).training_requested.emit()
	var game: Node = null
	while game == null or not bool(game.get("booted")):
		await process_frame
		game = entry.get_node_or_null("PrototypeMain")
	await create_timer(2.5).timeout
	await _shot(out + "/1_arena.png")
	game.player.skill(0)
	await create_timer(0.35).timeout
	await _shot(out + "/2_cast.png")
	game.training._toggle_panel()
	await create_timer(0.4).timeout
	await _shot(out + "/3_panel.png")
	game.training._toggle_panel()
	game._open_menu()
	await create_timer(0.5).timeout
	await _shot(out + "/4_pause_menu.png")
	SaveSystem.enabled = true
	quit(0)

func _shot(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
