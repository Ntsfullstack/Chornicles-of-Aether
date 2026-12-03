extends SceneTree
## Chụp 4 loại rương Bí Thuật và nhân vật cưỡi ngựa (cần cửa sổ):
##   godot --path . --resolution 1280x720 --script res://tools/_shot_mystic.gd -- <thư_mục>


func _initialize() -> void:
    SaveSystem.enabled = false
    var out: String = OS.get_cmdline_user_args()[0]
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var stats: CharacterStats = game.char_stats
    for key: String in stats.mystic_skills:
        stats.mystic_skills[key] = true
    game._apply_mystic_world_state()
    var caches: MysticCaches = game.mystic_caches
    var seen: Dictionary = {}
    for id: String in caches.specs:
        var kind: String = str(caches.specs[id]["kind"])
        if seen.has(kind):
            continue
        seen[kind] = true
        var node: Node3D = caches.nodes[id]
        game.player.global_position = node.global_position + Vector3(0, 1.2, 4.0)
        game._load_forest_floor()
        for frame: int in 60:
            await process_frame
        await _shot(out + "/cache_%s.png" % kind)
    game.player.global_position = game.world_data.poi_position("coast_crossroads") + Vector3.UP
    game._load_forest_floor()
    for frame: int in 30:
        await process_frame
    game.player.activate_mystic_skill("taming")
    game.player.set_move_input(Vector2(1, 0))
    for frame: int in 40:
        await process_frame
    await _shot(out + "/mount_run.png")
    game.player.set_move_input(Vector2.ZERO)
    for frame: int in 30:
        await process_frame
    await _shot(out + "/mount_idle.png")
    quit(0)


func _shot(path: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(path)
    print("[shot] " + path)
