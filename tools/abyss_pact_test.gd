extends SceneTree
## Bản 2.5: Khế Ước Vực Thẳm. Mười trùm vùng đấu được trong đấu trường (mọi chiêu, mọi pha, không văng ra ngoài),
## từng điều khoản có tác dụng thật, Dấu / mốc quà / quà tuần / kỷ lục, gục và hết giờ, lưu và nạp.
##   Godot --headless --path . --script res://tools/abyss_pact_test.gd

const Release := preload("res://prototype/rpg/release_gate.gd")


var _failed := 0
var game: Node
var pact: Node


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("abyss-pact-test-%d.json" % OS.get_process_id())
	create_timer(420.0).timeout.connect(func() -> void:
		print("abyss_pact_test: FAIL (quá giờ)")
		quit(1))
	_run.call_deferred()


func _expect(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	_failed += int(not ok)


func _pick(levels: Dictionary) -> void:
	pact.chosen = {}
	for id: String in levels:
		pact.set_level(id, int(levels[id]))


func _kill() -> void:
	for _try: int in 60:
		if not is_instance_valid(pact.boss):
			return
		if not pact.boss.dead:
			pact.boss.take_damage(pact.boss.maximum_health * 100.0, game.player.global_position)
		await physics_frame


func _run() -> void:
	_expect(not _open_at("2.4") and _open_at("2.5"), "mở từ bản 2.5")
	Release.use(Release.FULL)
	game = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	if not game.booted:
		await game.boot_finished
	await process_frame
	pact = game.abyss_pact
	var stats: CharacterStats = game.char_stats
	stats.level = 100
	stats.realm_index = 9
	stats.invalidate_derived()
	game.player.refresh_stats(true)
	print("[Cổng]")
	_expect(game.find_children("AbyssPactGate", "", true, false).size() == 1, "cổng có trong làng")
	pact.open_gate()
	_expect(game.popup_layer.find_children("*", "ModalPopup", true, false).is_empty(), "chưa xong Chương 11 thì chưa mở")
	game.quest_manager.states["ch11_boss"] = QuestManager.REWARDED
	pact.open_gate()
	await process_frame
	var popup: Node = game.popup_layer.find_child("AbyssPactPopup", true, false)
	_expect(popup != null and popup.find_children("Boss_*", "Button", true, false).size() == 10 and popup.find_children("Term_*", "", true, false).size() == 8, "bảng có 10 trùm, 8 điều khoản")
	(popup.find_child("Term_blood", true, false).get_node("More") as Button).pressed.emit()
	(popup.find_child("Term_haste", true, false).get_node("More") as Button).pressed.emit()
	(popup.find_child("Boss_glass_queen", true, false) as Button).pressed.emit()
	_expect(pact.heat_of(pact.chosen) == 3 and pact.boss_id == "glass_queen" and pact.max_heat() == 28, "bấm + và chọn trùm: sức nặng 3/28")
	(popup.find_child("Term_blood", true, false).get_node("Less") as Button).pressed.emit()
	_expect(pact.level_of("blood") == 0, "bấm − bớt lại")
	(popup as ModalPopup).close()
	await create_timer(0.4).timeout

	print("[Mười trùm]")
	var home: Vector3 = game.player.global_position
	pact.week_claimed = pact.Week.current_week_id()
	_pick({})
	game.player.training_mode = true
	for id: String in pact.boss_ids():
		_expect(pact.start(id), "vào trận: " + id)
		await physics_frame
		var center: Vector3 = pact.arena.global_position
		var worst: float = 0.0
		var cast: int = 0
		var known: int = 0
		for phase: int in [1, 2, 3]:
			if phase > 1:
				var share: float = 0.45 if phase == 2 else 0.2
				pact.boss.element_shield.clear()
				pact.boss.receive_element_damage(pact.boss.health - pact.boss.maximum_health * share)
				await physics_frame
			for skill: Dictionary in EnemySkills.for_enemy("boss", pact.boss.boss_phase, id):
				known += 1
				game.player.global_position = center + Vector3(0, 0.6, 4.0)
				if not pact.boss.force_skill(str(skill["id"])):
					print("    không ra chiêu ", skill["id"], " pha ", pact.boss.boss_phase)
					continue
				cast += 1
				for point: Vector3 in [pact.boss.skill_origin, pact.boss.skill_target_position]:
					worst = maxf(worst, Vector2(point.x - center.x, point.z - center.z).length())
				if is_instance_valid(pact.boss.skill_telegraph):
					var ring: Vector3 = (pact.boss.skill_telegraph as Node3D).global_position
					worst = maxf(worst, Vector2(ring.x - center.x, ring.z - center.z).length())
				await physics_frame
		for other: Variant in game.enemies:
			if is_instance_valid(other) and other != pact.boss:
				var at: Vector3 = (other as Node3D).global_position
				worst = maxf(worst, Vector2(at.x - center.x, at.z - center.z).length())
		_expect(cast == known and known >= 4 and worst < 22.0, "%s: ra đủ %d lượt chiêu, xa tâm nhất %.1f m, tới pha %d" % [id, cast, worst, pact.boss.boss_phase])
		var from: float = pact.boss.global_position.y
		for _i: int in 20:
			await physics_frame
		_expect(absf(pact.boss.global_position.y - from) < 3.0 and pact.boss.global_position.y > -1.0, "%s đứng vững trên sàn" % id)
		await _kill()
		_expect(int(pact.marks.get(id, 0)) == 1, "%s: +1 Dấu" % id)
		pact.leave()
		await process_frame
		await process_frame
	game.player.training_mode = false
	_expect(not game.in_instance() and game.player.global_position.distance_to(home) < 60.0 and game.player.open_world, "về lại làng")
	_expect(pact.total_marks() == 10 and pact.claimed == 2, "10 Dấu, nhận 2 mốc quà")

	print("[Điều khoản]")
	pact.start("abyss_nyx")
	await physics_frame
	var hp: float = pact.boss.maximum_health
	var attack: float = pact.boss.attack_damage
	var move: float = pact.boss.move_speed
	var life: float = game.player.max_health
	print("    gốc: máu %d · công %d · máu người chơi %d" % [int(hp), int(attack), int(life)])
	pact.leave()
	await process_frame
	await process_frame
	_pick({"blood": 3, "fangs": 3, "burden": 2, "haste": 2, "wounds": 2, "hourglass": 2, "brood": 2, "quake": 2})
	_expect(pact.heat_of(pact.chosen) == 28 and pact.start("abyss_nyx"), "đủ mọi điều khoản: sức nặng 28")
	await physics_frame
	var player: PrototypePlayer = game.player
	_expect(is_equal_approx(pact.boss.maximum_health, hp * 2.0) and absf(pact.boss.attack_damage / attack - 1.6) < 0.01, "Máu Đặc, Nanh Sắc")
	_expect(is_equal_approx(pact.boss.move_speed, move * 1.3) and pact.boss.attack_speed >= 1.3, "Bước Vội")
	_expect(absf(player.max_health / life - 0.6) < 0.01, "Bóng Đè: máu tối đa còn 60%")
	player.refresh_stats(false)
	pact.update(0.01)
	_expect(absf(player.max_health / life - 0.6) < 0.01, "Bóng Đè giữ nguyên sau khi tính lại chỉ số")
	player.invulnerable_time = 0.0
	player.receive_element_damage(player.max_health * 0.5, true)
	var low: float = player.health
	player.heal(500.0)
	_expect(is_equal_approx(player.health, low), "Vết Thương Hở bậc 2: không hồi được máu")
	pact._levels["wounds"] = 1
	player.health += 100.0
	player.health_changed.emit(player.health, player.max_health)
	_expect(absf(player.health - low - 50.0) < 1.0, "Vết Thương Hở bậc 1: hồi được một nửa")
	pact._strike_clock = 100.0
	pact.update(0.01)
	_expect(pact._strikes.size() == 1, "Vực Nứt: báo trước dưới chân")
	low = player.health
	for _try: int in 6:  # nhân vật có tỉ lệ né ngẫu nhiên
		player.invulnerable_time = 0.0
		pact.update(2.0)
		if player.health < low:
			break
		pact._strike_clock = 100.0
		pact.update(0.01)
	_expect(player.health < low and pact._strikes.is_empty(), "đứng yên thì trúng")
	low = player.health
	pact._strike_clock = 100.0
	pact.update(0.01)
	player.global_position += Vector3(4, 0, 0)
	pact.update(2.0)
	_expect(is_equal_approx(player.health, low), "chạy ra thì tránh được")
	var others: int = game.enemies.size()
	pact.boss.receive_element_damage(pact.boss.health - pact.boss.maximum_health * 0.6)
	_expect(game.enemies.size() == others + 2, "Bầy Bóng: đổi pha gọi 2 con")
	pact.fight_time = 200.0
	pact.update(0.01)
	await process_frame
	await process_frame
	_expect(not pact.running and int(pact.marks["abyss_nyx"]) == 1, "Đồng Hồ Cát: hết giờ thì thua, không có Dấu")
	_expect(absf(player.max_health - life) < 1.0 and player.health > low, "ra ngoài máu trở lại như cũ")
	player.receive_element_damage(player.max_health * 0.5, true)
	low = player.health
	player.heal(100.0)
	_expect(player.health > low, "ra ngoài hồi máu bình thường")

	print("[Thưởng]")
	pact.week_claimed = ""
	_pick({"fangs": 3, "wounds": 1})
	var cores: int = stats.count_of("aether_core")
	pact.start(pact.weekly_boss())
	await physics_frame
	await _kill()
	_expect(int(pact.marks[pact.weekly_boss()]) == 6 and pact.total_marks() == 15, "sức nặng 5 → 6 Dấu, tổng 15")
	_expect(not pact.weekly_ready() and stats.count_of("aether_core") >= cores + 2, "nhận quà tuần")
	pact.leave()
	await process_frame
	var gold: int = stats.gold
	_pick({})
	pact.start(pact.weekly_boss())
	await physics_frame
	await _kill()
	_expect(pact.total_marks() == 15 and stats.gold - gold < 2500, "thắng nhẹ hơn kỷ lục: không mất Dấu, vàng giảm")
	pact.leave()
	await process_frame
	_pick({"quake": 1})
	pact.start("coast_captain")
	await physics_frame
	player.invulnerable_time = 0.0
	player.receive_element_damage(player.max_health * 5.0, true)
	await process_frame
	await process_frame
	_expect(not pact.running and not game.in_instance() and int(pact.marks["coast_captain"]) in [1, 6], "gục: về cổng, không có Dấu")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game._endgame_to_save()))
	pact.restore({})
	_expect(pact.total_marks() == 0 and pact.claimed == 0 and pact.boss_id == "coast_captain", "bản lưu cũ nạp an toàn")
	pact.restore(saved["pact"])
	_expect(pact.total_marks() == 15 and pact.claimed == 2 and pact.level_of("quake") == 1 and not pact.weekly_ready(), "lưu và nạp đủ")
	pact.restore({"marks": {"abyss_nyx": 9999, "lạ": 5}, "pacts": {"blood": 99}, "claimed": 99, "boss": "lạ"})
	_expect(pact.total_marks() == 29 and pact.level_of("blood") == 3 and pact.claimed == pact.milestones().size(), "bản lưu bị sửa vẫn trong giới hạn")
	print("abyss_pact_test: %s" % ("PASS" if _failed == 0 else "FAIL (%d)" % _failed))
	quit(0 if _failed == 0 else 1)


func _open_at(version: String) -> bool:
	Release.use(version)
	return Release.feature("abyss_pact")
