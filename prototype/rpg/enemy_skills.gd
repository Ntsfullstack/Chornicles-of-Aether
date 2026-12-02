class_name EnemySkills
extends RefCounted
## Đòn của archetype và các bộ kỹ năng cũ theo bậc, pha boss.

const DATA_PATH := "res://data/enemies/skills.json"
static var _skills: Dictionary = {}
static var _profiles: Dictionary = {}
static var DEFINITIONS: Dictionary:
    get:
        _ensure_data()
        var definitions := {}
        for profile: String in _profiles:
            definitions[profile] = _resolve_ids(_profiles[profile])
        return definitions

static func _ensure_data() -> void:
    if not _skills.is_empty():
        return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if parsed is Dictionary:
        _skills = parsed.get("skills", {})
        _profiles = parsed.get("profiles", {})

static func for_enemy(rank: String, phase: int, archetype: String = "") -> Array:
    _ensure_data()
    var ids: Array
    var definition: Dictionary = EnemyDB.get_def(archetype)
    if rank == "boss" and phase >= 3 and definition.has("phase_three_skills"):
        ids = definition["phase_three_skills"]
    elif rank == "boss" and definition.has("phase_two_skills"):
        ids = definition["phase_two_skills"] if phase >= 2 else definition["skills"]
    elif rank == "boss":
        ids = _profiles.get("boss_%d" % clampi(phase, 1, 3), [])
    else:
        if archetype.is_empty():
            ids = _profiles.get(rank, _profiles.get("elite", []))
        else:
            var attacks: Array = definition.get("skills", [])
            var defenses: Array = definition.get("defensive_skills", [])
            ids = defenses + attacks
    return _resolve_ids(ids)

static func _resolve_ids(ids: Array) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for id: String in ids:
        if _skills.has(id):
            result.append(_skills[id])
    return result

static func by_id(rank: String, phase: int, id: String, archetype: String = "") -> Dictionary:
    for skill: Dictionary in for_enemy(rank, phase, archetype):
        if skill["id"] == id:
            return skill
    return {}

static func element_for(rank: String, phase: int, archetype: String) -> String:
    if rank == "boss":
        return "dark" if phase >= 3 else "light"
    return EnemyDB.element_for(archetype)

static func skill_element(skill: Dictionary, fallback: String) -> String:
    return str(skill.get("element", fallback))
