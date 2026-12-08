extends SceneTree
## Phòng Tập: vào từ menu, đổi qua cả 5 lớp, gắn + tung từng kỹ năng trong bảng; không được ghi bản lưu.
##   godot --headless --path . --script res://tools/training_grounds_test.gd

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	SaveSystem.path = "/tmp/fantasty-training-%d.json" % OS.get_process_id()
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
	print("TRAINING GROUNDS TEST PASSED (%d casts)" % casts)
	entry.queue_free()
	await process_frame
	SaveSystem.enabled = true
	quit(0)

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
