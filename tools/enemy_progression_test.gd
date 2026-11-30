extends SceneTree

func _initialize() -> void:
	var expected := [196, 254, 324, 407]
	for i in expected.size():
		var actual := CharacterStats.exp_to_next(i + 1)
		print("[xp_curve] lv=%d need=%d" % [i + 1, actual])
		if actual != expected[i]:
			push_error("unexpected xp curve")
			quit(1)
			return
	var same := EnemyDB.exp_for(3, 3, 40, "normal")
	var low := EnemyDB.exp_for(6, 1, 40, "normal")
	var elite := EnemyDB.exp_for(3, 3, 40, "elite")
	print("[enemy_exp] same=%d low=%d elite=%d" % [same, low, elite])
	if low >= same or elite <= same:
		push_error("enemy exp scaling is invalid")
		quit(1)
		return
	quit(0)
