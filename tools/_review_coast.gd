extends SceneTree
## godot --path . --resolution 1920x1080 --script res://tools/_review_coast.gd -- <output_dir>

const MainScene: PackedScene = preload("res://prototype/prototype_main.tscn")
const SHOTS: Array = [
    ["01_cong_dong", "coast_entrance", Vector3(27, 6, 12), Vector3(40, 2, 3)],
    ["02_lang_chai_ben_tau", "coast_docks", Vector3(126, 16, 16), Vector3(153, 2, 1)],
    ["03_don_hai_quan", "coast_navy", Vector3(95, 13, -7), Vector3(92, 3, -25)],
    ["04_phao_dai_hai_tac", "coast_pirates", Vector3(129, 13, 33), Vector3(144, 3, 46)],
    ["05_trang_trai", "coast_farm", Vector3(64, 15, 23), Vector3(81, 5, 34)],
    ["06_hai_dang", "coast_lighthouse", Vector3(152, 17, -5), Vector3(169, 13, -29)],
    ["07_hai_dang_tay_bac", "coast_lighthouse", Vector3(178, 18, -21), Vector3(65, 8, -146)],
    ["08_bai_nong_tay_bac", "coast_lighthouse", Vector3(163, 17, -28), Vector3(112, 0, -56)],
]

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Mở Godot có cửa sổ và truyền thư mục ảnh sau --")
        quit(1)
        return
    var out: String = args[0] if args[0].is_absolute_path() else ProjectSettings.globalize_path("res://" + args[0])
    if DirAccess.make_dir_recursive_absolute(out) != OK:
        push_error("Không tạo được thư mục " + out)
        quit(1)
        return
    var router: Node = root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    var game: Node = MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.player.set_physics_process(false)
    game._set_hud_visible(false)
    game.quest_manager.states["ch1_boss"] = QuestManager.REWARDED
    game._sync_coast_progress()
    game.r2_root.light_beacon()
    var failed: bool = false
    for shot: Array in SHOTS:
        var at: Vector3 = game.world_data.poi_position(shot[1])
        game.player.global_position = at + Vector3.UP
        game.player.invulnerable_time = 100.0
        game._load_forest_floor()
        game.camera_rig.global_position = shot[2]
        game.camera_rig.look_at(shot[3], Vector3.UP)
        RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
        for _frame: int in 48:
            game.world_streamer.update_position(at)
            game.r2_root.streamer.update_position(at)
            game._sync_overworld_spawns()
            game._update_forest_mood(1.0 / 60.0, false, true)
            game.r2_root.update_life(1.0 / 60.0, at, false)
            game.village_root.update_life(1.0 / 60.0, at, true, false)
            await process_frame
            await RenderingServer.frame_post_draw
        var image: Image = root.get_texture().get_image()
        var error: Error = image.save_png(out.path_join(str(shot[0]) + ".png")) if image != null else ERR_CANT_CREATE
        var calls: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
        failed = failed or error != OK or calls > 150.0
        print("[review_coast] %s fps=%.0f draw_calls=%.0f triangles=%.0f objects=%.0f memory=%.1f MiB PNG=%s" % [
            shot[0], Performance.get_monitor(Performance.TIME_FPS), calls,
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
            Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, error_string(error)])
    game.free()
    quit(1 if failed else 0)
