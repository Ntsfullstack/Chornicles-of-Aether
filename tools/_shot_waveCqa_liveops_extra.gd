extends SceneTree
## Wave C QA: Weekly Rift run in progress (vi/en), Ghost Arena Post vs Windmill occlusion check,
## and offline Account deletion status text (vi/en).
## SaveSystem disabled; no real network calls.

const GameScene := preload("res://prototype/prototype_main.tscn")
const AccountPanel := preload("res://prototype/net/account_panel.gd")


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveCqa-lo-%d.json" % OS.get_process_id())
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


func _run() -> void:
	_extra_i18n()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 and not args[0].begins_with("--") else "C:/tmp/waves/shots/waveC_qa"
	DirAccess.make_dir_recursive_absolute(out)
	var lang: String = Loc.current()
	var pfx: String = "%s_" % lang

	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await create_timer(0.7).timeout
	var stats: CharacterStats = game.char_stats
	stats.level = 32
	stats.player_name = "Lam"
	stats.tutorial_stage = 4
	stats.invalidate_derived()
	game.player.refresh_stats(true)
	if game.has_method("_apply_tutorial_hud"):
		game._apply_tutorial_hud()

	# 1. Weekly Rift run in progress
	if game.aether_rift.start_weekly_run():
		await create_timer(1.2).timeout
		await _shot(out.path_join(pfx + "qa_weekly_rift_run.png"))
		game.aether_rift.leave(false)
		await create_timer(0.6).timeout

	# 2. Account popup offline delete click (check status string in vi/en)
	var acc: ModalPopup = AccountPanel.open(game, game.liveops)
	await create_timer(0.3).timeout
	var del_btn: Button = acc.find_child("DeleteAccountButton", true, false)
	if del_btn != null:
		del_btn.pressed.emit()
	await create_timer(0.3).timeout
	await _shot(out.path_join(pfx + "qa_account_offline_status.png"))
	_close_popups(game)

	# 3. EN Ghost Arena popup / fight / win (missing from interrupted net EN run)
	if lang == "en":
		game._liveops_open_ghost_arena()
		await create_timer(0.3).timeout
		var gpop: Node = game.popup_layer.find_child("GhostArenaPopup", true, false)
		if gpop != null:
			var find_btn: Button = gpop.find_child("FindButton", true, false)
			if find_btn != null:
				find_btn.pressed.emit()
		await create_timer(0.5).timeout
		await _shot(out.path_join("en_qa_ghost_popup.png"))
		_close_popups(game)
		game.ghost_arena.start(game.liveops.local_ghost())
		await create_timer(1.4).timeout
		await _shot(out.path_join("en_qa_ghost_fight.png"))
		if is_instance_valid(game.ghost_arena.boss):
			game.ghost_arena.boss.take_damage(game.ghost_arena.boss.maximum_health * 10.0, game.player.global_position)
		await create_timer(1.0).timeout
		await _shot(out.path_join("en_qa_ghost_win.png"))

	# 4. Ghost Arena Post vs Windmill blades (default camera angles + wide shot)
	if lang == "vi":
		var post := preload("res://prototype/net/ghost_arena_post.gd").AT
		game.player.global_position = post + Vector3(1.4, 0.4, 1.8)
		game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
		await create_timer(0.4).timeout
		await _shot(out.path_join("qa_ghost_post_default_t0.png"))
		await create_timer(1.1).timeout
		await _shot(out.path_join("qa_ghost_post_default_t1.png"))
		await create_timer(1.1).timeout
		await _shot(out.path_join("qa_ghost_post_default_t2.png"))

		# Approach from east / rift gate toward ghost post
		game.player.global_position = post + Vector3(6.0, 0.4, 1.5)
		game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
		await create_timer(0.5).timeout
		await _shot(out.path_join("qa_ghost_post_approach.png"))

		# Wide overview of Ghost Post + Windmill + Rift Gate
		game._set_hud_visible(false)
		var cam := Camera3D.new()
		cam.fov = 55.0
		game.add_child(cam)
		cam.current = true
		cam.global_position = post + Vector3(3.0, 16.0, 15.0)
		cam.look_at(post + Vector3(4.0, 1.5, 1.0), Vector3.UP)
		await create_timer(0.5).timeout
		await _shot(out.path_join("qa_ghost_post_wide_south.png"))

		cam.global_position = Vector3(-34.0, 12.0, -24.0)
		cam.look_at(Vector3(-21.5, 1.5, -17.5), Vector3.UP)
		await create_timer(0.5).timeout
		await _shot(out.path_join("qa_ghost_post_wide_west.png"))

	game.free()
	await process_frame
	Loc.shutdown()
	quit(0)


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
