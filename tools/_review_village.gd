extends SceneTree
## godot --path . --resolution 1920x1080 --script res://tools/_review_village.gd -- <output_dir>

const MainScene := preload("res://prototype/prototype_main.tscn")
const SHOTS := [
    ["01_cong_bac", Vector3(0, 0, -32), Vector3(8, 10, -19), Vector3(0, 2, -31)],
    ["02_quang_truong", Vector3(-1, 0, -2), Vector3(11, 10, 16), Vector3(-1, 1, 0)],
    ["03_lo_ren_xuong", Vector3(-19, 0, 3), Vector3(-10, 10, 9), Vector3(-20, 1, 2)],
    ["04_chuong_ngua", Vector3(22, 0, 12), Vector3(26, 11.5, 27), Vector3(22, 2, 13)],
    ["05_quan_tro", Vector3(11, 0, 7), Vector3(2, 8, 14), Vector3(11, 1, 7)],
    ["06_gieng", Vector3(-10, 0, 9), Vector3(0, 8, 18), Vector3(-10, 1, 9)],
]

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Mở Godot có cửa sổ và truyền thư mục ảnh sau --")
        quit(1)
        return
    var output := args[0] if args[0].is_absolute_path() else ProjectSettings.globalize_path("res://" + args[0])
    if DirAccess.make_dir_recursive_absolute(output) != OK:
        push_error("Cannot create " + output)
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
    var failed := false
    for shot: Array in SHOTS:
        var camera: Camera3D = game.camera_rig
        camera.global_position = shot[2]
        camera.look_at(shot[3], Vector3.UP)
        game.player.global_position = shot[1]
        for frame in 24:
            game.world_streamer.update_position(game.player.global_position)
            game.r3_root.visible = game.r3_map.bounds.grow(75.0).has_point(Vector2(shot[1].x, shot[1].z))
            game.village_root.update_life(1.0 / 60.0, game.player.global_position, false, false)
            await process_frame
            await RenderingServer.frame_post_draw
        var image := root.get_texture().get_image()
        var path := output.path_join(str(shot[0]) + ".png")
        var error := image.save_png(path) if image != null else ERR_CANT_CREATE
        var draw_calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
        var triangles: float = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
        var plaza: bool = shot[0] == "02_quang_truong"
        failed = failed or error != OK or draw_calls > (140.0 if plaza else 150.0) or (plaza and triangles > 250000.0)
        print("[review_village] %s fps=%.0f draw_calls=%.0f objects=%.0f primitives=%.0f error=%s" % [
            shot[0], Performance.get_monitor(Performance.TIME_FPS),
            draw_calls,
            Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
            triangles, error_string(error)])
    game.free()
    quit(1 if failed else 0)
