extends SceneTree
## Wave C2 QA (netclient): ảnh popup cổng Rạn Nứt (Đột Biến Tuần), Bảng Xếp Hạng (offline + dữ liệu giả),
## popup xung đột Cloud Save, Đấu Bóng Ma (cột ở làng, popup, trận), Menu tạm dừng → Tài Khoản.
## Không đụng save thật (SaveSystem tắt, đường dẫn tạm), không gọi mạng (server giả = Callable).
##   Godot --path . --resolution 1600x900 --script res://tools/_shot_waveC_net.gd -- C:/tmp/waves/shots/waveC [--lang=vi]

const GameScene := preload("res://prototype/prototype_main.tscn")
const Week := preload("res://prototype/net/week.gd")


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveC-net-%d.json" % OS.get_process_id())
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


func _fake(method: String, url: String, _headers: PackedStringArray, _body: String) -> Dictionary:
	var path: String = url.trim_prefix("fake://liveops")
	if path == "/api/auth/device":
		return {"code": 200, "body": JSON.stringify({"ok": true, "account_id": "acc", "session_token": "tok", "recovery_code": "K7QX2MPA"})}
	if path.begins_with("/api/leaderboard/"):
		var names: Array = ["Aurelia", "Bóng Lam", "Kaito", "Mina Sao", "Lữ Khách 4821", "Thorn", "Vy Hải Đăng", "Rook", "Sól", "Lune", "Haru", "Ember"]
		var entries: Array = []
		for i in names.size():
			entries.append({"rank": i + 1, "name": names[i], "score": 6720 - i * 143, "level": 46 - i})
		return {"code": 200, "body": JSON.stringify({"ok": true, "week_id": Week.current_week_id(), "entries": entries, "me": {"rank": 9, "percentile": 1.82}})}
	return {"code": 200, "body": JSON.stringify({"ok": true})}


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


func _run() -> void:
	_extra_i18n()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 and not args[0].begins_with("--") else "C:/tmp/waves/shots/waveC"
	DirAccess.make_dir_recursive_absolute(out)
	var pfx: String = "%s_" % Loc.current()
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout
	var stats: CharacterStats = game.char_stats
	stats.level = 32
	stats.player_name = "Lam"
	stats.invalidate_derived()
	game.player.refresh_stats(true)
	var lo: Node = game.liveops
	# 1. Cổng Rạn Nứt + Đột Biến Tuần
	var gate: Vector3 = Vector3(-17.5, 0.0, -19.5)
	game.player.global_position = gate + Vector3(1.8, 0.4, 2.6)
	game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
	await create_timer(0.5).timeout
	game.aether_rift.open_gate()
	await create_timer(0.5).timeout
	await _shot(out.path_join(pfx + "net_rift_gate_mutators.png"))
	_close_popups(game)
	# 2. Bảng xếp hạng offline (kỷ lục cục bộ)
	await lo.on_rift_finished(true, 5, 312)
	game._liveops_open_leaderboard("rift_week")
	await create_timer(0.5).timeout
	await _shot(out.path_join(pfx + "net_leaderboard_offline.png"))
	_close_popups(game)
	# 3. Bảng xếp hạng với server giả
	lo.net.transport = _fake
	game._liveops_open_leaderboard("rift_week")
	await create_timer(0.6).timeout
	await _shot(out.path_join(pfx + "net_leaderboard_fake.png"))
	_close_popups(game)
	# 4. Tài khoản (online giả: có mã khôi phục) rồi offline
	game._open_menu()
	await create_timer(0.4).timeout
	await _shot(out.path_join(pfx + "net_pause_menu_account.png"))
	_close_popups(game)
	preload("res://prototype/net/account_panel.gd").open(game, lo)
	await create_timer(0.5).timeout
	await _shot(out.path_join(pfx + "net_account_online.png"))
	_close_popups(game)
	lo.net.transport = Callable()
	lo.net.forget_session(true)
	preload("res://prototype/net/account_panel.gd").open(game, lo)
	await create_timer(0.4).timeout
	await _shot(out.path_join(pfx + "net_account_offline.png"))
	_close_popups(game)
	# 5. Xung đột cloud save
	lo._raise_conflict({"stats": {"level": 41, "character_id": "mage", "player_name": "Lam"}, "world_position": [120.0, 0.0, -40.0],
		"saved_at": "2026-12-22T21:04:00"}, Week.now_unix() + 3600)
	await create_timer(0.5).timeout
	await _shot(out.path_join(pfx + "net_cloud_conflict.png"))
	_close_popups(game)
	lo._conflict_open = false
	# 6. Cột Đấu Bóng Ma ở làng
	var post: Vector3 = preload("res://prototype/net/ghost_arena_post.gd").AT
	game.player.global_position = post + Vector3(1.4, 0.4, 1.6)
	game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
	await create_timer(1.6).timeout
	await _shot(out.path_join(pfx + "net_village_ghost_post.png"))
	# 7. Popup Đấu Bóng Ma + tìm đối thủ (offline)
	game._liveops_open_ghost_arena()
	await create_timer(0.3).timeout
	var gpop: Node = game.popup_layer.find_child("GhostArenaPopup", true, false)
	(gpop.find_child("FindButton", true, false) as Button).pressed.emit()
	await create_timer(0.5).timeout
	await _shot(out.path_join(pfx + "net_ghost_popup.png"))
	_close_popups(game)
	# 8. Trận Đấu Bóng Ma
	game.ghost_arena.start(lo.local_ghost())
	await create_timer(1.4).timeout
	await _shot(out.path_join(pfx + "net_ghost_fight.png"))
	game.ghost_arena.boss.take_damage(game.ghost_arena.boss.maximum_health * 10.0, game.player.global_position)
	await create_timer(1.0).timeout
	await _shot(out.path_join(pfx + "net_ghost_win.png"))
	quit(0)
