extends SceneTree
## Quái R4 + boss + Gió Lạnh (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_peak_combat.gd -- <dir>
const L := preload("res://prototype/world/regions/r4_layout.gd")
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await create_timer(0.6).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _tp(game: Node, at: Vector2) -> void:
    game.player.global_position = Vector3(at.x, L.height(at) + 0.6, at.y)
    game.player.velocity = Vector3.ZERO
    game._load_forest_floor()
    game.camera_rig.global_position = game.player.global_position + Vector3(0, 13.8, 16.4)
    await create_timer(2.5).timeout

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(1.5).timeout
    game.player.max_health = 99999.0
    game.player.health = 99999.0
    for p: Array in [["c_camp1", Vector2(20, -214)], ["c_camp2", Vector2(-12, -250)], ["c_camp4", Vector2(22, -272)], ["c_ruins_elite", Vector2(-28, -270)]]:
        await _tp(game, p[1])
        await _shot(out, p[0])
    await _tp(game, Vector2(6, -282))
    await create_timer(3.0).timeout
    await _shot(out, "c_boss")
    for e in game.enemies:
        if e.archetype_id == "peak_star_keeper":
            e.health = e.max_health * 0.45
            e.take_damage(1.0) if e.has_method("take_damage") else null
    await create_timer(4.0).timeout
    await _shot(out, "c_boss_p2")
    game.player.cold_stacks = 3
    await _shot(out, "c_cold")
    quit()
