extends SceneTree
## Godot --path . --resolution 1280x720 --script res://tools/_review_r7_play.gd -- <dir> [shot ...]
const L := preload("res://prototype/world/regions/r7_layout.gd")
const SHOTS := {
    "01_gate": Vector2(480, -201),
    "02_steps": Vector2(484, -203),
    "03_camp": Vector2(506, -211),
    "04_mural": Vector2(503, -218),
    "05_stone": Vector2(475, -270),
    "06_wind": Vector2(503, -296),
    "07_bones": Vector2(538, -222),
    "08_skull": Vector2(554, -219),
    "09_forge": Vector2(590, -229),
    "10_fire": Vector2(597, -234),
    "11_smith": Vector2(585, -225),
    "12_path": Vector2(541, -229),
    "13_keeper": Vector2(509, -214),
    "14_caldera": Vector2(540, -272),
    "15_lit": Vector2(596, -236.4),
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
    game.r7_root.visible = true
    var cam: Camera3D = game.camera_rig
    var vp := root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(vp, true)
    for key: String in SHOTS:
        if key == "15_lit":
            for id in ["stone", "wind", "fire"]:
                game.r7_root.set_rune_lit(id, true, true)
        if args.size() > 1 and not args.has(key):
            continue
        var p: Vector2 = SHOTS[key]
        var at := Vector3(p.x, L.height(p), p.y)
        game.player.global_position = at
        RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
        var gpu := 0.0
        for frame in 50:
            game.world_streamer.update_position(at)
            game.r7_root.streamer.update_position(at)
            cam.global_position = at + Vector3(7, 10, 12)
            cam.look_at(at + Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 20:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(out.path_join(key + ".png"))
        print("[r7] %s gpu=%.2fms draws=%d tris=%d" % [key, gpu / 30.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    if args.size() == 1:
        game.r7_root.streamer.load_all()
        cam.projection = Camera3D.PROJECTION_ORTHOGONAL
        cam.size = 178
        cam.global_position = Vector3(530, 125, -250)
        cam.look_at(Vector3(530, 60, -250), Vector3.FORWARD)
        for frame in 12:
            await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(out.path_join("00_top.png"))
    quit()
