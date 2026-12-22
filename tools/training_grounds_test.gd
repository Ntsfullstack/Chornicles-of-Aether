extends SceneTree
## Phòng Tập: vào từ menu, đổi qua cả 5 lớp, gắn + tung từng kỹ năng trong bảng; không được ghi bản lưu.
##   godot --headless --path . --script res://tools/training_grounds_test.gd

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	SaveSystem.path = OS.get_temp_dir().path_join("fantasty-training-%d.json" % OS.get_process_id())
	if FileAccess.file_exists(SaveSystem.path):
		DirAccess.remove_absolute(SaveSystem.path)
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	entry._finish_splash()
	var menu := entry.layer.get_child(0) as MainMenu
	if menu == null:
		return _fail("Menu missing")
	menu.training_requested.emit()
	var casts := 0
	for class_id: String in CharacterDB.ORDER:
		if class_id != "rogue":
			var current: Node = entry.get_node_or_null("PrototypeMain")
			current.training._switch_class(class_id)
			await process_frame
			await process_frame
		var game: Node = await _wait_game(entry, class_id)
		if game == null:
			return _fail("Training game for %s never loaded" % class_id)
		var training: TrainingGrounds = game.training
		var player: PrototypePlayer = game.player
		if training == null or not player.training_mode or SaveSystem.enabled:
			return _fail("%s: training mode not active" % class_id)
		if player.global_position.distance_to(TrainingGrounds.ORIGIN) > 12.0:
			return _fail("%s: player not in the arena (%s)" % [class_id, player.global_position])
		if training.dummies.size() != TrainingGrounds.DUMMY_SPOTS.size():
			return _fail("%s: dummies missing" % class_id)
		training._toggle_panel()
		if not is_instance_valid(training._panel):
			return _fail("%s: panel did not open" % class_id)
		for school_value: Variant in MartialArtsDB.schools(class_id):
			var school_id: String = str((school_value as Dictionary).get("id", ""))
			for node_value: Variant in MartialArtsDB.active_nodes(class_id, school_id):
				var node_id: String = str((node_value as Dictionary).get("id", ""))
				var slot: String = "ultimate" if str((node_value as Dictionary).get("kind", "")) == "ultimate" else "skill_two"
				training._equip_martial(school_id, node_id, slot)
				if game.char_stats.equipped_martial_node(slot) != node_id:
					return _fail("%s: could not equip %s to %s" % [class_id, node_id, slot])
				player.energy = 0.0
				await physics_frame
				await physics_frame
				if player.energy < player.max_energy - 0.01:
					return _fail("%s: mana not refilled in training" % class_id)
				player.skill_lock_time = 0.0
				player.attack_cooldown = 0.0
				if slot == "ultimate":
					player.ultimate()
				else:
					player.skill(1)
				casts += 1
				for i: int in 4:
					await physics_frame
				if float(player.cooldowns.get(node_id, 0.0)) > 0.0:
					return _fail("%s: cooldown not cleared for %s" % [class_id, node_id])
		# Gắn Chiến Kỹ vào KN1 rồi gắn kỹ năng lớp từ tab Kỹ năng: kỹ năng lớp phải đè được.
		var stats: CharacterStats = game.char_stats
		var class_skill: String = stats.skill_slot_options()[0]
		var first_school: String = str((MartialArtsDB.schools(class_id)[0] as Dictionary).get("id", ""))
		var other_node: String = ""
		for node_value: Variant in MartialArtsDB.active_nodes(class_id, first_school):
			var candidate: String = str((node_value as Dictionary).get("id", ""))
			if str((node_value as Dictionary).get("kind", "")) != "ultimate" and candidate != class_skill:
				other_node = candidate
				break
		training._equip_martial(first_school, other_node, "skill_one")
		stats._equipped_skill_one = class_skill
		if not stats.equip_skill_one(class_skill) or player.skill_id_for_button("skill_one") != class_skill:
			return _fail("%s: class skill could not replace martial node in KN1 (%s)" % [class_id, player.skill_id_for_button("skill_one")])
		var hp_before: float = player.health
		player.take_damage(500.0, player.global_position + Vector3.FORWARD)
		if player.health < hp_before:
			return _fail("%s: player took damage in training" % class_id)
		for dummy: PrototypeEnemy in training.dummies:
			if not is_instance_valid(dummy) or dummy.dead:
				return _fail("%s: a dummy died" % class_id)
		training._toggle_panel()
		print("[training] %s ok" % class_id)
	if FileAccess.file_exists(SaveSystem.path):
		return _fail("Training wrote a save file")
	if not await _dash_hits_big_dummy(entry):
		return _fail("Dash skill (Chém Chớp Nhoáng) dealt no damage to a large dummy")
	var volume_error: String = await _pause_menu_volume(entry)
	if not volume_error.is_empty():
		return _fail(volume_error)
	var buff_error: String = await _transform_on_hit(entry)
	if not buff_error.is_empty():
		return _fail(buff_error)
	var ranged_error: String = await _mage_ranged_checks(entry)
	if not ranged_error.is_empty():
		return _fail(ranged_error)
	print("TRAINING GROUNDS TEST PASSED (%d casts)" % casts)
	entry.queue_free()
	await process_frame
	SaveSystem.enabled = true
	quit(0)

## Đòn lướt phải trúng quái thân to (trước đây tầm trúng cố định 1,25 m tính cả chiều cao nên trượt hình nộm).
func _dash_hits_big_dummy(entry: Node) -> bool:
	var current: Node = entry.get_node_or_null("PrototypeMain")
	current.training._switch_class("rogue")
	await process_frame
	await process_frame
	var game: Node = await _wait_game(entry, "rogue")
	var training: TrainingGrounds = game.training
	var player: PrototypePlayer = game.player
	training._equip_class_skill("rogue_wave14_active_1", "skill_one")
	var dummy: PrototypeEnemy = training.dummies[1]
	player.global_position = dummy.global_position + Vector3(0, 0, 3.0)
	player.look_at(Vector3(dummy.global_position.x, player.global_position.y, dummy.global_position.z))
	for i: int in 3:
		await physics_frame
	player.skill_lock_time = 0.0
	player.attack_cooldown = 0.0
	player.skill(0)
	for i: int in 40:
		await physics_frame
	var dealt: float = 0.0
	for each: PrototypeEnemy in training.dummies:
		dealt += each.maximum_health - each.health
	if not is_equal_approx(Engine.time_scale, 1.0):
		print("[training] time_scale stuck at %.2f after class switch" % Engine.time_scale)
		return false
	print("[training] dash dealt %.0f (skill=%s, dist=%.2f)" % [dealt, player.skill_id_for_button("skill_one"), player.global_position.distance_to(dummy.global_position)])
	return dealt > 0.0

## Menu tạm dừng trong game có thanh âm lượng nhạc/hiệu ứng, kéo là đổi âm lượng bus ngay.
func _pause_menu_volume(entry: Node) -> String:
	var game: Node = entry.get_node_or_null("PrototypeMain")
	game._open_menu()
	await process_frame
	var sliders: Array[Node] = game.popup_layer.find_children("*", "HSlider", true, false)
	if sliders.size() < 2:
		return "Pause menu has %d volume sliders, expected 2" % sliders.size()
	(sliders[0] as HSlider).value = 0.3
	(sliders[1] as HSlider).value = 0.0
	var music_db: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	var sfx_muted: bool = AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX"))
	print("[training] pause menu volume: music %.1f dB, sfx muted %s" % [music_db, sfx_muted])
	if absf(music_db - linear_to_db(0.3)) > 0.1 or not sfx_muted:
		return "Pause menu sliders did not change the audio buses"
	(sliders[0] as HSlider).value = 0.8
	(sliders[1] as HSlider).value = 0.8
	for popup: Node in game.popup_layer.get_children():
		popup.queue_free()
	await process_frame
	return ""

## Chiêu biến hình (Vua Dã Thú, Cuồng Thần Trăng Máu, Hợp Thể Thú Thần): đòn đánh thường lúc biến hình phải kích vụ nổ/linh thú.
func _transform_on_hit(entry: Node) -> String:
	for c: Array in [["barbarian", "barbarian_martial_3", "barbarian_martial_3_13", "Vua Dã Thú"],
			["barbarian", "barbarian_martial_1", "barbarian_martial_1_13", "Cuồng Thần Trăng Máu"],
			["ranger", "ranger_martial_3", "ranger_martial_3_13", "Hợp Thể Thú Thần"]]:
		var current: Node = entry.get_node_or_null("PrototypeMain")
		if current.char_stats.character_id != c[0]:
			current.training._switch_class(c[0])
			await process_frame
			await process_frame
		var game: Node = await _wait_game(entry, c[0])
		var training: TrainingGrounds = game.training
		var player: PrototypePlayer = game.player
		for roamer: Node in training.roamers:
			if is_instance_valid(roamer):
				roamer.process_mode = Node.PROCESS_MODE_DISABLED
				(roamer as Node3D).global_position = TrainingGrounds.ORIGIN + Vector3(15, 0.5, 15)
		var dummy: PrototypeEnemy = training.dummies[1]
		training._equip_martial(c[1], c[2], "ultimate")
		var totals: Array[float] = []
		for buffed: bool in [true, false]:
			player.global_position = dummy.global_position + Vector3(0, 0, 2.2)
			player.look_at(Vector3(dummy.global_position.x, player.global_position.y, dummy.global_position.z))
			for i: int in 3:
				await physics_frame
			if buffed:
				player.skill_lock_time = 0.0
				player.attack_cooldown = 0.0
				player.ultimate()
				for i: int in 60:
					await physics_frame
			else:
				player._martial_buff_time = 0.0
			for each: PrototypeEnemy in training.dummies:
				each.health = each.maximum_health
			player.attack_cooldown = 0.0
			player.combo_time = 0.0
			seed(7)
			player.attack()
			for i: int in 30:
				await physics_frame
			var dealt: float = 0.0
			for each: PrototypeEnemy in training.dummies:
				dealt += each.maximum_health - each.health
			totals.append(dealt)
		print("[training] %s: basic attack %.0f buffed vs %.0f plain" % [c[3], totals[0], totals[1]])
		if totals[0] < totals[1] * 1.4:
			return "%s: basic attacks during the transform do not trigger its on-hit effect" % c[3]
	return ""

## Chiêu pháp sư tầm xa phải trúng quái ở xa, vùng thiên thạch rơi chỗ quái, tinh linh tự đuổi quái.
func _mage_ranged_checks(entry: Node) -> String:
	var current: Node = entry.get_node_or_null("PrototypeMain")
	current.training._switch_class("mage")
	await process_frame
	await process_frame
	var game: Node = await _wait_game(entry, "mage")
	var training: TrainingGrounds = game.training
	var player: PrototypePlayer = game.player
	var dummy: PrototypeEnemy = training.dummies[1]
	# Quái đi lang thang có thể thành mục tiêu gần nhất: dời ra góc bãi và đóng băng để đo cho chắc.
	for roamer: Node in training.roamers:
		if is_instance_valid(roamer):
			roamer.process_mode = Node.PROCESS_MODE_DISABLED
			(roamer as Node3D).global_position = TrainingGrounds.ORIGIN + Vector3(15, 0.5, 15)
	var cases := [["mage_martial_1", "mage_martial_1_07", 8.0, "Ba Cầu Lửa Phượng"],
		["mage_martial_1", "mage_martial_1_11", 9.0, "Cầu Lửa · Tách Ba"],
		["mage_martial_1", "mage_martial_1_13", 10.0, "Mưa Thiên Thạch Lửa"],
		["mage_martial_3", "mage_martial_3_10", 10.0, "Sao Băng Rơi"],
		["mage_martial_1", "mage_martial_1_08", 7.0, "Tinh Linh Lửa"]]
	for c: Array in cases:
		for each: PrototypeEnemy in training.dummies:
			each.health = each.maximum_health
		training._equip_martial(c[0], c[1], "skill_one")
		# Đứng xa hình nộm giữa, quay lưng về hai hình nộm bên (chúng ở phía trước theo trục z).
		player.global_position = dummy.global_position + Vector3(0, 0, c[2])
		player.look_at(Vector3(dummy.global_position.x, player.global_position.y, dummy.global_position.z))
		for i: int in 3:
			await physics_frame
		player.skill_lock_time = 0.0
		player.attack_cooldown = 0.0
		var cast_at: Vector3 = player.global_position
		player.skill(0)
		var spirit_moved: float = 0.0
		for i: int in 150:
			await physics_frame
			player.global_position = cast_at
			for node: Node in game.get_children():
				if node.name.begins_with("MartialSpirit"):
					spirit_moved = maxf(spirit_moved, (node as Node3D).global_position.distance_to(cast_at))
		var dealt: float = 0.0
		var nearest: float = 99.0
		for each: PrototypeEnemy in training.dummies:
			dealt += each.maximum_health - each.health
			nearest = minf(nearest, each.global_position.distance_to(cast_at))
		print("[training] %s (nearest dummy %.1f m) dealt %.0f (spirit moved %.1f m)" % [c[3], nearest, dealt, spirit_moved])
		if dealt <= 0.0:
			return "%s dealt no damage to dummies %.1f m away" % [c[3], nearest]
		if c[1] == "mage_martial_1_08" and spirit_moved < 2.0:
			return "Tinh Linh Lửa did not chase the dummy"
	return ""

func _wait_game(entry: Node, class_id: String) -> Node:
	for i: int in 900:
		var game: Node = entry.get_node_or_null("PrototypeMain")
		if game != null and not game.is_queued_for_deletion() and bool(game.get("booted")) \
				and game.char_stats != null and game.char_stats.character_id == class_id:
			return game
		await process_frame
	return null

func _fail(message: String) -> void:
	push_error(message)
	print("TRAINING GROUNDS TEST FAILED: " + message)
	SaveSystem.enabled = true
	quit(1)
