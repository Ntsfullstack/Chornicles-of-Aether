extends SceneTree
## R4 trong game thật (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_r4_game.gd -- <dir>
const L := preload("res://prototype/world/regions/r4_layout.gd")
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await create_timer(0.8).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _tp(game: Node, at: Vector2) -> void:
    game.player.global_position = Vector3(at.x, L.height(at) + 0.6, at.y)
    game.player.velocity = Vector3.ZERO
    game._load_forest_floor()
    game.camera_rig.global_position = game.player.global_position + Vector3(0, 13.8, 16.4)
    await create_timer(1.5).timeout

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(1.5).timeout
    # Đi bộ thật từ R1 qua đèo lên R4.
    game.player.global_position = Vector3(30, 5.5, -184)
    game._load_forest_floor()
    game.camera_rig.global_position = game.player.global_position + Vector3(0, 13.8, 16.4)
    await create_timer(1.2).timeout
    await _shot(out, "g_pass_r1")
    var walk: Array[Vector2] = [Vector2(0.75, -0.65), Vector2(0.1, -1.0), Vector2(0.0, -1.0)]
    for dir: Vector2 in walk:
        game.player.set_move_input(dir)
        await create_timer(2.2).timeout
    game.player.set_move_input(Vector2.ZERO)
    print("[walk] after pass: ", game.player.global_position, " area=", game._current_map_area().region_id)
    await _shot(out, "g_walked_in")
    for p: Array in [["g_guardpost", Vector2(44, -219)], ["g_pass", Vector2(4, -233)], ["g_switch", Vector2(-38, -252)],
            ["g_ruins", Vector2(-28, -262)], ["g_summit", Vector2(6, -288)], ["g_lookdown", Vector2(-10, -275)]]:
        await _tp(game, p[1])
        await _shot(out, p[0])
    # Từ R1 nhìn lên (đài thiên văn là mốc)
    await _tp(game, Vector2(0, -160))
    game.player.global_position.y = 6.0
    await _shot(out, "g_from_r1")
    quit()
