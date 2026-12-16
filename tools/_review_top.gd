extends SceneTree
## Ảnh nhìn thẳng từ trên xuống (ortho) quanh một điểm bất kỳ để xem bố cục (CẦN cửa sổ).
## godot --path . --resolution 1024x1024 --script res://tools/_review_top.gd -- <output.png> <x> <z> [size]

const MainScene := preload("res://prototype/prototype_main.tscn")

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.size() < 3:
        push_error("Open Godot with a window: -- <output.png> <x> <z> [size]")
        quit(1)
        return
    var router := root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    var center := Vector3(float(args[1]), 0.0, float(args[2]))
    var game := MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game._set_hud_visible(false)
    game.player.set_physics_process(false)
    game.player.global_position = center
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = float(args[3]) if args.size() > 3 else 60.0
    camera.far = 60.0
    root.add_child(camera)
    camera.global_position = center + Vector3(0, 40, 0)
    camera.look_at(center, Vector3.FORWARD)
    camera.make_current()
    for frame in 40:
        game.world_streamer.update_position(center)
        await process_frame
        await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(args[0])
    quit()
