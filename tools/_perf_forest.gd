extends SceneTree
## Đo FPS (tắt vsync) ở các điểm R1 bằng camera game (CẦN cửa sổ):
##   godot --path . --resolution 1280x720 --script res://tools/_perf_forest.gd
const POIS := ["forest_entrance", "meteor_crater", "forest_bridge", "forest_bandit_camp", "forest_viewpoint"]

var game_noproc: bool = false
var graphics_level: String = ""
var region_id: String = ""

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    # Tham số thử nghiệm: scale=0.8 msaa=0 fxaa=1
    for arg: String in OS.get_cmdline_user_args():
        var kv := arg.split("=")
        match kv[0]:
            "scale": root.scaling_3d_scale = float(kv[1])
            "msaa": root.msaa_3d = int(kv[1]) as Viewport.MSAA
            "noproc": game_noproc = true
            "graphics": graphics_level = kv[1]
            "region": region_id = kv[1]
            "fxaa": root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if kv[1] == "1" else Viewport.SCREEN_SPACE_AA_DISABLED
    Engine.max_fps = 0
    RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
    root.get_node("/root/Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(1.5).timeout
    for e: PrototypeEnemy in game.enemies.duplicate():
        game._remove_enemy(e)
    if not graphics_level.is_empty():
        game.apply_graphics(graphics_level)
    if game_noproc:
        game.set_process(false)
    var total: float = 0.0
    var worst: float = 1e9
    var pois: Array = POIS
    if not region_id.is_empty():
        pois = []
        for poi: Dictionary in game.world_data.region_pois(region_id):
            if pois.size() < 5 and not str(poi.id).contains("chest"):
                pois.append(str(poi.id))
    for poi: String in pois:
        var at: Vector3 = game.world_data.poi_position(poi)
        game.player.global_position = at + Vector3.UP * 1.5
        await create_timer(2.0).timeout
        var times: Array[float] = []
        var start: int = Time.get_ticks_usec()
        var last: int = start
        while Time.get_ticks_usec() - start < 3000000:
            await process_frame
            var now: int = Time.get_ticks_usec()
            times.append(float(now - last) / 1000.0)
            last = now
        times.sort()
        var avg_ms: float = 0.0
        for t in times:
            avg_ms += t
        avg_ms /= times.size()
        var p99: float = times[int(times.size() * 0.99) - 1]
        var vp := root.get_viewport_rid()
        var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(vp)
        var cpu_r: float = RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
        var proc: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
        var phys: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
        print("[perf]    gpu=%.1fms render_cpu=%.1fms process=%.1fms physics=%.1fms" % [gpu, cpu_r, proc, phys])
        var calls: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
        var prims: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
        print("[perf] %-20s avg=%.0f fps (%.1f ms)  low1%%=%.0f fps  calls=%d prims=%d" % [poi, 1000.0 / avg_ms, avg_ms, 1000.0 / p99, calls, prims])
        total += 1000.0 / avg_ms
        worst = minf(worst, 1000.0 / p99)
    print("[perf] TRUNG BÌNH %.0f fps · thấp nhất %.0f fps" % [total / pois.size(), worst])
    quit()
