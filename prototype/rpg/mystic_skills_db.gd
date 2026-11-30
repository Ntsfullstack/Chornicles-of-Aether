class_name MysticSkillsDB
const PATH: String = "res://data/skills/mystic/skills.json"
static var _data: Dictionary = {}
static func skills() -> Array:
    if _data.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
        _data = parsed if parsed is Dictionary else {}
    return _data.get("skills", [])
static func get_skill(id: String) -> Dictionary:
    for value: Variant in skills():
        var skill: Dictionary = value if value is Dictionary else {}
        if str(skill.get("id", "")) == id:
            return skill
    return {}
