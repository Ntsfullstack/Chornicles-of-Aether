extends SceneTree
## Đợt D (ram): ảnh HUD + các điểm làng dựng lười (cổng Rạn Nứt, Tháp, cột Bóng Ma, bảng Nâng Cấp, Bến Thuyền,
## Rương Chung) sau khi người chơi đi tới gần — để so sánh trước/sau khi dựng lười.
##   Godot --path . --resolution 1600x900 --script res://tools/_shot_waveD_ram.gd -- <thư mục> [tiền tố]

const GameScene := preload("res://prototype/prototype_main.tscn")


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveD-ram-%d.json" % OS.get_process_id())
	_run.call_deferred()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[shot] ", path)


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else OS.get_temp_dir()
	var pfx: String = args[1] if args.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(out)
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	if not game.booted:
		await game.boot_finished
	for i in 20:
		await process_frame
	game.daily.lantern_last_claim_unix = int(Time.get_unix_time_from_system()) - 2 * 3600
	game._daily_refresh()
	if pfx.begins_with("before"):
		# Tham chiếu "trước": icon gốc 512² như trước Đợt D.
		(game.daily_seven_button.get_child(0) as TextureRect).texture = load("res://assets/icons/game-icons/ui_levelup.svg")
		(game.season_button.get_child(0) as TextureRect).texture = load("res://assets/icons/game-icons/passive_eagle.svg")
		(game.daily_lantern_button.get_child(0) as TextureRect).texture = load("res://prototype/icons/items/lantern_star.png")
	for i in 5:
		await process_frame
	await _shot(out.path_join(pfx + "hud.png"))
	var spots := {"rift_gate": Vector3(-17.5, 0, -19.5), "spire_gate": Vector3(5.0, 0, -23.5),
		"ghost_post": Vector3(-29.0, 0, -22.5), "board": Vector3(3.3, 0, -6.6), "dock": Vector3(28.5, 0, 6.5),
		"stash": Vector3(-11.2, 0, 2.6)}
	for key: String in spots:
		var at: Vector3 = spots[key] + Vector3(0, 0, 6.0)
		game.player.global_position = at + Vector3(0, 0.9, 0)
		game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
		for i in 30:
			await process_frame
		await _shot(out.path_join(pfx + key + ".png"))
	print("[shot] lazy pending=", game.village_root.lazy_spots_pending() if game.village_root.has_method("lazy_spots_pending") else -1)
	game.queue_free()
	await process_frame
	quit(0)
