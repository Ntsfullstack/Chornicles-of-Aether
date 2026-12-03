extends SceneTree
## Chụp HUD + tab Kỹ năng/Chiến Kỹ cho từng lớp: godot --path . --resolution 1280x720 --script res://tools/_shot_skills_ui.gd -- <thư_mục>
func _initialize() -> void:
    SaveSystem.enabled = false
    var out: String = OS.get_cmdline_user_args()[0]
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    for i in 40:
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(out + "/hud.png")
    var menu: Node = CharacterMenu.open(game.popup_layer, game.char_stats, Callable(), 2, Callable())
    for i in 15:
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(out + "/tab_skills.png")
    menu._switch(3)
    for i in 15:
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(out + "/tab_martial.png")
    quit()
