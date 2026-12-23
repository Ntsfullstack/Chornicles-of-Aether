extends SceneTree
## Wave B QA (B2 Multi-slot save): Main menu with "ĐỔI NHÂN VẬT", Character Slots screen
## (3 used + 2 empty, empty selected, delete-confirm), village shared stash chest, SharedStashPopup.
## Never touches user:// real save (uses temp dir via SaveSystem.configure_root).

const GameScene := preload("res://prototype/prototype_main.tscn")
const SharedStash := preload("res://prototype/rpg/shared_stash.gd")
const SharedStashPopup := preload("res://prototype/ui/shared_stash_popup.gd")

var _base := ""

func _initialize() -> void:
	SaveSystem.enabled = false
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

func _fixture(cls: String, level: int, player_name: String, region_pos: Array = [2.0, 0.5, 8.0]) -> Dictionary:
	var stats := CharacterStats.new()
	stats.configure_character(cls)
	stats.level = level
	stats.player_name = player_name
	stats.gold = 2500
	stats.add_item(ItemDB.get_item("martial_tome_fragment"), 4)
	var starter: String = str(CharacterDB.get_def(cls).get("starter_item", "dagger_traveler"))
	stats.equip_new(ItemDB.get_item(starter))
	return {
		"world_position": region_pos,
		"stats": stats.to_dict(),
		"quest_manager": {"states": {"ch1_intro": "rewarded"}, "progress": {}},
		"story_complete": false,
		"coast_claims": {},
		"map_exploration": {},
	}

func _run() -> void:
	_extra_i18n()
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var pfx: String = _prefix()
	var en: bool = _is_en()

	_base = OS.get_temp_dir().path_join("waveB-slots-%d" % OS.get_process_id())
	_rmrf(_base)
	DirAccess.make_dir_recursive_absolute(_base)
	SaveSystem.configure_root(_base)
	SaveSystem.enabled = true
	SaveSystem.boot()

	# Populate 3 distinct slots (Mage Lv35, Barbarian Lv62, Ranger Lv18) + leave slots 3 & 4 empty
	SaveSystem.select_slot(0)
	SaveSystem.save(_fixture("mage", 35, "Lam", [2.0, 0.5, 8.0]))
	SaveSystem.select_slot(1)
	SaveSystem.save(_fixture("barbarian", 62, "Gorn", [2.0, 0.5, 8.0]))
	SaveSystem.select_slot(2)
	SaveSystem.save(_fixture("ranger", 18, "Sy", [2.0, 0.5, 8.0]))
	# Select slot 1 as active so preview shows Barbarian Lv62
	SaveSystem.select_slot(1)
	SaveSystem.configure_root(_base)

	# ---- 1. Main menu with "ĐỔI NHÂN VẬT" ----
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	await create_timer(0.25).timeout
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	entry.overlay.gui_input.emit(touch)
	await create_timer(0.45).timeout
	var menu := entry.layer.get_child(0) as MainMenu
	if menu != null:
		print("[slots] main_menu switch_button.visible=", menu.switch_button.visible, " text=", menu.switch_button.text)
	await _shot(out.path_join(pfx + "main_menu_switch.png"))

	# ---- 2. Character Slots screen (3 used + 2 empty) ----
	if menu != null:
		menu.switch_button.pressed.emit()
	await create_timer(0.85).timeout
	var screen: Control = entry.layer.get_node_or_null("CharacterSlots")
	if screen == null:
		push_error("CharacterSlots screen did not open")
	else:
		await _shot(out.path_join(pfx + "slots_screen.png"))

		# ---- 2b. Empty slot selected ----
		if not en:
			var cards: Node = screen.find_child("SlotCards", true, false)
			if cards != null and cards.has_node("Slot3"):
				(cards.get_node("Slot3") as Button).pressed.emit()
				await create_timer(0.3).timeout
				await _shot(out.path_join(pfx + "slots_empty_selected.png"))
				# Switch back to Slot1 for delete confirm
				(cards.get_node("Slot1") as Button).pressed.emit()
				await create_timer(0.4).timeout

		# ---- 2c. Delete-confirm state ----
		var del_btn: Button = screen.find_child("DeleteButton", true, false) as Button
		if del_btn != null:
			del_btn.pressed.emit()
			await create_timer(0.3).timeout
			await _shot(out.path_join(pfx + "slots_delete_confirm.png"))

	entry.queue_free()
	await process_frame
	await process_frame

	# ---- 3. Shared stash chest in village + SharedStashPopup ----
	SaveSystem.configure_root(_base)
	SaveSystem.enabled = true
	SaveSystem.boot()
	SaveSystem.select_slot(1)
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout

	# Prepare items in bag & stash so popup looks realistic and rich
	var stats: CharacterStats = game.char_stats
	stats.add_item(ItemDB.get_item("class_bow"))
	var bow: Dictionary = stats.inventory.back()
	bow["plus"] = 3
	bow["affixes"] = {"atk_percent": 5.0, "crit": 2.5}
	bow["appraised"] = true
	stats.add_item(ItemDB.get_item("ignaros_greatsword_ur"))
	stats.add_item(ItemDB.get_item("martial_tome_fragment"), 8)
	stats.add_item(ItemDB.get_item("reforge_stone"), 4)
	stats.add_item(ItemDB.get_item("stone_affix_lock"), 2)
	stats.add_item(ItemDB.get_item("cloak_moss"))
	# Deposit 3 items into Shared Stash
	SharedStash.deposit(stats, bow)
	for entry_item: Dictionary in stats.inventory.duplicate():
		if entry_item.item.id == "martial_tome_fragment":
			SharedStash.deposit(stats, entry_item, 5)
			break
	for entry_item: Dictionary in stats.inventory.duplicate():
		if entry_item.item.id == "reforge_stone":
			SharedStash.deposit(stats, entry_item, 2)
			break

	# 3a. Shared stash chest in village at (-11.2, 0, 2.6)
	if not en:
		var chest: Node3D = game.village_root.shared_stash_chest
		var chest_pos: Vector3 = chest.global_position if chest != null else Vector3(-11.2, 0.0, 2.6)
		print("[slots] shared_stash_chest at=", chest_pos)
		game.player.global_position = chest_pos + Vector3(1.6, 0.4, 1.5)
		game.player.rotation.y = atan2(chest_pos.x - game.player.global_position.x, chest_pos.z - game.player.global_position.z)
		if game.camera_rig != null:
			game.camera_rig.global_position = chest_pos + Vector3(1.2, 6.2, 8.2)
		await create_timer(0.75).timeout
		await _shot(out.path_join(pfx + "village_shared_stash_chest.png"))

	# 3b. SharedStashPopup with items
	SharedStashPopup.open(game)
	await create_timer(0.35).timeout
	await _shot(out.path_join(pfx + "shared_stash_popup.png"))

	game.queue_free()
	await process_frame
	SaveSystem.enabled = false
	SaveSystem.configure_root("user://")
	_rmrf(_base)
	quit()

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
