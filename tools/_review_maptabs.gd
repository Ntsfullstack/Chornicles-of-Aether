extends SceneTree
## Review 4 tab bản đồ (CẦN cửa sổ):
##   godot --path . --resolution 1920x1080 --script res://tools/_review_maptabs.gd -- <thư_mục>

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(path: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(path)
    print("[review] ", path)

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(s)
    await create_timer(2.0).timeout
    s._open_world_map()
    await create_timer(0.8).timeout
    for id in ["r0_village", "r1_forest", "r2_coast", "dungeon_lighthouse"]:
        var tab: Button = s.world_map._tabs.get_node_or_null(id)
        if tab == null:
            continue
        tab.pressed.emit()
        await create_timer(0.5).timeout
        await _shot(out.path_join("map_%s.png" % id))
    quit()
