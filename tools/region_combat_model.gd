extends RefCounted
## Reference builds and encounter estimates shared by the sim and real-scene probe.

const ATTRIBUTES: Dictionary = {
    "rogue": ["str", "vit", "str", "agi", "agi"],
    "knight": ["str", "vit", "str", "vit", "str"],
    "mage": ["int", "str", "vit", "str", "int"],
    "ranger": ["str", "agi", "str", "vit", "agi"],
    "barbarian": ["str", "vit", "str", "str", "vit"],
}
const STAR_PATHS: Dictionary = {
    "rogue": ["fox", "lion"], "knight": ["turtle", "lion"], "mage": ["owl", "lion"],
    "ranger": ["eagle", "lion"], "barbarian": ["lion", "bear"],
}

const CHECKPOINTS: Dictionary = {
    "r1_forest": {"previous": "", "enemies": {1: "bone_guard", 3: "bandit_axe"}},
    "r2_coast": {"previous": "r1_forest", "enemies": {12: "coast_raider_axe", 19: "coast_drowned"}},
    "r4_peak": {"previous": "r3_swamp", "enemies": {49: "peak_warden"}},
    "r7_highland": {"previous": "r6_temple", "enemies": {92: "highland_golem"}},
}
const PROBE_CLASSES: Array[String] = ["knight", "mage"]
const REFERENCE_PATH: String = "res://tools/real_combat_reference.json"
const MAX_DRIFT: float = 0.30
const MIN_DRIFT_SECONDS: float = 1.2

var profiles: Dictionary = {}
var average_affixes: Dictionary = {}
var elements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Elements.DATA_PATH))

static func spawn_rank(zone: Dictionary, id: String) -> String:
    var override: String = zone.get("rank", "")
    return str(EnemyDB.get_def(id).get("rank", "normal")) if override.is_empty() else override

static func probe_key(region: String, level: int, character: String) -> String:
    return "%s:%d:%s" % [region, level, character]

static func within_drift(real: float, estimate: float) -> bool:
    # Short fights are dominated by swing timing, so allow about one swing and turn of slack.
    return is_finite(real) and is_finite(estimate) and real > 0.0 \
            and (absf(estimate / real - 1.0) <= MAX_DRIFT or absf(estimate - real) <= MIN_DRIFT_SECONDS)


func build_player(character: String, level: int, previous_region: String) -> CharacterStats:
    var player: CharacterStats = CharacterStats.new()
    player.configure_character(character)
    player.level = level
    for cap: int in ProgressionSystem.REALM_CAPS:
        if cap > level or cap == ProgressionSystem.MAX_LEVEL:
            break
        player.realm_index = ProgressionSystem.next_realm_index(player.realm_index)
    for tier: int in range(1, CharacterStats.MAX_AWAKENING_TIER + 1):
        player.awaken(tier)
    var allocation: Array = ATTRIBUTES[character]
    player.attribute_points = (level - 1) * CharacterStats.POINTS_PER_LEVEL
    for point: int in player.attribute_points:
        player.add_attribute(allocation[point % allocation.size()])
    player.star_points = floori((level - 1 + 3 * player.realm_index) * 0.65)
    for constellation: String in STAR_PATHS[character]:
        while player.unlock_star(constellation, player.constellation_count(constellation)):
            pass

    player.skill_points = (level - 1) * CharacterStats.SKILL_POINTS_PER_LEVEL
    var second: String = player.equipped_skill_two()
    var best_rate: float = 0.0
    for option: String in player.skill_two_options():
        if option not in player.character_def()["skills"] or option == player.equipped_skill_one():
            continue
        var definition: Dictionary = player.skill_definition(option)
        if level < int(definition.get("unlock_level", 1)):
            continue
        var rate: float = float(definition.get("mult", 0.0)) / SkillDB.cooldown_for(option, 1, character)
        if rate > best_rate:
            second = option
            best_rate = rate
    if second != player.equipped_skill_two() and (player.skill_level(second) > 0 or player.upgrade_skill(second)):
        player.equip_skill_two(second)
    var skills: Array[String] = rotation(player)
    if character == "rogue":
        skills.append("eagle_eye")
    for skill_level: int in SkillDB.MAX_LEVEL:
        for id: String in skills:
            if player.skill_level(id) <= skill_level:
                player.upgrade_skill(id)

    var starter: ItemData = ItemDB.get_item(str(player.character_def()["starter_item"]))
    player.equip_new(starter)
    player.equip_new(ItemDB.get_item("cloak_moss"))
    if not previous_region.is_empty():
        _equip_region(player, previous_region, starter.weapon_class)
    return player

func rotation(player: CharacterStats) -> Array[String]:
    var ultimate: Array[String] = player.ultimate_skill_ids()
    return [player.equipped_skill_one(), player.equipped_skill_two(), ultimate[0]]

func _equip_region(player: CharacterStats, region: String, weapon_class: String) -> void:
    var profile: Dictionary = WeaponLoot.region_profile(region)
    for id: String in SetDB.definition(str(profile["set_id"]))["items"]:
        _equip_average(player, ItemDB.get_item(id))
    var key: String = region + ":" + weapon_class
    if not profiles.has(key):
        var tiers: Array = profile["tiers"]
        var target: int = int(tiers[(tiers.size() - 1) >> 1])
        profiles[key] = _forge_weapon(profile, weapon_class, target)
    var weapon: ItemData = profiles[key]
    if weapon != null:
        _equip_average(player, weapon)

func _forge_weapon(profile: Dictionary, weapon_class: String, target: int) -> ItemData:
    var nearest: int = 9
    var candidates: Array[ItemData] = []
    for recipe: Dictionary in WeaponForge.recipes():
        var tier: int = WeaponForge.tier_for_recipe(recipe)
        if tier not in profile["tiers"] or recipe["class"] != weapon_class or recipe.get("tool", false):
            continue
        var distance: int = absi(tier - target)
        if distance < nearest:
            nearest = distance
            candidates.clear()
        if distance == nearest:
            candidates.append(ItemDB.get_item(str(recipe["id"])))
    if candidates.is_empty():
        return _legacy_weapon(profile, weapon_class)
    var attack: float = 0.0
    for item: ItemData in candidates:
        for material: String in profile["materials"]:
            attack += CharacterStats.entry_stat({"item": item, "material": material}, "atk")
    var average: ItemData = candidates[0].duplicate() as ItemData
    average.stats = average.stats.duplicate()
    average.stats["atk"] = attack / float(candidates.size() * profile["materials"].size())
    average.material = "iron"
    return average

func _legacy_weapon(profile: Dictionary, weapon_class: String) -> ItemData:
    var representative: ItemData
    var attack: float = 0.0
    var total_weight: float = 0.0
    for recipe: Dictionary in WeaponForge.recipes():
        if WeaponForge.tier_for_recipe(recipe) != 0 or recipe["class"] != weapon_class or recipe.get("tool", false) or recipe.get("signature", false):
            continue
        for rarity: String in profile["weights"]:
            var item: ItemData = ItemDB.get_item("%s_%s" % [recipe["id"], rarity.to_lower()])
            var weight: float = float(profile["weights"][rarity])
            if representative == null or weight > float(profile["weights"].get(representative.rarity, 0.0)):
                representative = item
            for material: String in profile["materials"]:
                attack += weight * CharacterStats.entry_stat({"item": item, "material": material}, "atk")
                total_weight += weight
    if representative == null:
        return null
    var average: ItemData = representative.duplicate() as ItemData
    average.stats = average.stats.duplicate()
    average.stats["atk"] = attack / total_weight
    average.material = "iron"
    return average

func _equip_average(player: CharacterStats, item: ItemData) -> void:
    var slot: String = player.target_slot(item)
    player.equip_new(item)
    var key: String = item.rarity + ":" + item.slot
    if not average_affixes.has(key):
        var affixes: Dictionary = {}
        for seed: int in 64:
            var roll: Dictionary = AffixDB.roll(item.rarity, item.slot, seed)
            for id: String in roll:
                affixes[id] = float(affixes.get(id, 0.0)) + float(roll[id]) / 64.0
        average_affixes[key] = affixes
    player.equipped[slot]["affixes"] = average_affixes[key]

func sample(player: CharacterStats, rank: String, pack: Array) -> Dictionary:
    var stats: Dictionary = player.derived()
    var result: Dictionary = {"ttk": 0.0, "ttd": 0.0, "dodge": 0.0}
    for encounter: Dictionary in pack:
        var id: String = encounter.id
        var level: int = maxi(4, player.level + 1) if encounter.get("lighthouse", false) else int(encounter.level)
        var enemy: Dictionary = EnemyDB.scaled_stats(id, level, rank)
        var definition: Dictionary = EnemyDB.get_def(id)
        var phases: Array[float] = [1.0]
        if rank == "boss":
            if id == "highland_ancient_dragon":
                phases = [0.4, 0.35, 0.25]
            elif definition.has("phase_two_skills"):
                phases = [0.5, 0.5]
            else:
                phases = [0.35, 0.35, 0.3]
        var phase_health: Array[float] = []
        var defenders: Array[String] = []
        var standing: float = 0.0
        var dodging: float = 0.0
        for phase_index: int in phases.size():
            var phase: int = phase_index + 1
            var share: float = phases[phase_index]
            var element: String = EnemySkills.element_for(rank, phase, id)
            if id in ["isles_kraken", "highland_ancient_dragon"]:
                element = EnemyDB.element_for(id)
            var phase_hp: float = float(enemy.hp) * share
            if phase == 2 and phases.size() == 3 and id != "highland_ancient_dragon":
                phase_hp += float(Elements.shield_profile("boss").get("hp", 0.0))
            phase_health.append(phase_hp)
            defenders.append(element)
            var damage: float = float(enemy.attack) * (pow(1.22, phase_index) if id != "highland_ancient_dragon" else 1.0)
            var incoming: Vector2 = _enemy_dps(player, stats, id, rank, phase, element, damage)
            standing += share * incoming.x
            dodging += share * incoming.y
        result.ttk += _player_ttk(player, stats, definition, id, phase_health, defenders)
        result.ttd += float(stats.hp) / standing if standing > 0.0 else INF
        result.dodge += float(stats.hp) / dodging if dodging > 0.0 else INF
    for key: String in result:
        result[key] /= float(pack.size())
    return result

func _player_ttk(player: CharacterStats, stats: Dictionary, enemy: Dictionary, id: String,
        phase_health: Array[float], defenders: Array[String]) -> float:
    var profile: Dictionary = WeaponTypes.profile(player.active_weapon_class())
    var basic_interval: float = ceilf(60.0 * 0.45 / float(profile.attack_speed)) / 60.0
    var ranged: bool = player.active_weapon_class() in ["bow", "crossbow", "staff", "wand_orb"]
    var attack_power: float = float(stats.atk) * float(stats.damage_scale)
    var basic_crit: float = 1.0 + float(stats.crit) * 0.01 * (float(stats.crit_dmg) - 1.0)
    var skill_crit: float = 1.0 + float(stats.skill_crit) * 0.01 * (float(stats.crit_dmg) - 1.0)
    var skills: Array[Dictionary] = []
    for skill_id: String in rotation(player):
        var level: int = player.skill_level(skill_id)
        if level <= 0:
            continue
        var skill: Dictionary = player.skill_definition(skill_id)
        var mult: float = float(skill.get("mult", 0.0)) + float(skill.get("mult_per_level", 0.0)) * (level - 1)
        if mult <= 0.0:
            continue
        skills.append({
            "element": SkillDB.element_for(skill_id, player.character_id),
            "damage": attack_power * mult * skill_crit * float(stats.skill_power),
            "mana": player.skill_mana_cost(SkillDB.mana_cost_for(skill_id, player.character_id)),
            "cooldown": player.skill_cooldown(SkillDB.cooldown_for(skill_id, level, player.character_id)),
            "ready": 0.0,
        })
    var time: float = 0.0
    var mana: float = stats.mana
    var phase: int = 0
    var hp: float = phase_health.front()
    var combo: int = 0
    var combo_expires: float = 0.0
    var basic_element: String = player.attack_element()
    var marks: Dictionary = {}
    var reaction_power: float = 1.0 + (player.affix_bonus("reaction_power") + player.affix_bonus("reaction_damage")) * 0.01
    reaction_power *= 1.0 + player.constellation_bonus("reaction_power") * 0.01
    while time < 600.0:
        var interval: float = basic_interval
        var delay: float = 0.22 if ranged else 0.18
        var power: float = 0.0
        var element: String = basic_element
        for skill: Dictionary in skills:
            if time + 0.0001 >= float(skill.ready) and mana >= float(skill.mana):
                power = skill.damage
                element = skill.element
                mana -= float(skill.mana)
                skill.ready = time + float(skill.cooldown)
                interval = 0.5
                delay = 0.25
                break
        if power <= 0.0:
            combo = (combo + 1) % int(profile.combo) if time < combo_expires - 0.0001 else 0
            combo_expires = time + basic_interval + 0.55
            power = attack_power * float(profile.damage) * PrototypePlayer.COMBO_MULT[combo] * basic_crit
        hp -= power * _outgoing_multiplier(player, enemy, id, element, defenders[phase]) * _element_marks(marks, element, time, reaction_power)
        if hp <= 0.0:
            phase += 1
            if phase == phase_health.size():
                return time + delay + 0.05
            hp = phase_health[phase]
        mana = minf(float(stats.mana), mana + float(stats.mana_regen) * interval)
        time += interval
    return INF

func _element_marks(marks: Dictionary, element: String, time: float, reaction_power: float) -> float:
    for previous: String in marks.keys():
        if time >= float(marks[previous]):
            marks.erase(previous)
    var light: Dictionary = elements.marks.light
    var multiplier: float = 1.0 + float(light.received_damage) if marks.has("light") else 1.0
    for previous: String in marks.keys():
        var pair: String = previous + "+" + element
        var reaction: Dictionary = elements.reactions.get(elements.reaction_aliases.get(pair, pair), {})
        if reaction.is_empty():
            continue
        marks.erase(previous)
        if reaction.id in ["shatter", "purify"]:
            multiplier *= 1.0 + (float(reaction.damage) - 1.0) * reaction_power
        return multiplier
    if elements.marks.has(element) and element != "none":
        marks[element] = time + float(elements.marks[element].duration)
    return multiplier

func _outgoing_multiplier(player: CharacterStats, enemy: Dictionary, id: String, element: String, defender: String) -> float:
    var ai: Dictionary = enemy.get("ai", {})
    var value: float = (1.0 + player.elemental_bonus(element)) * Elements.multiplier(element, defender)
    if element == "fire":
        value *= float(ai.get("fire_damage_scale", 1.0))
    if id == "temple_eclipse_knight":
        # The stance alternates equally between light and dark.
        value = (1.0 + player.elemental_bonus(element)) * (
            Elements.multiplier(element, "light") * (1.0 if element == "dark" else 0.5)
            + Elements.multiplier(element, "dark") * (1.0 if element == "light" else 0.5)
        ) * 0.5
    if enemy.get("role") == "tank":
        # Short stuns and attacks during turns can bypass a frontal block.
        var stuns: bool = player.active_weapon_class() in ["one_hand_shield", "two_hand", "fist"]
        var bypass: float = 0.12 if stuns else 0.05
        for skill_id: String in (rotation(player) if id != "peak_warden" else []):
            if str(SkillDB.get_for(skill_id, player.character_id).get("status", "")) == "stun":
                # A stunned tank drops its frontal guard (prototype_enemy.take_damage).
                bypass = 0.7
                break
        if id == "peak_warden":
            # The real camp trial leaves more openings between thrusts.
            bypass += 0.12
        value *= lerpf(float(ai.get("front_damage_scale", 0.4)), 1.0, bypass)
        if id == "bone_guard":
            value *= 0.9 # Guard during the counter windup.
    return value * float(ai.get("reaction_armor_scale", 1.0))

func _enemy_dps(player: CharacterStats, stats: Dictionary, id: String, rank: String, phase: int, fallback: String, attack: float) -> Vector2:
    var skills: Array = EnemySkills.for_enemy(rank, phase, id)
    var weapon_kinds: Array = EnemyDB.get_def(id).get("weapon_kind", [])
    var damage: Vector2 = Vector2.ZERO
    var time: float = 1.6
    var ready_at: Dictionary = {}
    var speed: float = 1.25 if id == "highland_ancient_dragon" and phase == 3 else 1.0
    const WINDOW: float = 120.0
    while time < WINDOW:
        var next_ready: float = WINDOW
        for skill: Dictionary in skills:
            var required: Variant = skill.get("requires_weapon", "")
            if required is Array:
                var usable: bool = false
                for kind: Variant in required:
                    usable = usable or kind in weapon_kinds
                if not usable:
                    continue
            elif str(required) != "" and required not in weapon_kinds:
                continue
            if skill.get("behavior", "") in ["heal", "summon", "guards"] or bool(skill.get("rear_half", false)) or bool(skill.get("flank_only", false)):
                continue
            var key: String = skill["id"]
            var available: float = float(ready_at.get(key, 0.0))
            if time + 0.0001 < available:
                next_ready = minf(next_ready, available)
                continue
            var strikes: int = int(skill.get("strikes", 1))
            var element: String = EnemySkills.skill_element(skill, fallback)
            var resist: float = player.elemental_bonus(element, true)
            var hit: float = attack * float(skill.get("damage_mult", 0.0)) * Elements.multiplier(element, player.character_def()["element"])
            hit *= 1.0 - minf(resist, 0.8)
            hit = player.incoming_damage(hit, 1.0, false) * (1.0 - float(stats.dodge) * 0.01)
            damage += Vector2(hit, hit * (0.30 if not str(skill.get("telegraph", "")).is_empty() else 1.0)) * strikes
            ready_at[key] = time + float(skill["cooldown"]) / speed
            time += float(skill["windup"]) + 2.0 / 60.0 + (strikes - 1) * float(skill.get("strike_interval", 0.0))
            time += maxf(0.9, float(skill.get("guard_duration", 0.55))) / speed
            next_ready = time
            break
        time = next_ready
    return damage / WINDOW

