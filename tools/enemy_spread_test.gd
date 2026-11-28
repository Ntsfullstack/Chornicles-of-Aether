extends SceneTree
## Cho 3 bộ xương đuổi người chơi đứng yên 6 giây, đo khoảng cách nhỏ nhất giữa các con.
##   godot --headless --path . --script res://tools/enemy_spread_test.gd

func _initialize() -> void:
	SaveSystem.enabled = false  # test luôn chạy từ trạng thái mới
	_run.call_deferred()

func _run() -> void:
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	s.player.global_position = Vector3(15, 0.65, -9)
	s.player.invulnerable_time = 999.0  # không chết trong lúc đo
	for e in s.enemies:
		e.awakened = true
	await create_timer(6.0).timeout
	var alive: Array = s.enemies.filter(func(e): return is_instance_valid(e) and not e.dead)
	var min_d := 999.0
	for i in alive.size():
		for j in range(i + 1, alive.size()):
			min_d = minf(min_d, alive[i].global_position.distance_to(alive[j].global_position))
	var to_player: Array = alive.map(func(e): return snappedf(e.global_position.distance_to(s.player.global_position), 0.01))
	print("[spread] min_enemy_distance=%.2f dist_to_player=%s" % [min_d, to_player])
	quit()
