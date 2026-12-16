extends SceneTree
## Ảnh review R2 (bờ biển hải đăng) ở góc camera gameplay, kèm GPU (CẦN cửa sổ).
## godot --path . --resolution 1280x720 --script res://tools/_review_coast_play.gd -- <output_dir> [shot ...]

const MainScene := preload("res://prototype/prototype_main.tscn")
const CAM := Vector3(7.0, 10.0, 12.0)
const SHOTS := [
    ["01_cong_vao", "coast_entrance", Vector3(6, 0, 0)],
    ["02_nga_tu", "coast_crossroads", Vector3.ZERO],
    ["03_cang_ca", "coast_fishing", Vector3(0, 0, 4)],
    ["04_ben_tau", "coast_docks", Vector3(-4, 0, 0)],
    ["05_hai_quan", "coast_navy", Vector3.ZERO],
    ["06_hai_dang", "coast_lighthouse", Vector3(-4, 0, 2)],
    ["07_nong_trai", "coast_farm", Vector3.ZERO],
    ["08_bai_da", "coast_tidepool", Vector3(0, 0, -4)],
    ["09_hai_tac", "coast_pirates", Vector3.ZERO],
    ["10_cua_song", "", Vector3(146, 0, 15)],
    ["11_song_giua", "", Vector3(118, 0, 16)],
    ["12_nguon_song", "", Vector3(100, 0, 15)],
    ["13_cau_da", "", Vector3(127, 0, 15)],
    ["14_cau_tau", "", Vector3(153, 0, 0)],
    ["15_hai_dang_thap", "", Vector3(160, 0, -22)],
    ["16_nha_nguyen", "", Vector3(127, 0, 3)],
    ["17_coi_xay_gio", "", Vector3(123, 0, -14)],
    ["18_xuong_tau", "", Vector3(138, 0, -5)],
    ["19_toa_cang_vu", "", Vector3(113, 0, -3)],
    ["20_hai_quan_dong", "", Vector3(99, 0, -24)],
    ["21_nong_trai_nam", "", Vector3(84, 0, 41)],
    ["22_mo_da", "", Vector3(108, 0, 44)],
    ["23_coi_xay_nong_trai", "", Vector3(68, 0, 35)],
    ["24_hai_tac_bai", "", Vector3(140, 0, 38)],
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
    for shot: Array in SHOTS:
        if not only.is_empty() and not str(shot[0]) in only:
            continue
        var at: Vector3 = shot[2]
        if not str(shot[1]).is_empty():
            at += game.world_data.poi_position(str(shot[1]))
        var space := root.get_world_3d().direct_space_state
        game.player.global_position = at + Vector3.UP * 30.0
        for frame in 6:
            game.world_streamer.update_position(at)
            game.r2_root.streamer.update_position(at)
            await process_frame
        var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 40.0, at + Vector3.DOWN * 20.0)
        query.exclude = [game.player.get_rid()]
        var hit := space.intersect_ray(query)
        if not hit.is_empty():
            at.y = hit.position.y
        game.player.global_position = at
        var camera: Camera3D = game.camera_rig
        var vp := root.get_viewport_rid()
        RenderingServer.viewport_set_measure_render_time(vp, true)
        var gpu := 0.0
        for frame in 30:
            game.world_streamer.update_position(at)
            game.r2_root.streamer.update_position(at)
            camera.global_position = at + CAM
            camera.look_at(at + Vector3.UP, Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 10:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(output.path_join(str(shot[0]) + ".png"))
        print("[review_coast] %s at=%s gpu=%.2fms draw_calls=%.0f primitives=%.0f" % [shot[0], at, gpu / 20.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    quit()
