extends SceneTree
## Full-World 10-Region (R0..R9) Visual & GPU Benchmark Sweep.
## Run: Godot --path . --resolution 1280x720 --script res://tools/_review_world_all.gd -- C:/tmp/art-audit/world-10regions

const R1L := preload("res://prototype/world/regions/r1_layout.gd")
const R2L := preload("res://prototype/world/regions/r2_layout.gd")
const R3L := preload("res://prototype/world/regions/r3_layout.gd")
const R4L := preload("res://prototype/world/regions/r4_layout.gd")
const R5L := preload("res://prototype/world/regions/r5_layout.gd")
const R6L := preload("res://prototype/world/regions/r6_layout.gd")
const R7L := preload("res://prototype/world/regions/r7_layout.gd")
const R8L := preload("res://prototype/world/regions/r8_layout.gd")
const R9L := preload("res://prototype/world/regions/r9_layout.gd")

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty() or DisplayServer.get_name() == "headless":
        push_error("Need output dir after --")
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
    var cam: Camera3D = game.camera_rig
    var vp := root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(vp, true)

    # [id, world_pos, cam_offset, mood_flags: [forest, coast, swamp, peak, highland, mushroom, snow]]
    var shots: Array[Array] = [
        ["r0_village",   Vector3(-2.0, 0.0, 2.0),                                   Vector3(0, 14, 18),  [false, false, false, false, false, false, false]],
        ["r1_forest",    Vector3(0.0, 1.0, -104.0),                                 Vector3(6, 11, 14),  [true,  false, false, false, false, false, false]],
        ["r2_coast",     Vector3(128.0, R2L.baked_height(Vector2(128, 0)), 0.0),    Vector3(-6, 13, 16), [false, true,  false, false, false, false, false]],
        ["r3_swamp",     Vector3(-125.0, R3L.height(Vector2(-125, -48)), -48.0),    Vector3(0, 13, 16),  [false, false, true,  false, false, false, false]],
        ["r4_peak",      Vector3(6.0, R4L.height(Vector2(6, -296)), -296.0),        Vector3(8, 12, 16),  [true,  false, false, true,  false, false, false]],
        ["r5_isles",     Vector3(250.0, R5L.height(Vector2(250, 40)), 40.0),        Vector3(8, 13, 16),  [false, true,  false, false, false, false, false]],
        ["r6_temple",    Vector3(-148.0, R6L.height(Vector2(-148, 186)), 186.0),    Vector3(8, 13, 16),  [false, true,  false, false, false, false, false]],
        ["r7_highland",  Vector3(506.0, R7L.height(Vector2(506, -216)), -216.0),    Vector3(8, 12, 16),  [true,  false, false, false, true,  false, false]],
        ["r8_mushroom",  Vector3(-157.0, R8L.height(Vector2(-157, -176)), -176.0),  Vector3(7, 10, 12),  [false, false, false, false, false, true,  false]],
        ["r9_snowfield", Vector3(170.0, R9L.height(Vector2(170, -248)), -248.0),    Vector3(9, 13, 16),  [false, false, false, false, false, false, true ]],
    ]

    for spec: Array in shots:
        var id: String = str(spec[0])
        var at: Vector3 = spec[1]
        var off: Vector3 = spec[2]
        var m: Array = spec[3]
        game.player.global_position = at
        game.world_streamer.update_position(at)
        game._update_region_visibility(at)
        game._update_forest_mood(5.0, m[0], m[1], m[2], m[3], m[4], m[5], m[6])
        RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
        var gpu := 0.0
        for frame in 45:
            game.world_streamer.update_position(at)
            game._update_region_visibility(at)
            cam.global_position = at + off
            cam.look_at(at + Vector3.UP * 1.2)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 15:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(out.path_join(id + ".png"))
        print("[world10] %-13s gpu=%5.2fms draws=%3d tris=%6d" % [id, gpu / 30.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    quit()
