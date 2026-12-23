extends SceneTree
## Wave A QA: 7-day popup (Day 1, Day 7 ready, Day 7 pick-2 dialog), Lantern popup (2h accumulated),
## Glowing Lighthouse Lantern post in village plaza (-9, 0, 1.2), Bounty Board ("Ủy Thác Ngày x/3"),
## Dungeon Gate ("x2 Hôm nay"), and Hagan Forge ("Miễn phí lần đầu").

const GameScene := preload("res://prototype/prototype_main.tscn")

func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveA-daily-%d.json" % OS.get_process_id())
	_run.call_deferred()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[shot] ", path)

func _prefix() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--lang=en":
			return "en_"
	return ""

func _close_popups(game: Node) -> void:
	for child: Node in game.popup_layer.get_children():
		game.popup_layer.remove_child(child)
		child.free()
	paused = false

func _run() -> void:
	_extra_i18n()
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var pfx: String = _prefix()

	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout
	var stats: CharacterStats = game.char_stats
	var daily: RefCounted = game.daily

	# ---- 6a. 7-Day Popup (Day 1 state) ----
	game._daily_open_seven_day()
	await create_timer(0.25).timeout
	await _shot(out.path_join(pfx + "seven_day_day1.png"))
	_close_popups(game)

	# ---- 6b. 7-Day Popup (Day 7 ready, Days 1-2 claimed) + Day 7 pick-2 dialog ----
	daily.login_days_count = 7
	daily.seven_day_claimed.clear()
	daily.seven_day_claimed.append(1)
	daily.seven_day_claimed.append(2)
	game._daily_refresh()
	game._daily_open_seven_day()
	await create_timer(0.25).timeout
	await _shot(out.path_join(pfx + "seven_day_day7_ready.png"))

	var popup: Node = game.popup_layer.get_node_or_null("SevenDayPopup")
	var day7_btn: Button = popup.find_child("Day7", true, false).find_child("Claim", true, false) if popup != null else null
	if day7_btn != null:
		day7_btn.pressed.emit()
		await create_timer(0.25).timeout
		# Toggle 1st pick to verify counter ("Đã chọn 1/2")
		var picker: Node = game.popup_layer.get_node_or_null("SevenDayPicker")
		if picker != null:
			var picks: Array = picker.find_children("Pick_*", "Button", true, false)
			if picks.size() > 0:
				(picks[0] as Button).button_pressed = true
		await create_timer(0.15).timeout
		await _shot(out.path_join(pfx + "seven_day_picker.png"))
	_close_popups(game)

	# ---- 6c. Lantern Popup (2 hours accumulated) ----
	daily.lantern_last_claim_unix = int(Time.get_unix_time_from_system()) - 7200
	game._daily_refresh()
	await create_timer(0.2).timeout
	game._daily_open_lantern()
	await create_timer(0.25).timeout
	await _shot(out.path_join(pfx + "lantern_popup.png"))
	_close_popups(game)

	# ---- 7. Glowing Lighthouse Lantern Post in Village Plaza (-9, 0, 1.2) ----
	# Place player slightly SE so camera (+Z looking -Z) frames the glowing lantern post + golden aura + HUD Đèn icon
	game.player.global_position = Vector3(-7.0, 0.5, 2.8)
	game.player.rotation.y = 0.65
	if game.camera_rig != null:
		game.camera_rig.global_position = Vector3(-8.2, 6.2, 10.5)
	await create_timer(0.8).timeout
	print("[daily] lantern_glowing=", game.village_root.lantern_glowing(), " hud_lantern_btn=", game.daily_lantern_button.visible)
	await _shot(out.path_join(pfx + "lantern_post_plaza.png"))

	# ---- 8a. Bounty Board Popup ("Ủy Thác Ngày x/3") ----
	var boards: Node = game.bounty_boards
	var region: String = boards.defs.keys()[0]
	# Turn in 1 contract so it shows 1/3 progress
	var list: Array = boards.ensure_contracts(region)
	(list[0] as Dictionary)["progress"] = int((list[0] as Dictionary)["count"])
	boards.turn_in(region, 0)
	boards.open(region)
	await create_timer(0.25).timeout
	await _shot(out.path_join(pfx + "bounty_board_popup.png"))
	_close_popups(game)

	# ---- 8b. Dungeon Gate Popup ("x2 Hôm nay") ----
	var dungeon: InstanceDungeon = game.instance_dungeon
	var dkey: String = dungeon.defs.keys()[0]
	stats.level = int(dungeon.defs[dkey]["level"])
	stats.invalidate_derived()
	dungeon.confirm(dkey)
	await create_timer(0.25).timeout
	await _shot(out.path_join(pfx + "dungeon_gate_popup.png"))
	_close_popups(game)

	# ---- 9. Hagan Forge ("Miễn phí lần đầu") ----
	stats.gold = 0
	stats.ftue_flags.erase("free_forge_used")
	var weapon: Variant = stats.equipped.get("weapon")
	if weapon is Dictionary:
		weapon["plus"] = 0
	var shop: ShopMenu = ShopMenu.open(game.popup_layer, stats, "forge")
	await create_timer(0.35).timeout
	print("[daily] free_forge_note=", shop.find_child("FreeForgeNote", true, false) != null)
	await _shot(out.path_join(pfx + "hagan_forge_free.png"))
	_close_popups(game)

	game.queue_free()
	await process_frame
	quit()

## QA: --i18n-extra=<thư mục chứa <lang>.json> → gộp thêm bản dịch chưa merge vào data/i18n (chỉ để chụp ảnh).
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
		print("[i18n-extra] merged ", (extra as Dictionary).size(), " keys from ", dir)
