extends SceneTree
## Wave C QA: HUD crowding (tutorial_stage >= 2) at 1600x900 & 1280x720 (vi/en),
## plus Village Upgrade Popup (incl. garden harvest) & Expedition Popup (alt selection, 4h/8h, timer, ready claim) in vi & en.
## Uses isolated temp save root; never touches real save or network.

const GameScene := preload("res://prototype/prototype_main.tscn")
const VillageMeta := preload("res://prototype/rpg/village_meta.gd")

var _dir := ""


func _initialize() -> void:
	_dir = OS.get_temp_dir().path_join("waveCqa-vh-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(_dir)
	SaveSystem.configure_root(_dir)
	SaveSystem.enabled = true
	SaveSystem.boot()
	_run.call_deferred()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[shot] ", path)


func _fixture(cls: String, level: int, player_name: String) -> Dictionary:
	var stats := CharacterStats.new()
	stats.configure_character(cls)
	stats.level = level
	stats.player_name = player_name
	stats.gold = 2600
	stats.tutorial_stage = 4
	for pair: Array in [
		["ore_iron", 12], ["ore_copper", 9], ["ore_silver", 3], ["herb_silverleaf", 6],
		["bottle_empty", 2], ["herb_marshcap", 6], ["herb_emberroot", 4], ["realm_seed", 2],
		["shard_water", 3], ["gem_water", 1]
	]:
		stats.add_item(ItemDB.get_item(pair[0]), pair[1])
	return {
		"world_position": [2.0, 0.5, 8.0],
		"stats": stats.to_dict(),
		"quest_manager": {"states": {"ch1_intro": "rewarded"}, "progress": {}},
		"map_exploration": {},
	}


func _clear_popups(game: Node) -> void:
	for child: Node in game.popup_layer.get_children():
		game.popup_layer.remove_child(child)
		child.free()
	paused = false


func _clear_banners(game: Node) -> void:
	if game == null or game.hud_layer == null:
		return
	for child: Node in game.hud_layer.get_children():
		if child is PanelContainer and absf((child as Control).offset_left + 480.0) < 2.0:
			child.queue_free()


func _run() -> void:
	_extra_i18n()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 and not args[0].begins_with("--") else "C:/tmp/waves/shots/waveC_qa"
	DirAccess.make_dir_recursive_absolute(out)
	var lang: String = Loc.current()
	var size: Vector2i = DisplayServer.window_get_size()
	var res_tag: String = "%dx%d" % [size.x, size.y]
	var now: int = int(Time.get_unix_time_from_system())

	SaveSystem.select_slot(1)
	SaveSystem.save(_fixture("mage", 12, "Lam"))
	SaveSystem.select_slot(2)
	SaveSystem.save(_fixture("knight", 24, "Bram"))
	SaveSystem.select_slot(3)
	SaveSystem.save(_fixture("ranger", 18, "Kael"))
	SaveSystem.select_slot(0)
	var main: Dictionary = _fixture("rogue", 25, "Aren")
	main["village"] = {
		"levels": {"forge": 2, "garden": 2, "lighthouse": 3, "dock": 3},
		"garden_last_unix": now - 5 * 3600,
	}
	SaveSystem.save(main)
	SaveSystem.account_set(VillageMeta.ACCOUNT_KEY, {
		"trips": [
			{"slot": 2, "class": "knight", "name": "Bram", "level": 24, "start": now - 3 * 3600 - 1260, "hours": 8, "mult": 1.2, "seed": 4242},
			{"slot": 3, "class": "ranger", "name": "Kael", "level": 18, "start": now - 5 * 3600, "hours": 4, "mult": 1.2, "seed": 7777},
		],
		"pending_exp": {},
	})

	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await create_timer(0.8).timeout
	game.char_stats.tutorial_stage = 4
	if game.has_method("_apply_tutorial_hud"):
		game._apply_tutorial_hud()
	if game.get("daily") != null:
		game.daily.lantern_last_claim_unix = now - 3 * 3600
	if game.has_method("_season_refresh"):
		game._season_refresh()
	if game.has_method("_daily_refresh"):
		game._daily_refresh()
	_clear_banners(game)
	game._set_hud_visible(true)
	await create_timer(0.5).timeout

	# 1. HUD crowding at tutorial stage >= 2 (4)
	await _shot(out.path_join("%s_%s_qa_hud_crowding.png" % [lang, res_tag]))

	# 2. Popups at 1600x900
	if size.x >= 1500:
		game._village_open_upgrades()
		await create_timer(0.5).timeout
		await _shot(out.path_join("%s_qa_village_upgrade_popup.png" % lang))
		var upop: Node = game.popup_layer.find_child("VillageUpgradePopup", true, false)
		if upop != null:
			var harvest: Button = upop.find_child("Harvest", true, false)
			if harvest != null and not harvest.disabled:
				harvest.pressed.emit()
				await create_timer(0.5).timeout
				await _shot(out.path_join("%s_qa_village_upgrade_after_harvest.png" % lang))
		_clear_popups(game)
		_clear_banners(game)

		game._village_open_expedition()
		await create_timer(0.4).timeout
		var epop: Node = game.popup_layer.find_child("ExpeditionPopup", true, false)
		if epop != null:
			var alt: Button = epop.find_child("Alt1", true, false)
			if alt != null:
				alt.button_pressed = true
		await create_timer(0.4).timeout
		await _shot(out.path_join("%s_qa_village_expedition_popup.png" % lang))
		if epop != null:
			var h8: Button = epop.find_child("H8", true, false)
			if h8 != null and not h8.disabled:
				h8.button_pressed = true
				h8.pressed.emit()
				await create_timer(0.3).timeout
				await _shot(out.path_join("%s_qa_village_expedition_8h.png" % lang))
			var claim: Button = epop.find_child("Claim", true, false)
			if claim != null and not claim.disabled:
				claim.pressed.emit()
				await create_timer(0.5).timeout
				await _shot(out.path_join("%s_qa_village_expedition_after_claim.png" % lang))
		_clear_popups(game)

	game.free()
	await process_frame
	SaveSystem.enabled = false
	SaveSystem.configure_root("user://")
	_rmrf(_dir)
	Loc.shutdown()
	quit(0)


func _rmrf(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub: String in d.get_directories():
		_rmrf(dir.path_join(sub))
	for file: String in d.get_files():
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)


## fixC: --i18n-extra=<thư mục chứa <lang>.json> → gộp thêm bản dịch chưa merge (chỉ để chụp ảnh).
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
