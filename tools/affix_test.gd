extends SceneTree

var failed: bool = false


func _initialize() -> void:
    SaveSystem.enabled = false  # Save v2: không đọc/ghi account_save.json thật (Cộng Hưởng) → test tất định
    _check_rolls()
    _check_inventory()
    if not failed:
        print("[affix_test] PASS")
    quit(1 if failed else 0)


func _check_rolls() -> void:
    const COUNTS := {"R": 1, "SR": 2, "SSR": 3, "UR": 4}
    const BUDGETS := {"R": 8, "SR": 16, "SSR": 28, "UR": 42}
    for rarity: String in COUNTS:
        _expect(AffixDB.rule(rarity)["budget"] == BUDGETS[rarity], "budget for " + rarity)
        for slot: String in ["weapon", "armor", "accessory", "ring"]:
            for seed: int in [0, 1, 42, 12345, -777, 18739]:
                var context: String = "%s %s seed=%d" % [rarity, slot, seed]
                var affixes: Dictionary = AffixDB.roll(rarity, slot, seed)
                _expect(affixes == AffixDB.roll(rarity, slot, seed), "deterministic " + context)
                _expect(affixes.size() == COUNTS[rarity], "count " + context)
                var groups: Array[String] = []
                var cost: int = 0
                for id: String in affixes:
                    var definition: Dictionary = AffixDB.definition(id)
                    var group: String = definition["group"]
                    _expect(group not in groups, "unique group " + context)
                    _expect(slot in definition["slots"], "allowed slot " + id)
                    _expect(affixes[id] >= definition["min"] and affixes[id] <= definition["max"], "roll bounds " + id)
                    groups.append(group)
                    cost += int(definition["cost"])
                _expect(cost <= BUDGETS[rarity], "roll within budget " + context)


func _check_inventory() -> void:
    var stats := CharacterStats.new()
    var item: ItemData = ItemDB.get_item("dagger_traveler")
    stats.add_item(item, 8)
    _expect(stats.inventory.size() == 8, "equipment remains in separate entries")
    var first: Dictionary = stats.inventory[0]
    var has_different_roll: bool = false
    for entry: Dictionary in stats.inventory:
        if entry["affixes"] != first["affixes"]:
            has_different_roll = true
    _expect(has_different_roll, "repeated acquisitions can roll differently")
    _expect(stats.equip(first) == "weapon", "equip rolled weapon")
    var saved: Dictionary = stats.to_dict()
    var restored := CharacterStats.new()
    restored.from_dict(saved)
    _expect(restored.to_dict()["equipped"] == saved["equipped"], "equipped round-trip")
    _expect(restored.to_dict()["inventory"] == saved["inventory"], "bag round-trip")
    stats.add_weapon_drop(item, "steel", "fire")
    restored.add_weapon_drop(item, "steel", "fire")
    _expect(restored.inventory.back()["affixes"] == stats.inventory.back()["affixes"], "roll sequence continues after load")
    _expect(not restored.inventory.back()["affixes"].is_empty(), "weapon drop rolls affixes")
    _expect(stats.craft_item(item, {}), "forge equipment")
    _expect(not stats.inventory.back()["affixes"].is_empty(), "forge rolls affixes")

    var legacy: Dictionary = saved.duplicate(true)
    legacy["equipped"]["weapon"].erase("affixes")
    legacy["inventory"][0].erase("affixes")
    restored.from_dict(legacy)
    _expect(restored.equipped["weapon"]["affixes"].is_empty(), "legacy equipped affixes empty")
    _expect(restored.inventory[0]["affixes"].is_empty(), "legacy inventory affixes empty")
    var base_attack: float = restored.derived()["atk"]
    restored.equipped["weapon"]["affixes"] = {"atk_percent": 20, "damage_fire": 10}
    restored.equipped["weapon"]["appraised"] = true  # chỉ số ẩn chỉ có hiệu lực sau giám định
    _expect(float(restored.derived()["atk"]) > base_attack, "equipped affix increases derived attack")
    _expect(is_equal_approx(restored.elemental_bonus("fire"), 0.1), "elemental damage multiplier")


func _expect(condition: bool, detail: String) -> void:
    if not condition:
        failed = true
        push_error("FAIL " + detail)
