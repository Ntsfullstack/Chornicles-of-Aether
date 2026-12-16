extends SceneTree
## Ảnh review R0 ở góc camera gameplay (+7, +10, +12 so với người chơi), kèm GPU (CẦN cửa sổ).
## godot --path . --resolution 1280x720 --script res://tools/_review_village_play.gd -- <output_dir> [shot ...]

const MainScene := preload("res://prototype/prototype_main.tscn")
const CAM := Vector3(7.0, 10.0, 12.0)
const SHOTS := [
    ["01_cong_bac", Vector3(0, 0, -24)],
    ["02_quang_truong", Vector3(-2, 0, 6)],
    ["03_pho_tay", Vector3(-15, 0, 7)],
    ["04_pho_dong", Vector3(17, 0, 4)],
    ["05_cho", Vector3(8, 0, -2)],
    ["06_loi_nam", Vector3(-2, 0, 19)],
    ["07_chuong_ngua", Vector3(17, 0, 19)],
    ["08_coi_xay", Vector3(-17, 0, -8)],
    ["09_mieu", Vector3(-6, 0, -18.5)],
    ["10_mep_tay", Vector3(-27, 0, 8)],
    ["11_mep_nam", Vector3(-6, 0, 27)],
    ["12_goc_tay_bac", Vector3(-24, 0, -24)],
    ["13_mep_dong_bac", Vector3(26, 0, -18)],
]

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Open Godot with a window and pass the output folder after --")
        quit(1)
        return
    var output := args[0]
    DirAccess.make_dir_recursive_absolute(output)
    var only := args.slice(1)
    var router := root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    var game := MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game._set_hud_visible(false)
    game.player.set_physics_process(false)
    var vp := root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(vp, true)
    for shot: Array in SHOTS:
        if not only.is_empty() and not str(shot[0]) in only:
            continue
        var at: Vector3 = shot[1]
        game.player.global_position = at
        var camera: Camera3D = game.camera_rig
        var gpu := 0.0
        for frame in 34:
            game.world_streamer.update_position(at)
            game.village_root.update_life(1.0 / 60.0, at, false, false)
            game.village_root.update_occluder_fade(1.0 / 60.0, camera, game.player)
            RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
            camera.global_position = at + CAM
            camera.look_at(at + Vector3.UP, Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 14:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(output.path_join(str(shot[0]) + ".png"))
        print("[review_village] %s gpu=%.2fms draw_calls=%.0f primitives=%.0f" % [shot[0], gpu / 20.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    game.free()
    quit()
