extends SceneTree
## Wave B QA (B4 Aether Rift + B5 Aether Spire & Dungeon Difficulties + Village Prop Overlap Check):
## - Rift gate (-17.5, 0, -19.5), inside rift room, 3-card blessing popup (1600x900 & 1280x720), exit label "Rời Rạn Nứt"
## - Spire gate (5.0, 0, -23.5), spire floor 1, spire boss floor 5, dungeon difficulty popup (locked + elite open)
## - Wide top-down-ish village overlap shots of plaza (chest + lantern post) and north gates (rift + spire gates).

const GameScene := preload("res://prototype/prototype_main.tscn")

func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveB-endgame-%d.json" % OS.get_process_id())
	_run.call_deferred()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[shot] ", path)

func _clear_banners(game: Node) -> void:
	if game == null or game.hud_layer == null:
		return
	for child: Node in game.hud_layer.get_children():
		if child is PanelContainer and absf((child as Control).offset_left + 480.0) < 2.0:
			child.queue_free()

func _has_arg(flag: String) -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg == flag:
			return true
	return false

func _close_popups(game: Node) -> void:
	for child: Node in game.popup_layer.get_children():
		game.popup_layer.remove_child(child)
		child.free()
	paused = false

func _foes(game: Node) -> Array:
	return game.enemies.filter(func(e: Variant) -> bool:
		return is_instance_valid(e) and not (e as PrototypeEnemy).dead and ((e as Node).has_meta("endgame_enemy") or (e as Node).has_meta("summoned_minion")))

func _run() -> void:
	_extra_i18n()
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var en: bool = _has_arg("--lang=en")
	var blessing_only: bool = _has_arg("--blessing-only")
	var pfx: String = "en_" if en else ""
	var vp_size: Vector2i = root.size
	print("[endgame] viewport=", vp_size, " en=", en, " blessing_only=", blessing_only)

	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await create_timer(0.6).timeout

	var stats: CharacterStats = game.char_stats
	stats.level = 50
	stats.invalidate_derived()
	game.player.refresh_stats(true)
	await create_timer(0.2).timeout
	_clear_banners(game)

	# ---- 1. Village Gates & Overlap Checks (VI full run only) ----
	if not blessing_only and not en:
		# 1a. Rift gate (-17.5, 0, -19.5), purple
		var rift_pos: Vector3 = game.village_root.rift_gate.global_position if game.village_root.rift_gate != null else Vector3(-17.5, 0.0, -19.5)
		print("[endgame] rift_gate at=", rift_pos)
		game.player.global_position = rift_pos + Vector3(1.8, 0.4, 2.2)
		game.player.rotation.y = atan2(rift_pos.x - game.player.global_position.x, rift_pos.z - game.player.global_position.z)
		if game.camera_rig != null:
			game.camera_rig.global_position = rift_pos + Vector3(3.0, 8.5, 11.5)
		await create_timer(0.65).timeout
		await _shot(out.path_join("village_rift_gate.png"))

		# 1b. Spire gate (5.0, 0, -23.5), gold
		var spire_pos: Vector3 = game.village_root.spire_gate.global_position if game.village_root.spire_gate != null else Vector3(5.0, 0.0, -23.5)
		print("[endgame] spire_gate at=", spire_pos)
		game.player.global_position = spire_pos + Vector3(-1.4, 0.4, 2.5)
		game.player.rotation.y = atan2(spire_pos.x - game.player.global_position.x, spire_pos.z - game.player.global_position.z)
		if game.camera_rig != null:
			game.camera_rig.global_position = spire_pos + Vector3(-2.5, 8.5, 11.5)
		await create_timer(0.65).timeout
		await _shot(out.path_join("village_spire_gate.png"))

		# 1c. Wide top-down-ish overlap checks with dedicated Camera3D
		var cam := Camera3D.new()
		cam.fov = 58.0
		game.add_child(cam)
		cam.current = true
		# Plaza area: shared stash chest (-11.2, 0, 2.6) + lantern post (-9, 0, 1.2) + surrounding props
		game.player.global_position = Vector3(-10.0, 0.4, 5.5)
		cam.global_position = Vector3(-9.5, 16.5, 15.0)
		cam.look_at(Vector3(-9.8, 0.5, 1.6), Vector3.UP)
		await create_timer(0.45).timeout
		_clear_banners(game)
		await process_frame
		await _shot(out.path_join("village_overlap_plaza.png"))

		# Close angled check of chest + lantern post gap
		cam.global_position = Vector3(-10.2, 6.2, 9.2)
		cam.look_at(Vector3(-10.1, 0.8, 1.8), Vector3.UP)
		await create_timer(0.35).timeout
		_clear_banners(game)
		await process_frame
		await _shot(out.path_join("village_overlap_plaza_close.png"))

		# North gates area: Rift gate (-17.5, 0, -19.5) + Spire gate (5.0, 0, -23.5) + existing village walls/props
		game.player.global_position = Vector3(-4.5, 0.4, -18.0)
		cam.global_position = Vector3(-4.5, 25.0, -3.5)
		cam.look_at(Vector3(-4.5, 0.0, -25.0), Vector3.UP)
		await create_timer(0.45).timeout
		_clear_banners(game)
		await process_frame
		await _shot(out.path_join("village_overlap_north_gates.png"))

		cam.queue_free()
		if game.camera_rig != null:
			game.camera_rig.current = true
		await process_frame

	# ---- 2. Aether Rift (B4) ----
	var rift: Node = game.aether_rift
	if en and not blessing_only:
		# Gate confirm popups in EN to check translations too
		rift.open_gate()
		await create_timer(0.3).timeout
		await _shot(out.path_join(pfx + "rift_gate_popup.png"))
		_close_popups(game)
		game.aether_spire.open_gate()
		await create_timer(0.3).timeout
		await _shot(out.path_join(pfx + "spire_gate_popup.png"))
		_close_popups(game)

	rift.start_run(7)
	await create_timer(0.6).timeout
	_clear_banners(game)
	await process_frame
	if not blessing_only and not en:
		await _shot(out.path_join("rift_room_combat.png"))

	# Stand right beside the ExitMarker so "Rời Rạn Nứt" interact prompt appears clearly
	if not blessing_only:
		var exit_entry: Variant = rift.arena.get_meta("exit_entry", {}) if is_instance_valid(rift.arena) else {}
		if exit_entry is Dictionary and is_instance_valid(exit_entry.get("node")):
			var exit_node: Node3D = exit_entry["node"] as Node3D
			game.player.global_position = exit_node.global_position + Vector3(-0.6, 0.4, 0.4)
			if game.camera_rig != null:
				game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 11.5, 13.5)
			await create_timer(0.45).timeout
			print("[endgame] exit prompt=", exit_entry.get("prompt", ""), " pos=", exit_node.global_position)
			await _shot(out.path_join(pfx + "rift_exit_label.png"))

	# Clear room 0 foes to trigger the 3-card RiftBlessingPopup
	for foe: PrototypeEnemy in _foes(game):
		if is_instance_valid(foe) and not foe.dead:
			foe.take_damage(foe.maximum_health * 10.0, game.player.global_position)
	for i: int in 6:
		await physics_frame
	for other: Variant in _foes(game):
		(other as PrototypeEnemy).take_damage((other as PrototypeEnemy).maximum_health * 10.0, game.player.global_position)
	await create_timer(0.45).timeout
	if is_instance_valid(rift.popup):
		var suffix: String = "_1280" if blessing_only or vp_size.x <= 1300 else "_1600"
		await _shot(out.path_join(pfx + "rift_blessing_popup" + suffix + ".png"))
	else:
		push_error("[endgame] RiftBlessingPopup did not open")

	if blessing_only:
		rift.leave()
		await process_frame
		game.queue_free()
		await process_frame
		quit()
		return

	_close_popups(game)
	rift.leave()
	await create_timer(0.3).timeout

	# ---- 3. Dungeon Difficulty Popup (B5) ----
	var dungeon: InstanceDungeon = game.instance_dungeon
	var dkey: String = str(dungeon.defs.keys()[1])
	dungeon.clears.erase(dkey)
	dungeon.difficulty_clears.erase(dkey)
	dungeon.confirm(dkey)
	await create_timer(0.35).timeout
	await _shot(out.path_join(pfx + "dungeon_difficulty_popup.png"))
	_close_popups(game)

	if not en:
		# Also capture with Elite unlocked & selected (Nightmare still locked)
		dungeon.clears[dkey] = 1
		dungeon.confirm(dkey)
		await create_timer(0.25).timeout
		var elite_btn: Button = game.popup_layer.find_child("Difficulty_elite", true, false) as Button
		if elite_btn != null and not elite_btn.disabled:
			elite_btn.pressed.emit()
		await create_timer(0.25).timeout
		await _shot(out.path_join("dungeon_difficulty_popup_elite_open.png"))
		_close_popups(game)

	# ---- 4. Aether Spire: Floor 1 in progress + Boss Floor 5 ----
	if not en:
		var spire: Node = game.aether_spire
		spire.start(1)
		await create_timer(0.6).timeout
		_clear_banners(game)
		await process_frame
		await _shot(out.path_join("spire_floor1.png"))
		spire.leave()
		await create_timer(0.3).timeout

		spire.start(5)
		await create_timer(0.7).timeout
		_clear_banners(game)
		await process_frame
		await _shot(out.path_join("spire_boss_floor5.png"))
		spire.leave()
		await create_timer(0.2).timeout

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
