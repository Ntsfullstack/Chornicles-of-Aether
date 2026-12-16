extends SceneTree
## Ảnh review R4 (Đỉnh Tinh Tú) ở góc camera gameplay (+7,+10,+12), kèm GPU và ảnh nhìn từ trên (CẦN cửa sổ).
## godot --path . --resolution 1280x720 --script res://tools/_review_peak_play.gd -- <output_dir> [shot ...]

const MainScene := preload("res://prototype/prototype_main.tscn")
const R4Layout := preload("res://prototype/world/regions/r4_layout.gd")
const CAM := Vector3(7.0, 10.0, 12.0)
const SHOTS := [
    ["01_deo_sat_lo", "peak_gate", Vector3(0, 0, -2)],
    ["02_tram_gac", "peak_guardpost", Vector3(-1, 0, 2)],
    ["03_diem_luu_1", "peak_shrine_1", Vector3.ZERO],
    ["04_deo_gio_bac", "peak_pass", Vector3.ZERO],
    ["05_deo_tay", "peak_west_gate", Vector3(4, 0, 1)],
    ["06_trinh_sat", "peak_scout", Vector3(2, 0, 1)],
    ["07_tan_tich", "peak_ruins", Vector3(0, 0, 2)],
    ["08_guong_anh_sao", "peak_mirrors", Vector3(-2, 0, -1)],
    ["09_diem_luu_2", "peak_shrine_2", Vector3(1, 0, 2)],
    ["10_dai_thien_van", "peak_observatory", Vector3(1, 0, 1)],
    ["11_nguoi_giu_sao", "peak_boss", Vector3(0, 0, 3)],
    ["12_dai_thien_van_xa", "peak_observatory", Vector3(0, 0, -4), Vector3(11.0, 15.0, 22.0)],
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
    if game.r4_root != null:
        game.r4_root.visible = true
    var vp := root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(vp, true)
    for shot: Array in SHOTS:
        if not only.is_empty() and not str(shot[0]) in only:
            continue
        var at: Vector3 = shot[2]
        if not str(shot[1]).is_empty():
            at += game.world_data.poi_position(str(shot[1]))
        at.y = R4Layout.height(Vector2(at.x, at.z))
        var space := root.get_world_3d().direct_space_state
        game.player.global_position = at + Vector3.UP * 25.0
        for _frame in 8:
            game.world_streamer.update_position(at)
            if game.r4_root != null:
                game.r4_root.streamer.update_position(at)
            await process_frame
        var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 35.0, at + Vector3.DOWN * 20.0)
        query.exclude = [game.player.get_rid()]
        var hit := space.intersect_ray(query)
        if not hit.is_empty():
            at.y = hit.position.y
        game.player.global_position = at
        var camera: Camera3D = game.camera_rig
        RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
        var cam_offset: Vector3 = shot[3] if shot.size() > 3 else CAM
        var gpu := 0.0
        for frame in 36:
            game.world_streamer.update_position(at)
            if game.r4_root != null:
                game.r4_root.streamer.update_position(at)
            game._update_forest_mood(1.0 / 60.0, false, false, true)
            camera.global_position = at + cam_offset
            camera.look_at(at + Vector3.UP * (4.5 if shot.size() > 3 else 1.0), Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 16:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(output.path_join(str(shot[0]) + ".png"))
        print("[review_peak_play] %s at=%s gpu=%.2fms draw_calls=%.0f primitives=%.0f" % [
            shot[0], at, gpu / 20.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    if only.is_empty() or "00_top_view" in only:
        if game.r4_root != null:
            game.r4_root.streamer.load_all()
        var center := Vector3(0.0, 22.0, -255.0)
        game.player.global_position = center
        var top_cam := Camera3D.new()
        top_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
        top_cam.size = 165.0
        top_cam.far = 200.0
        root.add_child(top_cam)
        top_cam.global_position = Vector3(0.0, 120.0, -255.0)
        top_cam.look_at(center, Vector3.FORWARD)
        top_cam.make_current()
        for _frame in 12:
            game._update_forest_mood(1.0 / 60.0, false, false, true)
            await process_frame
        var we: WorldEnvironment = game.find_child("*Environment*", true, false) as WorldEnvironment
        if we == null:
            var envs := game.find_children("*", "WorldEnvironment", true, false)
            if not envs.is_empty():
                we = envs[0] as WorldEnvironment
        if we != null and we.environment != null:
            we.environment.fog_enabled = false
            we.environment.volumetric_fog_enabled = false
        for cloud: Node in game.find_children("*Cloud*", "Node3D", true, false):
            (cloud as Node3D).visible = false
        for _frame in 8:
            await process_frame
            await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png(output.path_join("00_top_view.png"))
        print("[review_peak_play] 00_top_view saved")
    quit()
