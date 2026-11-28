extends SceneTree
## Chụp khung hình kỹ năng (CẦN cửa sổ):
##   godot --path . --resolution 1280x720 --script res://tools/_review_skills.gd -- <thư_mục> [class_id]

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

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
    await create_timer(1.5).timeout
    s.player.energy = 999.0
    for slot in 3:
        s.player.cooldowns.clear()
        s.player.energy = 999.0
        s.player.skill(slot)
        print("[skills] slot=", slot, " anim=", s.player_visual.animation_player.current_animation if s.player_visual.get("animation_player") else "?")
        for f in 6:
            await create_timer(0.1).timeout
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(out.path_join("%s_s%d_%d.png" % [cls, slot, f]))
        await create_timer(0.8).timeout
    quit()
