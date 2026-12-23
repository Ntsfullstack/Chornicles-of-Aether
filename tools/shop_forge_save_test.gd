extends SceneTree
## Test Cửa hàng, Lò rèn, Lưu/Tải. Chạy có cửa sổ (chụp ảnh):
##   godot --path . --resolution 1920x1080 --script res://tools/shop_forge_save_test.gd -- <out_dir>
## Save thật của người chơi được sao lưu và khôi phục sau test.

func _initialize() -> void:
	_run.call_deferred()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	# Save v2 (Đợt B2): test lưu vào file tạm biệt lập — không bao giờ chạm khay nhân vật thật trong user://.
	SaveSystem.path = OS.get_temp_dir().path_join("shop-forge-save-%d.json" % OS.get_process_id())
	# Sao lưu save thật ra file riêng. Nếu lần chạy trước bị treo giữa chừng, khôi phục từ đó trước.
	const BACKUP := "user://prototype_save.test_backup.json"
	const NO_SAVE := "__no_save__"
	if FileAccess.file_exists(BACKUP):
		var leftover := FileAccess.get_file_as_string(BACKUP)
		SaveSystem.wipe()
		if leftover != NO_SAVE:
			FileAccess.open(SaveSystem.path, FileAccess.WRITE).store_string(leftover)
		print("[recover] khôi phục save từ lần test bị ngắt")
	var backup := ""
	if FileAccess.file_exists(SaveSystem.path):
		backup = FileAccess.get_file_as_string(SaveSystem.path)
	FileAccess.open(BACKUP, FileAccess.WRITE).store_string(backup if backup != "" else NO_SAVE)
	SaveSystem.wipe()
	SaveSystem.enabled = true
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	await create_timer(0.8).timeout
	var st: CharacterStats = s.char_stats
	st.gold = 600
	st.add_item(ItemDB.get_item("ore_iron"), 6)
	st.add_item(ItemDB.get_item("ore_copper"), 2)
	# Cửa hàng
	var gold0 := st.gold
	print("[buy compass] ok=", st.buy(ItemDB.get_item("compass_aether"), 380), " gold ", gold0, "->", st.gold)
	for e in st.inventory.duplicate():
		if e.item.id == "axe_terracotta":
			st.sell(e)
			break
	print("[sell axe] gold=", st.gold, " axe_left=", st.count_of("axe_terracotta"))
	# NPC & nút tương tác
	s.player.global_position = Vector3(9.2, 0.65, 1.2)
	await create_timer(0.4).timeout
	print("[npc prompt] visible=", s.npc_prompt.visible, " text='", s.npc_prompt.text, "'")
	# NPC giờ nói chuyện trước khi mở cửa hàng: mở thẳng cửa hàng như sau đoạn thoại.
	s._open_shop("shop")
	await create_timer(0.6).timeout
	await _shot(out.path_join("1_shop.png"))
	s.shop_menu._tab = 1
	s.shop_menu._refresh()
	await create_timer(0.3).timeout
	await _shot(out.path_join("2_shop_sell.png"))
	s.shop_menu.queue_free()
	await create_timer(0.3).timeout
	# Lò rèn
	var dagger: Dictionary = st.equipped.weapon
	var atk0: float = st.derived().atk
	print("[forge cost +1] ", CharacterStats.upgrade_cost(dagger))
	print("[forge] ok1=", st.upgrade(dagger), " ok2=", st.upgrade(dagger), " plus=", dagger.plus, " atk ", atk0, "->", st.derived().atk, " iron_left=", st.count_of("ore_iron"), " gold=", st.gold)
	s.player.global_position = Vector3(-12.4, 0.65, 6.0)
	await create_timer(0.4).timeout
	print("[npc prompt] text='", s.npc_prompt.text, "'")
	s._open_shop("forge")
	await create_timer(0.6).timeout
	await _shot(out.path_join("3_forge.png"))
	s.shop_menu.queue_free()
	await create_timer(0.3).timeout
	# Lưu → tải lại
	st.add_exp(150)
	s._save_game()
	var snapshot := {"lv": st.level, "gold": st.gold, "plus": dagger.plus, "inv": st.inventory.size(), "quest": s.quest_manager.to_dict()}
	s.queue_free()
	await create_timer(0.3).timeout
	var s2: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s2)
	await create_timer(0.8).timeout
	var st2: CharacterStats = s2.char_stats
	var loaded := {"lv": st2.level, "gold": st2.gold, "plus": st2.equipped.weapon.plus, "inv": st2.inventory.size(), "quest": s2.quest_manager.to_dict()}
	print("[save] before=", snapshot, " after=", loaded, " match=", snapshot == loaded, " weapon_visual=", s2._shown_weapon.id)
	# Khôi phục save thật
	SaveSystem.wipe()
	if backup != "":
		var f := FileAccess.open(SaveSystem.path, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BACKUP))
	print("[restore] user_save_restored=", backup != "")
	quit()
