extends SceneTree
## Chạy bằng cửa sổ Godot. Đối số sau -- là thư mục PNG đích.


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Usage: render_food_treasure_icons.gd -- <output_dir>")
        quit(2)
        return
    var out: String = args[0]
    if DirAccess.make_dir_recursive_absolute(out) != OK:
        quit(2)
        return
    var definitions: Dictionary = FoodTreasure.data()["items"]
    for id: String in definitions:
        var item: ItemData = ItemDB.get_item(id)
        var icon: ItemPortrait = ItemPortrait.make(item, 152)
        root.add_child(icon)
        await process_frame
        await RenderingServer.frame_post_draw
        if icon.texture == null or icon.texture.get_image().save_png(out.path_join(id + ".png")) != OK:
            push_error("Không ghi được icon " + id)
            quit(1)
            return
        icon.free()
    quit()
