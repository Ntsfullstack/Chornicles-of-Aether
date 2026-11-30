extends SceneTree
## Lò rèn: giám định + đổi chỉ số ẩn (CẦN cửa sổ):
##   godot --path . --resolution 1280x720 --script res://tools/_review_forge_affix.gd -- <dir>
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
    stats.gold = 2000
    stats.add_item(ItemDB.get_item("sword_ancient"))
    stats.add_item(ItemDB.get_item("reforge_stone"), 3)
    var entry: Dictionary = {}
    for e: Dictionary in stats.inventory:
        if e.item.id == "sword_ancient":
            entry = e
    var menu: ShopMenu = ShopMenu.open(game.popup_layer, stats, "forge")
    menu._selected = entry
    menu._forge_option = 6
    menu._refresh()
    await _shot(out, "forge_appraise")
    (menu.find_child("AppraiseButton", true, false) as Button).pressed.emit()
    await _shot(out, "forge_appraised")
    menu._forge_option = 7
    menu._refresh()
    await _shot(out, "forge_reforge")
    (menu.find_child("ReforgeButton", true, false) as Button).pressed.emit()
    await _shot(out, "forge_choice")
    quit()
