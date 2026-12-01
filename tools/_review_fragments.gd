extends SceneTree
## Tab Ghép Đồ (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_fragments.gd -- <dir>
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
    stats.add_item(ItemDB.get_item("frag_star_armor"), 25)
    stats.add_item(ItemDB.get_item("frag_grove_ring"), 6)
    stats.add_item(ItemDB.get_item("frag_flame_blade_ur"), 12)
    stats.add_item(ItemDB.get_item("frag_book_alchemy_2"), 3)
    var idx: int = CharacterMenu.TAB_NAMES.find("Ghép Đồ")
    var cm: CharacterMenu = CharacterMenu.open(game.popup_layer, stats, Callable(), idx)
    await _shot(out, "frag_tab")
    var b: Button = cm.find_child("FragmentCombine", true, false)
    if b != null and not b.disabled:
        b.pressed.emit()
    await _shot(out, "frag_after")
    quit()
