extends SceneTree
## Bản 2.1: Cấp Sao (EXP sau cấp 100) và Liên Trảm Thủ Lĩnh (đủ 9 thủ lĩnh, quà lần đầu/tuần, gục giữa chừng, lưu/nạp).
##   Godot --headless --path . --script res://tools/boss_rush_test.gd

const Release := preload("res://prototype/rpg/release_gate.gd")

var _failed := 0


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("boss-rush-test-%d.json" % OS.get_process_id())
	_run.call_deferred()


func _expect(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	_failed += int(not ok)


func _test_stars() -> void:
	print("[Cấp Sao]")
	Release.use("2.0")
	var stats := CharacterStats.new()
	stats.level = 100
	stats.realm_index = 9
	var base: Dictionary = stats._compute_derived()
	stats.add_exp(900000000)
	var bank: int = 0
	for i: int in CharacterStats.STAR_BANK:
		bank += CharacterStats.star_need(i)
	_expect(stats.star_level == 0 and stats.star_exp == bank, "2.0: chưa mở, để dành tối đa %d Cấp Sao" % CharacterStats.STAR_BANK)
	Release.use("2.1")
	var got: Array[int] = []
	stats.star_gained.connect(func(star: int) -> void: got.append(star))
	stats.star_points = 0
	stats.add_exp(1)
	_expect(stats.star_level == 5 and str(got) == "[1, 2, 3, 4, 5]" and stats.star_points == 5, "2.1: nhận phần để dành, +5 Điểm Sao")
	var now: Dictionary = stats._compute_derived()
	_expect(absf(float(now["atk"]) / float(base["atk"]) - 1.01) < 0.02 and float(now["hp"]) > float(base["hp"]), "Sao 5: +1%% Công và Máu")
	stats.star_level = 80
	_expect(is_equal_approx(stats.star_bonus_percent(), 10.0), "phần cộng dừng ở +10%%")
	var copy := CharacterStats.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(stats.to_dict())))
	_expect(copy.star_level == 80 and copy.star_exp == stats.star_exp, "lưu và nạp Cấp Sao")
	stats.level = 99
	_expect(not stats.stars_open() and stats.bar_need() == CharacterStats.exp_to_next(99) and stats.star_bonus_percent() == 0.0, "dưới cấp 100 không có Cấp Sao")
	var old := CharacterStats.new()
	old.from_dict({"level": 100})
	_expect(old.star_level == 0 and old.star_exp == 0, "bản lưu cũ nạp an toàn")


func _run() -> void:
	_test_stars()
	Release.use(Release.FULL)
	var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	if not game.booted:
		await game.boot_finished
	await process_frame
	print("[Liên Trảm]")
	var rush: Node = game.boss_rush
	var stats: CharacterStats = game.char_stats
	var village: Node = game.find_children("BossRushGate", "", true, false).front()
	_expect(village != null, "cổng có trong làng")
	stats.level = 50
	rush.open_gate()
	_expect(game.popup_layer.find_children("*", "ModalPopup", true, false).is_empty() and not rush.running, "dưới cấp %d chưa mở" % rush.unlock_level())
	stats.level = 100
	stats.realm_index = 9
	stats.invalidate_derived()
	game.player.refresh_stats(true)
	var home: Vector3 = game.player.global_position
	_expect(rush.start(5) and rush.tier == 1, "chưa thắng bậc 1 thì không nhảy lên bậc 5")
	await physics_frame
	var seen: Array[String] = []
	var points: int = stats.star_points
	var cores: int = stats.count_of("aether_core")
	var gold: int = stats.gold
	for i: int in rush.order().size():
		_expect(rush.stage == i and is_instance_valid(rush.boss) and game.in_instance(), "trận %d: %s · máu %d · công %d" % [i + 1,
			rush.boss.enemy_name if is_instance_valid(rush.boss) else "?", int(rush.boss.maximum_health), int(rush.boss.attack_damage)])
		seen.append(rush.boss.archetype_id)
		rush.fight_time += 20.0
		game.player.health = 100.0
		rush.boss.take_damage(rush.boss.maximum_health * 100.0, game.player.global_position)
		for _try: int in 40:
			if not is_instance_valid(rush.boss):
				break
			if not rush.boss.dead:
				rush.boss.take_damage(rush.boss.maximum_health * 100.0, game.player.global_position)
			await physics_frame
		if i + 1 < rush.order().size():
			_expect(game.player.health > 100.0, "hồi máu giữa hai trận")
			await create_timer(3.4).timeout
	var unique: Dictionary = {}
	for id: String in seen:
		unique[id] = true
	_expect(unique.size() == rush.order().size(), "mỗi trận một thủ lĩnh khác nhau")
	_expect(rush.highest_tier == 1 and int(rush.best_times.get("1", 0)) >= 180, "thắng bậc 1, có thời gian (%s giây)" % rush.best_times.get("1", 0))
	_expect(stats.star_points >= points + 2 and stats.count_of("aether_core") == cores + 3 and stats.gold > gold, "nhận quà lần đầu và quà tuần")
	_expect(not rush.weekly_ready(), "quà tuần đã đánh dấu")
	_expect(root.find_children("EndgameArena*", "", true, false).size() <= 2, "đấu trường cũ được dọn")
	rush.leave()
	await process_frame
	await process_frame
	_expect(not game.in_instance() and game.player.global_position.distance_to(home) < 8.0, "về đúng chỗ cũ trong làng")
	cores = stats.count_of("aether_core")
	_expect(rush.start(1), "đấu lại bậc 1")
	rush.fight_time = 60.0
	rush.stage = rush.order().size() - 1
	rush.on_enemy_defeated(rush.boss)
	_expect(stats.count_of("aether_core") == cores and int(rush.best_times["1"]) == 60, "đấu lại: không phát quà lần đầu/tuần nữa, ghi kỷ lục mới")
	rush.leave()
	await process_frame
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game._endgame_to_save()))
	_expect(rush.start(), "vào bậc 2")
	_expect(rush.tier == 2, "bậc kế là 2")
	rush.on_player_defeated()
	await process_frame
	await process_frame
	_expect(not rush.running and rush.highest_tier == 1, "gục: về cổng, bậc không tính")
	rush.restore({})
	_expect(rush.highest_tier == 0 and rush.best_times.is_empty(), "bản lưu cũ nạp an toàn")
	rush.restore(saved["boss_rush"])
	_expect(rush.highest_tier == 1 and int(rush.best_times["1"]) == 60 and not rush.weekly_ready(), "nạp lại đủ")
	print("boss_rush_test: %s" % ("PASS" if _failed == 0 else "FAIL (%d)" % _failed))
	quit(0 if _failed == 0 else 1)
