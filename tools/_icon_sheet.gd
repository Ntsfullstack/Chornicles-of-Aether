extends SceneTree
## Ghép icon thành 1 ảnh: godot --headless --path . --script res://tools/_icon_sheet.gd -- <out.png> id...
func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var ids := args.slice(1)
    var cell := 128
    var cols := 6
    var sheet := Image.create_empty(cell * cols, cell * int(ceil(ids.size() / float(cols))), false, Image.FORMAT_RGBA8)
    sheet.fill(Color("#3A3F4A"))
    for i in ids.size():
        var img := Image.load_from_file("res://prototype/icons/items/%s.png" % ids[i])
        if img == null: continue
        img.convert(Image.FORMAT_RGBA8)
        img.resize(cell, cell)
        sheet.blend_rect(img, Rect2i(0, 0, cell, cell), Vector2i((i % cols) * cell, (i / cols) * cell))
    sheet.save_png(args[0])
    quit()
