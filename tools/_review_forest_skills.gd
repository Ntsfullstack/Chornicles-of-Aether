extends SceneTree
## Kỹ năng + cảnh báo đòn quái trên đồi Rừng Lam Vụ (CẦN cửa sổ).
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()
func _shot(out: String, name: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))
func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(s)
    await create_timer(1.5).timeout
    # Tìm điểm cao nhất gần đường mòn R1 bằng dò tia.
    var best := Vector3(0, 0, -100)
    var space: PhysicsDirectSpaceState3D = (s as Node3D).get_world_3d().direct_space_state
    for x in range(-40, 41, 8):
        for z in range(-170, -50, 8):
            var q := PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -30, z))
            var hit: Dictionary = space.intersect_ray(q)
            if not hit.is_empty() and (hit.position as Vector3).y > best.y and (hit.position as Vector3).y < 6.0:
                best = hit.position
    print("[forest_skills] high point ", best)
    s.player.global_position = best + Vector3.UP * 1.2
    await create_timer(1.5).timeout
    s.player.energy = 999.0
    s.player.cooldowns.clear()
    s.player.skill(0)
    await create_timer(0.3).timeout
    await _shot(out, "1_skill_on_hill")
    s.player.cooldowns.clear()
    s.player.skill(1)
    await create_timer(0.3).timeout
    await _shot(out, "2_whirl_on_hill")
    var tele := SkillVFX.telegraph(s, Vector3(best.x + 3, 0, best.z), Vector2(4, 4), "circle")
    await create_timer(0.3).timeout
    print("[forest_skills] telegraph y=", tele.global_position.y)
    await _shot(out, "3_telegraph_on_hill")
    quit()
