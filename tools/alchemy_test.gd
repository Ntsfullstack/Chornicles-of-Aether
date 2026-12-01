extends SceneTree

var _failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var stats: CharacterStats = CharacterStats.new()
    stats.gold = 1000
    var recipes: Dictionary = FoodTreasure.data()["alchemy"]
    var stocked: Dictionary = {}
    for recipe: Dictionary in recipes.values():
        for ingredient: String in recipe["ingredients"]:
            var item: ItemData = ItemDB.get_item(ingredient)
            _check(item != null, "ingredient exists: " + ingredient)
            if not stocked.has(ingredient):
                stats.add_item(item, 20)
                stocked[ingredient] = true
    var heal: Dictionary = recipes["potion_heal"]
    var batch: Dictionary = stats.brew_cost(heal, 1)
    _check(stats.brew("potion_heal"), "basic brew succeeds")
    _check(stats.count_of("potion_heal") == 1, "potion awarded")
    _check(stats.gold == 1000 - int(batch["gold"]), "brewing consumes gold")
    _check(stats.count_of("herb_silverleaf") == 20 - int(batch["herb_silverleaf"]), "brewing consumes herbs")
    _check(stats.count_of("bottle_empty") == 20 - int(batch["bottle_empty"]), "brewing consumes a bottle")
    var before: int = stats.gold
    _check(not stats.brew("potion_heal_greater") and stats.gold == before, "locked recipe costs nothing")
    stats.add_item(ItemDB.get_item("book_alchemy_1"))
    _check(stats.learn_recipe("book_alchemy_1"), "reading the book learns recipes")
    _check(stats.count_of("book_alchemy_1") == 0, "book is consumed")
    _check(stats.brew("potion_heal_greater", 5), "learned recipe brews five")
    var scaled: Dictionary = stats.brew_cost(recipes["potion_heal_greater"], 5)
    _check(stats.count_of("potion_heal_greater") == 5 and stats.gold == before - int(scaled["gold"]), "five potions awarded at five times the cost")
    _check(stats.count_of("bottle_empty") == 20 - int(batch["bottle_empty"]) - int(scaled["bottle_empty"]), "batch consumes five bottles")
    var available: int = stats.count_of("herb_silverleaf")
    before = stats.gold
    _check(not stats.brew("potion_heal_greater", 5), "unaffordable batch fails")
    _check(stats.gold == before and stats.count_of("herb_silverleaf") == available, "unaffordable batch preserves inventory and gold")
    var player: PrototypePlayer = PrototypePlayer.new()
    player.apply_food_effect(ItemDB.get_item("potion_warmth"))
    _check(player.has_buff_flag("warmth"), "warmth buff present")
    player._tick_food(240.0)
    _check(not player.has_buff_flag("warmth"), "warmth expires")
    player.free()
    var loaded: CharacterStats = CharacterStats.new()
    loaded.from_dict(JSON.parse_string(JSON.stringify(stats.to_dict())))
    _check(loaded.alchemy_unlocked(recipes["potion_heal_greater"]), "learned recipe survives save and load")
    _check(CharacterStats.can_assign_quick_item("health", ItemDB.get_item("potion_heal"))
        and CharacterStats.can_assign_quick_item("mana", ItemDB.get_item("potion_mana")), "potions fit the quick slots")
    if not _failed:
        print("[PASS] alchemy")
    quit(1 if _failed else 0)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failed = true
        print("[FAIL] " + message)
