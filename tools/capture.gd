extends SceneTree
## Chụp màn hình từng scene ra thư mục chỉ định (chạy KHÔNG headless).
##   godot --path . --resolution 1920x1080 --script res://tools/capture.gd -- <out_dir>

var out_dir := "user://shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("[capture] ", name)


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	root.get_node("/root/Router")._busy = true  # chặn chuyển cảnh do click ngoài ý muốn
	for pair in [["title", "res://scenes/title/title_screen.tscn"], ["home", "res://scenes/home/home_screen.tscn"],
			["chapters", "res://scenes/chapter/chapter_select.tscn"]]:
		var inst: Node = load(pair[1]).instantiate()
		root.add_child(inst)
		await _wait(150)
		await _shot(pair[0])
		inst.queue_free()
		await process_frame

	root.get_node("/root/Router").params = {"chapter": "ch01"}
	var s: Node = load("res://scenes/story/story_scene.tscn").instantiate()
	root.add_child(s)
	await _wait(260)
	s._complete_line()
	await _wait(5)
	await _shot("story_narration")
	for i in 3:
		s._step()
		s._complete_line()
	await _wait(60)
	await _shot("story_dialogue")
	s._step()
	await _wait(40)
	await _shot("story_choice")
	quit()
