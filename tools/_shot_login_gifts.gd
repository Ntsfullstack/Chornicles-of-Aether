extends SceneTree
## Chụp popup quà đăng nhập (7 ngày, hộp chọn, lịch 30 ngày). Cần cửa sổ thật:
##   godot --path . --script res://tools/_shot_login_gifts.gd -- <thư mục> [--lang=en]

const GameScene := preload("res://prototype/prototype_main.tscn")

var _out: String
var _game: Node


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("login-gifts-%d.json" % OS.get_process_id())
	_run.call_deferred()


func _open(file: String, logins: int, week: int, month: int) -> void:
	_game.daily.login_days_count = logins
	_game.daily.seven_day_claimed.assign(range(1, week + 1))
	_game.daily.month_claimed = month
	_game._daily_refresh()
	_game._daily_open_seven_day()
	await _shot(file)


func _shot(file: String) -> void:
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(file + ".png"))


func _close() -> void:
	for child: Node in _game.popup_layer.get_children():
		_game.popup_layer.remove_child(child)
		child.free()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_game = GameScene.instantiate()
	root.add_child(_game)
	await create_timer(1.0).timeout
	await _open("week_day1", 1, 0, 0)
	_game.char_stats.level = 24
	_close()
	await _open("week_day4", 4, 2, 0)
	_close()
	await _open("week_day7", 7, 6, 0)
	(_game.popup_layer.find_child("Day7", true, false).find_child("Claim", true, false) as Button).pressed.emit()
	await _shot("picker")
	_close()
	await _open("month_start", 8, 7, 0)
	_close()
	await _open("month_mid", 21, 7, 13)
	_close()
	quit(0)
