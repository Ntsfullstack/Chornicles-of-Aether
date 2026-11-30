extends SceneTree
## godot --path . --resolution 1920x1080 --script res://tools/_review_swamp.gd -- <output_dir>
## Chụp R3 Đầm Lầy Sương Mục từ các POI chính + đo draw call.

const MainScene: PackedScene = preload("res://prototype/prototype_main.tscn")
const SHOTS: Array = [
    ["01_cong_dam", "swamp_gate"],
    ["02_duong_dam", "swamp_road"],
    ["03_nghia_dia", "swamp_cemetery"],
    ["04_den_co", "swamp_temple"],
    ["05_trum_dam", "swamp_boss"],
    ["06_trai_1", "swamp_camp_1"],
    ["07_tinh_linh_elf", "swamp_elf_guide"],
    ["08_bai_quai", "swamp_spawn_2"],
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
    var out: String = args[0]
    DirAccess.make_dir_recursive_absolute(out)
    var router: Node = root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    var game: Node = MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.player.set_physics_process(false)
    game._set_hud_visible(false)
    var peak_calls: int = 0
    for shot: Array in SHOTS:
        var at: Vector3 = game.world_data.poi_position(shot[1])
        game.player.global_position = at + Vector3.UP
        game.camera_rig.global_position = at + Vector3(10, 11, 13)
        game.camera_rig.look_at(at + Vector3.UP, Vector3.UP)
        RenderingServer.global_shader_parameter_set(&"occlusion_target", at + Vector3.UP)
        for _frame: int in 48:
            if game.r3_root != null:
                game.r3_root.streamer.update_position(at)
            game._sync_overworld_spawns()
            game._update_forest_mood(1.0 / 60.0, false, false, true)
            await process_frame
            await RenderingServer.frame_post_draw
        var image: Image = root.get_texture().get_image()
        image.save_png(out.path_join(str(shot[0]) + ".png"))
        var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
        peak_calls = maxi(peak_calls, draw_calls)
        print("[review_swamp] %s at=%s draw_calls=%.0f triangles=%.0f" % [shot[0], at,
            draw_calls,
            Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
    game.free()
    print("[review_swamp] peak=%d limit=150" % peak_calls)
    quit(1 if peak_calls > 150 else 0)
