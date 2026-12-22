extends SceneTree

const MainScene: PackedScene = preload("res://prototype/prototype_main.tscn")
var failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _expect(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error("[food_cooking] " + message)


func _button(host: Node, caption: String) -> Button:
    for candidate: Button in host.find_children("*", "Button", true, false):
        if candidate.text == caption and not candidate.disabled:
            return candidate
    return null


func _run() -> void:
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-food-%d.json" % OS.get_process_id())
    SaveSystem.enabled = false
    var game: Node3D = MainScene.instantiate()
    root.add_child(game)
    var stats: CharacterStats = game.char_stats
    var player: PrototypePlayer = game.player
    game.set_process(false)
    player.set_physics_process(false)
    var shop_stock: Array = ShopMenu._bram_stock()
    _expect(shop_stock.any(func(entry: Array) -> bool: return entry[0] == "rpg_sabre_02"), "Bram lacks tier two stock")
    _expect(FoodTreasure.stock("fisher").size() >= 2, "fisher stock missing")
    _expect(FoodTreasure.data()["cooking"].size() >= 7 and not stats.cook("food_sandwich"), "cooking can run without ingredients")
    for id: String in ["food_ham", "food_bread", "food_cheese"]:
        stats.add_item(ItemDB.get_item(id))
    game._open_shop("cook")
    var cook: Button = _button(game.shop_menu, "Nấu")
    _expect(cook != null, "ingredient recipe did not enable its cooking button")
    if cook != null:
        cook.pressed.emit()
    _expect(stats.count_of("food_sandwich") == 1 and stats.count_of("food_ham") == 0 and stats.count_of("food_bread") == 0 and stats.count_of("food_cheese") == 0, "cooking through UI did not consume exact ingredients")
    game.shop_menu.queue_free()
    await process_frame
    player.health = 20.0
    game._use_item(ItemDB.get_item("food_apple"))
    _expect(is_equal_approx(player.health, 36.0), "apple HP recovery incorrect")
    game._use_item(ItemDB.get_item("food_pumpkin_soup"))
    player._tick_food(2.0)
    _expect(is_equal_approx(player.health, 65.0), "timed soup regeneration incorrect")
    player.energy = 3.0
    game._use_item(ItemDB.get_item("food_honey"))
    _expect(is_equal_approx(player.energy, 41.0), "honey Mana recovery incorrect")
    game._use_item(ItemDB.get_item("food_lemonade"))
    player._tick_food(39.9)
    _expect(is_equal_approx(player.food_resistance("fire"), 0.30) and is_zero_approx(player.food_resistance("water")), "lemonade resistance ended early or affected wrong element")
    player._tick_food(0.2)
    _expect(is_zero_approx(player.food_resistance("fire")), "lemonade resistance did not expire")

    var id: String = "forest_bell_south"
    var at: Vector3 = game.foraging.nodes[id].global_position
    player.global_position = at + Vector3.UP
    game._update_npcs(0.0)
    game._interact()
    game._interact()
    _expect(stats.count_of("food_mushroom") == 1 and not game.foraging.nodes[id].visible, "harvest did not consume available point")
    SaveSystem.enabled = true
    game._save_game()
    game.free()
    game = MainScene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.player.set_physics_process(false)
    _expect(not game.foraging.nodes[id].visible and game.char_stats.count_of("food_mushroom") == 1, "harvest state did not save")
    game.foraging.refresh(float(game.foraging.resets[id]) + 0.01)
    _expect(game.foraging.nodes[id].visible and not game.foraging.resets.has(id), "expired harvest did not respawn")
    game.free()
    SaveSystem.wipe()
    print("[food_cooking] recipe UI, healing, resistance, mana, harvest/save/respawn. failures=%d" % failures)
    quit(1 if failures else 0)
