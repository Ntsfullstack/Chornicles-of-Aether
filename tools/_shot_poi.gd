extends SceneTree
## Chụp ảnh tại các POI: godot --path . --resolution 1280x720 --script res://tools/_shot_poi.gd -- <thư_mục> <poi>...
func _initialize() -> void:
    SaveSystem.enabled = false
    var args: PackedStringArray = OS.get_cmdline_user_args()
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    for poi: String in args.slice(1):
        game.player.global_position = game.world_data.poi_position(poi) + Vector3.UP * 60.0
        game._load_forest_floor()
        for i in 300:
            await process_frame
        await RenderingServer.frame_post_draw
        root.get_viewport().get_texture().get_image().save_png(args[0] + "/" + poi + ".png")
    quit()
