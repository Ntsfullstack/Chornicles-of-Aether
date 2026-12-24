extends SceneTree
## Wave D Visual QA (German main menu): checks EINSTELLUNGEN and account button clipping at 1600x900 & 1280x720.
## Usage:
##   Godot --path . --resolution 1600x900 --script res://tools/_shot_waveDqa_de.gd -- C:/tmp/waves/shots/waveD_qa --lang=de

func _initialize() -> void:
	SaveSystem.enabled = false
	var tmp: String = OS.get_temp_dir().path_join("waveDqa-de-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp)
	SaveSystem.configure_root(tmp)
	_run.call_deferred()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("[qa-shot] ", path)


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 and not args[0].begins_with("--") else "C:/tmp/waves/shots/waveD_qa"
	DirAccess.make_dir_recursive_absolute(out)
	var win: Vector2i = DisplayServer.window_get_size()
	var pfx: String = "%s_%dx%d_" % [Loc.current(), win.x, win.y]
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	await create_timer(3.0).timeout
	await _shot(out.path_join(pfx + "main_menu.png"))
	var menu: Control = entry.layer.get_child(0) as Control
	var settings_btn := menu.find_child("SettingsButton", true, false) as Button
	var acc_btn := menu.find_child("AccountButton", true, false) as Button
	if settings_btn != null and acc_btn != null:
		print("[qa-de] SettingsButton text='%s' size=%s min=%s" % [Loc.t(settings_btn.text), settings_btn.size, settings_btn.get_combined_minimum_size()])
		print("[qa-de] AccountButton text='%s' size=%s min=%s" % [Loc.t(acc_btn.text), acc_btn.size, acc_btn.get_combined_minimum_size()])
		acc_btn.pressed.emit()
		await create_timer(0.45).timeout
		await _shot(out.path_join(pfx + "main_menu_account.png"))
	quit(0)
