extends SceneTree
## Ảnh kiểm nhân vật chạm đất: đứng, cưỡi ngựa, đánh thường. Tiền tố "before" dựng lại lỗi cũ (tâm khung ở gốc).
##   Godot --path . --resolution 1280x720 --script res://tools/_shot_player_ground.gd -- <thư mục> [before]


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("ground-%d.json" % OS.get_process_id())
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var before: bool = args.size() > 1 and args[1] == "before"
	var game: Node = (load("res://prototype/prototype_main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	var p: PrototypePlayer = game.player
	if before:
		p.body_collision.position.y = 0.0
		p.position.y += 0.9
	await create_timer(2.0).timeout
	var cam := Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	cam.make_current()
	var prefix: String = args[0].path_join("before_" if before else "after_")
	p.rotation.y = PI * 0.75
	var ground := Vector3(p.global_position.x, 0.0, p.global_position.z)
	cam.look_at_from_position(ground + Vector3(0.0, 1.8, 7.5), ground + Vector3.UP * 1.1)
	await _shot(prefix + "stand.png")
	p.mount()
	cam.look_at_from_position(ground + Vector3(0.0, 2.4, 10.0), ground + Vector3.UP * 1.7)
	await create_timer(0.6).timeout
	await _shot(prefix + "mount.png")
	p.dismount()
	await create_timer(0.5).timeout
	p.request_attack() if p.has_method("request_attack") else p.call("attack") if p.has_method("attack") else null
	await create_timer(0.18).timeout
	await _shot(prefix + "attack.png")
	quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
