extends SceneTree
## Vòm phong ấn chặn người chơi + bản đồ R4 (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_r4_seal_map.gd -- <dir>
const L := preload("res://prototype/world/regions/r4_layout.gd")
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await create_timer(0.8).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    root.get_node("/root/Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(1.5).timeout
    var at := Vector2(6, -276)
    game.player.global_position = Vector3(at.x, L.height(at) + 0.6, at.y)
    game._load_forest_floor()
    game._set_summit_seal()
    game.camera_rig.global_position = game.player.global_position + Vector3(0, 13.8, 16.4)
    await create_timer(1.5).timeout
    game.player.set_move_input(Vector2(0.0, -1.0))
    await create_timer(4.0).timeout
    game.player.set_move_input(Vector2.ZERO)
    var d: float = Vector2(game.player.global_position.x - 6, game.player.global_position.z + 293).length()
    print("[seal] player dist to arena center after walking in: %.1f (seal radius 9)" % d)
    await _shot(out, "seal_block")
    # Bên trong vòm khi tải game → bị đẩy ra.
    game.player.global_position = Vector3(6, L.height(Vector2(6, -293)) + 0.6, -293)
    game._set_summit_seal()
    print("[seal] pushed out to ", game.player.global_position)
    game._open_world_map()
    await _shot(out, "map_r4")
    quit()
