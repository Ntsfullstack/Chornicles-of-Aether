extends SceneTree
## Tab Kỹ năng (CẦN cửa sổ): godot --path . --resolution WxH --script res://tools/_review_skilltab.gd -- <dir>
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()
func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(s)
    await create_timer(1.5).timeout
    var stats: CharacterStats = s.char_stats
    for i in 9:
        stats.add_exp(CharacterStats.exp_to_next(stats.level))
    var menu: CharacterMenu = CharacterMenu.open(s.popup_layer, stats, Callable(), 2)
    await create_timer(1.0).timeout
    var size := root.get_visible_rect().size
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join("skills_%dx%d.png" % [size.x, size.y]))
    var close_btn: Button = menu.find_children("*", "Button", true, false).filter(func(b): return (b as Button).text == "Đóng")[0]
    print("[skilltab] close button rect=", close_btn.get_global_rect(), " viewport=", size, " inside=", Rect2(Vector2.ZERO, size).encloses(close_btn.get_global_rect()))
    var ev := InputEventAction.new()
    ev.action = "ui_cancel"
    ev.pressed = true
    Input.parse_input_event(ev)
    await create_timer(0.3).timeout
    print("[skilltab] closed by esc=", not is_instance_valid(menu) or menu.is_queued_for_deletion())
    quit()
