extends SceneTree
## Test menu nhân vật + hệ chỉ số + lên cấp. Chạy có cửa sổ:
##   godot --path . --resolution 1920x1080 --script res://tools/character_menu_test.gd -- <out_dir>

func _initialize() -> void:
	SaveSystem.enabled = false  # test luôn chạy từ trạng thái mới
	_run.call_deferred()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	await create_timer(1.0).timeout
	var st: CharacterStats = s.char_stats
	print("[start] lv=%d hp=%.0f/%.0f mana=%.0f atk=%.0f" % [st.level, s.player.health, s.player.max_health, s.player.max_energy, st.derived().atk])
	st.add_exp(260)
	await create_timer(0.6).timeout
	await _shot(out.path_join("0_levelup_hud.png"))
	print("[after exp] lv=%d attr_pts=%d skill_pts=%d badge=%s" % [st.level, st.attribute_points, st.skill_points, s.bag_badge.visible])
	st.add_item(ItemDB.get_item("sword_mistblue"))
	st.add_item(ItemDB.get_item("ore_iron"), 4)
	st.add_item(ItemDB.get_item("ore_gold"), 1)
	s._open_inventory()
	await create_timer(0.8).timeout
	var menu: CharacterMenu = s.character_menu
	menu._switch(0)
	await create_timer(0.4).timeout
	await _shot(out.path_join("1_tab_bag.png"))
	# Trang bị kiếm Lam Vụ
	for e in st.inventory:
		if e.item.id == "sword_mistblue":
			st.equip(e)
			break
	print("[equip sword] weapon=%s atk=%.0f crit=%.1f visual_weapon=%s" % [st.equipped_item("weapon").item_name, st.derived().atk, st.derived().crit, s._shown_weapon.id])
	st.add_attribute("str"); st.add_attribute("str"); st.add_attribute("agi")
	menu._switch(1)
	await create_timer(1.2).timeout
	await _shot(out.path_join("2_tab_equipment.png"))
	print("[attrs] str=%d agi=%d pts=%d atk=%.0f" % [st.attributes["str"], st.attributes["agi"], st.attribute_points, st.derived().atk])
	st.upgrade_skill("sky_dance")
	st.upgrade_skill("jump_slash")
	menu._switch(2)
	await create_timer(0.4).timeout
	await _shot(out.path_join("3_tab_skills.png"))
	print("[skills] sky_dance=%d jump_slash=%d sp=%d" % [st.skill_level("sky_dance"), st.skill_level("jump_slash"), st.skill_points])
	menu.queue_free()
	await create_timer(0.5).timeout
	await _shot(out.path_join("4_hud_after.png"))
	print("[ulti locked] ", s.action_buttons["ultimate"]._locked, " paused=", paused)
	quit()
