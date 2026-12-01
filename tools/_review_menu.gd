extends SceneTree
## Chụp màn mở đầu + menu chính (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_menu.gd -- <dir>
func _initialize() -> void:
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    var main: String = str(ProjectSettings.get_setting("application/run/main_scene"))
    root.add_child(load(main).instantiate())
    await create_timer(1.2).timeout
    await _shot(out, "menu_splash")
    await create_timer(2.5).timeout
    await _shot(out, "menu_main")
    quit()
