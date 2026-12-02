extends SceneTree
## R7 trong game thật (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_r7_game.gd -- <dir>
const L := preload("res://prototype/world/regions/r7_layout.gd")
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await create_timer(0.8).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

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
    game.quest_manager.states["ch6_epilogue"] = "active"
    game._sync_star_gate()
    var gate: Vector3 = game.world_data.poi_position("temple_dawn_gate")
    var g2 := Vector2(gate.x - 2.5, gate.z - 2.5)
    game.player.global_position = Vector3(g2.x, game.R6Layout.height(g2) + 1.0, g2.y)
    game._load_forest_floor()
    await create_timer(1.5).timeout
    await _shot(out, "g7_r6_gate")
    game._take_star_gate("to_highland")
    await create_timer(2.5).timeout
    print("[r7] arrived: ", game.player.global_position, " area=", game._current_map_area().region_id)
    await _shot(out, "g7_arrive")
    for p: Array in [["g7_camp", Vector2(506, -208)], ["g7_stone", Vector2(478, -258)], ["g7_bones", Vector2(536, -218)], ["g7_forge", Vector2(588, -222)], ["g7_wind", Vector2(503, -296)], ["g7_caldera_sealed", Vector2(540, -272)]]:
        await _tp(game, p[1])
        await _shot(out, p[0])
    for r in ["stone", "wind", "fire"]:
        game._touch_highland_rune(r)
    await _tp(game, Vector2(548, -282))
    game.player.health = 9999999
    await create_timer(3.0).timeout
    var names: Array[String] = []
    for e in game.enemies:
        if is_instance_valid(e) and e.global_position.distance_to(game.player.global_position) < 30.0:
            names.append("%s@%.1f" % [e.archetype_id, e.global_position.y - L.BASE])
    print("[r7] boss area enemies: ", names)
    await _shot(out, "g7_boss")
    for p: Array in [["g7_camp_bones", Vector2(526, -232)], ["g7_elite", Vector2(540, -256)]]:
        await _tp(game, p[1])
        game.player.health = 9999999
        await create_timer(2.5).timeout
        await _shot(out, p[0])
    quit()
