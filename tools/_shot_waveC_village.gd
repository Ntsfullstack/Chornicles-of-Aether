extends SceneTree
## Wave C1 QA: ảnh popup Nâng Cấp Làng + Bến Thuyền Thám Hiểm và 2 điểm mới ở Làng Lam Vụ.
## Save v2 trong thư mục tạm (configure_root), không đụng save thật. CẦN cửa sổ:
## godot --path . --resolution 1600x900 --script res://tools/_shot_waveC_village.gd -- C:/tmp/waves/shots/waveC

const GameScene := preload("res://prototype/prototype_main.tscn")
const VillageMeta := preload("res://prototype/rpg/village_meta.gd")

var _dir := ""


func _initialize() -> void:
	_dir = OS.get_temp_dir().path_join("waveC-village-%d" % OS.get_process_id())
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
	for pair: Array in [["ore_iron", 12], ["ore_copper", 9], ["ore_silver", 3], ["herb_silverleaf", 6], ["bottle_empty", 2], ["herb_marshcap", 6], ["herb_emberroot", 4], ["realm_seed", 2], ["shard_water", 3], ["gem_water", 1]]:
		stats.add_item(ItemDB.get_item(pair[0]), pair[1])
	return {"world_position": [2.0, 0.5, 8.0], "stats": stats.to_dict(), "quest_manager": {"states": {"ch1_intro": "rewarded"}, "progress": {}},
		"map_exploration": {}}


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
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "C:/tmp/waves/shots/waveC"
	DirAccess.make_dir_recursive_absolute(out)
	SaveSystem.select_slot(1)
	SaveSystem.save(_fixture("mage", 12, "Lam"))
	SaveSystem.select_slot(2)
	SaveSystem.save(_fixture("knight", 24, "Bram"))
	SaveSystem.select_slot(0)
	var main: Dictionary = _fixture("rogue", 18, "Aren")
	main["village"] = {"levels": {"forge": 2, "garden": 2, "lighthouse": 3, "dock": 3}, "garden_last_unix": int(Time.get_unix_time_from_system()) - 5 * 3600}
	SaveSystem.save(main)
	var now: int = int(Time.get_unix_time_from_system())
	SaveSystem.account_set(VillageMeta.ACCOUNT_KEY, {"trips": [{"slot": 2, "class": "knight", "name": "Bram", "level": 24,
		"start": now - 3 * 3600 - 1260, "hours": 8, "mult": 1.2, "seed": 4242}], "pending_exp": {}})
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await create_timer(0.8).timeout
	_clear_banners(game)
	game._set_hud_visible(true)

	# 1. Popup Nâng Cấp Làng
	game._village_open_upgrades()
	await create_timer(0.6).timeout
	await _shot(out.path_join("village_upgrade_popup.png"))
	_clear_popups(game)

	# 2. Popup Bến Thuyền (chọn sẵn Lam)
	game._village_open_expedition()
	await create_timer(0.4).timeout
	var popup: Node = game.popup_layer.find_child("ExpeditionPopup", true, false)
	if popup != null:
		var alt: Button = popup.find_child("Alt1", true, false)
		if alt != null:
			alt.button_pressed = true
	await create_timer(0.4).timeout
	await _shot(out.path_join("village_expedition_popup.png"))
	_clear_popups(game)

	# 3. Bảng Nâng Cấp Làng + 4. Bến Thuyền (góc camera game) + 5. ảnh rộng xem chồng lấn
	var board: Node3D = game.village_root.village_board
	var dock: Node3D = game.village_root.village_dock
	game.village_root.set_village_levels({"forge": 2, "garden": 2, "lighthouse": 3, "dock": 3})
	game.player.global_position = board.global_position + Vector3(0.6, 0.4, 3.2)
	await create_timer(0.8).timeout
	_clear_banners(game)
	await _shot(out.path_join("village_board_spot.png"))
	game.player.global_position = dock.global_position + Vector3(-3.4, 0.4, 1.0)
	await create_timer(0.8).timeout
	_clear_banners(game)
	await _shot(out.path_join("village_dock_spot.png"))
	game._set_hud_visible(false)
	var cam := Camera3D.new()
	cam.fov = 55.0
	game.add_child(cam)
	cam.current = true
	cam.global_position = board.global_position + Vector3(1.0, 13.0, 13.0)
	cam.look_at(board.global_position + Vector3(0, 0.5, 0), Vector3.UP)
	await create_timer(0.5).timeout
	await _shot(out.path_join("village_board_wide.png"))
	cam.global_position = dock.global_position + Vector3(-9.0, 12.0, 9.0)
	cam.look_at(dock.global_position + Vector3(0, 0.5, 0), Vector3.UP)
	await create_timer(0.5).timeout
	await _shot(out.path_join("village_dock_wide.png"))
	cam.global_position = board.global_position + Vector3(0.0, 3.0, 4.2)
	cam.look_at(board.global_position + Vector3(0, 1.6, 0), Vector3.UP)
	await create_timer(0.4).timeout
	await _shot(out.path_join("village_board_close.png"))
	game.free()
	await process_frame
	SaveSystem.enabled = false
	SaveSystem.configure_root("user://")
	_rmrf(_dir)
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
