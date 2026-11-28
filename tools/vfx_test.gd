extends SceneTree
## Chụp hiệu ứng chiến đấu. Chạy có cửa sổ:
##   godot --path . --resolution 1920x1080 --script res://tools/vfx_test.gd -- <out_dir>

func _initialize() -> void:
	SaveSystem.enabled = false
	_run.call_deferred()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	var p: PrototypePlayer = s.player
	p.global_position = Vector3(15, 0.65, -12.5)
	p.invulnerable_time = 999.0
	s.camera_rig.global_position = p.global_position + Vector3(0, 13.8, 16.4)
	for e in s.enemies:
		e.awakened = true
	await create_timer(3.0).timeout
	p.look_at(s._nearest_enemy().global_position, Vector3.UP)
	p.attack()
	await create_timer(0.08).timeout
	await _shot(out.path_join("1_slash_hit.png"))
	await create_timer(0.6).timeout
	p.skill(1)
	await create_timer(0.1).timeout
	await _shot(out.path_join("2_whirlwind.png"))
	await create_timer(0.5).timeout
	s.char_stats.add_exp(120)
	await create_timer(0.2).timeout
	await _shot(out.path_join("3_levelup.png"))
	quit()
