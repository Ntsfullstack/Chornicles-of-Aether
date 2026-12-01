extends SceneTree
## Chụp HUD chuyển chức (CẦN cửa sổ)
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()
func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    root.get_node("/root/Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(1.5).timeout
    game.char_stats.level = 40
    game.char_stats.awaken(1)
    game.char_stats.awaken(2)
    game._sync_awakening_aura()
    game._show_progress_banner("Chuyển Chức · %s" % game.char_stats.awakening_title())
    game._update_progress_hud()
    await create_timer(1.0).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join("awaken.png"))
    quit()
