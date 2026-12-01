extends SceneTree
## R5 trong game thật (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_r5_game.gd -- <dir>
const L := preload("res://prototype/world/regions/r5_layout.gd")
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await create_timer(0.8).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _walk(game: Node, dir: Vector2, seconds: float) -> void:
    game.player.set_move_input(dir)
    await create_timer(seconds).timeout
    game.player.set_move_input(Vector2.ZERO)

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    root.get_node("/root/Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(1.5).timeout
    game.quest_manager.states["ch4_epilogue"] = "active"
    var ferry: Vector3 = game.world_data.poi_position("coast_ferry")
    game.player.global_position = ferry + Vector3(1.5, 1.5, 0)
    game._load_forest_floor()
    await create_timer(1.0).timeout
    await _shot(out, "g5_coast_ferry")
    game._take_ferry("to_isles")
    await create_timer(2.0).timeout
    print("[r5] after ferry: ", game.player.global_position, " area=", game._current_map_area().region_id)
    await _shot(out, "g5_arrive")
    # Đi ra mép cầu tàu rồi lao xuống biển phía tây-bắc: phải bị chặn ở nước nông.
    await _walk(game, Vector2(0.0, -1.0), 3.0)
    print("[r5] walk north off pier: ", game.player.global_position, " h=", L.height(Vector2(game.player.global_position.x, game.player.global_position.z)))
    await _shot(out, "g5_deep_block")
    # Lên đảo, đi theo doi cát sang Pháo Đài.
    game.player.global_position = Vector3(266, 1.5, 25)
    game._load_forest_floor()
    await create_timer(0.8).timeout
    await _walk(game, Vector2(0.75, -0.65), 4.5)
    print("[r5] along sandbar: ", game.player.global_position)
    await _shot(out, "g5_sandbar")
    game.player.max_health = 9999999
    game.player.health = 9999999
    for p: Array in [["g5_camp_palm", Vector2(304, 88)], ["g5_atoll", Vector2(356, 42)], ["g5_boss", Vector2(372, 48)]]:
        game.player.global_position = Vector3(p[1].x, maxf(L.height(p[1]), -0.3) + 1.0, p[1].y)
        game._load_forest_floor()
        game.camera_rig.global_position = game.player.global_position + Vector3(0, 13.8, 16.4)
        game.player.health = 9999999
        await create_timer(2.5).timeout
        var names: Array[String] = []
        for e in game.enemies:
            if is_instance_valid(e) and e.global_position.distance_to(game.player.global_position) < 25.0:
                names.append("%s@%.1f" % [e.archetype_id, e.global_position.y])
        print("[r5] ", p[0], " enemies: ", names)
        await _shot(out, p[0])
    quit()
