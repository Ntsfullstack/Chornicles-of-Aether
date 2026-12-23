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
    # 3 shot x 5.5s: chụp giữa mỗi khung hình (shot 1 và 2 có 2 khung).
    await create_timer(1.6).timeout
    await _shot(out, "intro_1a")
    await create_timer(2.8).timeout
    await _shot(out, "intro_1b")
    await create_timer(2.6).timeout
    await _shot(out, "intro_2a")
    await create_timer(2.8).timeout
    await _shot(out, "intro_2b")
    await create_timer(2.9).timeout
    await _shot(out, "intro_3")
    await create_timer(4.5).timeout
    print("[intro] ended=", ended[0])
    quit()
