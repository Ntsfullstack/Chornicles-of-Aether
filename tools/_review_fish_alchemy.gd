extends SceneTree
## Câu cá + Giả Kim (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_fish_alchemy.gd -- <dir>
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await create_timer(0.6).timeout
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(1.5).timeout
    var stats: CharacterStats = game.char_stats
    stats.gold = 5000
    for id: String in ["herb_silverleaf", "herb_emberroot", "herb_frostbloom", "herb_marshcap", "bottle_empty", "food_mushroom", "scale_glimmer"]:
        stats.add_item(ItemDB.get_item(id), 12)
    # Bà Maren trong làng
    game.player.global_position = Vector3(12, 0.3, 11)
    await _shot(out, "maren")
    var menu: ShopMenu = ShopMenu.open(game.popup_layer, stats, "alchemy")
    await _shot(out, "alchemy")
    menu.queue_free()
    await create_timer(0.3).timeout
    # điểm câu cá
    for spot: Node3D in game.fishing.get_children():
        if spot.name in ["fish_r1_west", "fish_r2_pier", "fish_r3_east"]:
            game.player.global_position = spot.global_position + Vector3(0, 0.4, 1.0)
            game._load_forest_floor()
            await create_timer(1.2).timeout
            await _shot(out, "spot_" + spot.name)
    stats.add_item(ItemDB.get_item("tool_fishing_rod"))
    game._start_fishing("r2_coast")
    await create_timer(4.0).timeout
    var mg: Node = game.popup_layer.get_child(game.popup_layer.get_child_count() - 1)
    if mg is FishingMinigame:
        mg._pull()
        await create_timer(1.0).timeout
    await _shot(out, "minigame")
    quit()
