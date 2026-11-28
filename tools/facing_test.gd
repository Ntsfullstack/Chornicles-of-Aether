extends SceneTree
## Kiểm tra model nhìn đúng hướng di chuyển/mục tiêu (dot > 0 là đúng).
##   godot --headless --path . --script res://tools/facing_test.gd

func _initialize() -> void:
	SaveSystem.enabled = false
	_run.call_deferred()

func _face_dot(body: Node3D, model: Node3D, target: Vector3) -> float:
	var to := target - body.global_position
	to.y = 0
	var face := model.global_transform.basis.z  # mặt trước model KayKit = +Z cục bộ
	face.y = 0
	return face.normalized().dot(to.normalized())

func _run() -> void:
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	await create_timer(0.5).timeout
	var p: PrototypePlayer = s.player
	p.move_input = Vector2(1, 0)  # chạy sang phải (+X)
	await create_timer(0.4).timeout
	p.move_input = Vector2.ZERO
	print("[player run +X] dot=%.2f" % _face_dot(p, s.player_visual, p.global_position + Vector3.RIGHT))
	var e: PrototypeEnemy = s.enemies[0]
	e.awakened = true
	p.global_position = e.global_position + Vector3(0, 0, 5)
	await create_timer(0.6).timeout
	print("[enemy faces player] dot=%.2f" % _face_dot(e, e.visual, p.global_position))
	quit()
