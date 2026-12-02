extends SceneTree
## Tab Võ Học/Tâm Pháp (CẦN cửa sổ): godot --path . --resolution WxH --script res://tools/_review_martial_tab.gd -- <dir>
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await create_timer(0.6).timeout
    await RenderingServer.frame_post_draw
    var size := root.get_visible_rect().size
    root.get_texture().get_image().save_png(out.path_join("%s_%dx%d.png" % [name, size.x, size.y]))

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(s)
    await create_timer(1.5).timeout
    var stats: CharacterStats = s.char_stats
    var schools: Array = MartialArtsDB.schools(stats.character_id)
    var school: Dictionary = schools[0]
    var nodes: Array = school.get("nodes", [])
    for i in [0, 1, 2]:
        stats.martial_node_levels[str((nodes[i] as Dictionary).get("id", ""))] = 5
    stats.martial_node_levels[str((nodes[3] as Dictionary).get("id", ""))] = 2
    stats.equip_martial_art(str(school.get("id", "")))
    var menu: CharacterMenu = CharacterMenu.open(s.popup_layer, stats, Callable(), 3)
    await _shot(out, "martial_tree")
    var btn: Button = menu.find_child("MartialNode_" + str((nodes[3] as Dictionary).get("id", "")), true, false) as Button
    if btn:
        btn.pressed.emit()
        await _shot(out, "martial_detail")
    var locked: Button = menu.find_child("MartialNode_" + str((nodes[12] as Dictionary).get("id", "")), true, false) as Button
    if locked:
        locked.pressed.emit()
        await _shot(out, "martial_locked")
    menu.queue_free()
    await create_timer(0.3).timeout
    stats.level = maxi(stats.level, 60)
    for book_id: String in ["inner_art_04", "inner_art_10", "inner_art_03", "inner_art_06"]:
        stats.equip_inner_art(book_id)
    var menu2: CharacterMenu = CharacterMenu.open(s.popup_layer, stats, Callable(), 4)
    await _shot(out, "inner_arts")
    menu2.queue_free()
    await create_timer(0.3).timeout
    await _shot(out, "hud")
    quit()
