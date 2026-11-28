extends SceneTree
## Cầu đá + chặn lòng suối (CẦN cửa sổ).
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()
func _shot(out: String, name: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))
func _walk(s: Node, dir: Vector3, seconds: float) -> void:
    var t := 0.0
    while t < seconds:
        s.player.velocity.x = dir.x * 5.0
        s.player.velocity.z = dir.z * 5.0
        s.player.move_and_slide()
        await process_frame
        t += get_root().get_process_delta_time()
func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(s)
    await create_timer(1.0).timeout
    var at: Vector3 = s.world_data.poi_position("forest_bridge")
    s.player.global_position = at + Vector3(0, 1.2, 9)
    await create_timer(1.5).timeout
    await _shot(out, "1_bridge_approach")
    s.player.global_position = at + Vector3(0, 1.2, 0)
    await create_timer(1.0).timeout
    print("[bridge] on deck y=", s.player.global_position.y, " (deck=", at.y, ")")
    await _shot(out, "2_on_bridge")
    var cam := Camera3D.new(); s.add_child(cam); cam.current = true
    cam.global_position = at + Vector3(10, 3.5, 6); cam.look_at(at + Vector3(0, 0.3, 0), Vector3.UP)
    await create_timer(0.4).timeout
    await _shot(out, "2b_side")
    cam.current = false
    s.camera_rig.current = true
    # Thử lội xuống suối từ bờ cách cầu 8 m.
    var cz: float = -105.0 + 0.26 * 8.0 + sin(8.0 * 0.093) * 2.0
    s.player.global_position = Vector3(8, at.y + 1.5, cz + 7.0)
    await create_timer(1.0).timeout
    var before: Vector3 = s.player.global_position
    for i in 90:
        s.player.velocity = Vector3(0, s.player.velocity.y, -5)
        await physics_frame
    print("[bridge] wade test start=", before, " end=", s.player.global_position)
    await _shot(out, "3_try_wade")
    # Thử chui vào gầm cầu từ hông cầu.
    s.player.global_position = at + Vector3(4.0, 0.6, 3.5)
    await create_timer(0.8).timeout
    for i in 90:
        s.player.velocity = Vector3(-5, s.player.velocity.y, 0)
        await physics_frame
    print("[bridge] under-bridge test end=", s.player.global_position)
    quit()
