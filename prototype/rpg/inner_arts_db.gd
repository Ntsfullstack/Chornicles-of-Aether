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

## Ấn Ký nhận được khi người chơi tới vùng nguồn của nó (cấp đầu vùng).
const SOURCE_LEVELS: Dictionary = {
    "r1_forest": 1, "dungeon_lighthouse": 8, "r2_coast": 12, "r3_swamp": 28,
    "r4_peak": 42, "r5_isles": 56, "r6_temple": 70, "r7_highland": 85, "r8_mushroom": 32, "r9_snowfield": 50, "r10_glass": 95, "r11_abyss": 98,
}
const SOURCE_NAMES: Dictionary = {
    "r1_forest": "Rừng Lam Vụ", "dungeon_lighthouse": "Hầm Hải Đăng", "r2_coast": "Bờ Biển Hải Đăng",
    "r3_swamp": "Đầm Lầy Sương Mực", "r4_peak": "Đỉnh Tinh Tú", "r5_isles": "Quần Đảo Hải Tặc",
    "r6_temple": "Thánh Điện Nhật Nguyệt", "r7_highland": "Cao Nguyên Rồng Ngủ", "r8_mushroom": "Rừng Nấm Phát Quang", "r9_snowfield": "Đồng Tuyết Gió Bấc", "r10_glass": "Sa Mạc Gương Vỡ", "r11_abyss": "Vực Thẳm",
}
## Vùng nguồn của Ấn Ký đã có trong bản này chưa.
static func released(id: String) -> bool:
    return preload("res://prototype/rpg/release_gate.gd").region(str(get_book(id).get("sources", "")))
static func unlock_level(id: String) -> int:
    return int(SOURCE_LEVELS.get(str(get_book(id).get("sources", "")), 1))
static func source_name(id: String) -> String:
    return str(SOURCE_NAMES.get(str(get_book(id).get("sources", "")), ""))
