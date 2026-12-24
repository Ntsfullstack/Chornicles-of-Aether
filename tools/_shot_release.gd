extends SceneTree
## Ảnh soát bản cắt theo phiên bản (data/release.json): mép vùng chưa ra, làng, bản đồ, menu, popup.
## Không đụng save thật, không gọi mạng.
##   Godot --path . --resolution 1600x900 --script res://tools/_shot_release.gd -- <thư mục> --release=1.0 --lang=vi --part=world|ui

const Release := preload("res://prototype/rpg/release_gate.gd")

var _out: String = "C:/tmp/release/shots_gate"


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("shot-release-%d.json" % OS.get_process_id())
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [Loc.current(), name]))
	print("[shot] ", name)


func _close(game: Node) -> void:
	for child: Node in game.popup_layer.get_children():
		game.popup_layer.remove_child(child)
		child.free()
	paused = false


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0 and not args[0].begins_with("--"):
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	print("[release] ", Release.version())
	var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	if not game.booted:
		await game.boot_finished
	var stats: CharacterStats = game.char_stats
	stats.player_name = "Lam"
	stats.level = 35
	stats.realm_index = 3
	stats.xp = CharacterStats.exp_to_next(35)
	stats.invalidate_derived()
	game.player.refresh_stats(true)
	for id: String in game.quest_manager.definitions:
		if game.quest_manager.definitions[id].get("type") != "awakening":
			game.quest_manager.states[id] = QuestManager.REWARDED
	game._update_progress_hud()
	game.quest_label.text = game._quest_text()
	if "--part=ui" in args:
		await _ui(game, stats)
	else:
		await _world(game)
	quit()


func _world(game: Node) -> void:
	game.player.set_physics_process(false)
	var spots := {
		"swamp_north_gate": [Vector2(0, 12), "mushroom_gate"], "swamp_north_west": [Vector2(-200, -136), ""], "swamp_north_east": [Vector2(-95, -136), ""],
		"forest_north": [Vector2(0, 10), "peak_gate"], "forest_pass": [Vector2(-3, 14), "peak_gate"], "forest_nw": [Vector2(-68, -186), ""], "forest_ne": [Vector2(68, -186), ""],
		"coast_east": [Vector2(180, 20), ""], "coast_west_view": [Vector2(60, -25), ""],
		"village_dock": [Vector2(28.5, 12), ""], "village_spire": [Vector2(5, -17), ""], "village_ghost": [Vector2(-29, -16), ""],
		"village_rift": [Vector2(-17.5, -13), ""], "village_board": [Vector2(3.3, -1), ""],
	}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			for key: String in spots.keys():
				if not key.begins_with(arg.trim_prefix("--only=")):
					spots.erase(key)
	for key: String in spots:
		var at: Vector2 = spots[key][0]
		if not str(spots[key][1]).is_empty():
			var poi: Vector3 = game.world_data.poi_position(spots[key][1])
			at += Vector2(poi.x, -145.0 if key.begins_with("swamp") else poi.z)
		for region: String in ["r2_coast", "r3_swamp"]:
			if game._region_in_build_range(region, Vector3(at.x, 0, at.y)):
				game.ensure_region_built(region)
		game.player.global_position = Vector3(at.x, 30, at.y)
		await create_timer(1.0).timeout  # chờ nạp địa hình quanh điểm chụp rồi mới dò mặt đất
		var ground: Vector3 = game.instance_dungeon._ground_at(game.player.global_position)
		game.player.global_position = (ground if ground.is_finite() else Vector3(at.x, 0, at.y)) + Vector3.UP * 0.1
		game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
		await create_timer(1.6).timeout
		for banner: Node in game.hud_layer.get_children():
			if banner is PanelContainer and banner.offset_bottom == 72:
				banner.hide()  # băng "Thành Tựu" che cảnh
		await _shot("w_" + key)


func _ui(game: Node, stats: CharacterStats) -> void:
	for i: int in 30:
		await process_frame
	await _shot("u_hud")
	game._open_world_map()
	await create_timer(0.5).timeout
	await _shot("u_world_map")
	game._close_world_map()
	game._endgame_open_rift()
	await create_timer(0.5).timeout
	await _shot("u_rift")
	_close(game)
	game.instance_dungeon.confirm("coast_grotto")
	await create_timer(0.5).timeout
	await _shot("u_dungeon")
	_close(game)
	game._village_open_upgrades()
	await create_timer(0.5).timeout
	await _shot("u_village_upgrades")
	_close(game)
	game._open_menu()
	await create_timer(0.5).timeout
	await _shot("u_pause")
	_close(game)
	game.liveops._block_newer_save(0)
	await create_timer(0.5).timeout
	await _shot("u_newer_save")
	_close(game)
	for tab: String in ["bestiary", "achievements"]:
		var holder := PanelContainer.new()
		holder.theme = CozyTheme.get_theme()
		holder.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
		holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		game.popup_layer.add_child(holder)
		if tab == "bestiary":
			JournalTabs.build_bestiary(holder, stats)
		else:
			game._check_achievements()
			JournalTabs.build_achievements(holder, stats)
		await create_timer(0.6).timeout
		await _shot("u_" + tab)
		_close(game)
	var select := CharacterSelect.open(game.popup_layer, "rogue")
	await create_timer(1.2).timeout
	await _shot("u_character_select")
	select.free()
	_close(game)
	game._set_hud_visible(true)
	game._finish_release_story()
	await create_timer(4.2).timeout
	await _shot("u_ending")
