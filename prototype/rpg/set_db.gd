class_name SetDB
extends RefCounted

const DATA: Dictionary = {
    "grove": {"name": "Bộ Lá Rừng Lam", "region": "r1", "items": ["grove_armor", "grove_amulet", "grove_charm", "grove_ring"], "two": "+10% máu", "four": "+15% hồi máu, hồi 1% máu mỗi 5 giây"},
    "tide": {"name": "Bộ Sóng Bạc", "region": "r2", "items": ["tide_armor", "tide_amulet", "tide_charm", "tide_ring"], "two": "+12% sát thương Nước", "four": "+20% sát thương phản ứng nguyên tố"},
    "mire": {"name": "Bộ Bùn Tối", "region": "r3", "items": ["mire_armor", "mire_amulet", "mire_charm", "mire_ring"], "two": "+12% giáp", "four": "−10% thời gian hồi kỹ năng"},
    "starstone": {"name": "Bộ Đá Sao", "region": "r4", "items": ["star_armor", "star_amulet", "star_charm", "star_ring"], "two": "+15% sát thương chí mạng", "four": "+15% sát thương kỹ năng và −10% mana tiêu hao kỹ năng"},
    "coral": {"name": "Bộ San Hô Đỏ", "region": "r5", "items": ["coral_armor", "coral_amulet", "coral_charm", "coral_ring"], "two": "+15% sát thương Lửa", "four": "+10% sát thương khi lội nước"},
    "dragonscale": {"name": "Bộ Vảy Rồng", "region": "r7", "items": ["dragonscale_armor", "dragonscale_amulet", "dragonscale_charm", "dragonscale_ring"], "two": "+15% sát thương Lửa và +10% giáp", "four": "+15% máu tối đa và +12% sát thương mọi loại"},
    "eclipse": {"name": "Bộ Nhật Nguyệt", "region": "r6", "items": ["eclipse_armor", "eclipse_amulet", "eclipse_charm", "eclipse_ring"], "two": "+15% sát thương Ánh sáng và Bóng tối", "four": "+12% sát thương kỹ năng và +10% tỉ lệ chí mạng"},
}


static func set_for_item(item_id: String) -> String:
    for set_id: String in DATA:
        if item_id in DATA[set_id]["items"]:
            return set_id
    return ""

static func definition(set_id: String) -> Dictionary:
    return DATA.get(set_id, {})

static func counts(equipped: Dictionary) -> Dictionary:
    var result: Dictionary = {}
    var seen: Dictionary = {}
    for entry: Variant in equipped.values():
        if entry == null:
            continue
        var item: ItemData = entry.item
        if item.set_id.is_empty() or seen.has(item.id):
            continue
        seen[item.id] = true
        result[item.set_id] = int(result.get(item.set_id, 0)) + 1
    return result


static func roll_loot(region: String, elite: bool, boss: bool, rng: RandomNumberGenerator) -> Array[String]:
    var drops: Array[String] = []
    if not elite and not boss:
        return drops
    var profile: Dictionary = WeaponLoot.region_profile(region)
    var set_id: String = str(profile.get("set_id", ""))
    if not DATA.has(set_id) or not region.begins_with(str(DATA[set_id]["region"]) + "_"):
        return drops
    if rng.randf() < (float(profile.get("set_boss_chance", 0.35)) if boss else 0.08):
        var pieces: Array = DATA[set_id]["items"]
        drops.append(str(pieces[rng.randi_range(0, pieces.size() - 1)]))
    var shard_rate: float = float(profile.get("aether_shard_chance", 0.0))
    if shard_rate > 0.0 and rng.randf() < (1.0 if boss else shard_rate):
        for shard: int in (int(profile.get("boss_shards", 1)) if boss else 1):
            drops.append("aether_shard")
    return drops
