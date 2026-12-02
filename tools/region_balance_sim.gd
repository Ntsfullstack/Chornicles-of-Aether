extends SceneTree
## Deterministic single-target estimates. Time starts in attack range.
const RANKS: Array[String] = ["normal", "elite", "boss"]
const LIMITS: Dictionary = {
    "normal": [3.0, 7.0, 20.0, INF],
    "elite": [15.0, 35.0, 12.0, 30.0],
    "boss": [60.0, 150.0, 10.0, 25.0],
}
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
const CAMP_TRAVEL_SECONDS: float = 20.0

var failed: bool = false
var profiles: Dictionary = {}
var average_affixes: Dictionary = {}
var reference_players: Dictionary = {}

func _initialize() -> void:
    var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/regions.json"))
    var quests: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/quests.json"))
    var regions: Array[Dictionary] = []
    var lighthouse: Dictionary = {}
    for region: Dictionary in world["regions"]:
        if str(region["id"]).begins_with("r") and region["id"] != "r0_village":
            regions.append(region)
        if region["id"] == "dungeon_lighthouse":
            lighthouse = region

    var previous_region: String = ""
    var previous_exit: float = 0.0
    var story: CharacterStats = CharacterStats.new()
    for index: int in regions.size():
        var region: Dictionary = regions[index]
        var id: String = region["id"]
        var levels: Array = region.get("level_range", [1, 14] if index == 0 else [14, 28])
        var checkpoints: Array[int] = [int(levels[0]), floori((float(levels[0]) + float(levels[1])) / 2.0), int(levels[1])]
        var encounters: Dictionary = _encounters(region, lighthouse)
        print("[story] chapter=%d level=%d entry=%d gap=%d %s" % [
            index + 1, story.level, checkpoints[0], checkpoints[0] - story.level,
            "UNDERLEVEL" if checkpoints[0] - story.level > 4 else "",
        ])
        var entry: float = 0.0
        var exit: float = 0.0
        for rank: String in RANKS:
            var samples: Array[Dictionary] = []
            for level: int in checkpoints:
                var pack: Array = _encounters_at(encounters[rank], level)
                var checkpoint_samples: Array[Dictionary] = []
                for character: String in CharacterDB.ORDER:
                    var key: String = "%s:%d:%s" % [character, level, previous_region]
                    if not reference_players.has(key):
                        reference_players[key] = _player(character, level, previous_region)
                    var player: CharacterStats = reference_players[key]
                    var row: Dictionary = _sample(player, rank, pack)
                    row.merge({"class": character, "level": level})
                    samples.append(row)
                    checkpoint_samples.append(row)
                    print("[balance] %s %s %s %d %.2f %.2f%s" % [
                        id, rank, character, level, row.ttk, row.ttd,
                        " %.2f" % row.dodge if rank == "boss" else "",
                    ])
                _report_classes(id, rank, checkpoint_samples)
            if rank == "normal":
                entry = _median(samples.slice(0, CharacterDB.ORDER.size()), "ttk")
                exit = _median(samples.slice(-CharacterDB.ORDER.size()), "ttk")
                print("[camp] %s entry=%.3f exit=%.3f" % [id, entry, exit])
            _report(id, rank, samples)
        if index > 0:
            var ratio: float = entry / previous_exit
            var spike: bool = ratio > 1.6 or ratio < 0.8
            print("[transition] %s -> %s %.3f %s" % [
                previous_region, id, ratio, "FAIL" if spike else ("outside preferred band" if ratio < 1.0 or ratio > 1.3 else ""),
            ])
            failed = failed or spike
        _chapter_exp(story, index + 1, encounters, previous_region, quests["quests"])
        print("[story_end] chapter=%d exp=%d" % [index + 1, story.total_exp_earned])
        previous_region = id
        previous_exit = exit
    quit(1 if failed else 0)

func _encounters(region: Dictionary, lighthouse: Dictionary) -> Dictionary:
    var result: Dictionary = {"normal": [], "elite": [], "boss": []}
    for zone: Dictionary in region["pois"]:
        if zone["type"] != "spawn_zone":
            continue
        var table: Array = zone.get("enemy_table", [])
        for slot: int in int(zone.get("max_alive", table.size())):
            var id: String = table[slot % table.size()]
            var rank: String = zone.get("rank", "")
            if rank.is_empty():
                rank = EnemyDB.get_def(id).get("rank", "normal")
            result[rank].append({"id": id, "level": int(zone["level"])})
    if region["id"] == "r3_swamp":
        # Awakening spawn configured by PrototypeMain._build_enemies.
        result.elite.append({"id": "orc_chief", "level": 40})
    if result.boss.is_empty():
        # The lighthouse guardian is the shared story encounter at the forest/coast boundary.
        for poi: Dictionary in lighthouse["pois"]:
            if poi["id"] == "aether_guardian":
                result.boss.append({"id": "stone_sentinel", "level": 4, "lighthouse": true})
    return result

func _encounters_at(encounters: Array, level: int) -> Array:
    var nearest: int = 101
    var pack: Array = []
    for enemy: Dictionary in encounters:
        var distance: int = absi(int(enemy.level) - level)
        if distance < nearest:
            pack.clear()
            nearest = distance
        if distance == nearest:
            pack.append(enemy)
    return pack

func _player(character: String, level: int, previous_region: String) -> CharacterStats:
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
        if option not in player.character_def()["skills"]:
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
    var skills: Array[String] = _rotation(player)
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

func _rotation(player: CharacterStats) -> Array[String]:
    var skills: Array[String] = player.active_skill_ids()
    var ultimate: Array[String] = player.ultimate_skill_ids()
    return [skills[0], player.equipped_skill_two(), ultimate[0]]

func _equip_region(player: CharacterStats, region: String, weapon_class: String) -> void:
    var profile: Dictionary = WeaponLoot.region_profile(region)
    for id: String in SetDB.definition(str(profile["set_id"]))["items"]:
        _equip_average(player, ItemDB.get_item(id))
    var key: String = region + ":" + weapon_class
    if not profiles.has(key):
        var tiers: Array = profile["tiers"]
        var target: int = int(tiers[(tiers.size() - 1) >> 1])
        profiles[key] = _forge_weapon(profile, weapon_class, target)
    var equipment: Dictionary = profiles[key]
    var weapon: ItemData = equipment["item"]
    if weapon != null:
        _equip_average(player, weapon)
        player.equipped["weapon"]["balance_elements"] = equipment["elements"]

func _forge_weapon(profile: Dictionary, weapon_class: String, target: int) -> Dictionary:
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
        return {"item": _legacy_weapon(profile, weapon_class), "elements": profile["elements"]}
    var attack: float = 0.0
    var elements: Array = []
    for item: ItemData in candidates:
        for material: String in profile["materials"]:
            attack += CharacterStats.entry_stat({"item": item, "material": material}, "atk")
        if WeaponForge.tier_for_recipe(WeaponForge.recipe(item.recipe_id)) >= 7:
            elements.append(item.weapon_element)
    var average: ItemData = candidates[0].duplicate() as ItemData
    average.stats = average.stats.duplicate()
    average.stats["atk"] = attack / float(candidates.size() * profile["materials"].size())
    average.material = "iron"
    return {"item": average, "elements": profile["elements"] if elements.is_empty() else elements}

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

func _sample(player: CharacterStats, rank: String, pack: Array) -> Dictionary:
    var stats: Dictionary = player.derived()
    var result: Dictionary = {"ttk": 0.0, "ttd": 0.0, "dodge": 0.0}
    for encounter: Dictionary in pack:
        var id: String = encounter.id
        var level: int = maxi(4, player.level + 1) if encounter.get("lighthouse", false) else int(encounter.level)
        var enemy: Dictionary = EnemyDB.scaled_stats(id, level, rank)
        if encounter.get("lighthouse", false):
            enemy.merge({"hp": 1200.0, "attack": 28.0}, true)
        var definition: Dictionary = EnemyDB.get_def(id)
        var phases: Array[float] = [1.0]
        if rank == "boss":
            if id == "highland_ancient_dragon":
                phases = [0.4, 0.35, 0.25]
            elif definition.has("phase_two_skills"):
                phases = [0.5, 0.5]
            else:
                phases = [0.35, 0.35, 0.3]
        var ttk: float = 0.0
        var standing: float = 0.0
        var dodging: float = 0.0
        for phase_index: int in phases.size():
            var phase: int = phase_index + 1
            var share: float = phases[phase_index]
            var element: String = EnemySkills.element_for(rank, phase, id)
            if id in ["isles_kraken", "highland_ancient_dragon"]:
                element = EnemyDB.element_for(id)
            var dps: float = _player_dps(player, stats, definition, id, element)
            var phase_hp: float = float(enemy.hp) * share
            if phase == 2 and phases.size() == 3 and id != "highland_ancient_dragon":
                phase_hp += float(Elements.shield_profile("boss").get("hp", 0.0))
            ttk += phase_hp / dps
            var damage: float = float(enemy.attack) * (pow(1.22, phase_index) if id != "highland_ancient_dragon" else 1.0)
            var incoming: Vector2 = _enemy_dps(player, stats, id, rank, phase, element, damage)
            standing += share * incoming.x
            dodging += share * incoming.y
        result.ttk += ttk
        result.ttd += float(stats.hp) / standing if standing > 0.0 else INF
        result.dodge += float(stats.hp) / dodging if dodging > 0.0 else INF
    for key: String in result:
        result[key] /= float(pack.size())
    return result

func _player_dps(player: CharacterStats, stats: Dictionary, enemy: Dictionary, id: String, defender: String) -> float:
    var profile: Dictionary = WeaponTypes.profile(player.active_weapon_class())
    var combo: int = int(profile["combo"])
    var combo_mult: float = 0.0
    for step: int in combo:
        combo_mult += PrototypePlayer.COMBO_MULT[step] / combo
    var basic_interval: float = 0.45 / float(profile["attack_speed"])
    var basic_crit: float = 1.0 + float(stats.crit) * 0.01 * (float(stats.crit_dmg) - 1.0)
    var skill_crit: float = 1.0 + float(stats.skill_crit) * 0.01 * (float(stats.crit_dmg) - 1.0)
    # Bows can tap fire. Use taps for sustained DPS.
    var basic_dps: float = combo_mult * float(profile["damage"]) * basic_crit / basic_interval
    var elements: Array = player.equipped["weapon"].get("balance_elements", [player.attack_element()])
    var basic_element: float = 0.0
    for element: String in elements:
        basic_element += _outgoing_multiplier(player, enemy, id, element, defender) / elements.size()
    basic_dps *= basic_element
    var skill_dps: float = 0.0
    var mana_per_second: float = 0.0
    var occupied: float = 0.0
    for skill_id: String in _rotation(player):
        var level: int = player.skill_level(skill_id)
        if level <= 0:
            continue
        var skill: Dictionary = player.skill_definition(skill_id)
        var mult: float = float(skill.get("mult", 0.0)) + float(skill.get("mult_per_level", 0.0)) * (level - 1)
        if mult <= 0.0:
            continue
        var rate: float = 1.0 / player.skill_cooldown(SkillDB.cooldown_for(skill_id, level, player.character_id))
        var element: String = SkillDB.element_for(skill_id, player.character_id)
        skill_dps += rate * mult * skill_crit * float(stats.skill_power) * _outgoing_multiplier(player, enemy, id, element, defender)
        mana_per_second += rate * player.skill_mana_cost(SkillDB.mana_cost_for(skill_id, player.character_id))
        occupied += rate * 0.5
    var cast_fraction: float = minf(
        1.0 / maxf(1.0, occupied), float(stats.mana_regen) / maxf(mana_per_second, 0.001)
    )
    return float(stats.atk) * float(stats.damage_scale) * (basic_dps * (1.0 - occupied * cast_fraction) + skill_dps * cast_fraction)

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
        # Half of the attacks are from the front against enemies with a frontal block.
        value *= lerpf(1.0, float(ai.get("front_damage_scale", 0.4)), 0.5)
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
            if skill.get("requires_weapon", "") != "" and skill["requires_weapon"] not in weapon_kinds:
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
            hit *= (1.0 - minf(resist, 0.8)) * (1.0 - float(stats.damage_reduction)) * float(stats.damage_taken)
            damage += Vector2(hit, hit * (0.30 if not str(skill.get("telegraph", "")).is_empty() else 1.0)) * strikes
            ready_at[key] = time + float(skill["cooldown"]) / speed
            time += float(skill["windup"]) + (strikes - 1) * float(skill.get("strike_interval", 0.0))
            time += maxf(0.9, float(skill.get("guard_duration", 0.55))) / speed
            next_ready = time
            break
        time = next_ready
    return damage / WINDOW

func _median(samples: Array, key: String) -> float:
    var values: Array[float] = []
    for sample: Dictionary in samples:
        values.append(float(sample[key]))
    values.sort()
    return (values[(values.size() - 1) >> 1] + values[values.size() >> 1]) * 0.5

func _violations(rank: String, ttk: float, ttd: float, dodge: float) -> PackedStringArray:
    var limits: Array = LIMITS[rank]
    var reasons: PackedStringArray = []
    if ttk < float(limits[0]) or ttk > float(limits[1]):
        reasons.append("TTK")
    if ttd < float(limits[2]) or ttd > float(limits[3]):
        reasons.append("TTD")
    if rank == "boss" and dodge < 45.0:
        reasons.append("dodge")
    return reasons

func _report(region: String, rank: String, samples: Array[Dictionary]) -> void:
    var ttk: float = _median(samples, "ttk")
    var ttd: float = _median(samples, "ttd")
    var dodge: float = _median(samples, "dodge")
    var violations: PackedStringArray = _violations(rank, ttk, ttd, dodge)
    failed = failed or not violations.is_empty()
    print("[median] %s %s %.2f %.2f%s %s" % [
        region, rank, ttk, ttd, " %.2f" % dodge if rank == "boss" else "",
        "FAIL " + ",".join(violations) if not violations.is_empty() else "",
    ])
    for character: String in CharacterDB.ORDER:
        var class_samples: Array[Dictionary] = []
        for sample: Dictionary in samples:
            if sample["class"] == character:
                class_samples.append(sample)
        var class_ttk: float = _median(class_samples, "ttk")
        var gap: float = class_ttk / ttk - 1.0
        if absf(gap) > 0.25:
            print("[class_gap] %s %s %s %.2f %.1f%%" % [region, rank, character, class_ttk, gap * 100.0])

func _report_classes(region: String, rank: String, samples: Array[Dictionary]) -> void:
    var ttk: float = _median(samples, "ttk")
    for sample: Dictionary in samples:
        var reasons: PackedStringArray = _violations(rank, sample.ttk, sample.ttd, sample.dodge)
        if absf(float(sample.ttk) / ttk - 1.0) > 0.25:
            reasons.append("class gap")
        if not reasons.is_empty():
            print("[outside] %s %s %s %d %s" % [region, rank, sample["class"], sample.level, ",".join(reasons)])

func _chapter_exp(story: CharacterStats, chapter: int, encounters: Dictionary, previous_region: String, quests: Array) -> void:
    # Hold the previous region's gear through the chapter, allowing enough travel
    # between kills to account for swapping targets and respawns.
    var elapsed: float = 0.0
    while elapsed < 3600.0 and story.level < CharacterStats.MAX_LEVEL:
        var pack: Array = _encounters_at(encounters["normal"], story.level)
        var player: CharacterStats = _player(story.character_id, story.level, previous_region)
        var cycle: float = CAMP_TRAVEL_SECONDS + float(_sample(player, "normal", pack).ttk)
        var count: int = mini(pack.size(), floori((3600.0 - elapsed) / cycle))
        if count == 0:
            break
        for enemy: Dictionary in pack.slice(0, count):
            _gain_exp(story, _kill_exp(story.level, enemy, "normal"))
            elapsed += cycle
    for quest: Dictionary in quests:
        if int(quest.get("chapter", 0)) != chapter or quest.get("type", "") != "main":
            continue
        # Mandatory normal kills fit in the camp hour. Award separate XP for
        # mandatory elites and bosses, matching the live defeat handler.
        for objective: Dictionary in quest["objectives"]:
            var rank: String = "boss" if objective["type"] == "defeat_boss" else "elite"
            var target: String = str(objective.get("target", "") if rank == "boss" else objective.get("archetype", ""))
            if not objective["type"] in ["defeat_boss", "kill"]:
                continue
            for enemy: Dictionary in encounters[rank]:
                if enemy.id == target:
                    for count: int in int(objective.get("count", 1)):
                        _gain_exp(story, _kill_exp(story.level, enemy, rank))
                    break
        _gain_exp(story, int(quest.get("rewards", {}).get("exp", 0)))

func _kill_exp(level: int, enemy: Dictionary, rank: String) -> int:
    var reward: int = roundi(float(EnemyDB.scaled_stats(enemy.id, enemy.level, rank)["exp"]))
    return EnemyDB.exp_for(level, enemy.level, reward, rank)

func _gain_exp(player: CharacterStats, amount: int) -> void:
    player.add_exp(amount)
    while player.breakthrough_ready and player.level < CharacterStats.MAX_LEVEL:
        player.realm_index = ProgressionSystem.next_realm_index(player.realm_index)
        player.breakthrough_ready = false
        player.add_exp(0)
