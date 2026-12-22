extends SceneTree
## Chụp từng người Elf/Orc trong game: godot --path . --resolution 1280x720 --script res://tools/_shot_folk.gd -- <thư_mục> [id...]
func _initialize() -> void:
    SaveSystem.enabled = false
    var args: PackedStringArray = OS.get_cmdline_user_args()
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # dân Elf/Orc vùng R2–R9 sinh khi vùng dựng
    await process_frame
    var folk: RaceFolk = game.race_folk
    for record: Dictionary in folk.folk:
        var entry: Dictionary = record["entry"]
        if args.size() > 1 and not args.slice(1).has(str(entry["id"])):
            continue
        var npc: Node3D = record["node"]
        game.player.global_position = Vector3(npc.position.x + 3.0, npc.position.y + 3.0, npc.position.z + 3.5)
        game._load_forest_floor()
        for i in 360:
            await process_frame
        var ok: bool = record["snapped"]
        print("[folk] %s snapped=%s at=%s player=%s" % [entry["id"], ok, npc.global_position.snapped(Vector3.ONE * 0.1), game.player.global_position.snapped(Vector3.ONE * 0.1)])
        await RenderingServer.frame_post_draw
        root.get_viewport().get_texture().get_image().save_png(args[0] + "/folk_" + str(entry["id"]) + ".png")
    quit()
