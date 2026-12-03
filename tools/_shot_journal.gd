extends SceneTree
## Chụp tab Sổ Tay, Thành Tựu, Bảng Ủy Thác (cần cửa sổ):
##   godot --path . --resolution 1280x720 --script res://tools/_shot_journal.gd -- <thư_mục>


func _initialize() -> void:
    SaveSystem.enabled = false
    var out: String = OS.get_cmdline_user_args()[0]
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var stats: CharacterStats = game.char_stats
    for i: int in 60:
        stats.record_bestiary_kill("bone_grunt")
    for i: int in 12:
        stats.record_bestiary_kill("forest_wolf")
    stats.level = 12
    game._check_achievements()
    var menu: Node = CharacterMenu.open(game.popup_layer, stats, Callable(), 7, Callable())
    for frame: int in 20:
        await process_frame
    await _shot(out + "/tab_bestiary.png")
    menu._switch(8)
    for frame: int in 10:
        await process_frame
    await _shot(out + "/tab_achievements.png")
    menu.queue_free()
    await process_frame
    var board: Dictionary = game.bounty_boards.boards[1]
    var node: Node3D = board["node"]
    game.player.global_position = node.position + Vector3(0, 30, 4.5)
    game._load_forest_floor()
    for frame: int in 80:
        await process_frame
    game.player.global_position = node.global_position + Vector3(0, 0.8, 4.0)
    for frame: int in 30:
        await process_frame
    await _shot(out + "/board_world.png")
    game.bounty_boards.open(str(board["region"]))
    for frame: int in 10:
        await process_frame
    await _shot(out + "/board_popup.png")
    quit(0)


func _shot(path: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(path)
    print("[shot] " + path)
