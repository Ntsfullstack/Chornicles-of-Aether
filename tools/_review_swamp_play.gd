extends SceneTree
## Ảnh review R3 (Đầm Lầy Sương Mực) ở góc camera gameplay (+7,+10,+12), kèm GPU và ảnh nhìn từ trên (CẦN cửa sổ).
## godot --path . --resolution 1280x720 --script res://tools/_review_swamp_play.gd -- <output_dir> [shot ...]

const MainScene := preload("res://prototype/prototype_main.tscn")
const CAM := Vector3(7.0, 10.0, 12.0)
const SHOTS := [
    ["01_ben_do", "swamp_landing", Vector3(0, 0, -2)],
    ["02_duong_van", "swamp_road", Vector3.ZERO],
    ["03_nghia_dia", "swamp_cemetery", Vector3(0, 0, 2)],
    ["04_den_muc", "swamp_temple", Vector3(0, 0, -2)],
    ["05_mau_thu", "swamp_boss", Vector3.ZERO],
    ["06_trai_elf_1", "swamp_elf_guide", Vector3(3, 0, -4)],
    ["07_trai_2", "swamp_camp_2", Vector3.ZERO],
    ["08_trai_3", "swamp_camp_3", Vector3.ZERO],
    ["09_diem_luu_1", "swamp_shrine_1", Vector3.ZERO],
    ["10_diem_luu_2", "swamp_shrine_2", Vector3(4, 0, -3)],
    ["11_cong_suong", "swamp_gate", Vector3(-2, 0, 0)],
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
    var vp := root.get_viewport_rid()
    RenderingServer.viewport_set_measure_render_time(vp, true)
    for shot: Array in SHOTS:
        if not only.is_empty() and not str(shot[0]) in only:
            continue
        var at: Vector3 = shot[2]
        if not str(shot[1]).is_empty():
            at += game.world_data.poi_position(str(shot[1]))
        var space := root.get_world_3d().direct_space_state
        game.player.global_position = at + Vector3.UP * 30.0
        for _frame in 8:
            game.world_streamer.update_position(at)
            if game.r3_root != null:
                game.r3_root.streamer.update_position(at)
            await process_frame
        var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 40.0, at + Vector3.DOWN * 20.0)
        query.exclude = [game.player.get_rid()]
        var hit := space.intersect_ray(query)
        if not hit.is_empty():
            at.y = hit.position.y
        game.player.global_position = at
        var camera: Camera3D = game.camera_rig
        RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
        var gpu := 0.0
        for frame in 36:
            game.world_streamer.update_position(at)
            if game.r3_root != null:
                game.r3_root.streamer.update_position(at)
            game._update_forest_mood(1.0 / 60.0, false, false, true)
            camera.global_position = at + CAM
            camera.look_at(at + Vector3.UP, Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 16:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(output.path_join(str(shot[0]) + ".png"))
        print("[review_swamp_play] %s at=%s gpu=%.2fms draw_calls=%.0f primitives=%.0f" % [
            shot[0], at, gpu / 20.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    if only.is_empty() or "00_top_view" in only:
        if game.r3_root != null:
            game.r3_root.streamer.load_all()
        var center := Vector3(-150.0, 0.0, -75.0)
        game.player.global_position = center
        var top_cam := Camera3D.new()
        top_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
        top_cam.size = 148.0
        top_cam.far = 100.0
        root.add_child(top_cam)
        top_cam.global_position = center + Vector3(0, 36, 0)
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
        print("[review_swamp_play] 00_top_view saved")
    quit()
