extends SceneTree
## Kỹ năng 5 class + đòn quái tại cổng Hầm Hải Đăng (nền cao ~2 m). CẦN cửa sổ.
##   godot --path . --resolution 1280x720 --script res://tools/_review_gate_skills.gd -- <dir> <class_id>
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()
func _shot(out: String, name: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))
func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out: String = args[0]
    var cls: String = args[1] if args.size() > 1 else "rogue"
    DirAccess.make_dir_recursive_absolute(out)
    var router := root.get_node("/root/Router")
    router._busy = true
    router.params = {"character_id": cls}
    var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(s)
    await create_timer(1.0).timeout
    var gate: Vector3 = s.world_data.poi_position("lighthouse_gate")
    s.player.global_position = gate + Vector3(0, 1.5, 7)
    await create_timer(2.0).timeout
    print("[gate] ", cls, " player y=", s.player.global_position.y, " ground=", SkillVFX._ground_at(s.player.global_position).y)
    var stats: CharacterStats = s.char_stats
    for i in 3:
        stats.add_exp(CharacterStats.exp_to_next(stats.level))
    for slot in 3:
        s.player.cooldowns.clear()
        s.player.energy = 999.0
        s.player.skill(slot)
        await create_timer(0.35).timeout
        await _shot(out, "%s_skill%d" % [cls, slot])
        await create_timer(1.0).timeout
    var tele := SkillVFX.telegraph(s, Vector3(gate.x + 2.5, 0.0, gate.z + 8.0), Vector2(5, 5), "circle")
    SkillVFX.enemy_skill(s, "ground_slam", Vector3(gate.x - 2.5, 0.0, gate.z + 8.0), 2.5, 0.0, Vector3(gate.x - 2.5, 0.0, gate.z + 6.0))
    await create_timer(0.3).timeout
    print("[gate] telegraph y=", tele.global_position.y)
    await _shot(out, "%s_enemy" % cls)
    quit()
