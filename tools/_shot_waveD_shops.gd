extends SceneTree
## Wave D QA (shops): ảnh Cửa Hàng Rạn Nứt / Đấu Trường + popup cổng Rạn Nứt và Đấu Bóng Ma có nút "Cửa Hàng".
## Không đụng save thật (SaveSystem tắt, đường dẫn tạm → tài khoản chỉ trong bộ nhớ), không gọi mạng.
##   Godot --path . --resolution 1600x900 --script res://tools/_shot_waveD_shops.gd -- C:/tmp/waves/shots/waveD [--lang=en] [--i18n-extra=C:/tmp/waves/i18n/shops]

const GameScene := preload("res://prototype/prototype_main.tscn")


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveD-shops-%d.json" % OS.get_process_id())
	_run.call_deferred()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[shot] ", path)


func _close_popups(game: Node) -> void:
	for child: Node in game.popup_layer.get_children():
		game.popup_layer.remove_child(child)
		child.free()
	paused = false


func _extra_i18n() -> void:
	var dir := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--i18n-extra="):
			dir = arg.trim_prefix("--i18n-extra=")
	var code: String = Loc.current()
	if dir.is_empty() or code == "vi" or Loc._active == null:
		return
	var base: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/i18n/%s.json" % code))
	var extra: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(code + ".json")))
	if base is Dictionary and extra is Dictionary:
		(base as Dictionary).merge(extra, true)
		Loc._active.load_messages(base)


func _run() -> void:
	_extra_i18n()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 and not args[0].begins_with("--") else "C:/tmp/waves/shots/waveD"
	DirAccess.make_dir_recursive_absolute(out)
	var size: Vector2i = root.get_visible_rect().size as Vector2i
	var win: Vector2i = DisplayServer.window_get_size()
	var pfx: String = "%s_%dx%d_" % [Loc.current(), win.x, win.y]
	print("[shot] viewport ", size, " window ", win)
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout
	var stats: CharacterStats = game.char_stats
	stats.level = 32
	stats.player_name = "Lam"
	stats.invalidate_derived()
	game.player.refresh_stats(true)
	stats.add_item(ItemDB.get_item("rift_point"), 300)
	stats.add_item(ItemDB.get_item("arena_point"), 45)
	var shop: RefCounted = game.endgame_shop
	# Trạng thái mẫu: đã mua 2 đá khoá dòng tuần này, đã sở hữu danh hiệu Rạn Nứt.
	shop.buy(stats, "rift", "stone_affix_lock")
	shop.buy(stats, "rift", "stone_affix_lock")
	shop.buy(stats, "rift", "title_rift_walker")
	for i: int in 5:
		shop.buy(stats, "arena", "frag_halberd_ur")
	# 1. Cổng Rạn Nứt + nút Cửa Hàng
	var gate: Vector3 = Vector3(-17.5, 0.0, -19.5)
	game.player.global_position = gate + Vector3(1.8, 0.4, 2.6)
	game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
	await create_timer(0.5).timeout
	game.aether_rift.open_gate()
	await create_timer(0.5).timeout
	await _shot(out.path_join(pfx + "shops_rift_gate.png"))
	# 2. Cửa Hàng Rạn Nứt (mở từ nút trên cổng)
	(game.popup_layer.find_child("EndgameShopButton", true, false) as Button).pressed.emit()
	await create_timer(0.5).timeout
	await _shot(out.path_join(pfx + "shops_rift.png"))
	# 2b. Cuộn xuống cuối
	var popup: Node = game.popup_layer.find_child("EndgameShopPopup", true, false)
	var scroll := popup.find_child("Scroll", true, false) as ScrollContainer
	scroll.scroll_vertical = 10000
	await create_timer(0.3).timeout
	await _shot(out.path_join(pfx + "shops_rift_scrolled.png"))
	# 2c. Hộp xác nhận
	var buy := popup.find_child("Row_reforge_stone", true, false).find_child("Buy", true, false) as Button
	scroll.scroll_vertical = 0
	buy.pressed.emit()
	await create_timer(0.4).timeout
	await _shot(out.path_join(pfx + "shops_confirm.png"))
	_close_popups(game)
	# 3. Đấu Bóng Ma + nút Cửa Hàng
	game._liveops_open_ghost_arena()
	await create_timer(0.5).timeout
	await _shot(out.path_join(pfx + "shops_ghost_popup.png"))
	(game.popup_layer.find_child("EndgameShopButton", true, false) as Button).pressed.emit()
	await create_timer(0.5).timeout
	await _shot(out.path_join(pfx + "shops_arena.png"))
	_close_popups(game)
	quit(0)
