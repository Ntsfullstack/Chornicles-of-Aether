extends SceneTree
## Wave D QA (cosmetics): popup Trang Phục & Hào Quang (3 tab), HUD có khung + danh hiệu, hào quang dưới chân ở làng,
## màn chính có nút Tài Khoản + popup Tài Khoản mở từ đó.
## Không đụng save thật (SaveSystem tắt, đường dẫn tạm → tài khoản chỉ trong bộ nhớ), không gọi mạng.
##   Godot --path . --resolution 1600x900 --script res://tools/_shot_waveD_cosmetics.gd -- C:/tmp/waves/shots/waveD [--lang=en] [--i18n-extra=C:/tmp/waves/i18n/cosmetics]

const GameScene := preload("res://prototype/prototype_main.tscn")
const Cosmetics := preload("res://prototype/rpg/cosmetics.gd")
const CosmeticsPopup := preload("res://prototype/ui/cosmetics_popup.gd")


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveD-cosmetics-%d.json" % OS.get_process_id())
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
	var win: Vector2i = DisplayServer.window_get_size()
	var pfx: String = "%s_%dx%d_" % [Loc.current(), win.x, win.y]
	# Kho mẫu (chỉ trong bộ nhớ): vài món mùa + xếp hạng + cửa hàng, còn lại khoá.
	for id: String in ["avatar_frame_season_bronze", "avatar_frame_season_gold", "avatar_frame_top1", "avatar_frame_rift",
			"aura_season_mist", "aura_top1", "aura_rift_violet", "title_season_wanderer", "title_season_legend", "title_rift_walker"]:
		Cosmetics.grant(id)
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await create_timer(0.8).timeout
	var stats: CharacterStats = game.char_stats
	stats.player_name = "Lam"  # giữ cấp mặc định: đổi cấp sẽ bật banner Thành Tựu che nhân vật
	Cosmetics.equip("frame", "avatar_frame_top1")
	Cosmetics.equip("aura", "aura_top1")
	Cosmetics.equip("title", "title_season_legend")
	await create_timer(0.4).timeout
	# 1. HUD + hào quang ở làng (camera gần hơn một chút).
	game._update_progress_hud()
	await create_timer(1.2).timeout
	await _shot(out.path_join(pfx + "cosmetics_hud_aura.png"))
	# 1b. Hào quang khác + khung khác.
	Cosmetics.equip("aura", "aura_rift_violet")
	Cosmetics.equip("frame", "avatar_frame_season_gold")
	Cosmetics.equip("title", "title_rift_walker")
	await create_timer(0.8).timeout
	await _shot(out.path_join(pfx + "cosmetics_hud_aura_rift.png"))
	# 2. Popup 3 tab.
	var popup: ModalPopup = CosmeticsPopup.open(game, 0)
	(popup.get_meta("select") as Callable).call("avatar_frame_top1")
	await create_timer(0.6).timeout
	await _shot(out.path_join(pfx + "cosmetics_popup_frames.png"))
	(popup.get_meta("show_tab") as Callable).call(1)
	(popup.get_meta("select") as Callable).call("aura_top1")
	await create_timer(0.6).timeout
	await _shot(out.path_join(pfx + "cosmetics_popup_auras.png"))
	(popup.get_meta("show_tab") as Callable).call(2)
	await create_timer(0.6).timeout
	await _shot(out.path_join(pfx + "cosmetics_popup_titles.png"))
	_close_popups(game)
	# 3. Menu tạm dừng có nút vào.
	game._open_menu()
	await create_timer(0.6).timeout
	await _shot(out.path_join(pfx + "cosmetics_pause_menu.png"))
	_close_popups(game)
	game.queue_free()
	await create_timer(0.3).timeout
	# 4. Màn chính + Tài Khoản.
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	await create_timer(3.0).timeout
	await _shot(out.path_join(pfx + "cosmetics_main_menu.png"))
	var menu: Control = entry.layer.get_child(0) as Control
	var btn: Button = menu.find_child("AccountButton", true, false) as Button
	if btn != null:
		btn.pressed.emit()
		await create_timer(0.6).timeout
		await _shot(out.path_join(pfx + "cosmetics_main_menu_account.png"))
	quit(0)
