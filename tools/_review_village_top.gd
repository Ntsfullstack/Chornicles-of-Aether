extends SceneTree
## áº¢nh R0 tá»« trÃªn xuá»‘ng (ortho) Ä‘á»ƒ xem bá»‘ cá»¥c lÃ ng (Cáº¦N cá»­a sá»•).
## godot --path . --resolution 1024x1024 --script res://tools/_review_village_top.gd -- <output.png> [size]

const MainScene := preload("res://prototype/prototype_main.tscn")

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Má»Ÿ Godot cÃ³ cá»­a sá»• vÃ  truyá»n Ä‘Æ°á»ng dáº«n áº£nh sau --")
        quit(1)
        return
    var router := root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    var game := MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game._set_hud_visible(false)
    game.player.set_physics_process(false)
    game.player.global_position = Vector3(0, 0, 60)
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = float(args[1]) if args.size() > 1 else 74.0
    camera.far = 40.0
    root.add_child(camera)
    camera.global_position = Vector3(0, 26, 0)
    camera.look_at(Vector3.ZERO, Vector3.FORWARD)
    camera.make_current()
    for frame in 30:
        game.world_streamer.update_position(Vector3.ZERO)
        await process_frame
        await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(args[0])
    quit()
