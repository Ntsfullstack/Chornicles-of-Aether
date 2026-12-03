extends SceneTree
## Chụp màn đặt tên + HUD với lớp Hiệp Sĩ: godot --path . --resolution 1280x720 --script res://tools/_shot_naming.gd -- <thư_mục>
func _initialize() -> void:
    SaveSystem.enabled = false
    var out: String = OS.get_cmdline_user_args()[0]
    root.get_node("Router").params = {"character_id": "knight", "player_name": "Elara Gió Lam"}
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    for i in 50:
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(out + "/hud_knight.png")
    NameEntry.open(game.popup_layer, "Hiệp Sĩ Aether")
    for i in 10:
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(out + "/naming.png")
    quit()
