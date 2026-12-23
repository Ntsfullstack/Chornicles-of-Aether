extends SceneTree
## Wave A QA: FTUE opening (stage 0 crater + 2 wolves + minimal HUD), stage 2 restored HUD (+7 Ngày red dot),
## Quick-Equip banner ("Mặc ngay"), Smart Badges (Bag count + CharacterMenu tabs + Growth Hint Bar).

const GameScene := preload("res://prototype/prototype_main.tscn")
const SmartBadges := preload("res://prototype/ui/smart_badges.gd")

func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("waveA-ftue-%d.json" % OS.get_process_id())
	_run.call_deferred()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[shot] ", path)

func _prefix() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--lang=en":
			return "en_"
	return ""

func _run() -> void:
	_extra_i18n()
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var pfx: String = _prefix()

	var game: Node = GameScene.instantiate()
	game.start_fresh = true
	root.add_child(game)
	# Wait enough frames for terrain + 2 wolves approaching on crater rim
	await create_timer(0.65).timeout
	await _shot(out.path_join(pfx + "ftue_stage0_crater.png"))

	# Advance cleanly to tutorial_stage 2 (defeat 2 wolves, pick shard, talk to Eira)
	var ftue: Node = game.ftue
	var stats: CharacterStats = game.char_stats
	var quests: QuestManager = game.quest_manager
	for wolf: PrototypeEnemy in ftue.opening_enemies.duplicate():
		if is_instance_valid(wolf) and not wolf.dead:
			wolf.take_damage(9999.0, game.player.global_position)
	await process_frame
	if is_instance_valid(ftue.shard_node):
		game.player.global_position = ftue.shard_node.global_position
		game._update_loot_pickup()
	await process_frame
	await process_frame
	if game.dialogue_overlay != null:
		game.dialogue_overlay._accept()
	await process_frame
	# Talk to Eira to complete ch1_intro and unlock stage 2
	var eira: Node3D = _npc(game, "Eira")
	if eira != null:
		game.player.global_position = eira.global_position + Vector3(0.0, 0.5, 2.2)
		if game.camera_rig != null:
			game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
	game._talk_to_quest_npc("Eira")
	if game.dialogue_overlay != null:
		game.dialogue_overlay._accept()
	# Wait 0.7s so fade-in tweens for stage 2 HUD elements finish cleanly
	await create_timer(0.75).timeout
	print("[ftue] tutorial_stage=", stats.tutorial_stage, " seven_btn=", game.daily_seven_button.visible, " seven_badge=", game.daily_seven_badge.visible)
	await _shot(out.path_join(pfx + "ftue_stage2_hud.png"))

	# ---- Quick-Equip Banner ("Mặc ngay") ----
	# Move to village center, spawn ring_silver and collect it
	game.player.global_position = game.world_data.poi_position("village_spawn") + Vector3.UP * 0.5
	if game.camera_rig != null:
		game.camera_rig.global_position = game.player.global_position + Vector3(0.0, 13.8, 16.4)
	await create_timer(0.25).timeout
	game._spawn_item_drop(game.player.global_position, "ring_silver")
	game._update_loot_pickup()
	await create_timer(0.25).timeout
	print("[ftue] quick_equip visible=", ftue.quick_equip.visible)
	await _shot(out.path_join(pfx + "quick_equip_banner.png"))

	# Dismiss quick equip so smart badges HUD shot is clean
	ftue.quick_equip.dismiss()

	# ---- Smart Badges + Growth Hint Bar (HUD + CharacterMenu) ----
	# Give attribute points, skill point, star point, unequipped better gear, and an achievement
	stats.attribute_points = 5
	stats.skill_points = 2
	stats.star_points = 1
	stats.achievements_done.append("test_achievement")
	stats.changed.emit()
	ftue.refresh_badges()
	await create_timer(0.3).timeout
	print("[ftue] badge_total=", ftue.badge_total, " growth_bar visible=", ftue.growth_bar.visible, " text=", ftue.growth_bar.hint.get("text", ""))
	await _shot(out.path_join(pfx + "smart_badges_hud.png"))

	# Open CharacterMenu to show red count dots on tabs
	game._open_inventory(0)
	await create_timer(0.35).timeout
	await _shot(out.path_join(pfx + "smart_badges_charmenu.png"))
	if game.character_menu != null:
		game.character_menu._close_menu()
	await process_frame
	paused = false

	# Also capture Growth Hint Bar showing the >=70% variant progress hint (0 unspent points)
	stats.skill_points = 0
	stats.star_points = 0
	stats.attribute_points = 0
	stats.xp = 0
	_set_variant_near(stats)
	stats.changed.emit()
	ftue.refresh_badges()
	await create_timer(0.25).timeout
	print("[ftue] variant growth_bar visible=", ftue.growth_bar.visible, " text=", ftue.growth_bar.hint.get("text", ""))
	await _shot(out.path_join(pfx + "smart_badges_growth_variant.png"))

	game.queue_free()
	await process_frame
	quit()

func _npc(game: Node, npc_name: String) -> Node3D:
	for entry: Dictionary in game.npcs:
		if str(entry.get("npc_name", "")) == npc_name:
			return entry.node
	return null

func _set_variant_near(stats: CharacterStats) -> void:
	for school: Dictionary in MartialArtsDB.schools(stats.character_id):
		for node: Dictionary in school.get("nodes", []):
			if str(node.get("kind", "")) != "variant":
				continue
			var reqs: Array = node.get("requires", [])
			if reqs.size() != 1 or not (reqs[0] as Dictionary).has("skill"):
				continue
			var skill: String = str(reqs[0]["skill"])
			var need: int = int(reqs[0].get("level", 1))
			if need < 4 or skill not in SkillDB.skill_ids(stats.character_id):
				continue
			stats.skill_levels[skill] = ceili(need * 0.7)
			if stats.skill_level(skill) < need:
				return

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
