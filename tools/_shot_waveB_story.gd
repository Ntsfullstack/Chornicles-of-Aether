extends SceneTree
## Wave B QA (B1 Story beats): dialogue_overlay play_beats (portraits + speaker lines + choices),
## Lyra standing in village + 4 other regions (geometry/overlap check), and Nyx cue (shadow + subtitles).

const GameScene := preload("res://prototype/prototype_main.tscn")

func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveB-story-%d.json" % OS.get_process_id())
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

func _run() -> void:
	_extra_i18n()
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var pfx: String = _prefix()
	var en: bool = _is_en()

	var game: Node = GameScene.instantiate()
	root.add_child(game)
	if not en:
		game.ensure_all_regions_built()
	await create_timer(0.6).timeout

	# ---- 1. Dialogue beats: speaker portraits + choice beat (chs_king complete -> Bà Lão Sigrid) ----
	var quests: QuestManager = game.quest_manager
	quests.states["chs_king"] = QuestManager.COMPLETED
	game.story_state["seen"].erase("chs_king:complete")
	game._talk_to_quest_npc("Bà Lão Sigrid")
	var overlay: Node = game.dialogue_overlay
	if overlay != null and overlay.is_playing_beats():
		# Capture beat with two portraits (advance until right_frame visible or first non-choice beat)
		var captured_portraits := false
		for step: int in 8:
			if overlay.beat_index < 0:
				break
			var beat: Dictionary = overlay.beats[overlay.beat_index]
			# Finish typewriter so full text is readable
			overlay.typing = false
			overlay.text_label.visible_characters = -1
			await create_timer(0.3).timeout
			if not captured_portraits and overlay.right_frame.visible and not beat.has("choices"):
				print("[story] portraits beat=", overlay.beat_index, " left=", overlay.portrait_keys["left"], " right=", overlay.portrait_keys["right"])
				await _shot(out.path_join(pfx + "dialogue_beats_portraits.png"))
				captured_portraits = true
			if beat.has("choices"):
				if not captured_portraits:
					await _shot(out.path_join(pfx + "dialogue_beats_portraits.png"))
					captured_portraits = true
				print("[story] choices beat=", overlay.beat_index, " choices=", (beat["choices"] as Array).size())
				await _shot(out.path_join(pfx + "dialogue_beats_choices.png"))
				break
			overlay.advance()
		overlay._close()
		await create_timer(0.2).timeout
	else:
		push_error("[story] Failed to open chs_king dialogue beats")

	# Also capture Lyra companion talk beat (portrait + Lyra lines)
	if not en:
		game.quest_manager.current_chapter = 1
		game.story_state["seen"].erase("lyra:1")
		game._story_talk_lyra()
		if game.dialogue_overlay != null:
			game.dialogue_overlay.typing = false
			game.dialogue_overlay.text_label.visible_characters = -1
			await create_timer(0.35).timeout
			await _shot(out.path_join(pfx + "dialogue_lyra_talk.png"))
			game.dialogue_overlay._close()
			await create_timer(0.2).timeout

	# ---- 2. Nyx cue (ch1: ghost shadow, purple magic circle, StarCore, NyxSubtitles) ----
	game.player.global_position = Vector3(0.0, 0.5, 4.0)
	game.player.rotation.y = PI
	if game.camera_rig != null:
		game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 9.0, 12.0)
	await create_timer(0.3).timeout
	var cue: Node3D = game._story_play_nyx_cue("ch1", true)
	if cue != null:
		# Wait for ghost appear (0.9s) and subtitle fade-in (lead 0.8s + fade 0.3s)
		await create_timer(2.0).timeout
		var sub_panel: Control = cue.get_node_or_null("NyxSubtitles/Panel") as Control
		var sub_line: Label = (sub_panel.find_child("Line", true, false) as Label) if sub_panel != null else null
		print("[story] nyx_cue alpha=", sub_panel.modulate.a if sub_panel != null else -1.0, " text=", sub_line.text if sub_line != null else "")
		await _shot(out.path_join(pfx + "nyx_cue_ch1.png"))
		if is_instance_valid(cue):
			cue.queue_free()
		await process_frame

	# ---- 3. Lyra standing in village and 4 other regions (geometry/overlap check) ----
	if not en:
		var by_region: Dictionary = {}
		for node: Node in game.get_tree().get_nodes_in_group("story_lyra"):
			by_region[str(node.get_meta("story_region", ""))] = node
		var regions: Array[String] = ["r0_village", "r2_coast", "r4_peak", "r6_temple", "r8_mushroom"]
		var cam := Camera3D.new()
		cam.fov = 52.0
		game.add_child(cam)
		cam.current = true
		for reg: String in regions:
			var lyra: Node3D = by_region.get(reg) as Node3D
			if lyra == null:
				push_error("[story] Missing Lyra in " + reg)
				continue
			# Sync chapter so Lyra is naturally visible in this region
			if game.STORY_REGION_CHAPTER.has(reg):
				game.quest_manager.states["ch0_awakening"] = QuestManager.REWARDED
				game.quest_manager.states["ch1_boss"] = QuestManager.ACTIVE if reg == "r0_village" else QuestManager.REWARDED
				game.quest_manager.states["ch7_epilogue"] = QuestManager.LOCKED
				game.quest_manager.current_chapter = int(game.STORY_REGION_CHAPTER[reg])
				game._story_sync_companions()
			lyra.visible = true
			var pos: Vector3 = lyra.global_position
			print("[story] Lyra in ", reg, " pos=", pos, " anchor=", lyra.get_meta("story_anchor", ""), " visible=", lyra.visible)
			# Move player nearby so region chunk/lighting/occluder updates cleanly
			game.player.global_position = pos + Vector3(3.0, 0.5, 3.0)
			# Frame Lyra from a clear 3/4 elevated view showing feet, ground, nearby NPCs & props
			var fwd := Vector3(sin(lyra.rotation.y), 0.0, cos(lyra.rotation.y))
			var side := Vector3(fwd.z, 0.0, -fwd.x)
			cam.global_position = pos + fwd * 5.2 + side * 3.0 + Vector3(0.0, 3.6, 0.0)
			cam.look_at(pos + Vector3(0.0, 1.3, 0.0), Vector3.UP)
			await create_timer(0.45).timeout
			for child: Node in game.hud_layer.get_children():
				if child is PanelContainer and absf((child as Control).offset_left + 480.0) < 2.0:
					child.queue_free()
			await process_frame
			await _shot(out.path_join("lyra_" + reg + ".png"))
		cam.queue_free()
		if game.camera_rig != null:
			game.camera_rig.current = true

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
