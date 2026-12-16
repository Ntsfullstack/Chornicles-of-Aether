extends SceneTree
## Ảnh review R1 ở góc camera gameplay (CẦN cửa sổ).
## godot --path . --resolution 1280x720 --script res://tools/_review_forest.gd -- <output_dir> [shot ...]

const MainScene := preload("res://prototype/prototype_main.tscn")
const CAM := Vector3(7.0, 10.0, 12.0)
const SHOTS := [
    ["01_cua_rung", "forest_entrance", Vector3(0, 0, -6)],
    ["02_ho_thien_thach", "meteor_crater", Vector3.ZERO],
    ["03_nghia_dia_rung", "forest_graveyard", Vector3.ZERO],
    ["04_cau_da", "forest_bridge", Vector3(0, 0, 6)],
    ["05_trai_cuop", "forest_bandit_camp", Vector3.ZERO],
    ["06_diem_ngam", "forest_viewpoint", Vector3.ZERO],
    ["07_cong_hai_dang", "lighthouse_gate", Vector3(0, 0, 6)],
    ["08_duong_rung", "", Vector3(-6, 0, -82)],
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
            camera.global_position = at + CAM
            camera.look_at(at + Vector3.UP, Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            if frame >= 10:
                gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
        root.get_texture().get_image().save_png(output.path_join(str(shot[0]) + ".png"))
        print("[review_forest] %s at=%s gpu=%.2fms draw_calls=%.0f primitives=%.0f" % [shot[0], at, gpu / 20.0,
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    quit()
