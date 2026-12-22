extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")

var _failures: int = 0

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-chapter4-%d.json" % OS.get_process_id())
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    var quests: QuestManager = game.quest_manager
    _check_definitions(quests, game.world_data)
    var chapters: Array[int] = []
    quests.chapter_started.connect(func(chapter: int) -> void: chapters.append(chapter))
    var chapter_two: Dictionary = {"ch1_intro": QuestManager.REWARDED}
    for id: String in ["ch2_opening", "ch2_navy", "ch2_tidepool", "ch2_pirates", "ch2_grotto", "ch2_epilogue"]:
        chapter_two[id] = QuestManager.REWARDED
    quests.from_dict({"states": chapter_two, "tracked_id": "ch2_epilogue", "current_chapter": 2})
    _expect(chapters == [3] and quests.tracked_id == "ch3_swamp_opening", "Resume after chapter 2")
    # Lối rừng cũ đã bịt: tới Đầm Lầy bằng đò của Pell ở Bến Hải Phong.
    _expect(game._quest_target() == game.world_data.poi_position("coast_swamp_boat"), "Swamp opening points at Pell's boat")
    game.char_stats.level = 24
    game.player.global_position = game.world_data.poi_position("coast_swamp_boat") + Vector3.UP
    _talk(game, "coast_swamp_boat")
    _expect(quests.objective_progress("ch3_swamp_opening", 0) == 1, "Pell gives directions")
    for npc: Dictionary in game.npcs:
        if npc.get("npc_name") == str(game.world_data.poi("coast_swamp_boat").get("name", "")):
            npc["action"].call()
    _expect(game.dialogue_overlay == null, "Pell's next interaction takes the boat")
    await create_timer(0.85).timeout
    _expect(game._horizontal_distance(game.player.global_position, game.world_data.poi_position("swamp_landing")) < 2.0,
        "The boat lands at the swamp pier")
    quests.record_reach("swamp_landing")
    _talk(game, "swamp_elf_guide")
    _expect(quests.tracked_id == "ch3_cemetery", "Swamp guide awards the opening quest")
    # Chuỗi mới: nghĩa địa → hầm mộ (hầm vùng) → trại giáo đồ → Mẫu Thụ.
    quests.record_reach("swamp_cemetery")
    quests.record_kill("swamp_skeleton", [], 6)
    _talk(game, "swamp_elf_guide")
    _expect(quests.tracked_id == "ch3_crypt", "Cemetery leads to the crypt dungeon")
    quests.record_boss_defeat("swamp_crypt_boss")
    _talk(game, "swamp_elf_guide")
    _expect(quests.tracked_id == "ch3_camps", "Crypt leads to the cultist camps")
    quests.record_kill("swamp_cultist", [], 8)
    _talk(game, "swamp_elf_guide")
    _expect(quests.tracked_id == "ch3_swamp_boss", "Camps lead to the swamp boss")
    _expect(game._quest_target() == game.world_data.poi_position("swamp_boss"), "Swamp boss marker")
    _fight_boss(game, "swamp_root_mother", "swamp_boss_spawn", "ch3_swamp_boss")
    _talk(game, "swamp_elf_guide")
    _talk(game, "swamp_elf_guide")
    _expect(chapters == [3, 4] and quests.tracked_id == "chm_opening", "Swamp epilogue starts chapter 4 (Glowcap Woods)")
    # Chương Rừng Nấm có test riêng: tua nhanh để vào chương Đỉnh Tinh Tú.
    for id: String in ["chm_opening", "chm_spores", "chm_memory", "chm_redcap", "chm_queen", "chm_epilogue"]:
        quests.states[id] = QuestManager.REWARDED
    _expect(quests.start("ch4_opening") and quests.tracked_id == "ch4_opening" and chapters == [3, 4, 5], "Glowcap epilogue starts chapter 5 (Starfall Peak)")
    _expect(game._quest_target() == game.world_data.poi_position("peak_west_gate"), "Peak entry marker (west pass)")
    _talk(game, "peak_scout")
    _expect(quests.objective_progress("ch4_opening", 1) == 0, "Scout objective requires reaching the pass first")
    quests.record_reach("peak_west_gate")
    _expect(game._quest_target() == game.world_data.poi_position("peak_scout"), "Scout marker")
    _talk(game, "peak_scout")
    _expect(quests.tracked_id == "ch4_guardpost", "Bren starts guardpost quest")
    quests.record_kill("peak_hunter", [], 3)
    quests.record_kill("peak_golem", [], 2)
    _talk(game, "peak_scout")
    _expect(game.char_stats.count_of("potion_warmth") == 2, "Bren awards two warmth potions")
    _expect(game._quest_target() == game.world_data.poi_position("peak_ruins"), "Ruins marker")
    quests.record_reach("peak_ruins")
    _expect(game._quest_target() == game.world_data.poi_position("peak_scholar"), "Scholar marker")

    var ruins_snapshot: Dictionary = quests.to_dict()
    _talk(game, "peak_scholar")
    _expect(quests.tracked_id == "ch4_mirrors", "Orin starts the mirrors quest")
    quests.record_event("solve", "wrong_mirrors")
    _expect(quests.get_status("ch4_mirrors") == QuestManager.ACTIVE, "Unrelated solve event is ignored")
    _expect(game._quest_target() == game.world_data.poi_position("peak_mirrors"), "Mirror marker")
    game.r4_root.set_mirrors_solved(true)
    game.r4_root.mirrors_solved.emit()
    _expect(quests.get_status("ch4_mirrors") == QuestManager.COMPLETED, "Builder signal completes the puzzle quest")
    _talk(game, "peak_scholar")
    _expect(quests.tracked_id == "ch4_bronze", "Orin starts the bronze guard quest")
    _enter_area(game, "peak_boss_spawn", "peak_star_keeper")
    _expect(_find_enemy(game, "peak_star_keeper") == null, "Summit boss is absent before the summit quest")
    _expect(not game._summit_unlocked(), "Summit is sealed before the bronze guard falls")
    quests.record_kill("peak_bronze_guard", [])
    _talk(game, "peak_scholar")
    _expect(game._summit_unlocked(), "Starting the summit quest opens the seal")
    quests.record_reach("peak_observatory")
    _fight_boss(game, "peak_star_keeper", "peak_boss_spawn", "ch4_summit")
    _talk(game, "peak_scholar")
    _talk(game, "peak_scholar")
    _expect(quests.get_status("ch4_epilogue") == QuestManager.REWARDED, "Orin closes the main chapter")
    _expect(game.char_stats.count_of("aether_shard") == 3 and game.char_stats.count_of("frag_star_ring") == 1,
        "Orin awards the three shards and the ring fragment")
    _expect(game._summit_unlocked(), "Rewarding the summit quest keeps it open")

    quests.from_dict(ruins_snapshot)
    SaveSystem.enabled = true
    game._save_game()
    game.queue_free()
    await process_frame
    game = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    SaveSystem.enabled = false
    SaveSystem.wipe()
    _expect(game.peak_mirrors_solved and game.r4_root.mirror_solved, "Save restores the already solved mirrors")
    _talk(game, "peak_scholar")
    _expect(game.quest_manager.get_status("ch4_mirrors") == QuestManager.COMPLETED,
        "The saved puzzle credits the quest as soon as it starts")
    _expect(not game._summit_unlocked(), "Restoring a save before the summit quest seals it")
    print("[chapter4] %s · quest chain, bosses, markers, rewards and mirror save/load" %
        ("PASS" if _failures == 0 else "FAIL"))
    quit(0 if _failures == 0 else 1)

func _check_definitions(quests: QuestManager, world: WorldData) -> void:
    var titles: Array[String] = ["Lời Gọi Bình Minh", "Hải Đăng Tắt Lửa", "Sương Mực Trỗi Dậy", "Rừng Nấm Phát Quang", "Đỉnh Tinh Tú"]
    for index in titles.size():
        _expect(quests.chapter_title(index + 1) == titles[index], "Title for chapter %d" % (index + 1))
    var archetypes: Array[String] = EnemyDB.ids()
    for id: String in quests.definitions:
        for objective: Dictionary in quests.get_quest(id).get("objectives", []):
            if objective.get("type") == "talk":
                var poi: Dictionary = world.poi(str(objective.get("target", "")))
                _expect(poi.has("name") and quests.objective_position(objective).is_finite(), "Talk POI for " + id)
            if objective.get("type") == "kill" and objective.has("archetype"):
                _expect(str(objective["archetype"]) in archetypes, "Kill archetype for " + id)

func _talk(game: Main, id: String) -> void:
    var npc_name: String = str(game.world_data.poi(id).get("name", ""))
    for npc: Dictionary in game.npcs:
        if npc.get("npc_name") == npc_name:
            var action: Callable = npc["action"]
            action.call()
            if game.dialogue_overlay != null:
                game.dialogue_overlay._accept()
                return
            break
    _expect(false, "Expected a quest dialogue with " + npc_name)

func _enter_area(game: Main, poi: String, archetype: String) -> void:
    for zone: Dictionary in game.spawn_zones:
        if archetype in zone["enemy_table"] and zone["id"] == poi:
            game.player.global_position = game._spawn_at(zone) + Vector3.UP
            game._load_forest_floor()
            game._sync_overworld_spawns()
            return
    _expect(false, "Missing spawn zone for " + archetype)

func _find_enemy(game: Main, archetype: String) -> PrototypeEnemy:
    for enemy: PrototypeEnemy in game.enemies:
        if enemy.archetype_id == archetype and not enemy.dead:
            return enemy
    return null

func _fight_boss(game: Main, archetype: String, poi: String, quest: String) -> void:
    _enter_area(game, poi, archetype)
    var boss: PrototypeEnemy = _find_enemy(game, archetype)
    _expect(boss != null, "Spawned boss " + archetype)
    if boss != null:
        boss.take_damage(boss.maximum_health, game.player.global_position)
    _expect(game.quest_manager.get_status(quest) == QuestManager.COMPLETED, "Boss death completes " + quest)

func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        printerr("[chapter4] FAIL · " + message)
