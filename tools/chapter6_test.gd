extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")

var _failures: int = 0

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-chapter6-%d.json" % OS.get_process_id())
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    var quests: QuestManager = game.quest_manager
    var world: WorldData = game.world_data
    _expect(quests.chapter_title(8) == "Thánh Điện Nhật Nguyệt", "Chapter title")
    _expect(not game.r5_root._star_gate.visible, "The Star Gate begins closed")
    quests.from_dict({"states": {"ch5_kraken": QuestManager.COMPLETED},
        "tracked_id": "ch5_kraken", "current_chapter": 7})
    _talk(game, "isles_cartographer")
    _expect(game.r5_root._star_gate.visible, "Tobin's epilogue opens the Star Gate")
    _talk(game, "isles_cartographer")
    _expect(quests.get_status("ch5_epilogue") == QuestManager.REWARDED and quests.current_chapter == 8,
        "Tobin finishes chapter 5 and starts chapter 6")
    _expect(game._quest_target() == world.poi_position("isles_star_gate"), "Opening waypoint starts at the gate")
    _reach(game, "isles_star_gate")
    _talk(game, "temple_priest")
    _expect(quests.objective_progress("ch6_opening", 2) == 0, "Aurel requires both reach objectives")
    _expect(game._overworld_waypoint(game.r5_map, game._quest_target()) == world.poi_position("isles_star_gate"),
        "Temple destinations lead to the gate while on the isles")
    for npc: Dictionary in game.npcs:
        if npc.get("node") == game.r5_root._star_gate:
            npc["action"].call()
            break
    await create_timer(0.85).timeout
    _expect(game._current_map_area() == game.r6_map
        and game._horizontal_distance(game.player.global_position, world.poi_position("temple_dock")) < 2.0,
        "The Star Gate arrives at the temple dock")
    game._record_quest_location()
    _talk(game, "temple_priest")
    _expect(quests.get_status("ch6_opening") == QuestManager.REWARDED and quests.tracked_id == "ch6_altars",
        "Aurel introduces the altar quest")
    _expect(game._quest_text().contains("Thắp hai Bàn Thờ")
        and game._quest_target() == world.poi_position("temple_sun_altar"), "Sun altar is the first waypoint")
    game._light_temple_altar("sun")
    _expect(game._quest_target() == world.poi_position("temple_moon_altar"), "Moon is the remaining altar")
    _expect(not game._twin_gods_unlocked(), "One altar cannot free the boss")
    game._light_temple_altar("moon")
    _expect(quests.get_status("ch6_altars") == QuestManager.COMPLETED, "Both altars solve the quest")
    _enter_spawn(game, "temple_boss_spawn")
    _expect(not game._twin_gods_unlocked() and _find_enemy(game, "temple_twin_gods") == null,
        "Both altars alone cannot spawn the boss")
    _talk(game, "temple_priest")
    _expect(quests.tracked_id == "ch6_knight" and game._quest_target() == world.poi_position("temple_elite"),
        "Knight waypoint points to the hall")
    _talk(game, "temple_priest")
    _expect(quests.get_status("side_temple_wraiths") == QuestManager.ACTIVE and quests.tracked_id == "ch6_knight",
        "Aurel offers the side quest without taking over the main waypoint")
    quests.record_kill("temple_moon_wraith", [], 6)
    _talk(game, "temple_priest")
    _expect(quests.get_status("side_temple_wraiths") == QuestManager.REWARDED, "Aurel turns in the side quest")
    _enter_spawn(game, "temple_elite")
    _defeat(game, "temple_eclipse_knight", "ch6_knight")
    _talk(game, "temple_priest")
    _expect(quests.tracked_id == "ch6_boss" and game._twin_gods_unlocked(), "Knight turn-in unlocks the boss")
    _reach(game, "temple_sanctum")
    _enter_spawn(game, "temple_boss_spawn")
    _defeat(game, "temple_twin_gods", "ch6_boss")
    _talk(game, "temple_priest")
    _expect(quests.tracked_id == "ch6_epilogue", "Aurel starts the epilogue")
    var gold: int = game.char_stats.gold
    var exp_total: int = game.char_stats.total_exp_earned
    var shards: int = game.char_stats.count_of("aether_shard")
    _talk(game, "temple_priest")
    _expect(quests.get_status("ch6_epilogue") == QuestManager.REWARDED, "Aurel closes chapter 6")
    _expect(game.char_stats.gold - gold == 3200 and game.char_stats.total_exp_earned - exp_total == int(quests.get_quest("ch6_epilogue")["rewards"]["exp"])
        and game.char_stats.count_of("aether_shard") - shards == 4
        and game.char_stats.count_of("frag_eclipse_wand_ur") == 2
        and game.char_stats.count_of("frag_eclipse_ring") == 1, "Chapter 6 epilogue pays its rewards")
    await _check_reload_and_early_altars(game)
    print("[chapter6] %s · chapter, altars, boss and save" % ("PASS" if _failures == 0 else "FAIL"))
    quit(0 if _failures == 0 else 1)

func _check_reload_and_early_altars(game: Main) -> void:
    SaveSystem.enabled = true
    game._save_game()
    game.queue_free()
    await process_frame
    var reloaded: Main = GameScene.instantiate()
    root.add_child(reloaded)
    reloaded.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    var quests: QuestManager = reloaded.quest_manager
    _expect(quests.get_status("ch6_epilogue") == QuestManager.REWARDED and reloaded.r6_root.both_altars_lit()
        and reloaded.r5_root._star_gate.visible, "Quest, altar and Star Gate state survive a disk save")
    SaveSystem.wipe()
    SaveSystem.enabled = false
    quests.from_dict({"states": {"ch5_epilogue": QuestManager.REWARDED},
        "tracked_id": "ch5_epilogue", "current_chapter": 5})
    _expect(quests.tracked_id == "ch6_opening", "A finished chapter 5 save starts chapter 6")
    quests.record_reach("isles_star_gate")
    quests.record_reach("temple_dock")
    _talk(reloaded, "temple_priest")
    _expect(quests.get_status("ch6_altars") == QuestManager.COMPLETED, "Already-lit altars complete the quest on start")

func _talk(game: Main, poi: String) -> void:
    var npc_name: String = str(game.world_data.poi(poi).get("name", ""))
    for npc: Dictionary in game.npcs:
        if npc.get("npc_name") == npc_name:
            npc["action"].call()
            break
    _expect(game.dialogue_overlay != null, "Expected quest dialogue at " + poi)
    if game.dialogue_overlay != null:
        game.dialogue_overlay._accept()

func _reach(game: Main, poi: String) -> void:
    var at: Vector3 = game.world_data.poi_position(poi)
    var layout: GDScript = Main.R5Layout if poi == "isles_star_gate" else Main.R6Layout
    at.y = layout.height(Vector2(at.x, at.z)) + 1.0
    game.player.global_position = at
    game._record_quest_location()

func _enter_spawn(game: Main, poi: String) -> void:
    for zone: Dictionary in game.spawn_zones:
        if zone["id"] == poi:
            game.player.global_position = game._spawn_at(zone) + Vector3.UP
            game._load_forest_floor()
            game._sync_overworld_spawns()
            return
    _expect(false, "Missing spawn zone " + poi)

func _find_enemy(game: Main, archetype: String) -> PrototypeEnemy:
    for enemy: PrototypeEnemy in game.enemies:
        if enemy.archetype_id == archetype and not enemy.dead:
            return enemy
    return null

func _defeat(game: Main, archetype: String, quest: String) -> void:
    var enemy: PrototypeEnemy = _find_enemy(game, archetype)
    _expect(enemy != null, "Spawned " + archetype)
    if enemy != null:
        enemy.take_damage(enemy.health * 10.0, game.player.global_position)
    _expect(game.quest_manager.get_status(quest) == QuestManager.COMPLETED, "Defeat completes " + quest)

func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        printerr("[chapter6] FAIL · " + message)
