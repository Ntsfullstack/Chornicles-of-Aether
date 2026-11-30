class_name AffixDB
## Các chỉ số ẩn của trang bị, cuộn bằng seed ổn định.

const RARITY_RULES := {"R": {"count": 1, "budget": 8}, "SR": {"count": 2, "budget": 16}, "SSR": {"count": 3, "budget": 28}, "UR": {"count": 4, "budget": 42}}
const ELEMENTS: Array[String] = ["metal", "wood", "water", "fire", "earth", "light", "dark"]
const AFFIXES := {
    "atk_percent": {"name_vi": "+%d%% tấn công", "group": "offense", "cost": 8, "min": 3, "max": 10, "slots": ["weapon"]},
    "skill_power": {"name_vi": "+%d%% sát thương Chiến Kỹ", "group": "skill", "cost": 8, "min": 3, "max": 10, "slots": ["accessory", "ring"]},
    "skill_crit": {"name_vi": "+%d%% chí mạng Chiến Kỹ", "group": "skill_crit", "cost": 8, "min": 2, "max": 8, "slots": ["accessory", "ring"]},
    "crit": {"name_vi": "+%d%% chí mạng", "group": "crit", "cost": 6, "min": 2, "max": 8, "slots": ["weapon", "ring"]},
    "hp_percent": {"name_vi": "+%d%% HP", "group": "vitality", "cost": 7, "min": 4, "max": 12, "slots": ["armor"]},
    "armor_percent": {"name_vi": "+%d%% giáp", "group": "armor", "cost": 7, "min": 4, "max": 12, "slots": ["armor"]},
    "cooldown_rate": {"name_vi": "−%d%% thời gian hồi Chiến Kỹ", "group": "cooldown", "cost": 8, "min": 3, "max": 10, "slots": ["accessory", "ring"]},
    "healing_power": {"name_vi": "+%d%% hồi phục", "group": "healing", "cost": 6, "min": 5, "max": 15, "slots": ["accessory"]},
    "shield_break": {"name_vi": "+%d%% phá khiên", "group": "shield", "cost": 7, "min": 5, "max": 15, "slots": ["weapon"]},
    "reaction_power": {"name_vi": "+%d%% phản ứng nguyên tố", "group": "reaction", "cost": 8, "min": 4, "max": 12, "slots": ["ring"]},
    "lifesteal": {"name_vi": "+%d%% hút máu", "group": "lifesteal", "cost": 8, "min": 1, "max": 5, "slots": ["ring"]},
}

static var _definitions: Dictionary = _build_definitions()

static func _build_definitions() -> Dictionary:
    var definitions: Dictionary = AFFIXES.duplicate(true)
    for element: String in ELEMENTS:
        var element_name: String = Elements.display_name(element)
        definitions["damage_" + element] = {"name_vi": "+%d%% sát thương " + element_name, "group": "element", "cost": 8, "min": 4, "max": 12, "slots": ["weapon", "ring"]}
        definitions["resist_" + element] = {"name_vi": "+%d%% kháng " + element_name, "group": "resist_" + element, "cost": 7, "min": 3, "max": 10, "slots": ["armor"]}
    for id: String in definitions:
        definitions[id]["id"] = id
    return definitions

static func rule(rarity: String) -> Dictionary:
    return RARITY_RULES.get(rarity, RARITY_RULES["R"])

static func definition(id: String) -> Dictionary:
    return _definitions.get(id, {})

static func roll(rarity: String, slot: String, seed: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed
    var options: Array[String] = []
    var ring_affix: String = ""
    if slot == "ring":
        if rng.randi_range(0, 1) == 0:
            ring_affix = "damage_" + ELEMENTS[rng.randi_range(0, ELEMENTS.size() - 1)]
            options.assign([ring_affix, "reaction_power", "crit", "lifesteal"])
        else:
            options.assign(["skill_power", "skill_crit", "cooldown_rate", "lifesteal"])
    else:
        for id: String in _definitions:
            if slot in _definitions[id]["slots"]:
                options.append(id)
    var rarity_rule: Dictionary = rule(rarity)
    var wanted: int = rarity_rule["count"]
    var budget: int = rarity_rule["budget"]
    var result: Dictionary = {}
    var groups: Dictionary = {}
    while not options.is_empty() and result.size() < wanted:
        var index: int = 0 if not ring_affix.is_empty() and result.is_empty() else rng.randi_range(0, options.size() - 1)
        var id: String = options[index]
        options.remove_at(index)
        var def: Dictionary = _definitions[id]
        var group: String = str(def["group"])
        if groups.has(group) or int(def["cost"]) > budget:
            continue
        result[id] = rng.randi_range(int(def["min"]), int(def["max"]))
        groups[group] = true
        budget -= int(def["cost"])
    return result

static func format_line(id: String, value: float) -> String:
    var def: Dictionary = definition(id)
    return "" if def.is_empty() else str(def["name_vi"]) % roundi(value)
