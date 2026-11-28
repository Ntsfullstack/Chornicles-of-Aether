extends SceneTree
## Chụp chuỗi khung hình đòn thường (CẦN cửa sổ):
##   godot --path . --resolution 1280x720 --script res://tools/_review_basic.gd -- <thư_mục> [class_id]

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
    for e in s.enemies:
        if is_instance_valid(e):
            e.visible = false
            e.set_physics_process(false)
            e.set_process(false)
    s.player.global_position = Vector3(0, s.player.global_position.y, 14)
    s.player.look_at(s.player.global_position + Vector3(float(OS.get_environment("FX")), 0, float(OS.get_environment("FZ"))), Vector3.UP)
    await create_timer(0.5).timeout
    var n := 0
    for hit in 3:
        s._press_attack()
        for f in 5:
            await create_timer(0.05).timeout
            await RenderingServer.frame_post_draw
            root.get_texture().get_image().save_png(out.path_join("%s_%02d.png" % [cls, n]))
            n += 1
    print("[basic] frames=", n)
    quit()
