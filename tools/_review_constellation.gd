extends SceneTree
## Tab Chòm Sao + Tinh Thể Aether (CẦN cửa sổ): godot --path . --resolution WxH --script res://tools/_review_constellation.gd -- <dir>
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
    stats.star_points = 30
    for i in 7:
        stats.unlock_star("lion", i)
    stats.constellation_stars["dragon"] = 21
    var menu: CharacterMenu = CharacterMenu.open(s.popup_layer, stats, Callable(), 5)
    await _shot(out, "sky_lion")
    var card: Button = menu.find_child("Constellation_dragon", true, false) as Button
    if card:
        card.pressed.emit()
        await _shot(out, "sky_dragon")
    var card2: Button = menu.find_child("Constellation_owl", true, false) as Button
    if card2:
        card2.pressed.emit()
        await _shot(out, "sky_owl_empty")
    menu.queue_free()
    var crystals: AetherCrystals = s.find_child("AetherCrystals", true, false) as AetherCrystals
    for id: String in ["r1_03", "r2_05", "r3_02"]:
        if crystals and crystals.nodes.has(id):
            var at: Vector3 = crystals.nodes[id].global_position
            s.player.global_position = at + Vector3(3.5, 0.5, 3.5)
            await create_timer(7.0).timeout
            await _shot(out, "crystal_" + id)
    quit()
