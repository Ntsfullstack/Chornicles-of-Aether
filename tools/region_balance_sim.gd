extends SceneTree
## Deterministic single-target estimates. Time starts in attack range.
const Model = preload("res://tools/region_combat_model.gd")
const RANKS: Array[String] = ["normal", "elite", "boss"]
const LIMITS: Dictionary = {
    "normal": [3.0, 7.0, 20.0, INF],
    "elite": [15.0, 35.0, 12.0, 30.0],
    "boss": [60.0, 150.0, 10.0, 25.0],
}
const TRANSITION_MIN: float = 1.0
const TRANSITION_MAX: float = 1.3
const CAMP_TRAVEL_SECONDS: float = 20.0

var model: Model = Model.new()
var failed: bool = false
var reference_players: Dictionary = {}

func _check_probe() -> void:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(Model.REFERENCE_PATH))
    if not parsed is Dictionary:
        print("[drift] FAIL missing or invalid real combat reference")
        failed = true
        return
    var reference: Dictionary = parsed
    var count: int = 0
    for region: String in Model.CHECKPOINTS:
        var checkpoint: Dictionary = Model.CHECKPOINTS[region]
        for level: int in checkpoint.enemies:
            var id: String = checkpoint.enemies[level]
            for character: String in Model.PROBE_CLASSES:
                count += 1
                var key: String = Model.probe_key(region, level, character)
                var saved: Variant = reference.get(key)
                if not saved is Dictionary or saved.get("enemy") != id \
                        or not saved.get("ttk") is float or not saved.get("dps_in") is float:
                    print("[drift] FAIL missing checkpoint %s (%s)" % [key, id])
                    failed = true
                    continue
                var player: CharacterStats = model.build_player(character, level, checkpoint.previous)
                var estimate: Dictionary = model.sample(player, "normal", [{"id": id, "level": level}])
                var dps: float = float(player.derived().hp) / float(estimate.ttd)
                var ttk_ok: bool = Model.within_drift(float(saved.get("ttk", 0.0)), estimate.ttk)
                var dps_ok: bool = Model.within_drift(float(saved.get("dps_in", 0.0)), dps)
                if not ttk_ok or not dps_ok:
                    print("[drift] FAIL %s TTK %.3f/%.3f, DPS in %.3f/%.3f" % [
                        key, estimate.ttk, saved.get("ttk", 0.0), dps, saved.get("dps_in", 0.0)
                    ])
                    failed = true
    if reference.size() != count:
        print("[drift] FAIL expected %d checkpoints, got %d" % [count, reference.size()])
        failed = true

func _initialize() -> void:
    _check_probe()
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
        if index == 0:
            _check_starters(_early_camps(id, encounters.normal, true))
        print("[story] chapter=%d level=%d entry=%d gap=%d %s" % [
            index + 1, story.level, checkpoints[0], checkpoints[0] - story.level,
            "UNDERLEVEL" if checkpoints[0] - story.level > 4 else "",
        ])
        var entry: float = 0.0
        var exit: float = 0.0
        for rank: String in RANKS:
            var samples: Array[Dictionary] = []
            var shared_boss: bool = rank == "boss" and index < 2
            # Both early regions meet the same guardian at the coast gate.
            var sample_levels: Array = [14] if shared_boss else checkpoints
            var gear_region: String = "r1_forest" if shared_boss else previous_region
            for level: int in sample_levels:
                var pack: Array = _encounters_at(encounters[rank], level)
                if rank == "normal" and index < 2:
                    pack = _early_camps(id, encounters.normal, level == checkpoints[0])
                var checkpoint_samples: Array[Dictionary] = []
                for character: String in CharacterDB.ORDER:
                    var key: String = "%s:%d:%s" % [character, level, gear_region]
                    if not reference_players.has(key):
                        reference_players[key] = model.build_player(character, level, gear_region)
                    var player: CharacterStats = reference_players[key]
                    var row: Dictionary = model.sample(player, rank, pack)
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
            var outside_band: bool = ratio < TRANSITION_MIN or ratio > TRANSITION_MAX
            print("[transition] %s -> %s %.3f %s" % [
                previous_region, id, ratio, "FAIL" if outside_band else "",
            ])
            failed = failed or outside_band
        _chapter_exp(story, index + 1, encounters, previous_region, quests["quests"])
        print("[story_end] chapter=%d exp=%d" % [index + 1, story.total_exp_earned])
        previous_region = id
        previous_exit = exit
    quit(1 if failed else 0)

func _encounters(region: Dictionary, lighthouse: Dictionary) -> Dictionary:
    var result: Dictionary = {"normal": [], "elite": [], "boss": []}
    for zone: Dictionary in region["pois"]:
        if zone["type"] != "spawn_zone" or zone.get("enemy_table", []).is_empty():
            continue
        var table: Array = zone.get("enemy_table", [])
        for slot: int in int(zone.get("max_alive", 1)):
            var id: String = table[slot % table.size()]
            var rank: String = Model.spawn_rank(zone, id)
            result[rank].append({"id": id, "level": int(zone.get("level", EnemyDB.level_for(id))), "camp": zone.id})
    if region["id"] == "r3_swamp":
        # Awakening spawn configured by PrototypeMain._build_enemies.
        result.elite.append({"id": "orc_chief", "level": 40})
    if result.boss.is_empty():
        # The lighthouse guardian is the shared story encounter at the forest/coast boundary.
        for poi: Dictionary in lighthouse["pois"]:
            if poi["id"] == "aether_guardian":
                result.boss.append({"id": "stone_sentinel", "level": 4, "lighthouse": true})
    return result

func _check_starters(pack: Array) -> void:
    for level: int in range(1, 4):
        var slowest: float = 0.0
        var shortest: float = INF
        for character: String in CharacterDB.ORDER:
            var player: CharacterStats = model.build_player(character, level, "")
            for encounter: Dictionary in pack:
                var row: Dictionary = model.sample(player, "normal", [encounter])
                slowest = maxf(slowest, float(row.ttk))
                shortest = minf(shortest, float(row.ttd))
        var passed: bool = slowest <= 8.0 and shortest >= 30.0
        failed = failed or not passed
        print("[starter] R1 L%d TTK %.2f TTD %.2f%s" % [level, slowest, shortest, "" if passed else " FAIL"])

func _early_camps(region: String, encounters: Array, entry: bool) -> Array:
    # R1 forest camps share level 2. The bandit outpost is farther down the route.
    # R2 opens at the level-8 quarry and tidepool, before the level-9 pirate camp.
    var camp: Array = []
    for enemy: Dictionary in encounters:
        if region == "r1_forest":
            if str(enemy.camp).begins_with("bandit_camp_") != entry:
                camp.append(enemy)
        elif (int(enemy.level) == 8) == entry:
            camp.append(enemy)
    return camp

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
        var player: CharacterStats = model.build_player(story.character_id, story.level, previous_region)
        var cycle: float = CAMP_TRAVEL_SECONDS + float(model.sample(player, "normal", pack).ttk)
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
