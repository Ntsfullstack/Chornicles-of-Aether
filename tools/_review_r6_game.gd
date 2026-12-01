extends SceneTree
## R6 trong game thật (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_r6_game.gd -- <dir>
const L := preload("res://prototype/world/regions/r6_layout.gd")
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

func _tp(game: Node, at: Vector2) -> void:
    game.player.global_position = Vector3(at.x, L.height(at) + 0.8, at.y)
    game.player.velocity = Vector3.ZERO
    game._load_forest_floor()
    game.camera_rig.global_position = game.player.global_position + Vector3(0, 13.8, 16.4)
    await create_timer(1.2).timeout

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    root.get_node("/root/Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(1.5).timeout
    game.player.max_health = 9999999
    game.player.health = 9999999
    game.quest_manager.states["ch5_epilogue"] = "active"
    game._sync_star_gate()
    var gate: Vector3 = game.world_data.poi_position("isles_star_gate")
    game.player.global_position = gate + Vector3(0, 2.0, 3.0)
    game._load_forest_floor()
    await create_timer(1.2).timeout
    await _shot(out, "g6_r5_gate")
    game._take_star_gate("to_temple")
    await create_timer(2.0).timeout
    print("[r6] arrived: ", game.player.global_position, " area=", game._current_map_area().region_id)
    await _shot(out, "g6_arrive")
    # Lao ra mép đảo phía đông: phải bị chặn.
    await _walk(game, Vector2(1.0, 0.0), 4.0)
    print("[r6] east edge: ", game.player.global_position, " walk=", L.walkable(Vector2(game.player.global_position.x, game.player.global_position.z)))
    await _shot(out, "g6_edge")
    await _tp(game, Vector2(-160, 182))
    await _shot(out, "g6_hall")
    await _tp(game, Vector2(-100, 146))
    game._light_temple_altar("sun")
    await _shot(out, "g6_sun_lit")
    game._light_temple_altar("moon")
    print("[r6] both lit=", game.r6_root.both_altars_lit())
    await _tp(game, Vector2(-188, 124))
    await create_timer(1.5).timeout
    await _shot(out, "g6_sanctum")
    for p: Array in [["g6_camp_sun", Vector2(-100, 128)], ["g6_camp_moon", Vector2(-228, 200)], ["g6_elite", Vector2(-166, 194)], ["g6_boss", Vector2(-196, 112)]]:
        await _tp(game, p[1])
        game.player.health = 9999999
        await create_timer(2.5).timeout
        var names: Array[String] = []
        for e in game.enemies:
            if is_instance_valid(e) and e.global_position.distance_to(game.player.global_position) < 25.0:
                names.append("%s@%.1f" % [e.archetype_id, e.global_position.y - L.BASE])
        print("[r6] ", p[0], " enemies: ", names)
        await _shot(out, p[0])
    quit()
