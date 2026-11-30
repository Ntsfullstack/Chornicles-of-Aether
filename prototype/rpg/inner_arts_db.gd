class_name InnerArtsDB
const PATH: String = "res://data/skills/inner_arts/books.json"
static var _data: Dictionary = {}
static func data() -> Dictionary:
    if _data.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
        _data = parsed if parsed is Dictionary else {}
    return _data
static func books() -> Array:
    return data().get("books", [])
static func get_book(id: String) -> Dictionary:
    for value: Variant in books():
        var book: Dictionary = value if value is Dictionary else {}
        if str(book.get("id", "")) == id:
            return book
    return {}
static func milestone_effect(id: String, tier: int) -> Dictionary:
    var effects: Dictionary = get_book(id).get("effects", {})
    var key: String = str(clampi(tier, 1, 6))
    return effects.get(key, {})
static func resonance(system: String, count: int) -> Dictionary:
    if count < 2:
        return {}
    return {"system": system, "count": count, "damage_bonus": 0.05 + 0.02 * float(mini(count, 3) - 2)}
