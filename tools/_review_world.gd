extends SceneTree
## godot --path . --resolution 1280x720 --script res://tools/_review_world.gd -- <output_dir>

const MainScene := preload("res://prototype/prototype_main.tscn")
const SHOTS := [
    ["01_cong_bac", "village_north", Vector3(0, 9, 16), Vector3(0, 3, -24)],
    ["02_duong_mon", "forest_entrance", Vector3(5, 8, -6), Vector3(-7, 1, -25)],
    ["03_ho_sao_bang", "meteor_crater", Vector3(10, 12, 17), Vector3(0, 2.0, -4)],
    ["04_suoi_va_cau", "forest_bridge", Vector3(14, 14, 10), Vector3(0, -0.6, 0)],
    ["05_trai_son_tac", "forest_bandit_camp", Vector3(-8, 11, 15), Vector3(3, 0.8, -2)],
    ["06_doi_vong_lam", "forest_viewpoint", Vector3(-9, 11, 14), Vector3(12, 0, -17)],
]

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
        push_error("Chạy với cửa sổ và truyền thư mục ảnh sau --")
        quit(1)
        return
    var dir := ProjectSettings.globalize_path(OS.get_cmdline_user_args()[0])
    if not dir.is_absolute_path():
        dir = ProjectSettings.globalize_path("res://" + dir)
    if DirAccess.make_dir_recursive_absolute(dir) != OK:
        push_error("Cannot create " + dir)
        quit(1)
        return
    var router := root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    var game: Node = MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game._set_hud_visible(false)
    var actor: PrototypePlayer = game.player
    actor.set_physics_process(false)
    var camera: Camera3D = game.camera_rig
    var world: WorldData = game.world_data
    for shot: Array in SHOTS:
        var at := world.poi_position(shot[1])
        actor.global_position = at + Vector3.UP
        camera.global_position = at + Vector3(shot[2])
        camera.look_at(at + Vector3(shot[3]))
        game._update_forest_mood(1.0, shot[1] != "village_north")
        for frame in 28:
            game.world_streamer.update_position(at)
            await process_frame
            await RenderingServer.frame_post_draw
        await create_timer(1.0).timeout
        await RenderingServer.frame_post_draw
        var error := root.get_texture().get_image().save_png(dir.path_join(str(shot[0]) + ".png"))
        print("[review_world] %s fps=%.0f calls=%.0f primitives=%.0f objects=%.0f static_mb=%.1f video_mb=%.1f" % [
            shot[0], Performance.get_monitor(Performance.TIME_FPS),
            Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
            Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
            Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
        if error != OK:
            push_error(error_string(error))
            quit(1)
            return
    quit(0)
