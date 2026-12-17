extends SceneTree
## Godot --path . --resolution 1280x720 --script res://tools/_review_r6_play.gd -- <dir> [shot ...]
const L := preload("res://prototype/world/regions/r6_layout.gd")
const SHOTS := {
    "01_star": Vector2(-83, 230),
    "02_dawn": Vector2(-91, 155),
    "03_priest": Vector2(-149, 183),
    "04_hall": Vector2(-158, 180),
    "05_facade": Vector2(-159, 173),
    "06_sun": Vector2(-99, 145),
    "07_moon": Vector2(-224, 210),
    "08_seal": Vector2(-193, 117),
    "09_arena": Vector2(-198, 109),
    "10_garden": Vector2(-222, 202),
    "11_touch": Vector2(-100, 142),
    "12_crossing": Vector2(-163, 170),
    "13_approach": Vector2(-154, 187),
    "14_inner": Vector2(-194, 115),
}

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty() or DisplayServer.get_name() == "headless":
        push_error("Cần cửa sổ và thư mục ảnh sau --")
        quit(1)
        return
    var out := args[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    game._set_hud_visible(false)
    game.player.set_physics_process(false)
    game.r6_root.visible = true
    var cam: Camera3D = game.camera_rig
    var vp := root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(vp, true)
    for key: String in SHOTS:
        if key == "09_arena":
            for id in ["sun", "moon"]:
                game.r6_root.set_altar_lit(id, true, true)
        if args.size() > 1 and not args.has(key):
            continue
        var p: Vector2 = SHOTS[key]
        var at := Vector3(p.x, L.height(p), p.y)
        game.player.global_position = at
        RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
        var gpu := 0.0
        for frame in 50:
            game.world_streamer.update_position(at)
            game.r6_root.streamer.update_position(at)
            cam.global_position = at + Vector3(7, 10, 12)
            cam.look_at(at + Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 20:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(out.path_join(key + ".png"))
        print("[r6] %s gpu=%.2fms draws=%d tris=%d" % [key, gpu / 30.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    if args.size() == 1:
        game.r6_root.streamer.load_all()
        cam.projection = Camera3D.PROJECTION_ORTHOGONAL
        cam.size = 158
        cam.global_position = Vector3(-160, 127, 162)
        cam.look_at(Vector3(-160, 70, 162), Vector3.FORWARD)
        for frame in 12:
            await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out.path_join("00_top.png"))
    quit()
