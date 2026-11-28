extends SceneTree
## Hạ 3 bộ xương, bấm chuột thật vào "Nhận thưởng", chụp ảnh popup phần thưởng.
##   godot --path . --resolution 1920x1080 --script res://tools/reward_click_test.gd -- <out_dir>

var out_dir := "user://shots"


func _initialize() -> void:
	SaveSystem.enabled = false  # test luôn chạy từ trạng thái mới
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _find_button(n: Node, label: String) -> Button:
	if n is Button and (n as Button).text == label and (n as Button).is_visible_in_tree():
		return n
	for c in n.get_children():
		var r := _find_button(c, label)
		if r:
			return r
	return null


func _click(pos: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(n + ".png"))


func _run() -> void:
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	await _wait(60)
	for e in s.enemies.duplicate():  # danh sách thay đổi khi quái chết (chờ hồi sinh)
		e.take_damage(9999.0, s.player.global_position)
		await _wait(5)
	await _wait(40)
	var btn := _find_button(root, "Nhận thưởng")
	print("[reward_btn] found=", btn != null)
	if btn:
		await _shot("reward_1_done")
		await _click(btn.get_global_rect().get_center())
		await create_timer(0.6).timeout
		var close_btn := _find_button(root, "Đóng")
		print("[reward_popup_opened] ", close_btn != null)
		await _shot("reward_2_popup")
		if close_btn:
			await _click(close_btn.get_global_rect().get_center())
			await create_timer(0.6).timeout  # popup mờ dần 0.15s rồi mới giải phóng
			print("[reward_popup_closed] ", _find_button(root, "Đóng") == null)
	await create_timer(3.0).timeout
	print("[enemies_left] ", s.enemies.filter(func(x): return is_instance_valid(x) and not x.dead).size(), "  sword_in_bag=", s.char_stats.inventory.any(func(en): return en.item.id == "sword_mistblue"), " gold=", s.char_stats.gold)
	quit()
