extends SceneTree
## Chụp R9 Đồng Tuyết trong game: godot --path . --resolution 1280x720 --script res://tools/_shot_r9.gd -- <thư_mục>
func _initialize() -> void:
    SaveSystem.enabled = false
    var out: String = OS.get_cmdline_user_args()[0]
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    for i in 5: await process_frame
    game.char_stats.level = 55
    var k := 0
    for spot in [Vector2(90, -290), Vector2(130, -282), Vector2(172, -246), Vector2(140, -312), Vector2(118, -306), Vector2(214, -306), Vector2(232, -210)]:
        game.player.global_position = Vector3(spot.x, game.R9Layout.height(spot) + 1.5, spot.y)
        game._load_forest_floor()
        game.camera_rig.global_position = game.player.global_position + Vector3(0, 13.8, 16.4)
        for i in 150: await process_frame
        await RenderingServer.frame_post_draw
        root.get_viewport().get_texture().get_image().save_png(out + "/r9_%d.png" % k)
        k += 1
    print("[shot_r8] ok")
    quit()
