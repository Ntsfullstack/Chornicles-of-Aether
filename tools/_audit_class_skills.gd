extends SceneTree
## Đo từng kỹ năng của một lớp trong Phòng Tập: sát thương lên hình nộm, cơ chế, công thức VFX.
##   godot --headless --path . --script res://tools/_audit_class_skills.gd -- <lớp>
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var class_id: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "rogue"
	SaveSystem.path = OS.get_temp_dir().path_join("fantasty-audit.json")
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	entry._finish_splash()
	entry._start_game(class_id, true, "", true)
	var game: Node = null
	while game == null or not bool(game.get("booted")):
		await process_frame
		game = entry.get_node_or_null("PrototypeMain")
	var t: TrainingGrounds = game.training
	var p: PrototypePlayer = game.player
	for e: PrototypeEnemy in t.roamers:
		game._remove_enemy(e)
	var only: PackedStringArray = OS.get_cmdline_user_args()[1].split(",") if OS.get_cmdline_user_args().size() > 1 else PackedStringArray()
	if OS.has_environment("AUDIT_WAIT"):
		for i: int in int(OS.get_environment("AUDIT_WAIT")):
			await create_timer(5.0).timeout
			print("   wait %ds pos=%s" % [(i + 1) * 5, p.global_position])
	var rows: Array = []
	for school_value: Variant in MartialArtsDB.schools(class_id):
		var school: Dictionary = school_value
		for node_value: Variant in MartialArtsDB.active_nodes(class_id, str(school.id)):
			var node: Dictionary = node_value
			if not only.is_empty() and not only.has(str(node.id)):
				continue
			var slot: String = "ultimate" if str(node.get("kind", "")) == "ultimate" else "skill_one"
			t._equip_martial(str(school.id), str(node.id), slot)
			rows.append(await _measure(t, p, slot, str(node.id), str(node.get("name_vi", "")), str(node.get("mechanic", "")), str(node.get("vfx_recipe", ""))))
	for id: String in game.char_stats.skill_slot_options() + game.char_stats.ultimate_skill_ids():
		if MartialArtsDB.all_node_ids(class_id).has(id) or (not only.is_empty() and not only.has(id)):
			continue
		var ult: bool = id in game.char_stats.ultimate_skill_ids()
		t._equip_class_skill(id, "ultimate" if ult else "skill_one")
		var d: Dictionary = SkillDB.get_for(id, class_id)
		rows.append(await _measure(t, p, "ultimate" if ult else "skill_one", id, str(d.get("name", "")), str(d.get("mechanic", "")), str(d.get("vfx_recipe", ""))))
	for r: String in rows:
		print(r)
	SaveSystem.enabled = true
	quit(0)

func _measure(t: TrainingGrounds, p: PrototypePlayer, slot: String, id: String, label: String, mechanic: String, recipe: String) -> String:
	for e: PrototypeEnemy in t.dummies:
		e.health = e.maximum_health
	var d: PrototypeEnemy = t.dummies[1]
	p.global_position = d.global_position + Vector3(0, 0, 3.0)
	p.velocity = Vector3.ZERO
	p.look_at(Vector3(d.global_position.x, p.global_position.y, d.global_position.z))
	for i: int in 3:
		var before: Vector3 = p.global_position
		await physics_frame
		if OS.has_environment("AUDIT_TRACE") and before.distance_to(p.global_position) > 1.0:
			print("   JUMP setup %s f%d %s -> %s vel=%s" % [id, i, before, p.global_position, p.velocity])
	p.skill_lock_time = 0.0
	p.attack_cooldown = 0.0
	if slot == "ultimate":
		p.ultimate()
	else:
		p.skill(0)
	for i: int in 180:
		var before_frame: Vector3 = p.global_position
		await physics_frame
		if OS.has_environment("AUDIT_TRACE") and before_frame.distance_to(p.global_position) > 1.2:
			print("   JUMP %s f%d %s -> %s vel=%s dash=%.2f" % [id, i, before_frame, p.global_position, p.velocity, p.dash_time])
		if OS.has_environment("AUDIT_TRACE") and (i % 10 == 0 or OS.get_environment("AUDIT_TRACE") == "fall") and (OS.get_environment("AUDIT_TRACE") != "fall" or p.global_position.y < 10.5):
			print("   %s f%d pos=%s vel=%s dash=%.2f lock=%.2f imp=%s floor=%s" % [id, i, p.global_position, p.velocity, p.dash_time, p.skill_lock_time, p._skill_impulse, p.is_on_floor()])
	var dealt: float = 0.0
	var alive: int = 0
	for e: PrototypeEnemy in t.dummies:
		if is_instance_valid(e) and not e.dead:
			alive += 1
	if alive < t.dummies.size():
		print("[audit] dummies alive %d after %s" % [alive, id])
	if p.global_position.distance_to(d.global_position) > 8.0 or p.health <= 0.0 or not is_equal_approx(Engine.time_scale, 1.0):
		print("[audit] state after %s: pos=%s hp=%.0f time_scale=%.2f stun=%s" % [id, p.global_position, p.health, Engine.time_scale, Elements.is_stunned(p.element_state)])
	for e: PrototypeEnemy in t.dummies:
		dealt += e.maximum_health - e.health
	return "[audit] %-22s %-34s mech=%-10s recipe=%-28s dmg=%6.0f%s" % [id, label, mechanic, recipe, dealt, "   <-- KHÔNG SÁT THƯƠNG" if dealt <= 0.0 else ""]
