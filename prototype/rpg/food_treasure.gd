class_name FoodTreasure
extends RefCounted

const PATH: String = "res://data/items/food_treasure.json"
const ROOT: String = "res://assets/treasure/"
const GEM_ELEMENTS: Array[String] = ["fire", "water", "metal", "wood", "earth", "light", "dark"]
const KEY_IDS: Array[String] = ["key_basic", "key_gold", "key_skeleton"]
const LOCKED_COAST_CHESTS: Array[String] = ["coast_chest_03", "coast_chest_08", "coast_chest_10"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
    if _data.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
        if parsed is Dictionary:
            _data = parsed
    return _data


static func coin_model(gold: int, boss: bool = false) -> String:
    var family: String = "Mega_Gold_Coin" if boss else ("Gold_Coin" if gold >= 12 else "Silver_Coin")
    var size: int = clampi(ceili(gold / (22.0 if boss else 6.0)), 1, 4 if boss else 5)
    return ROOT + "Coins/%s/%s_%02d.glb" % [family, family, size]


static func stock(mode: String) -> Array:
    var entries: Array = []
    var key: String = {"fisher": "fisher_stock", "alchemy": "alchemy_stock"}.get(mode, "food_stock")
    var prices: Dictionary = data()[key]
    for id: String in prices:
        entries.append([id, int(prices[id])])
    return entries


static func effect_text(effect: Dictionary) -> String:
    var lines: Array[String] = []
    if effect.has("heal"):
        lines.append("Hồi %d HP" % int(effect["heal"]))
    if effect.has("mana"):
        lines.append("Hồi %d Mana" % int(effect["mana"]))
    var duration: int = int(effect.get("duration", 0))
    if effect.has("heal_per_second"):
        lines.append("Hồi %d HP/giây trong %d giây" % [int(effect["heal_per_second"]), duration])
    if effect.has("attack"):
        lines.append("+%d%% sát thương trong %d giây" % [roundi(100 * float(effect["attack"])), duration])
    if effect.get("warmth", 0):
        lines.append("Giữ ấm trong %d giây" % duration)
    var resist: Dictionary = effect.get("resist", {})
    for element: String in resist:
        lines.append("+%d%% kháng %s trong %d giây" % [roundi(100 * float(resist[element])), Elements.display_name(element), duration])
    return " · ".join(lines)
