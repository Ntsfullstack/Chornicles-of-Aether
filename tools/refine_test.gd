extends SceneTree

var failed: bool = false

func _initialize() -> void:
    _run.call_deferred()

func _expect(value: bool, message: String) -> void:
    if not value:
        failed = true
        push_error("[refine] " + message)

func _run() -> void:
    var stats: CharacterStats = CharacterStats.new()
    stats.gold = 100000
    stats.add_item(ItemDB.get_item("dagger_traveler"))
    for id: String in ["ore_iron", "ore_copper", "ore_silver", "ore_gold", "aether_shard"]:
        stats.add_item(ItemDB.get_item(id), 300)
    var entry: Dictionary = stats.inventory[0]
    _expect(CharacterStats.upgrade_cost(entry) == {"gold": 40, "ore_iron": 2}, "giữ giá +0")
    for level: int in range(1, 11):
        _expect(is_equal_approx(stats.refine_rate(entry), 1.0), "tỉ lệ phải là 100%% tại +%d" % level)
        _expect(stats.upgrade(entry) and int(entry.plus) == level, "phải đạt +%d" % level)
    for plus: int in range(10, 15):
        var probe: Dictionary = {"plus": plus, "refine_fails": 2}
        var base: float = float(17 - plus) / 10.0
        _expect(is_equal_approx(CharacterStats.refine_base_rate(plus), base), "tỉ lệ gốc tại +%d" % (plus + 1))
        _expect(is_equal_approx(stats.refine_rate(probe), base + 0.2), "bù tỉ lệ tại +%d" % (plus + 1))
        probe["refine_fails"] = 20
        _expect(is_equal_approx(stats.refine_rate(probe), 1.0), "tỉ lệ không vượt 100%")
    _check_failure(stats, entry)
    var restored: CharacterStats = CharacterStats.new()
    var serialized: Variant = JSON.parse_string(JSON.stringify(stats.to_dict()))
    restored.from_dict(serialized)
    var loaded: Dictionary = restored.inventory[0]
    _expect(int(loaded.plus) == 10 and int(loaded.refine_fails) == 1, "lưu/tải cấp và bù tỉ lệ")
    var old: CharacterStats = CharacterStats.new()
    old.from_dict({"inventory": [{"id": "dagger_traveler", "plus": 5}]})
    _expect(int(old.inventory[0].plus) == 5 and int(old.inventory[0].refine_fails) == 0, "tệp lưu cũ")
    for plus: int in range(10, 15):
        entry["refine_fails"] = 10
        _expect(stats.upgrade(entry) and int(entry.plus) == plus + 1, "nâng cấp khi đạt 100%")
        _expect(int(entry.refine_fails) == 0, "thành công xóa bù tỉ lệ")
    var gold: int = stats.gold
    _expect(not stats.can_upgrade(entry) and not stats.upgrade(entry), "+15 là trần")
    _expect(stats.gold == gold and int(entry.plus) == 15, "trần giữ cấp và chi phí")
    var at_9: float = CharacterStats.entry_stat({"item": entry.item, "plus": 9}, "atk")
    var at_10: float = CharacterStats.entry_stat({"item": entry.item, "plus": 10}, "atk")
    var at_11: float = CharacterStats.entry_stat({"item": entry.item, "plus": 11}, "atk")
    _expect(is_equal_approx(at_11 - at_10, (at_10 - at_9) * 1.5), "tăng chỉ số 1,5 lần từ +11")
    print("[refine] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


func _check_failure(stats: CharacterStats, entry: Dictionary) -> void:
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 0
    while rng.randf() < 0.7:
        rng.seed += 1
    stats.set_refine_seed(rng.seed)
    var cost: Dictionary = CharacterStats.upgrade_cost(entry)
    var before: Dictionary = {"gold": stats.gold}
    for id: String in cost:
        if id != "gold":
            before[id] = stats.count_of(id)
    _expect(not stats.upgrade(entry), "lượt có hạt giống cố định phải thất bại")
    _expect(stats.owns_entry(entry) and int(entry.plus) == 10 and int(entry.refine_fails) == 1, "thất bại giữ món và cấp, tăng bù tỉ lệ")
    for id: String in cost:
        var after: int = stats.gold if id == "gold" else stats.count_of(id)
        _expect(after == int(before[id]) - int(cost[id]), "thất bại vẫn trừ " + id)
