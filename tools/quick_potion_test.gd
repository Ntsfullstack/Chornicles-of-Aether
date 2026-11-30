extends SceneTree

class HudFixture extends "res://prototype/prototype_main.gd":
    func _ready() -> void:
        set_process(false)
        set_physics_process(false)

var failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var stats := CharacterStats.new()
    var apple: ItemData = ItemDB.get_item("food_apple")
    stats.add_item(ItemDB.get_item("stone_heal"), 2)
    stats.add_item(ItemDB.get_item("jar_mana"))
    stats.add_item(apple)
    var player := PrototypePlayer.new()
    player.bind_stats(stats)
    player.health = player.max_health - 80.0
    player.energy = player.max_energy - 50.0
    var before_hp: float = player.health
    var before_mana: float = player.energy
    _expect(player.use_quick_potion("health").is_empty(), "uses HP potion")
    _expect(is_equal_approx(player.health, before_hp + 60.0), "potion restores 60 HP")
    _expect(stats.count_of("stone_heal") == 1, "consumes one HP potion")
    _expect(is_equal_approx(player.quick_potion_cooldown, 1.3), "starts shared 1.3 second cooldown")
    player.use_quick_potion("mana")
    _expect(player.energy == before_mana and stats.count_of("jar_mana") == 1, "shared cooldown blocks mana")
    player.quick_potion_cooldown = 0.0
    player.health = player.max_health
    _expect(player.use_quick_potion("health") == "HP đã đầy", "full HP provides feedback")
    _expect(stats.count_of("stone_heal") == 1 and player.quick_potion_cooldown == 0.0, "full HP preserves item and cooldown")
    player.use_quick_potion("mana")
    _expect(is_equal_approx(player.energy, before_mana + 40.0), "potion restores 40 mana")
    _expect(stats.count_of("jar_mana") == 0 and stats.quick_items["mana"] == "jar_mana", "empty slot keeps its assignment")
    _expect(stats.assign_quick_item("health", apple), "assign another healing consumable")
    _expect(not stats.assign_quick_item("mana", apple), "wrong slot cannot be assigned")
    var saved: Dictionary = stats.to_dict()
    var restored := CharacterStats.new()
    restored.from_dict(saved)
    _expect(restored.quick_items == {"health": "food_apple", "mana": "jar_mana"}, "quick items survive save/load")
    saved.erase("quick_items")
    restored.from_dict(saved)
    _expect(restored.quick_items == CharacterStats.DEFAULT_QUICK_ITEMS, "legacy quick item defaults")
    await _check_hud(player)
    if not failed:
        print("[quick_potion_test] PASS")
    quit(1 if failed else 0)


func _check_hud(player: PrototypePlayer) -> void:
    var game := HudFixture.new()
    game.player = player
    game.add_child(player)
    player.process_mode = Node.PROCESS_MODE_DISABLED
    root.add_child(game)
    game._build_ui()
    for resolution: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
        root.size = resolution
        game._fit_hud_to_viewport()
        await process_frame
        var screen := Rect2(Vector2.ZERO, Vector2(resolution))
        var scale_to_screen := Vector2(resolution) / Vector2(1920, 1080)
        for name: String in ["potion_health", "potion_mana"]:
            var button: Control = game.action_buttons[name]
            var potion: Rect2 = button.get_global_rect()
            var display := Rect2(potion.position * scale_to_screen, potion.size * scale_to_screen)
            _expect(screen.encloses(display), "%s inside %s" % [name, resolution])
            for other: String in game.action_buttons:
                if other == name:
                    continue
                var other_button: Control = game.action_buttons[other]
                _expect(not potion.intersects(other_button.get_global_rect()), "%s overlaps %s at %s" % [name, other, resolution])
    game.queue_free()


func _expect(condition: bool, detail: String) -> void:
    if not condition:
        failed = true
        push_error("FAIL " + detail)
