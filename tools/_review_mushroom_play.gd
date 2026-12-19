extends SceneTree
## Godot --path . --resolution 1280x720 --script res://tools/_review_mushroom_play.gd -- <dir> [shot ...]
const L := preload("res://prototype/world/regions/r8_layout.gd")
const SHOTS := {
    "01_gate": Vector2(-150, -150),
    "02_camp": Vector2(-157, -176),
    "03_picker": Vector2(-162, -181),
    "04_scholar": Vector2(-153, -183),
    "05_trail": Vector2(-160, -185),
    "06_pool": Vector2(-189, -170),
    "07_ruins": Vector2(-120, -210),
    "08_redcap": Vector2(-116, -214),
    "09_grove": Vector2(-165, -222),
    "10_glow": Vector2(-175, -226),
    "11_pass": Vector2(-88, -252),
    "12_approach": Vector2(-186, -276),
    "13_hollow": Vector2(-192, -292),
    "14_arch": Vector2(-193, -299),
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
    game.r8_root.visible = true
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
        for frame in 50:
            game.world_streamer.update_position(at)
            game.r8_root.streamer.update_position(at)
            cam.global_position = at + Vector3(7, 10, 12)
            cam.look_at(at + Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 20:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(out.path_join(key + ".png"))
        print("[r8] %s gpu=%.2fms draws=%d tris=%d" % [key, gpu / 30.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    if args.size() == 1:
        game.r8_root.streamer.load_all()
        cam.projection = Camera3D.PROJECTION_ORTHOGONAL
        cam.size = 188
        cam.far = 250
        cam.global_position = Vector3(-155, 125, -235)
        cam.look_at(Vector3(-155, 60, -235), Vector3.FORWARD)
        for frame in 12:
            await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out.path_join("00_top.png"))
    quit()
