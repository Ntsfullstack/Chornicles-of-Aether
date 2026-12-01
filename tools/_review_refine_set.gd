extends SceneTree
## Tinh luyện +15 + bộ trang bị (CẦN cửa sổ):
##   godot --path . --resolution 1280x720 --script res://tools/_review_refine_set.gd -- <dir>
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await create_timer(0.5).timeout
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
    stats.gold = 50000
    for m: String in ["ore_silver", "ore_gold", "aether_shard"]:
        stats.add_item(ItemDB.get_item(m), 20)
    var weapon: Dictionary = stats.equipped.weapon
    weapon["plus"] = 11
    weapon["refine_fails"] = 2
    var menu: ShopMenu = ShopMenu.open(game.popup_layer, stats, "forge")
    menu._selected = weapon
    menu._forge_option = 0
    menu._refresh()
    await _shot(out, "refine_11")
    (menu.find_child("RefineButton", true, false) as Button).pressed.emit()
    await _shot(out, "refine_after")
    menu.queue_free()
    for id: String in ["grove_armor", "grove_amulet", "grove_charm", "tide_ring"]:
        stats.add_item(ItemDB.get_item(id))
        for e: Dictionary in stats.inventory:
            if e.item.id == id:
                e["appraised"] = true
                stats.equip(e)
                break
    var cm: CharacterMenu = CharacterMenu.open(game.popup_layer, stats, Callable(), 1)
    await _shot(out, "equip_sets")
    cm._selected = stats.equipped.armor
    cm._refresh()
    await _shot(out, "set_detail")
    quit()
