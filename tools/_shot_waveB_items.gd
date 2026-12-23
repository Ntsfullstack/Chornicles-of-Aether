extends SceneTree
## Wave B QA (B3 + B6 Itemization):
## - Build presets popup + marked branch in MartialTab (CharacterMenu tab 3)
## - Unlock Milestone card in CharacterMenu Equipment tab (tab 1, lv 12 -> lv 20 milestone)
## - UR weapon with unique_passive tooltip/detail in Bag tab (tab 0)
## - Affix-lock option in Hagan Forge (ShopMenu forge option 7) + "Đá Khóa Dòng" in Hagan Buy shop
## - Codex bonus panel in Journal/Bestiary tab (CharacterMenu tab 7)

const GameScene := preload("res://prototype/prototype_main.tscn")
const ItemsItemization := preload("res://prototype/rpg/itemization.gd")

func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveB-items-%d.json" % OS.get_process_id())
	_run.call_deferred()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[shot] ", path)

func _is_en() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--lang=en":
			return true
	return false

func _prefix() -> String:
	return "en_" if _is_en() else ""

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
	await create_timer(0.55).timeout

	# Configure rich CharacterStats for all itemization screens
	var stats: CharacterStats = game.char_stats
	stats.configure_character("barbarian")
	stats.level = 12
	stats.gold = 50000
	stats.add_item(ItemDB.get_item("ignaros_greatsword_ur"))
	var ur_entry: Dictionary = stats.inventory.back()
	ur_entry["appraised"] = true
	if (ur_entry.get("affixes", {}) as Dictionary).size() < 2:
		ur_entry["affixes"] = {"atk_percent": 8.0, "crit": 4.0, "hp_percent": 6.0}
	stats.add_item(ItemDB.get_item("eclipse_wand_ur"))
	stats.add_item(ItemDB.get_item("long_bow_ur"))
	stats.add_item(ItemDB.get_item("reforge_stone"), 5)
	stats.add_item(ItemDB.get_item(ItemsItemization.LOCK_STONE), 3)

	# Populate Bestiary, Fishing & Regions so Codex Bonus Panel displays active bonuses
	var species_count: int = 0
	for id: String in EnemyDB.ids():
		if str(EnemyDB.get_def(id).get("variant_of", "")).is_empty():
			stats.bestiary_kills[id] = 200
			species_count += 1
			if species_count >= 12:
				break
	var fish_count: int = 0
	for item: ItemData in ItemDB.all():
		if Fishing.is_catch(item.id):
			stats.fishing_catches[item.id] = 2
			fish_count += 1
			if fish_count >= 6:
				break
	stats.codex_regions_complete = 2
	stats.invalidate_derived()

	# ---- 1. Build presets popup + marked branch in MartialTab (tab 3) ----
	MartialTab.hint_build_id = ""
	MartialTab.school_id = ""
	var menu: CharacterMenu = CharacterMenu.open(game.popup_layer, stats, Callable(), 3)
	await create_timer(0.35).timeout
	var hint_btn: Button = menu.find_child("BuildHintButton", true, false) as Button
	if hint_btn != null:
		hint_btn.pressed.emit()
		await create_timer(0.35).timeout
		await _shot(out.path_join(pfx + "build_presets_popup.png"))
		var builds: Array = ItemsItemization.presets("barbarian")
		if not builds.is_empty():
			var mark_btn: Button = menu.find_child("MarkBuild_" + str(builds[0].id), true, false) as Button
			if mark_btn != null:
				mark_btn.pressed.emit()
				await create_timer(0.35).timeout
				await _shot(out.path_join(pfx + "build_presets_marked.png"))
	else:
		push_error("[items] BuildHintButton not found")
	_close_popups(game)

	# ---- 2. Unlock Milestone Card in CharacterMenu Equipment tab (tab 1) ----
	menu = CharacterMenu.open(game.popup_layer, stats, Callable(), 1)
	await create_timer(0.35).timeout
	await _shot(out.path_join(pfx + "charmenu_milestone_card.png"))
	_close_popups(game)

	# ---- 3. UR weapon with unique_passive detail/tooltip in Bag tab (tab 0) ----
	menu = CharacterMenu.open(game.popup_layer, stats, Callable(), 0)
	await create_timer(0.25).timeout
	menu._select_bag_entry(ur_entry)
	await create_timer(0.35).timeout
	var passive_lbl: Label = menu.find_child("UniquePassiveText", true, false) as Label
	print("[items] UniquePassiveText=", passive_lbl.text if passive_lbl != null else "MISSING")
	await _shot(out.path_join(pfx + "ur_weapon_passive_detail.png"))
	_close_popups(game)

	# ---- 4. Codex Bonus Panel in Journal Bestiary tab (tab 7) ----
	menu = CharacterMenu.open(game.popup_layer, stats, Callable(), 7)
	await create_timer(0.35).timeout
	var codex_panel: Control = menu.find_child("CodexBonusPanel", true, false) as Control
	print("[items] CodexBonusPanel found=", codex_panel != null)
	await _shot(out.path_join(pfx + "journal_codex_bonus.png"))
	_close_popups(game)

	# ---- 5a. Hagan Forge: Affix-Lock option (_forge_option = 7) ----
	var shop: ShopMenu = ShopMenu.open(game.popup_layer, stats, "forge")
	shop._forge_option = 7
	shop._selected = ur_entry
	shop._reforge_entry = ur_entry
	shop._affix_line = str((ur_entry["affixes"] as Dictionary).keys()[0])
	shop._refresh()
	await create_timer(0.35).timeout
	var lock_btn: Button = shop.find_child("LockRerollButton", true, false) as Button
	print("[items] LockRerollButton found=", lock_btn != null, " text=", lock_btn.text if lock_btn != null else "")
	await _shot(out.path_join(pfx + "hagan_shop_affix_lock.png"))
	# Also scroll the right detail pane down to verify the Affix Lock controls below the fold
	var scrolls: Array = shop.find_children("*", "ScrollContainer", true, false)
	for s: Node in scrolls:
		var sc: ScrollContainer = s as ScrollContainer
		if lock_btn != null and sc.is_ancestor_of(lock_btn):
			sc.scroll_vertical = 1200
	await create_timer(0.25).timeout
	await _shot(out.path_join(pfx + "hagan_shop_affix_lock_scrolled.png"))
	_close_popups(game)

	# ---- 5b. Bram Shop showing "Đá Khóa Dòng" (stone_affix_lock) ----
	var buy_shop: ShopMenu = ShopMenu.open(game.popup_layer, stats, "shop")
	await create_timer(0.35).timeout
	var scroll: ScrollContainer = buy_shop.find_child("*", true, false) as ScrollContainer
	for s: Node in buy_shop.find_children("*", "ScrollContainer", true, false):
		(s as ScrollContainer).scroll_vertical = 1200
	await create_timer(0.2).timeout
	await _shot(out.path_join(pfx + "hagan_shop_buy_lock_stone.png"))
	_close_popups(game)

	MartialTab.hint_build_id = ""
	MartialTab.hint_class_id = ""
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
