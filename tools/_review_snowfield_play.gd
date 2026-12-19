extends SceneTree
## Godot --path . --resolution 1280x720 --script res://tools/_review_snowfield_play.gd -- <dir> [shot ...]
const L := preload("res://prototype/world/regions/r9_layout.gd")
const SHOTS := {
    "01_gate": Vector2(96, -285),
    "02_lake": Vector2(140, -284),
    "03_den": Vector2(118, -315),
    "04_village": Vector2(170, -248),
    "05_chapel": Vector2(172, -260),
    "06_fort": Vector2(222, -308),
    "07_harbor": Vector2(248, -196),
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
    game.r9_root.visible = true
    game._update_forest_mood(4.0, false, false, false, false, false, false, true)
    var cam: Camera3D = game.camera_rig
    var vp := root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(vp, true)
    for key: String in SHOTS:
        if args.size() > 1 and not args.has(key):
            continue
        var p: Vector2 = SHOTS[key]
        var at := Vector3(p.x, L.height(p), p.y)
        game.player.global_position = at
        RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
        var gpu := 0.0
        for frame in 45:
            game.world_streamer.update_position(at)
            game.r9_root.streamer.update_position(at)
            var off := Vector3(-11, 13, -11) if key == "07_harbor" else (Vector3(5, 11, 13) if key == "06_fort" else (Vector3(9, 13, 16) if key == "04_village" else Vector3(7, 10, 14)))
            cam.global_position = at + off
            cam.look_at(at + Vector3.UP * 1.2)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 15:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(out.path_join(key + ".png"))
        print("[r9] %s gpu=%.2fms draws=%d tris=%d" % [key, gpu / 30.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    if args.size() == 1:
        game.r9_root.streamer.load_all()
        cam.projection = Camera3D.PROJECTION_ORTHOGONAL
        cam.size = 190
        cam.far = 260
        cam.global_position = Vector3(170, 135, -260)
        cam.look_at(Vector3(170, 30, -260), Vector3.FORWARD)
        for frame in 12:
            await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out.path_join("00_top.png"))
    quit()
