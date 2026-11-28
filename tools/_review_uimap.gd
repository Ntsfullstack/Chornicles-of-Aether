extends SceneTree
## Review bản đồ + ô trang bị (CẦN cửa sổ):
##   godot --path . --resolution 1920x1080 --script res://tools/_review_uimap.gd -- <thư_mục>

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
    await _shot(out.path_join("0_hud_minimap.png"))
    s._open_world_map()
    await create_timer(1.0).timeout
    await _shot(out.path_join("1_map.png"))
    var ev := InputEventAction.new()
    ev.action = "ui_cancel"
    ev.pressed = true
    Input.parse_input_event(ev)
    await create_timer(0.5).timeout
    print("[review] map closed by esc: ", s.world_map == null)
    if s.world_map != null:
        s._close_world_map()
    s.player.global_position = Vector3(12, 0.6, -14)
    await create_timer(0.8).timeout
    s._open_world_map()
    await create_timer(1.0).timeout
    await _shot(out.path_join("2_map_moved.png"))
    s._close_world_map()
    var stats: CharacterStats = s.char_stats
    stats.equip_new(ItemDB.get_item("candle_skull"))
    stats.equip_new(ItemDB.get_item("compass_aether"))
    s._open_character_menu() if s.has_method("_open_character_menu") else null
    await create_timer(0.6).timeout
    var menu: CharacterMenu = s.character_menu
    if menu == null:
        menu = CharacterMenu.open(s.popup_layer, stats, Callable(), 1)
    menu._switch(1)
    await create_timer(1.2).timeout
    await _shot(out.path_join("3_equip.png"))
    menu._show_equipment_detail("weapon", "Vũ khí", stats.equipped.get("weapon"))
    await create_timer(0.6).timeout
    await _shot(out.path_join("4_equip_detail.png"))
    quit()
