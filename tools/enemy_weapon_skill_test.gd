extends SceneTree

var _failed: bool = false

func _initialize() -> void:
    _run()

func _run() -> void:
    var archetypes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/enemies/archetypes.json"))["archetypes"]
    var skills: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/enemies/skills.json"))["skills"]
    var checked: int = 0
    for id: String in archetypes:
        var definition: Dictionary = archetypes[id]
        var weapons: Array = definition.get("weapon_kind", [])
        _expect(not weapons.is_empty(), id + " has no weapon_kind")
        for skill_id: String in definition.get("skills", []) + definition.get("defensive_skills", []):
            var skill: Dictionary = skills.get(skill_id, {})
            var required: Variant = skill.get("requires_weapon", [])
            var allowed: Array = required if required is Array else [required]
            var matches: bool = allowed.is_empty()
            for weapon: String in weapons:
                matches = matches or weapon in allowed
            _expect(matches, "%s/%s requires %s but carries %s" % [id, skill_id, allowed, weapons])
            checked += 1
    _expect(archetypes["orc_chief"]["weapon_kind"] == ["axe", "shield"], "orc weapon data drifted")
    _expect(skills["orc_axe_cleave"]["requires_weapon"] == "axe", "orc axe skill lost its weapon requirement")
    _expect("shield" in skills["orc_shield_bash"]["requires_weapon"], "orc shield skill lost its weapon requirement")
    _expect(skills["orc_shield_guard"]["behavior"] == "guard", "orc guard skill lost its behavior")
    print("[enemy_weapon_skill] archetypes=%d weapon_skill_pairs=%d checked" % [archetypes.size(), checked])
    quit(1 if _failed else 0)

func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[enemy_weapon_skill] " + message)
