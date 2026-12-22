extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
const LEVELS: Array[int] = [20, 40, 60, 80, 100]
const GIVERS: Array[String] = ["Eira", "Eira", "Học Giả Orin", "Tư Tế Aurel", "Người Giữ Lửa Brann"]
const TITLES: Array[String] = ["Kẻ Khai Mở", "Người Thức Tỉnh", "Bậc Thầy Vùng Đất", "Hộ Vệ Aether", "Huyền Thoại"]

var _failures: int = 0

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-awakening-%d.json" % OS.get_process_id())
    SaveSystem.enabled = true
    var initial: QuestManager = QuestManager.new()
    var states: Dictionary = {"ch5_kraken": QuestManager.ACTIVE}
    for id: String in initial.definitions:
        var definition: Dictionary = initial.get_quest(id)
        if definition.get("type") == "main" and int(definition.get("chapter", 1)) <= 6:
            states[id] = QuestManager.REWARDED
    for id: String in ["ch5_opening", "ch5_tobin", "ch5_charts", "ch5_ironbeard"]:
        states[id] = QuestManager.REWARDED
    SaveSystem.save({"stats": {"level": 19}, "quest_manager": {
        "states": states, "tracked_id": "ch5_kraken", "current_chapter": 5,
    }})
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    SaveSystem.enabled = false
    var stats: CharacterStats = game.char_stats
    var quests: QuestManager = game.quest_manager
    _expect(quests.player_level == 19 and stats.awakening_tier == 0
        and stats.awakening_title().is_empty(), "Legacy load defaults to tier zero and passes level to quests")
    _expect(game.name_label.text == game.char_stats.display_name() and game._awakening_aura == null, "Unawakened HUD")
    for index: int in LEVELS.size():
        var level: int = LEVELS[index]
        var tier: int = index + 1
        var id: String = "class_awakening_%d" % level
        stats.level = level - 1
        stats.realm_index = ProgressionSystem.realm_index_for_level(stats.level)
        quests.set_player_level(stats.level)
        _expect(quests.get_status(id) == QuestManager.LOCKED and not quests.start(id)
            and not stats.can_awaken(tier), "Cannot start below level %d" % level)
        stats.add_exp(CharacterStats.exp_to_next(stats.level) - stats.xp)
        _expect(quests.get_status(id) == QuestManager.AVAILABLE and stats.can_awaken(tier),
            "Level-up unlocks the quest at level %d" % level)
        _expect(stats.awakening_tier == index and not stats.can_awaken(tier + 1), "No automatic or skipped tiers")
        if level == 100:
            quests.record_boss_defeat("highland_ancient_dragon")
            quests.record_kill("highland_ancient_dragon", [])
        _talk(game, GIVERS[index])
        _expect(quests.get_status(id) == QuestManager.ACTIVE, "NPC offers " + id)
        _expect(quests.current_chapter == 5 and quests.tracked_id == "ch5_kraken", "Main quest remains tracked")
        quests.record_event("talk", GIVERS[index])
        _expect(quests.objective_progress(id, 1) == 0, "Talk requires the elite kill")
        if index == 1:
            _defeat_swamp_elite(game, id)
        else:
            var objective: Dictionary = quests.get_quest(id)["objectives"][0]
            quests.record_kill(str(objective["archetype"]), [])
        _expect(quests.get_status(id) == QuestManager.ACTIVE, "Kill requires returning to the giver")
        var base: CharacterStats = CharacterStats.new()
        var baseline: Dictionary = stats.to_dict()
        baseline.erase("awakening_tier")
        base.from_dict(baseline)
        var unawakened: Dictionary = base.derived()
        _talk(game, GIVERS[index])
        _expect(quests.get_status(id) == QuestManager.REWARDED, "NPC turns in " + id)
        _expect(stats.awakening_tier == tier and stats.awakening_title() == TITLES[index]
            and game.name_label.text == game.char_stats.display_name() + " · " + TITLES[index], "Tier and HUD title for " + id)
        _expect(is_instance_valid(game._awakening_aura) and game._awakening_aura.get_parent() == game.player,
            "Persistent aura follows the player")
        _expect(_has_label(game.hud_layer, "Chuyển Chức · " + TITLES[index]), "Completion shows the awakening banner")
        var derived: Dictionary = stats.derived()
        var scale: float = 1.0 + 0.04 * tier
        _expect(is_equal_approx(float(derived["hp"]), roundf(float(unawakened["hp"]) * scale))
            and is_equal_approx(float(derived["atk"]), roundf(float(unawakened["atk"]) * scale))
            and is_equal_approx(float(derived["crit"]), float(unawakened["crit"]) + 2.0 * tier),
            "HP, attack and crit bonuses at tier %d" % tier)
        if tier == 2:
            var menu: CharacterMenu = CharacterMenu.open(game.popup_layer, stats, Callable(), 1)
            _expect(_has_label(menu, "Chuyển Chức · Bậc 2/5") and _has_label(menu, "Mốc tiếp theo · Cấp 60")
                and _has_label(menu, "+8% HP tối đa · +8% Tấn công\n+4 điểm % Chí mạng"), "Equipment menu shows the progression and bonuses")
            menu.free()
        if tier == 5:
            var menu: CharacterMenu = CharacterMenu.open(game.popup_layer, stats, Callable(), 1)
            _expect(_has_label(menu, "Chuyển Chức · Bậc 5/5") and _has_label(menu, "Đã đạt bậc tối đa"),
                "Character menu shows the maximum awakening tier")
            menu.free()
            var glow: MeshInstance3D = game._awakening_aura.get_node("Floor")
            var material: ShaderMaterial = glow.material_override as ShaderMaterial
            _expect(game._awakening_aura.tint == Color("#fff4d2") and float(material.get_shader_parameter("intensity")) > 1.6,
                "Legendary aura uses a brighter white-gold glow")
    _expect(CharacterStats.awakening_milestone(6).is_empty() and not stats.can_awaken(6), "Tier five is the maximum")
    SaveSystem.enabled = true
    game._save_game()
    game.queue_free()
    await process_frame
    var reloaded: Main = GameScene.instantiate()
    root.add_child(reloaded)
    _expect(reloaded.char_stats.awakening_tier == 5 and reloaded.quest_manager.player_level == 100
        and reloaded.name_label.text == reloaded.char_stats.display_name() + " · Huyền Thoại" and is_instance_valid(reloaded._awakening_aura),
        "Tier, player level, title and aura survive disk reload")
    var legacy: Dictionary = SaveSystem.load_data()
    legacy["stats"].erase("awakening_tier")
    legacy["quest_manager"] = {}
    SaveSystem.save(legacy)
    reloaded.queue_free()
    await process_frame
    var returning: Main = GameScene.instantiate()
    root.add_child(returning)
    _expect(returning.char_stats.awakening_tier == 0
        and returning.quest_manager.get_status("class_awakening_20") == QuestManager.AVAILABLE,
        "An overleveled old save offers quests without granting tiers")
    SaveSystem.wipe()
    SaveSystem.enabled = false
    print("[awakening] %s · thresholds, tier bonuses, titles and save" % ("PASS" if _failures == 0 else "FAIL"))
    quit(0 if _failures == 0 else 1)

func _defeat_swamp_elite(game: Main, id: String) -> void:
    var quests: QuestManager = game.quest_manager
    quests.record_kill("orc_chief", [])
    _expect(quests.objective_progress(id, 0) == 0, "A Forest Orc Chief does not count for the swamp trial")
    for zone: Dictionary in game.spawn_zones:
        if zone["id"] != "awakening_swamp_elite":
            continue
        game.player.global_position = game._spawn_at(zone) + Vector3.UP
        game._load_forest_floor()
        game._sync_overworld_spawns()
        break
    for enemy: PrototypeEnemy in game.enemies:
        if enemy.archetype_id == "orc_chief" and not enemy.dead:
            _expect(enemy.rank == "elite", "Swamp Orc Chief is elite")
            enemy.take_damage(enemy.health * 10.0, game.player.global_position)
            break
    _expect(quests.objective_progress(id, 0) == 1, "Swamp elite death credits the quest")

func _talk(game: Main, npc: String) -> void:
    game._talk_to_quest_npc(npc)
    _expect(game.dialogue_overlay != null, "Quest dialogue at " + npc)
    if game.dialogue_overlay != null:
        game.dialogue_overlay._accept()

func _has_label(parent: Node, expected: String) -> bool:
    for label: Label in parent.find_children("*", "Label", true, false):
        if label.text == expected:
            return true
    return false

func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        printerr("[awakening] FAIL · " + message)
