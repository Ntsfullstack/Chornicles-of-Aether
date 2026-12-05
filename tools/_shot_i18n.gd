extends SceneTree
## Chụp màn hình bằng một ngôn ngữ: godot --path . --resolution 1280x720 --script res://tools/_shot_i18n.gd -- <thư_mục> [en]
func _shot(out: String, name: String) -> void:
    print("[i18n-shot] step ", name)
    for i in 20:
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_viewport().get_texture().get_image().save_png(out + "/i18n_" + name + ".png")

func _initialize() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    var out: String = args[0]
    Loc.apply(args[1] if args.size() > 1 and not args[1].begins_with("--") else Loc.current())
    SaveSystem.enabled = false
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    for i in 60:
        await process_frame
    await _shot(out, "hud")
    game._talk_to_quest_npc("Eira")
    await _shot(out, "dialogue")
    game.dialogue_overlay.queue_free()
    game.dialogue_overlay = null
    game._open_inventory()
    game.character_menu._switch(2)
    await _shot(out, "skills")
    game.character_menu._switch(1)
    await _shot(out, "equipment")
    game.character_menu._close_menu()
    paused = false
    await _shot(out, "after")
    game._open_world_map()
    await _shot(out, "map")
    game._close_world_map()
    var menu: Control = load("res://prototype/ui/main_menu.gd").new()
    root.add_child(menu)
    menu._open_settings()
    await _shot(out, "settings")
    print("[i18n-shot] ok")
    quit()
