class_name Elements
extends RefCounted

const DATA_PATH := "res://data/elements.json"
const MUD_GROUP := &"element_mud"
const SKILL_ZONE_GROUP := &"enemy_skill_zones"
const STATUS_ELEMENTS: Dictionary = {"burn": "fire", "slow": "water", "poison": "wood", "stun": "earth"}
static var _data: Dictionary = {}

static func _ensure_data() -> void:
    if _data.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
        if parsed is Dictionary:
            _data = parsed

static func valid(element: String) -> bool:
    _ensure_data()
    return _data["elements"].has(element)

static func info(element: String) -> Dictionary:
    _ensure_data()
    return _data["elements"].get(element, _data["elements"]["none"])

static func color(element: String) -> Color:
    return Color(str(info(element)["color"]))

static func glyph(element: String) -> String:
    return str(info(element)["glyph"])

static func display_name(element: String) -> String:
    return str(info(element)["name"])

static func relation(attacker: String, defender: String) -> String:
    if attacker == "none" or defender == "none" or not valid(attacker) or not valid(defender):
        return "neutral"
    if attacker == defender:
        return "same"
    if _data["opposites"].get(attacker) == defender:
        return "advantage"
    var cycle: Array = _data["cycle"]
    var a := cycle.find(attacker)
    var b := cycle.find(defender)
    if a >= 0 and b >= 0:
        if (a + 1) % cycle.size() == b:
            return "advantage"
        if (b + 1) % cycle.size() == a:
            return "disadvantage"
    return "neutral"

static func multiplier(attacker_el: String, defender_el: String) -> float:
    _ensure_data()
    return float(_data["relations"][relation(attacker_el, defender_el)])

static func shield_profile(profile: String) -> Dictionary:
    _ensure_data()
    return _data["shield"][profile]

static func _mark_def(element: String) -> Dictionary:
    _ensure_data()
    return _data["marks"][element]

static func _marks(state: Dictionary) -> Dictionary:
    if not state.has("marks"):
        state["marks"] = {}
    return state["marks"]

static func marked(state: Dictionary, element: String) -> bool:
    return _marks(state).has(element)

static func _mark(target: Node3D, element: String, duration: float = -1.0) -> void:
    var def := _mark_def(element)
    var state: Dictionary = target.element_state
    var marks := _marks(state)
    var previous: Dictionary = marks.get(element, {})
    var time: float = float(def["duration"]) if duration < 0.0 else duration
    var mark: Dictionary = {"time": maxf(time, float(previous.get("time", 0.0)))}
    match element:
        "fire":
            mark["tick"] = float(previous.get("tick", def["tick_interval"]))
        "metal":
            var stacks := int(previous.get("stacks", 0)) + 1
            if stacks >= int(def["stacks"]):
                stun(state, float(def["stun"]))
                stacks = 0
            mark["stacks"] = stacks
        "wood":
            if not target.is_in_group("prototype_enemies") or target.rank not in ["elite", "champion", "boss"]:
                state["root"] = float(def["root"])
    marks[element] = mark

static func stun(state: Dictionary, duration: float) -> void:
    if float(state.get("stun_immune", 0.0)) > 0.0:
        return
    duration *= float(state.get("cc_scale", 1.0))
    state["stun"] = maxf(float(state.get("stun", 0.0)), duration)
    if state.has("cc_immune"):
        state["stun_immune"] = duration + float(state["cc_immune"])

static func tick(target: Node3D, delta: float) -> void:
    var state: Dictionary = target.element_state
    if target.is_in_group("prototype_players"):
        _tick_skill_zones(target)
    for effect: String in ["stun", "root", "blind", "shield_break", "stun_immune"]:
        if state.has(effect):
            var left := float(state[effect]) - delta
            if left <= 0.0:
                state.erase(effect)
            else:
                state[effect] = left
    var marks := _marks(state)
    for element: String in marks.keys():
        var mark: Dictionary = marks[element]
        var remaining := float(mark["time"])
        mark["time"] = remaining - delta
        if element in ["fire", "poison"]:
            var burn: Dictionary = _mark_def(element)
            mark["tick"] = float(mark["tick"]) - minf(delta, remaining)
            while float(mark["tick"]) <= 0.00001:
                mark["tick"] = float(mark["tick"]) + float(burn["tick_interval"])
                if target.receive_element_damage(float(burn["dot_damage"])):
                    return
        if float(mark["time"]) <= 0.0:
            marks.erase(element)


static func apply_skill_status(target: Node3D, status: String, duration: float) -> void:
    match status:
        "burn", "slow":
            var element: String = STATUS_ELEMENTS[status]
            _mark(target, element, maxf(duration, 1.6))
        "poison":
            var marks: Dictionary = _marks(target.element_state)
            var previous: Dictionary = marks.get("poison", {})
            marks["poison"] = {"time": maxf(2.8, float(previous.get("time", 0.0))),
                "tick": float(previous.get("tick", _mark_def("poison")["tick_interval"]))}
        "stun":
            stun(target.element_state, duration)

static func active_skill_statuses(state: Dictionary) -> Array[String]:
    var statuses: Array[String] = []
    var marks: Dictionary = _marks(state)
    if marks.has("fire"):
        statuses.append("burn")
    if marks.has("water"):
        statuses.append("slow")
    if marks.has("poison"):
        statuses.append("poison")
    if is_stunned(state):
        statuses.append("stun")
    return statuses

static func skill_zone(parent: Node, at: Vector3, radius: float, status: String, duration: float) -> void:
    var area := Node3D.new()
    area.name = "EnemySkillZone"
    parent.add_child(area)
    area.global_position = at
    area.set_meta("radius", radius)
    area.set_meta("status", status)
    area.add_to_group(SKILL_ZONE_GROUP)
    area.get_tree().create_timer(duration, false, true).timeout.connect(area.queue_free)

static func _tick_skill_zones(target: Node3D) -> void:
    if target.invulnerable_time > 0.0:
        return
    for zone: Node3D in target.get_tree().get_nodes_in_group(SKILL_ZONE_GROUP):
        if zone.is_queued_for_deletion() or absf(target.global_position.y - zone.global_position.y) > 2.0:
            continue
        if _flat_distance(target.global_position, zone.global_position) <= float(zone.get_meta("radius")):
            apply_skill_status(target, str(zone.get_meta("status")), 0.6)

static func is_stunned(state: Dictionary) -> bool:
    return float(state.get("stun", 0.0)) > 0.0

static func attack_misses(state: Dictionary) -> bool:
    return float(state.get("blind", 0.0)) > 0.0 and randf() < float(state["blind_miss"])

static func movement_scale(target: Node3D) -> float:
    var state: Dictionary = target.element_state
    if is_stunned(state) or float(state.get("root", 0.0)) > 0.0:
        return 0.0
    var slow := float(_mark_def("water")["slow"]) if marked(state, "water") else 0.0
    if target.is_inside_tree():
        for area: Node3D in target.get_tree().get_nodes_in_group(MUD_GROUP):
            if _flat_distance(target.global_position, area.global_position) <= float(area.get_meta("radius")):
                slow = maxf(slow, float(area.get_meta("slow")))
    return 1.0 - slow

static func armor_scale(state: Dictionary) -> float:
    return 1.0 - float(_mark_def("dark")["armor_reduction"]) if marked(state, "dark") else 1.0

static func healing_scale(state: Dictionary) -> float:
    return 1.0 - float(_mark_def("dark")["healing_reduction"]) if marked(state, "dark") else 1.0

static func _flat_distance(a: Vector3, b: Vector3) -> float:
    return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))

static func _spread(target: Node3D, reaction: Dictionary, amount: float, needs_wet: bool) -> void:
    if not target.is_inside_tree() or not target.is_in_group("prototype_enemies"):
        return
    var radius := float(reaction["radius"])
    for neighbor: Node3D in target.get_tree().get_nodes_in_group("prototype_enemies"):
        if neighbor == target or neighbor.dead or _flat_distance(target.global_position, neighbor.global_position) > radius:
            continue
        if needs_wet and not marked(neighbor.element_state, "water"):
            continue
        if not neighbor.element_shield.is_empty():
            continue
        neighbor.receive_element_damage(amount * float(reaction["damage"]))
        if not neighbor.dead and not needs_wet:
            _mark(neighbor, "fire")
        SkillVFX.element_impact(neighbor.get_parent(), neighbor.global_position, str(reaction["element"]))

static func _mud(target: Node3D, reaction: Dictionary) -> void:
    if not target.is_inside_tree():
        return
    var parent := target.get_parent()
    var area := Node3D.new()
    area.name = "ElementMud"
    parent.add_child(area)
    area.global_position = target.global_position
    area.set_meta("radius", float(reaction["radius"]))
    area.set_meta("slow", float(reaction["slow"]))
    area.add_to_group(MUD_GROUP)
    var duration := float(reaction["duration"])
    SkillVFX.element_mud(area, area.global_position, float(reaction["radius"]), duration)
    area.get_tree().create_timer(duration, false, true).timeout.connect(area.queue_free)

static func _react(target: Node3D, reaction: Dictionary, damage: float, source: Node3D) -> float:
    var state: Dictionary = target.element_state
    var power: float = 1.0 + _source_affix(source, "reaction_power")
    var damage_power: float = power + _source_affix(source, "reaction_damage")
    if is_instance_valid(source) and source is PrototypePlayer and source.stats != null:
        damage_power *= 1.0 + source.stats.constellation_bonus("reaction_power") * 0.01
    match str(reaction["id"]):
        "chain_lightning":
            _spread(target, reaction, damage * damage_power, true)
        "wildfire":
            _mark(target, "fire")
            _spread(target, reaction, damage * damage_power, false)
        "steam":
            state["blind"] = float(reaction["duration"]) * power
            state["blind_miss"] = float(reaction["miss"])
        "mud":
            var scaled: Dictionary = reaction.duplicate()
            scaled["duration"] = float(reaction["duration"]) * power
            _mud(target, scaled)
        "shatter":
            _marks(state).erase("earth")
            damage *= 1.0 + (float(reaction["damage"]) - 1.0) * damage_power
        "growth":
            var player := source if is_instance_valid(source) and source.is_in_group("prototype_players") else target
            if player.is_in_group("prototype_players"):
                player.heal(float(reaction["heal"]) * power)
        "purify":
            _marks(state).erase("earth")
            damage *= 1.0 + (float(reaction["damage"]) - 1.0) * damage_power
    return damage

static func _source_affix(source: Node3D, id: String) -> float:
    if is_instance_valid(source) and source is PrototypePlayer and source.stats != null:
        return source.stats.affix_bonus(id) * 0.01
    return 0.0

static func apply_hit(target: Node3D, element: String, damage: float, source: Node3D = null) -> Dictionary:
    _ensure_data()
    var state: Dictionary = target.element_state
    var defender: String = target.combat_element()
    var matchup := relation(element, defender)
    var mult := float(_data["relations"][matchup])
    var result := {"damage": damage * mult, "mult": mult, "relation": matchup,
        "reaction": "", "reaction_id": "", "element": element}
    var shield: Dictionary = target.element_shield if target.is_in_group("prototype_enemies") else {}
    if not shield.is_empty():
        var shield_def: Dictionary = _data["shield"]
        var counters := relation(element, str(shield["element"])) == "advantage"
        var shield_damage := damage * float(shield_def["advantage"] if counters else shield_def["other"])
        shield_damage *= 1.0 + _source_affix(source, "shield_break")
        result["damage"] = 0.0
        result["shield_damage"] = minf(shield_damage, float(shield["hp"]))
        result["shield_relation"] = "advantage" if counters else "disadvantage"
        shield["hp"] = float(shield["hp"]) - shield_damage
        if float(shield["hp"]) <= 0.0:
            shield.clear()
            var duration := float(shield_def["break_stun"])
            stun(state, duration)
            state["shield_break"] = duration
            result["shield_broken"] = true
        return result
    if float(state.get("shield_break", 0.0)) > 0.0:
        result["damage"] = float(result["damage"]) * (1.0 + float(_data["shield"]["break_bonus"]))
    var marks := _marks(state)
    if marks.has("light"):
        result["damage"] = float(result["damage"]) * (1.0 + float(_mark_def("light")["received_damage"]))
    if valid(element) and element != "none":
        for previous: String in marks.keys():
            var key := previous + "+" + element
            key = str(_data["reaction_aliases"].get(key, key))
            var reaction: Dictionary = _data["reactions"].get(key, {})
            if reaction.is_empty():
                continue
            marks.erase(previous)
            result["damage"] = _react(target, reaction, float(result["damage"]), source)
            result["reaction"] = str(reaction["name"])
            result["reaction_id"] = str(reaction["id"])
            result["reaction_element"] = str(reaction["element"])
            break
    if marks.has("earth"):
        var earth := _mark_def("earth")
        if damage >= float(earth["heavy_hit"]):
            marks.erase("earth")
            stun(state, float(earth["break_stun"]))
        else:
            result["damage"] = float(result["damage"]) * (1.0 - float(earth["armor"]) * armor_scale(state))
    if valid(element) and element != "none" and str(result["reaction_id"]).is_empty():
        _mark(target, element)
    return result
