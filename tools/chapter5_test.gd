extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")

var _failures: int = 0

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-chapter5-%d.json" % OS.get_process_id())
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    var quests: QuestManager = game.quest_manager
    var world: WorldData = game.world_data
    _check_definitions(quests, world)
    var chapters: Array[int] = []
    quests.chapter_started.connect(func(chapter: int) -> void: chapters.append(chapter))
    quests.from_dict({"states": {"chs_king": QuestManager.REWARDED, "chs_epilogue": QuestManager.ACTIVE},
        "tracked_id": "chs_epilogue", "current_chapter": 6})
    _talk(game, "snow_ferryman")
    _expect(chapters == [7] and quests.tracked_id == "ch5_opening", "Hanne starts the Isles chapter")
    _expect(game._quest_target() == world.poi_position("snow_ferryman"), "Hanne is the opening waypoint")
    game.char_stats.level = 60
    game.player.global_position = world.poi_position("snow_ferryman") + Vector3.UP
    _talk(game, "snow_ferryman")
    _expect(quests.objective_progress("ch5_opening", 0) == 1, "Hanne gives directions")
    _npc_action(game, "snow_ferryman").call()
    _expect(game.dialogue_overlay == null, "Hanne's next interaction takes the icebreaker")
    await create_timer(0.85).timeout
    _expect(game._horizontal_distance(game.player.global_position, world.poi_position("isles_dock")) < 2.0,
        "The ferry arrives at Bến Gió Muối")
    _talk(game, "isles_captain")
    _expect(quests.objective_progress("ch5_opening", 2) == 0, "Mira requires reaching the port first")
    _reach(game, "isles_port")
    _expect(game._quest_target() == world.poi_position("isles_captain"), "Mira is the next waypoint")
    _talk(game, "isles_captain")
    _expect(quests.get_status("ch5_opening") == QuestManager.REWARDED and quests.tracked_id == "ch5_tobin",
        "Mira advances the story without sending the player back to Rook")
    game._pick_sea_chart("isles_chart_2")
    _talk(game, "isles_cartographer")
    _expect(quests.tracked_id == "ch5_charts" and quests.objective_progress("ch5_charts", 0) == 1,
        "Tobin credits the previously collected chart")
    _expect(game._quest_text().contains("Nhặt Mảnh Hải Đồ 1/3"), "The chart count appears in the HUD")
    _expect(game._quest_target() == world.poi_position("isles_chart_1"), "The marker starts at the first untaken chart")
    game._pick_sea_chart("isles_chart_1")
    _expect(game._quest_target() == world.poi_position("isles_chart_3"), "The marker skips the chart picked up early")

    SaveSystem.enabled = true
    game._save_game()
    game.queue_free()
    await process_frame
    game = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    SaveSystem.enabled = false
    SaveSystem.wipe()
    quests = game.quest_manager
    _expect(quests.objective_progress("ch5_charts", 0) == 2 and game.char_stats.count_of("sea_chart_piece") == 2,
        "Save restores the chart inventory and objective progress")
    _expect(not game.r5_root.charts["isles_chart_1"].visible and not game.r5_root.charts["isles_chart_2"].visible
        and game.r5_root.charts["isles_chart_3"].visible, "Save restores chart visibility")
    game._pick_sea_chart("isles_chart_1")
    _expect(quests.objective_progress("ch5_charts", 0) == 2, "A restored chart cannot be picked up again")
    _expect(game._quest_target() == world.poi_position("isles_chart_3"), "Save restores the chart waypoint")
    game._pick_sea_chart("isles_chart_3")
    _expect(quests.get_status("ch5_charts") == QuestManager.COMPLETED, "The third chart completes the objective")
    _talk(game, "isles_cartographer")
    _expect(game._quest_target() == world.poi_position("isles_skull"), "Ironbeard's marker points to the fort")
    _expect(game._quest_text().contains("Hạ Thuyền Phó Râu Sắt"), "Ironbeard appears by name in the HUD")
    _talk(game, "isles_captain")
    _expect(quests.get_status("side_isles_deckhands") == QuestManager.ACTIVE, "Mira offers the side quest while Ironbeard is active")
    quests.record_kill("isles_deckhand", [], 6)
    _talk(game, "isles_captain")
    _expect(game.char_stats.count_of("potion_heal_greater") == 2, "Mira awards the side quest potions")
    _enter_spawn(game, "isles_boss_spawn")
    _expect(not game._kraken_unlocked() and _find_enemy(game, "isles_kraken") == null,
        "Kraken is absent before its quest")
    _enter_spawn(game, "isles_elite")
    _defeat(game, "isles_ironbeard", "ch5_ironbeard")
    _talk(game, "isles_captain")
    _expect(game._kraken_unlocked() and quests.get_status("ch5_kraken") == QuestManager.ACTIVE,
        "Defeating Ironbeard and turning in the quest unlocks Kraken")
    _expect(game._quest_target() == world.poi_position("isles_boss"), "The Kraken marker points to the arena")
    _expect(game._quest_text().contains("Hạ Bạch Tuộc Vực Sâu"), "Kraken appears by name in the HUD")
    _reach(game, "isles_boss")
    _expect(quests.objective_progress("ch5_kraken", 0) == 1, "Reaching the beach credits the arena objective")
    _enter_spawn(game, "isles_boss_spawn")
    _defeat(game, "isles_kraken", "ch5_kraken")
    _talk(game, "isles_cartographer")
    _expect(quests.tracked_id == "ch5_epilogue", "Tobin starts the epilogue")
    _check_epilogue_rewards(game)
    print("[chapter5] %s · ferry, quest chain, charts, bosses and rewards" % ("PASS" if _failures == 0 else "FAIL"))
    quit(0 if _failures == 0 else 1)

func _check_definitions(quests: QuestManager, world: WorldData) -> void:
    _expect(quests.chapter_title(7) == "Quần Đảo Hải Tặc", "Chapter 5 title")
    var legacy: QuestManager = QuestManager.new(world)
    legacy.from_dict({"states": {"ch4_epilogue": QuestManager.REWARDED},
        "tracked_id": "ch4_epilogue", "current_chapter": 5})
    _expect(legacy.tracked_id == "chs_opening" and legacy.current_chapter == 6, "A finished Peak save starts the Snowfield chapter")
    var snow: QuestManager = QuestManager.new(world)
    snow.from_dict({"states": {"chs_epilogue": QuestManager.REWARDED}, "tracked_id": "chs_epilogue", "current_chapter": 6})
    _expect(snow.tracked_id == "ch5_opening" and snow.current_chapter == 7, "A finished Snowfield save starts the Isles chapter")
    var archetypes: Array[String] = EnemyDB.ids()
    for id: String in quests.definitions:
        for objective: Dictionary in quests.get_quest(id).get("objectives", []):
            if objective.get("type") == "talk":
                var poi: Dictionary = world.poi(str(objective.get("target", "")))
                _expect(poi.has("name") and quests.objective_position(objective).is_finite(), "Talk POI for " + id)
            if objective.get("type") == "kill" and objective.has("archetype"):
                _expect(str(objective["archetype"]) in archetypes, "Kill archetype for " + id)
            if objective.get("type") == "defeat_boss" and int(quests.get_quest(id).get("chapter", 0)) == 7:
                # Boss hầm vùng dùng mã "<hầm>_boss" (InstanceDungeon), không phải loài quái.
                var target: String = str(objective["target"])
                _expect(target in archetypes or target.ends_with("_boss"), "Boss archetype for " + id)
    for zone: Dictionary in world.pois_of_type("r5_isles", "spawn_zone"):
        for archetype: String in zone.get("enemy_table", []):
            _expect(archetype in archetypes, "Island spawn archetype " + archetype)

func _check_epilogue_rewards(game: Main) -> void:
    var gold: int = game.char_stats.gold
    var exp_total: int = game.char_stats.total_exp_earned
    var shards: int = game.char_stats.count_of("aether_shard")
    var blades: int = game.char_stats.count_of("frag_ember_blade_ur")
    var rings: int = game.char_stats.count_of("frag_coral_ring")
    _talk(game, "isles_cartographer")
    _expect(game.quest_manager.get_status("ch5_epilogue") == QuestManager.REWARDED, "Tobin closes chapter 5")
    _expect(game.char_stats.gold - gold == 2400 and game.char_stats.total_exp_earned - exp_total == int(game.quest_manager.get_quest("ch5_epilogue")["rewards"]["exp"]),
        "Tobin awards epilogue gold and experience")
    _expect(game.char_stats.count_of("aether_shard") - shards == 3
        and game.char_stats.count_of("frag_ember_blade_ur") - blades == 2
        and game.char_stats.count_of("frag_coral_ring") - rings == 1, "Tobin awards the shards and fragments")

func _npc_action(game: Main, id: String) -> Callable:
    var npc_name: String = str(game.world_data.poi(id).get("name", ""))
    for npc: Dictionary in game.npcs:
        if npc.get("npc_name") == npc_name:
            return npc["action"]
    _expect(false, "Missing NPC action for " + id)
    return Callable()

func _talk(game: Main, id: String) -> void:
    var action: Callable = _npc_action(game, id)
    if action.is_valid():
        action.call()
    _expect(game.dialogue_overlay != null, "Expected a quest dialogue with " + id)
    if game.dialogue_overlay != null:
        game.dialogue_overlay._accept()

func _reach(game: Main, poi: String) -> void:
    game.player.global_position = game.world_data.poi_position(poi) + Vector3.UP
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
        _expect(enemy.dead, "Lethal damage defeats " + archetype)
    _expect(game.quest_manager.get_status(quest) == QuestManager.COMPLETED, "Enemy death completes " + quest)

func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        printerr("[chapter5] FAIL · " + message)
