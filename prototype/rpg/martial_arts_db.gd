class_name MartialArtsDB
## Data-driven weapon schools. JSON keeps the large tree editable without touching combat code.

const ROOT: String = "res://data/skills/martial_arts/"
static var _cache: Dictionary = {}

static func _load_class(character_id: String) -> Dictionary:
    if _cache.has(character_id):
        return _cache[character_id]
    var path: String = ROOT + character_id + ".json"
    if not FileAccess.file_exists(path):
        return {}
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    var data: Dictionary = parsed if parsed is Dictionary else {}
    # Icon v2 (assets/icons/skills_v2/<lớp>_<id>.png) thay ảnh chụp VFX cũ khi có.
    for school_value: Variant in data.get("martial_arts", []):
        for node_value: Variant in (school_value as Dictionary).get("nodes", []):
            var node: Dictionary = node_value
            var v2: String = SkillDB.icon_v2(character_id, str(node.get("id", "")))
            if not v2.is_empty():
                node["icon"] = v2
    _cache[character_id] = data
    return data

static func classes() -> Array[String]:
    return ["rogue", "knight", "mage", "ranger", "barbarian"]

static func schools(character_id: String) -> Array:
    return _load_class(character_id).get("martial_arts", [])

static func school(character_id: String, school_id: String) -> Dictionary:
    for value: Variant in schools(character_id):
        var entry: Dictionary = value if value is Dictionary else {}
        if str(entry.get("id", "")) == school_id:
            return entry
    return {}

static func nodes(character_id: String, school_id: String) -> Array:
    return school(character_id, school_id).get("nodes", [])

static func all_node_ids(character_id: String) -> Array[String]:
    var result: Array[String] = []
    for value: Variant in schools(character_id):
        var entry: Dictionary = value if value is Dictionary else {}
        for node_value: Variant in entry.get("nodes", []):
            var node: Dictionary = node_value if node_value is Dictionary else {}
            result.append(str(node.get("id", "")))
    return result

static func active_nodes(character_id: String, school_id: String) -> Array:
    var result: Array = []
    for value: Variant in nodes(character_id, school_id):
        var node: Dictionary = value if value is Dictionary else {}
        if str(node.get("kind", "")) in ["active", "ultimate", "variant"]:
            result.append(node)
    return result

static func node(character_id: String, school_id: String, node_id: String) -> Dictionary:
    for value: Variant in nodes(character_id, school_id):
        var entry: Dictionary = value if value is Dictionary else {}
        if str(entry.get("id", "")) == node_id:
            return entry
    return {}

## Icon chung cho một kỹ năng: nút HUD, tab Kỹ năng và tab Chiến kĩ đều lấy từ đây.
static func icon_for(character_id: String, node_id: String) -> String:
    for school_value: Variant in schools(character_id):
        var school_data: Dictionary = school_value if school_value is Dictionary else {}
        var entry: Dictionary = node(character_id, str(school_data.get("id", "")), node_id)
        var path: String = str(entry.get("icon", ""))
        if not path.is_empty() and ResourceLoader.exists(path):
            return path
    var fallback: String = str(SkillDB.get_for(node_id, character_id).get("icon", ""))
    return fallback if ResourceLoader.exists(fallback) else ""


static func cast_profile(character_id: String, school_id: String, node_id: String, level: int = 1) -> Dictionary:
    var entry: Dictionary = node(character_id, school_id, node_id)
    if entry.is_empty() or str(entry.get("kind", "")) not in ["active", "ultimate", "variant"]:
        return {}
    var levels: Dictionary = entry.get("stats_by_level", {})
    var selected: Dictionary = levels.get(str(clampi(level, 1, 10)), levels.get("1", {}))
    var school_data: Dictionary = school(character_id, school_id)
    var element: String = str(school_data.get("element", "none"))
    var reach: float = float(entry.get("range", 5.0))
    if str(entry.get("vfx_recipe", "")).begins_with("legacy:"):
        # Nút "gốc" chỉ là cửa sổ tới kỹ năng lớp cùng mã: dùng đúng số liệu của kỹ năng đó.
        var skill: Dictionary = SkillDB.get_for(node_id, character_id)
        if not skill.is_empty():
            var lv: int = maxi(1, level)
            selected = {
                "mana": SkillDB.mana_cost_for(node_id, character_id),
                "cooldown": SkillDB.cooldown_for(node_id, lv, character_id),
                "power": float(skill.get("mult", 1.0)) + float(skill.get("mult_per_level", 0.0)) * (lv - 1),
            }
            element = SkillDB.element_for(node_id, character_id)
            reach = float(skill.get("range", reach))
    # params (suy ra từ mô tả: tầm, thời gian, số nhát, trạng thái, hồi máu…) đi kèm số liệu theo cấp.
    var params: Dictionary = entry.get("params", {})
    var values: Dictionary = selected.duplicate()
    values.merge(params)
    var mechanic: String = str(params.get("run", entry.get("mechanic", "combo")))
    if mechanic in ["variant", "ultimate", "<null>", ""]:
        mechanic = "reaction" if str(entry.get("kind", "")) == "ultimate" else "combo"
    return {"id": node_id, "school": school_id, "kind": entry.get("kind", "active"), "mechanic": mechanic, "stats": values, "vfx_recipe": entry.get("vfx_recipe", ""), "anim": entry.get("anim", "attack"), "element": element, "range": reach, "name_vi": entry.get("name_vi", ""), "icon": entry.get("icon", "")}

static func validate(character_id: String) -> Array[String]:
    var errors: Array[String] = []
    var recipes: Dictionary = {}
    for school_value: Variant in schools(character_id):
        var school_data: Dictionary = school_value if school_value is Dictionary else {}
        var nodes_data: Array = school_data.get("nodes", [])
        if nodes_data.size() < 12 or nodes_data.size() > 14:
            errors.append("%s node count %d" % [str(school_data.get("id", "")), nodes_data.size()])
        for node_value: Variant in nodes_data:
            var node: Dictionary = node_value if node_value is Dictionary else {}
            var node_id: String = str(node.get("id", ""))
            if node_id.is_empty() or str(node.get("description", "")).is_empty():
                errors.append("missing id/description")
            var recipe: String = str(node.get("vfx_recipe", ""))
            if recipe.is_empty() or recipes.has(recipe):
                errors.append("duplicate VFX recipe %s" % recipe)
            recipes[recipe] = true
    return errors

