extends SceneTree
## Chụp phim mở đầu (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_intro.gd -- <dir>
func _initialize() -> void:
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    var layer := CanvasLayer.new()
    root.add_child(layer)
    var intro := IntroCinematic.new()
    intro.theme = CozyTheme.get_theme()
    layer.add_child(intro)
    var ended: Array[bool] = [false]
    intro.finished.connect(func() -> void: ended[0] = true)
    await create_timer(2.5).timeout
    await _shot(out, "intro_a")
    await create_timer(7.5).timeout
    await _shot(out, "intro_b")
    await create_timer(7.0).timeout
    await _shot(out, "intro_c")
    await create_timer(7.5).timeout
    await _shot(out, "intro_d")
    await create_timer(7.0).timeout
    await _shot(out, "intro_e")
    await create_timer(7.0).timeout
    await _shot(out, "intro_f")
    await create_timer(8.0).timeout
    print("[intro] ended=", ended[0])
    quit()
