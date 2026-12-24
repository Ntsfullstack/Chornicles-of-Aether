extends SceneTree
## Wave D Visual QA (comprehensive):
## Captures all Wave D features for a given locale (--lang=vi / --lang=en) and resolution:
## 1. HUD icons (7-day, Season Pass, Lantern, Quest, Bag, Gear)
## 2. Lazily built village objects (Rift gate, Spire gate, Ghost arena post, Upgrade board, Expedition dock, Shared stash)
## 3. Shops (Rift gate + Shop button, Rift shop top + scrolled + sold-out + cannot-afford + owned + confirm dialog,
##           Ghost Arena + Shop button, Arena shop top + scrolled + sold-out + cannot-afford + owned)
## 4. Cosmetics (Pause menu button, Cosmetics popup 3 tabs with locked/owned/equipped,
##               ALL 8 HUD portrait frames, ALL 4 titles, ALL 7 auras under player's feet in village)
## 5. Season Pass rewards (levels naming cosmetics) & LiveOps Mail popup + claimed reward text (fake transport)
## 6. Account panel (online fake transport + Analytics toggle ON & OFF, offline)
## 7. Main menu (TÀI KHOẢN / ACCOUNT button + popup opened from main menu)
##
## Safe: SaveSystem.enabled = false + isolated temp root; zero real network requests (fake transport only).
## Usage:
##   Godot --path . --resolution 1600x900 --script res://tools/_shot_waveDqa_all.gd -- C:/tmp/waves/shots/waveD_qa --lang=en

const GameScene := preload("res://prototype/prototype_main.tscn")
const Cosmetics := preload("res://prototype/rpg/cosmetics.gd")
const CosmeticsPopup := preload("res://prototype/ui/cosmetics_popup.gd")
const AccountPanel := preload("res://prototype/net/account_panel.gd")
const NetClientScript := preload("res://prototype/net/net_client.gd")
const SeasonPassPopup := preload("res://prototype/ui/season_pass_popup.gd")
const Week := preload("res://prototype/net/week.gd")

var _tmp_root := ""


func _initialize() -> void:
	SaveSystem.enabled = false
	_tmp_root = OS.get_temp_dir().path_join("waveDqa-all-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	SaveSystem.configure_root(_tmp_root)
	_run.call_deferred()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[qa-shot] ", path)


func _close_popups(game: Node) -> void:
	for child: Node in game.popup_layer.get_children():
		game.popup_layer.remove_child(child)
		child.free()
	paused = false


func _fake_transport(_method: String, url: String, _headers: PackedStringArray, body: String) -> Dictionary:
	var path: String = url.trim_prefix("fake://liveops")
	if path == "/api/auth/device":
		return {"code": 200, "body": JSON.stringify({
			"ok": true, "account_id": "qa_acc", "session_token": "qa_tok", "recovery_code": "K7QX2MPA"
		})}
	if path == "/api/mail":
		var week_id: String = Week.current_week_id()
		var mail_list := [
			{
				"id": "m_top1",
				"title": "Quà Bảng Xếp Hạng Tuần %s" % week_id,
				"body": "Top 1% Rạn Nứt Aether Tuần",
				"meta": {"kind": "leaderboard", "week_id": week_id, "board": "rift_week", "class_id": "mage", "tier": "top1", "rank": 1, "total": 240},
				"rewards": [
					{"id": "avatar_frame_top1", "qty": 1},
					{"id": "aura_top1", "qty": 1},
					{"id": "stone_affix_lock", "qty": 5}
				]
			},
			{
				"id": "m_top5",
				"title": "Quà Bảng Xếp Hạng Tuần %s" % week_id,
				"body": "Top 5% Tháp Aether",
				"meta": {"kind": "leaderboard", "week_id": week_id, "board": "spire", "class_id": "rogue", "tier": "top5", "rank": 8, "total": 240},
				"rewards": [
					{"id": "avatar_frame_top5", "qty": 1},
					{"id": "aura_top5", "qty": 1},
					{"id": "stone_affix_lock", "qty": 3}
				]
			}
		]
		return {"code": 200, "body": JSON.stringify({"ok": true, "mail": mail_list})}
	if path == "/api/mail/claim":
		var parsed: Variant = JSON.parse_string(body)
		var mid: String = str((parsed as Dictionary).get("id", "")) if parsed is Dictionary else ""
		var rewards: Array = []
		if mid == "m_top1":
			rewards = [
				{"id": "avatar_frame_top1", "qty": 1},
				{"id": "aura_top1", "qty": 1},
				{"id": "stone_affix_lock", "qty": 5}
			]
		else:
			rewards = [
				{"id": "avatar_frame_top5", "qty": 1},
				{"id": "aura_top5", "qty": 1},
				{"id": "stone_affix_lock", "qty": 3}
			]
		return {"code": 200, "body": JSON.stringify({"ok": true, "rewards": rewards})}
	return {"code": 200, "body": JSON.stringify({"ok": true})}


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 and not args[0].begins_with("--") else "C:/tmp/waves/shots/waveD_qa"
	DirAccess.make_dir_recursive_absolute(out)
	var win: Vector2i = DisplayServer.window_get_size()
	var pfx: String = "%s_%dx%d_" % [Loc.current(), win.x, win.y]
	print("[qa] lang=%s viewport=%s window=%s" % [Loc.current(), root.get_visible_rect().size, win])

	var game: Node = GameScene.instantiate()
	root.add_child(game)
	if not game.booted:
		await game.boot_finished
	for i in 20:
		await process_frame

	var stats: CharacterStats = game.char_stats
	stats.player_name = "Lam"
	# Make lantern icon visible & glowing on HUD (like _shot_waveD_ram.gd)
	game.daily.lantern_last_claim_unix = int(Time.get_unix_time_from_system()) - 2 * 3600
	game._daily_refresh()
	for i in 8:
		await process_frame

	# ------------------------------------------------------------------ 1. HUD icons (128px)
	await _shot(out.path_join(pfx + "hud_icons.png"))

	# ------------------------------------------------------------------ 2. Lazily built village objects
	var pending_before: int = game.village_root.lazy_spots_pending() if game.village_root.has_method("lazy_spots_pending") else -1
	print("[qa] lazy_spots_pending before walking = ", pending_before)
	var spots := {
		"lazy_rift_gate": Vector3(-17.5, 0, -19.5),
		"lazy_spire_gate": Vector3(5.0, 0, -23.5),
		"lazy_ghost_post": Vector3(-29.0, 0, -22.5),
		"lazy_board": Vector3(3.3, 0, -6.6),
		"lazy_dock": Vector3(28.5, 0, 6.5),
		"lazy_stash": Vector3(-11.2, 0, 2.6)
	}
	for key: String in spots:
		var offset: Vector3 = Vector3(3.5, 0, -1.5) if key == "lazy_stash" else Vector3(0, 0, 6.0)
		var at: Vector3 = spots[key] + offset
		game.player.global_position = at + Vector3(0, 0.9, 0)
		game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
		for i in 30:
			await process_frame
		await _shot(out.path_join(pfx + key + ".png"))
	var pending_after: int = game.village_root.lazy_spots_pending() if game.village_root.has_method("lazy_spots_pending") else -1
	print("[qa] lazy_spots_pending after walking = ", pending_after)

	# Move back to village center for clean shots
	game.player.global_position = Vector3(0.0, 0.9, 0.0)
	game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
	for i in 10:
		await process_frame

	# ------------------------------------------------------------------ 3. Cosmetics popup & ALL HUD/aura combos (while level=1 so no level-up banner)
	# Reset account cosmetics so exactly 2 owned per kind (1 equipped + 1 owned) + rest locked -> all 3 states visible on 1st screen!
	SaveSystem.account_set(Cosmetics.ACCOUNT_KEY, {})
	for id: String in [
		"avatar_frame_top1", "avatar_frame_season_gold",
		"aura_top1", "aura_rift_violet",
		"title_season_legend", "title_rift_walker"
	]:
		Cosmetics.grant(id)
	Cosmetics.equip("frame", "avatar_frame_top1")
	Cosmetics.equip("aura", "aura_top1")
	Cosmetics.equip("title", "title_season_legend")
	await create_timer(0.25).timeout

	# 3a. Pause menu showing "Trang Phục & Hào Quang" button
	game._open_menu()
	await create_timer(0.35).timeout
	await _shot(out.path_join(pfx + "cos_pause_menu.png"))
	var cos_btn := game.popup_layer.find_child("CosmeticsButton", true, false) as Button
	if cos_btn != null:
		cos_btn.pressed.emit()
		await create_timer(0.4).timeout
		var cpop: Node = game.popup_layer.find_child("CosmeticsPopup", true, false)
		if cpop != null:
			(cpop.get_meta("select") as Callable).call("avatar_frame_top1")
			await create_timer(0.3).timeout
			await _shot(out.path_join(pfx + "cos_tab_frames.png"))
			(cpop.get_meta("show_tab") as Callable).call(1)
			(cpop.get_meta("select") as Callable).call("aura_top1")
			await create_timer(0.3).timeout
			await _shot(out.path_join(pfx + "cos_tab_auras.png"))
			(cpop.get_meta("show_tab") as Callable).call(2)
			(cpop.get_meta("select") as Callable).call("title_season_legend")
			await create_timer(0.3).timeout
			await _shot(out.path_join(pfx + "cos_tab_titles.png"))
	_close_popups(game)

	# 3b. ALL 8 HUD portrait frames, ALL 4 titles, ALL 7 auras under player's feet in village
	for id: String in Cosmetics.all_defs().keys():
		Cosmetics.grant(id)
	var combos := [
		["cos_combo1_bronze_mist_wanderer", "avatar_frame_season_bronze", "aura_season_mist", "title_season_wanderer"],
		["cos_combo2_silver_starfall_legend", "avatar_frame_season_silver", "aura_season_starfall", "title_season_legend"],
		["cos_combo3_gold_aether_riftwalker", "avatar_frame_season_gold", "aura_season_aether", "title_rift_walker"],
		["cos_combo4_top1_top1_duelist", "avatar_frame_top1", "aura_top1", "title_arena_duelist"],
		["cos_combo5_top5_top5_defaulttitle", "avatar_frame_top5", "aura_top5", ""],
		["cos_combo6_top10_violet_legend", "avatar_frame_top10", "aura_rift_violet", "title_season_legend"],
		["cos_combo7_rift_ember_riftwalker", "avatar_frame_rift", "aura_arena_ember", "title_rift_walker"],
		["cos_combo8_arena_noaura_duelist", "avatar_frame_arena", "", "title_arena_duelist"]
	]
	game.player.global_position = Vector3(0.0, 0.9, 1.5)
	game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 10.5, 12.0)
	for c: Array in combos:
		Cosmetics.equip("frame", str(c[1]))
		Cosmetics.equip("aura", str(c[2]))
		Cosmetics.equip("title", str(c[3]))
		game._update_progress_hud()
		for i in 12:
			await process_frame
		await _shot(out.path_join(pfx + str(c[0]) + ".png"))

	# ------------------------------------------------------------------ 4. Shops (Rift + Arena: all states, at level 32 so Rift gate opens!)
	SaveSystem.account_set(Cosmetics.ACCOUNT_KEY, {})
	stats.level = 32
	stats.invalidate_derived()
	game.player.refresh_stats(true)
	stats.add_item(ItemDB.get_item("rift_point"), 355)
	stats.add_item(ItemDB.get_item("arena_point"), 85)
	var shop: RefCounted = game.endgame_shop
	shop.buy(stats, "rift", "title_rift_walker")
	for i in 3:
		shop.buy(stats, "rift", "stone_affix_lock")
	shop.buy(stats, "arena", "title_arena_duelist")
	for i in 2:
		shop.buy(stats, "arena", "stone_affix_lock")
	for i in 5:
		shop.buy(stats, "arena", "frag_halberd_ur")

	# 4a. Rift gate popup with "Cửa Hàng" button
	game.aether_rift.open_gate()
	await create_timer(0.4).timeout
	await _shot(out.path_join(pfx + "shop_rift_gate.png"))
	# 4b. Rift shop top (cannot-afford, owned, sold-out, affordable)
	var gate_shop_btn := game.popup_layer.find_child("EndgameShopButton", true, false) as Button
	if gate_shop_btn != null:
		gate_shop_btn.pressed.emit()
		await create_timer(0.4).timeout
		await _shot(out.path_join(pfx + "shop_rift_top.png"))
		var rpop: Node = game.popup_layer.find_child("EndgameShopPopup", true, false)
		var rscroll := rpop.find_child("Scroll", true, false) as ScrollContainer
		rscroll.scroll_vertical = 10000
		await create_timer(0.3).timeout
		await _shot(out.path_join(pfx + "shop_rift_scrolled.png"))
		rscroll.scroll_vertical = 0
		var rbuy := rpop.find_child("Row_reforge_stone", true, false).find_child("Buy", true, false) as Button
		rbuy.pressed.emit()
		await create_timer(0.35).timeout
		await _shot(out.path_join(pfx + "shop_confirm.png"))
	_close_popups(game)

	# 4c. Ghost Arena popup with "Cửa Hàng" button + Arena shop top & scrolled
	game._liveops_open_ghost_arena()
	await create_timer(0.4).timeout
	await _shot(out.path_join(pfx + "shop_ghost_popup.png"))
	var arena_shop_btn := game.popup_layer.find_child("EndgameShopButton", true, false) as Button
	if arena_shop_btn != null:
		arena_shop_btn.pressed.emit()
		await create_timer(0.4).timeout
		await _shot(out.path_join(pfx + "shop_arena_top.png"))
		var apop: Node = game.popup_layer.find_child("EndgameShopPopup", true, false)
		var ascroll := apop.find_child("Scroll", true, false) as ScrollContainer
		ascroll.scroll_vertical = 10000
		await create_timer(0.3).timeout
		await _shot(out.path_join(pfx + "shop_arena_scrolled.png"))
	_close_popups(game)

	# ------------------------------------------------------------------ 5. Season rewards & Mail naming cosmetics
	var sp: RefCounted = game._season()
	sp.xp = 30000  # enough to preview high levels
	var spop: ModalPopup = SeasonPassPopup.open(game, sp, Callable(), 0, 0)
	await create_timer(0.35).timeout
	await _shot(out.path_join(pfx + "season_lv1.png"))
	var scroller: ScrollContainer = spop.get_meta("scroller") as ScrollContainer
	if scroller != null:
		scroller.scroll_horizontal = int(9 * (164.0 + 8.0))
		await create_timer(0.25).timeout
		await _shot(out.path_join(pfx + "season_lv10.png"))
		scroller.scroll_horizontal = int(19 * (164.0 + 8.0))
		await create_timer(0.25).timeout
		await _shot(out.path_join(pfx + "season_lv20_25.png"))
		scroller.scroll_horizontal = int(29 * (164.0 + 8.0))
		await create_timer(0.25).timeout
		await _shot(out.path_join(pfx + "season_lv30.png"))
		scroller.scroll_horizontal = int(39 * (164.0 + 8.0))
		await create_timer(0.25).timeout
		await _shot(out.path_join(pfx + "season_lv40.png"))
		scroller.scroll_horizontal = int(41 * (164.0 + 8.0))
		await create_timer(0.25).timeout
		await _shot(out.path_join(pfx + "season_lv50.png"))
	_close_popups(game)

	# LiveOps Mail popup + claim (fake transport)
	var lo: Node = game.liveops
	lo.net.transport = _fake_transport
	await lo.fetch_mail()
	await create_timer(0.35).timeout
	await _shot(out.path_join(pfx + "mail_popup.png"))
	var mpop: Node = game.popup_layer.find_child("LiveOpsMailPopup", true, false)
	if mpop != null:
		# Click first Claim button to show cosmetic reward names in combat_label
		for b: Node in mpop.find_children("*", "Button", true, false):
			var btn := b as Button
			if btn.theme_type_variation == &"PrimaryButton":
				btn.pressed.emit()
				break
		await create_timer(0.15).timeout
		print("[qa] combat_label after mail claim: ", game.combat_label.text)
		await _shot(out.path_join(pfx + "mail_claimed_in_popup.png"))
		_close_popups(game)
		# Trigger grant_rewards display cleanly over HUD too so text is unobstructed
		var lines: Array[String] = lo.grant_rewards([
			{"id": "avatar_frame_top1", "qty": 1},
			{"id": "aura_top1", "qty": 1},
			{"id": "title_season_legend", "qty": 1},
			{"id": "stone_affix_lock", "qty": 5}
		])
		print("[qa] grant_rewards lines: ", lines)
		game._show_combat_text(", ".join(PackedStringArray(lines)))
		await create_timer(0.1).timeout
		await _shot(out.path_join(pfx + "mail_claimed_toast.png"))

	# ------------------------------------------------------------------ 6. Account panel (online ON/OFF + offline)
	NetClientScript.set_analytics_enabled(true)
	var acc_pop: ModalPopup = AccountPanel.open(game, lo)
	await create_timer(0.4).timeout
	await _shot(out.path_join(pfx + "account_online_analytics_on.png"))
	var atoggle := acc_pop.find_child("AnalyticsToggle", true, false) as CheckButton
	if atoggle != null:
		atoggle.button_pressed = false
		await create_timer(0.25).timeout
		await _shot(out.path_join(pfx + "account_online_analytics_off.png"))
		atoggle.button_pressed = true
	_close_popups(game)

	lo.net.transport = Callable()
	lo.net.forget_session(true)
	AccountPanel.open(game, lo)
	await create_timer(0.35).timeout
	await _shot(out.path_join(pfx + "account_offline.png"))
	_close_popups(game)

	# ------------------------------------------------------------------ 7. Main Menu + TÀI KHOẢN popup
	game.queue_free()
	await create_timer(0.3).timeout
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	await create_timer(3.0).timeout
	await _shot(out.path_join(pfx + "main_menu.png"))
	var menu: Control = entry.layer.get_child(0) as Control
	var acc_btn: Button = menu.find_child("AccountButton", true, false) as Button if menu != null else null
	if acc_btn != null:
		acc_btn.pressed.emit()
		await create_timer(0.45).timeout
		await _shot(out.path_join(pfx + "main_menu_account.png"))
	quit(0)
