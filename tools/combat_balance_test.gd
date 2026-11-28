extends SceneTree
## Mô phỏng chiến đấu: người chơi cấp 1 (dao găm) đánh 3 bộ xương. In thời gian, máu mất, EXP.
##   godot --headless --path . --script res://tools/combat_balance_test.gd

func _initialize() -> void:
	SaveSystem.enabled = false  # test luôn chạy từ trạng thái mới
	_run.call_deferred()

func _run() -> void:
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	await process_frame
	var p: PrototypePlayer = s.player
	p.global_position = Vector3(15, 0.65, -12)
	for e in s.enemies:
		e.awakened = true
	var t := 0.0
	var kills_start: int = s.overworld_kills
	var hp_start := p.health
	var lowest := p.health
	var casts := 0
	var damage_events: Array = []
	for e in s.enemies:
		e.damage_number.connect(func(a, _pos, c): damage_events.append([a, c]))
	while t < 40.0 and s.overworld_kills - kills_start < 3:
		var target = s._nearest_enemy()
		if target != null:
			var to: Vector3 = target.global_position - p.global_position
			to.y = 0
			p.move_input = Vector2(to.x, to.z).normalized() if to.length() > 2.5 else Vector2.ZERO
		if p.can_cast("jump_slash"):
			p.skill(0); casts += 1
		elif p.can_cast("whirlwind"):
			p.skill(1); casts += 1
		else:
			p.attack()
		lowest = minf(lowest, p.health)
		await create_timer(0.1).timeout
		t += 0.1
	var crits := damage_events.filter(func(d): return d[1]).size()
	var dmg := damage_events.map(func(d): return d[0])
	print("[combat] kills=", s.overworld_kills - kills_start, " time=", snappedf(t, 0.1), "s hp ", roundi(hp_start), "->", roundi(p.health), " lowest=", roundi(lowest), "/", roundi(p.max_health), " casts=", casts, " hits=", dmg.size(), " crits=", crits, " dmg_min=", dmg.min(), " dmg_max=", dmg.max())
	for e in s.enemies:
		if is_instance_valid(e) and not e.dead:
			print("[alive] ", e.name, " hp=", roundi(e.health), "/", roundi(e.maximum_health), " pos=", e.global_position.snappedf(0.1), " dist=", snappedf(e.global_position.distance_to(p.global_position), 0.1), " awakened=", e.awakened, " player=", p.global_position.snappedf(0.1))
	print("[progress] lv=%d xp=%d attr_pts=%d skill_pts=%d inventory=%d" % [s.char_stats.level, s.char_stats.xp, s.char_stats.attribute_points, s.char_stats.skill_points, s.char_stats.inventory.size()])
	await create_timer(16.0).timeout
	print("[respawn] enemies_alive=", s.enemies.filter(func(e): return is_instance_valid(e) and not e.dead).size())
	quit()
