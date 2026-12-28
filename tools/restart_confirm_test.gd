extends SceneTree
## "Chơi lại từ đầu" trong Menu tạm dừng nằm cạnh "Tiếp tục": bấm một lần không được mất nhân vật.
##   godot --headless --path . --script res://tools/restart_confirm_test.gd

var _game: Node


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void: _fail("hết giờ"))
	_run.call_deferred()


func _fail(message: String) -> void:
	push_error("[restart_confirm] " + message)
	print("[restart_confirm] FAIL: " + message)
	quit(1)


func _button(popup: Node, caption: String) -> Button:
	for node: Node in popup.find_children("*", "Button", true, false):
		if (node as Button).text == caption:
			return node
	return null


## Mở menu, bấm "Chơi lại từ đầu", trả về hộp hỏi lại.
func _ask() -> Node:
	_game._open_menu()
	await create_timer(0.3).timeout
	var restart: Button = _button(_game.popup_layer, "Chơi lại từ đầu")
	if restart == null:
		return null
	restart.pressed.emit()
	await create_timer(0.4).timeout
	return _game.popup_layer.get_node_or_null("RestartConfirmPopup")


func _run() -> void:
	SaveSystem.path = OS.get_temp_dir().path_join("restart-confirm-%d.json" % OS.get_process_id())
	_game = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(_game)
	current_scene = _game
	if not _game.booted:
		await _game.boot_finished
	_game._save_game()
	if not FileAccess.file_exists(SaveSystem.path):
		return _fail("không tạo được bản lưu thử")
	var popup: Node = await _ask()
	if popup == null:
		return _fail("bấm Chơi lại từ đầu mà không có hộp hỏi lại")
	if not FileAccess.file_exists(SaveSystem.path):
		return _fail("bản lưu mất trước khi người chơi xác nhận")
	_button(popup, "Giữ nhân vật").pressed.emit()
	await create_timer(0.4).timeout
	if not FileAccess.file_exists(SaveSystem.path):
		return _fail("chọn Giữ nhân vật mà vẫn mất bản lưu")
	popup = await _ask()
	if popup == null:
		return _fail("lần hai không hiện hộp hỏi lại")
	_button(popup, "Xoá và chơi lại").pressed.emit()
	if FileAccess.file_exists(SaveSystem.path):
		return _fail("đã xác nhận mà bản lưu vẫn còn")
	print("[restart_confirm] PASS")
	quit()
