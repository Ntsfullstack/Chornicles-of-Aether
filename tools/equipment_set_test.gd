extends SceneTree

var failed: bool = false

func _initialize() -> void:
    # Save v2: tắt save để Cộng Hưởng Tài Khoản không đọc account_save.json thật của máy (giữ test tất định).
    SaveSystem.enabled = false
    _run.call_deferred()

func _expect(value: bool, message: String) -> void:
    if not value:
        failed = true
        push_error("[equipment_set] " + message)

func _run() -> void:
    for set_id: String in SetDB.DATA:
        _check_set(set_id)
    _check_loot()
    print("[equipment_set] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


func _check_set(set_id: String) -> void:
    var stats: CharacterStats = CharacterStats.new()
    var pieces: Array = SetDB.definition(set_id)["items"]
    var slots: Array[String] = ["armor", "accessory_1", "accessory_2", "ring"]
    var baseline: Dictionary = stats.derived()
    var equipped_hp: float = 0.0
    var equipped_armor: float = 0.0
    for index: int in pieces.size():
        var id: String = pieces[index]
        var item: ItemData = ItemDB.get_item(id)
        _expect(item != null and item.set_id == set_id, "thiếu món " + id)
        if item == null:
            return
        var has_model: bool = ResourceLoader.exists(item.model_path)
        if set_id == "dragonscale":
            has_model = not ItemModels.parts(item.model_path).is_empty()
        _expect(item.rarity in ["SR", "SSR", "UR"] and has_model, "độ hiếm hoặc model " + id)
        stats.add_item(item)
        var entry: Dictionary = stats.inventory.back()
        _expect(CharacterStats.needs_appraisal(entry), "món rơi có chỉ số ẩn " + id)
        _expect(stats.equip(entry) == slots[index], "sai ô trang bị " + id)
        equipped_hp += CharacterStats.entry_stat(entry, "hp")
        equipped_armor += CharacterStats.entry_stat(entry, "armor")
        var count: int = index + 1
        var derived: Dictionary = stats.derived()
        _expect(int(derived.set_counts.get(set_id, 0)) == count, "sai số món " + set_id)
        match set_id:
            "grove":
                var hp: float = (float(baseline.hp) + equipped_hp) * (1.10 if count >= 2 else 1.0)
                _expect(is_equal_approx(float(derived.hp), roundf(hp)), "thưởng máu Lá Rừng Lam")
                _expect(is_equal_approx(float(derived.healing_power), 1.15 if count == 4 else 1.0), "thưởng hồi máu Lá Rừng Lam")
                _expect(is_equal_approx(float(derived.set_regen), 0.01 if count == 4 else 0.0), "hồi định kỳ Lá Rừng Lam")
            "tide":
                _expect(is_equal_approx(stats.elemental_bonus("water"), 0.12 if count >= 2 else 0.0), "thưởng sát thương Nước")
                _expect(is_equal_approx(stats.affix_bonus("reaction_damage"), 20.0 if count == 4 else 0.0), "thưởng sát thương phản ứng")
            "mire":
                var armor: float = (float(baseline.armor) + equipped_armor) * (1.12 if count >= 2 else 1.0)
                _expect(is_equal_approx(float(derived.armor), armor), "thưởng giáp Bùn Tối")
                _expect(is_equal_approx(stats.skill_cooldown(10.0), 9.0 if count == 4 else 10.0), "thưởng hồi kỹ năng Bùn Tối")
            "starstone":
                _expect(is_equal_approx(float(derived.crit_dmg), float(baseline.crit_dmg) * (1.15 if count >= 2 else 1.0)), "thưởng chí mạng Đá Sao")
                _expect(is_equal_approx(float(derived.skill_power), float(baseline.skill_power) * (1.15 if count >= 4 else 1.0)), "thưởng kỹ năng Đá Sao")
                _expect(is_equal_approx(stats.skill_mana_cost(20.0), 18.0 if count >= 4 else 20.0), "chi phí mana Đá Sao")
    stats.unequip("ring")
    _expect(int(SetDB.counts(stats.equipped).get(set_id, 0)) == 3, "tháo nhẫn")
    _expect(is_equal_approx(float(stats.derived().healing_power), 1.0), "tháo nhẫn bỏ thưởng hồi máu")
    _expect(is_equal_approx(stats.affix_bonus("reaction_damage"), 0.0), "tháo nhẫn bỏ thưởng phản ứng")
    _expect(is_equal_approx(stats.skill_cooldown(10.0), 10.0), "tháo nhẫn bỏ thưởng hồi kỹ năng")
    stats.unequip("accessory_2")
    stats.unequip("accessory_1")
    _expect(is_equal_approx(stats.elemental_bonus("water"), 0.0), "còn một món bỏ thưởng Nước")
    var final_stats: Dictionary = stats.derived()
    _expect(is_equal_approx(float(final_stats.hp), float(baseline.hp) + float(stats.equipped_item("armor").stats.get("hp", 0))), "còn một món bỏ thưởng máu")
    _expect(is_equal_approx(float(final_stats.armor), float(baseline.armor) + float(stats.equipped_item("armor").stats.get("armor", 0))), "còn một món bỏ thưởng giáp")


func _check_loot() -> void:
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 22
    var regions: Dictionary = {"r1_forest": "grove", "r2_coast": "tide", "r3_swamp": "mire", "r4_peak": "starstone"}
    for region: String in regions:
        _expect(SetDB.roll_loot(region, false, false, rng).is_empty(), "quái thường không rơi bộ")
        for boss: bool in [false, true]:
            var set_drops: int = 0
            var shards: int = 0
            for attempt: int in 1000:
                for id: String in SetDB.roll_loot(region, not boss, boss, rng):
                    if id == "aether_shard":
                        shards += 1
                    else:
                        set_drops += 1
                        _expect(SetDB.set_for_item(id) == regions[region], "sai vùng: " + id)
            _expect(absf(float(set_drops) / 1000.0 - (0.35 if boss else 0.08)) < 0.05, "tỉ lệ loot " + region)
            _expect((shards == 0) if region == "r1_forest" else (shards > 0), "vùng rơi Mảnh Aether")
    _expect(SetDB.roll_loot("unknown", true, true, rng).is_empty(), "vùng ngoài bảng không rơi bộ")
