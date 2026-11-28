extends SceneTree
## Chụp nghĩa địa + test rơi/nhặt quặng.
##   godot --path . --resolution 1920x1080 --script res://tools/graveyard_test.gd -- <out_dir>

func _initialize() -> void:
	SaveSystem.enabled = false  # test luôn chạy từ trạng thái mới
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
	s.player.global_position = Vector3(15, 0.65, -8)
	s.player.invulnerable_time = 999.0
	s.camera_rig.global_position = s.player.global_position + Vector3(0, 13.8, 16.4)
	await create_timer(2.5).timeout
	await _shot(out.path_join("graveyard.png"))
	var e = s.enemies[0]
	var at: Vector3 = e.global_position
	e.take_damage(9999.0, s.player.global_position)
	await create_timer(0.3).timeout
	print("[loot] spawned=", s.loot_nodes.size())
	s.player.global_position = Vector3(at.x, 0.65, at.z)
	await create_timer(0.3).timeout
	print("[loot] after_pickup=", s.loot_nodes.size(), " text='", s.combat_label.text, "'")
	quit()
