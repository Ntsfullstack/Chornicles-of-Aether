class_name FragmentDB
extends RefCounted

const PATH: String = "res://data/items/fragments.json"
const EXCHANGE_COST: int = 5
const TINTS: Dictionary = {
    "R": Color("#8da5bd"), "SR": Color("#4f8ed8"), "SSR": Color("#a866d1"), "UR": Color("#e0ad45"),
}

static var _specs: Dictionary = {}


static func specs() -> Dictionary:
    if _specs.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
        if parsed is Dictionary:
            _specs = parsed
    return _specs


static func required(target_id: String) -> int:
    var spec: Dictionary = specs().get(target_id, {})
    return int(spec.get("count", 0))


static func pick(region: String, rng: RandomNumberGenerator = null, shape: String = "", boss: String = "") -> String:
    var regional: Array[String] = []
    var preferred: Array[String] = []
    for target_id: String in specs():
        var spec: Dictionary = _specs[target_id]
        if region not in spec["regions"] or (not shape.is_empty() and spec["shape"] != shape):
            continue
        regional.append(target_id)
        if not boss.is_empty() and spec["boss"] == boss:
            preferred.append(target_id)
    var candidates: Array[String] = preferred if not preferred.is_empty() else regional
    if candidates.is_empty():
        return ""
    var last: int = candidates.size() - 1
    var index: int = randi_range(0, last) if rng == null else rng.randi_range(0, last)
    return "frag_" + candidates[index]


static func roll_enemy(region: String, rank: String, archetype: String, rng: RandomNumberGenerator) -> Dictionary:
    var boss: bool = rank == "boss"
    var elite: bool = rank in ["elite", "champion"]
    if not boss and rng.randf() >= (0.35 if elite else 0.06):
        return {}
    var id: String = pick(region, rng, "", archetype if boss else "")
    if id.is_empty():
        return {}
    var count: int = 1
    if boss:
        count = rng.randi_range(3, 5)
    elif elite:
        count = rng.randi_range(1, 2)
    return {"id": id, "count": count}


static func exchange_options(fragment: ItemData) -> Array[ItemData]:
    var options: Array[ItemData] = []
    if fragment == null or fragment.category != "fragment":
        return options
    for target_id: String in specs():
        var candidate: ItemData = ItemDB.get_item("frag_" + target_id)
        if candidate != null and candidate != fragment and candidate.rarity == fragment.rarity:
            options.append(candidate)
    return options
