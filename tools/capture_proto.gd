extends SceneTree
## Chụp màn hình prototype (chạy KHÔNG headless).
##   godot --path . --resolution 1920x1080 --script res://tools/capture_proto.gd -- <out_dir>

var out_dir := "user://shots"


func _initialize() -> void:
	SaveSystem.enabled = false  # test luôn chạy từ trạng thái mới
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(shot_name + ".png"))
	print("[capture] ", shot_name)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	await _wait(120)
	await _shot("proto_gameplay")
	s._open_dialogue()
	await _wait(40)
	await _shot("proto_dialogue")
	if s.dialogue_overlay != null:
		s.dialogue_overlay._close()
	await _wait(5)
	get_root().get_tree().paused = false
	s._open_inventory()
	await _wait(40)
	await _shot("proto_inventory")
	quit()
