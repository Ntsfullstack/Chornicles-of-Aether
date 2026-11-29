extends SceneTree
## godot --path . --resolution 1920x1080 --script res://tools/_review_treasure.gd -- <output_dir>

const MainScene: PackedScene = preload("res://prototype/prototype_main.tscn")
const ITEMS: Array[String] = ["ring_silver", "ring_water", "key_basic", "key_gold", "key_skeleton",
    "shard_wood", "gem_water", "gem_fire", "scroll_note", "scroll_skill", "scroll_map", "food_cake", "food_honey"]


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    if DisplayServer.get_name() == "headless" or args.is_empty():
        push_error("Mở Godot có cửa sổ và truyền thư mục ảnh sau --")
        quit(2)
        return
    var out: String = args[0]
    if DirAccess.make_dir_recursive_absolute(out) != OK:
        quit(2)
        return
    SaveSystem.enabled = false
    var router: Node = root.get_node_or_null("Router")
    if router != null:
        router._busy = true
    var game: Node3D = MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.player.set_physics_process(false)
    game.player.hide()
    game._set_hud_visible(false)
    var at: Vector3 = Vector3(-1.0, 0.0, 2.5)
    var closed: TreasureChest = TreasureChest.new()
    closed.position = at + Vector3.LEFT * 1.1
    game.add_child(closed)
    closed.build()
    var opened: TreasureChest = TreasureChest.new()
    opened.position = at + Vector3.RIGHT * 1.1
    game.add_child(opened)
    opened.build(Color("#F7D59F"))
    game.camera_rig.global_position = at + Vector3(0.7, 3.2, 5.3)
    game.camera_rig.look_at(at + Vector3.UP * 0.5)
    opened.set_open(true, true)
    game._spawn_coin_drop(opened.position + Vector3(0.7, 0, 0.95), 108, true)
    game._spawn_item_drop(opened.position + Vector3(-0.55, 0, 0.98), "gem_water")
    game._spawn_item_drop(opened.position + Vector3(0.35, 0, 1.55), "scroll_skill")
    await create_timer(0.62).timeout
    await _shot(out.path_join("treasure_chests_and_loot.png"))
    for id: String in ITEMS:
        game.char_stats.add_item(ItemDB.get_item(id))
    game._open_inventory()
    game.character_menu._tab = 0
    game.character_menu._refresh()
    await _shot(out.path_join("treasure_bag.png"))
    game.free()
    quit()


func _shot(path: String) -> void:
    await process_frame
    await RenderingServer.frame_post_draw
    if root.get_texture().get_image().save_png(path) != OK:
        push_error("Không ghi được " + path)
