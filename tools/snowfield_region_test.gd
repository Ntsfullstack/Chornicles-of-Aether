extends SceneTree
## R9 Đồng Tuyết Gió Bấc: địa hình/điểm đặt, bãi quái, chương 6 (Đỉnh Tinh Tú → Đồng Tuyết → tàu phá băng
## ra Quần Đảo), boss bị khoá tới đúng nhiệm vụ, hầm Động Băng, rương + lưu/tải.

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
const L = preload("res://prototype/world/regions/r9_layout.gd")

var _failures: int = 0

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-snowfield-%d.json" % OS.get_process_id())
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    for i in 3:
        await process_frame
    _check_terrain(game)
    _check_spawns(game)
    var quests: QuestManager = game.quest_manager
    var chapters: Array[int] = []
    quests.chapter_started.connect(func(chapter: int) -> void: chapters.append(chapter))
    game.char_stats.level = 50
    quests.player_level = 50
    quests.from_dict({"states": {"ch4_summit": QuestManager.REWARDED, "ch4_epilogue": QuestManager.ACTIVE},
        "tracked_id": "ch4_epilogue", "current_chapter": 5})
    _talk(game, "peak_scholar")
    _talk(game, "peak_scholar")
    _expect(quests.tracked_id == "chs_opening" and chapters == [6], "Orin's epilogue opens chapter 6 (Snowfield)")
    _expect(not game._isles_unlocked(), "Isles stay sealed before the icebreaker")
    quests.record_reach("snow_gate")
    _talk(game, "snow_survivor")
    _expect(quests.tracked_id == "chs_wolves", "Sigrid sends the player after the wolves")
    quests.record_kill("snow_wolf", [], 4)
    quests.record_kill("snow_frost_skeleton", [], 2)
    _talk(game, "snow_survivor")
    _expect(quests.tracked_id == "chs_village", "Wolves lead to the frozen village quest")
    quests.record_reach("snow_lake")
    quests.record_kill("snow_ice_slime", [], 3)
    _talk(game, "snow_survivor")
    _talk(game, "snow_survivor")
    _expect(quests.tracked_id == "chs_knight", "Village leads to the Ice Knight")
    _expect(not game._yeti_king_unlocked(), "Yeti King stays dormant before his quest")
    quests.record_kill("snow_ice_knight", [], 1)
    _talk(game, "snow_survivor")
    _expect(quests.tracked_id == "chs_king" and game._yeti_king_unlocked(), "Ice Knight unlocks the Yeti King")
    quests.record_reach("snow_den")
    _fight_boss(game, "snow_yeti_king", "snow_boss_spawn", "chs_king")
    _talk(game, "snow_survivor")
    _talk(game, "snow_survivor")
    _expect(quests.tracked_id == "chs_epilogue", "Sigrid sends the player to Hanne")
    _talk(game, "snow_ferryman")
    _expect(quests.get_status("chs_epilogue") == QuestManager.REWARDED and quests.tracked_id == "ch5_opening" and 7 in chapters,
        "Hanne's epilogue opens the Isles chapter")
    _expect(game._isles_unlocked(), "Icebreaker unlocks the Isles")
    await _check_dungeon(game)
    _check_chest_save(game)
    print("[snowfield] %s · địa hình, quái, chương 6, boss, tàu phá băng, hầm, rương" % ("PASS" if _failures == 0 else "FAIL"))
    quit(0 if _failures == 0 else 1)


func _check_terrain(game: Main) -> void:
    for poi: Dictionary in game.world_data.region_pois(L.ID):
        if str(poi.get("type")) == "spawn_zone" or str(poi.id) == "snow_lake":
            continue
        var at := Vector2(float(poi.pos[0]), float(poi.pos[2]))
        _expect(L.walkable(at) and L.height(at) > L.WATER_Y, "%s on dry ground" % poi.id)
        _expect(absf(float(game.world_data.poi_position(str(poi.id)).y) - L.height(at)) < 0.6, "%s y follows terrain" % poi.id)
    # Đường mòn đi được: không dốc quá 0,9 mỗi 2 m.
    for i in range(1, L.PATH.size()):
        var a := Vector2(L.PATH[i - 1].x, L.PATH[i - 1].z)
        var b := Vector2(L.PATH[i].x, L.PATH[i].z)
        for k in 10:
            var p: Vector2 = a.lerp(b, k / 10.0)
            var q: Vector2 = a.lerp(b, (k + 1) / 10.0)
            _expect(absf(L.height(q) - L.height(p)) / maxf(0.01, p.distance_to(q)) < 0.9, "Trail too steep near %s" % p)
    # Cửa tây khớp đèo đông Đỉnh Tinh Tú; cảng xuống tới mặt biển.
    var R4 := preload("res://prototype/world/regions/r4_layout.gd")
    _expect(absf(L.height(Vector2(80.2, -292)) - R4.height(Vector2(79.8, -292))) < 0.8, "West gate meets Starfall Peak")
    _expect(L.height(L.HARBOR) < 2.5 and L.is_sea(L.HARBOR + Vector2(10, 10)), "Harbor sits at the sea")
    _expect(ResourceLoader.exists("res://assets/ui/map/r9_snowfield_map_base.png"), "Map base exists")
    _expect(FileAccess.file_exists("res://world/regions/r9_snowfield/chunks/chunk_0_0.res"), "Chunks baked")


func _check_spawns(game: Main) -> void:
    var zones: Array[Dictionary] = game.world_data.pois_of_type(L.ID, "spawn_zone")
    _expect(zones.size() == 7, "7 spawn zones (got %d)" % zones.size())
    var kinds: Dictionary = {}
    for zone: Dictionary in zones:
        _expect(zone.enemy_table.size() == int(zone.max_alive), "%s table matches max_alive" % zone.id)
        for id: String in zone.enemy_table:
            kinds[id] = true
            _expect(not EnemyDB.get_def(id).is_empty(), "%s defined" % id)
            _expect(ResourceLoader.exists(str(EnemyDB.get_def(id).get("asset", ""))), "%s has a scene" % id)
    _expect(kinds.size() == 6, "6 distinct archetypes (got %d)" % kinds.size())


func _check_dungeon(game: Main) -> void:
    var dungeon: InstanceDungeon = game.instance_dungeon
    _expect(dungeon.defs.has("snow_cave"), "Ice Cave defined")
    game.char_stats.level = 56
    dungeon.enter("snow_cave")
    for i in 5:
        await physics_frame
    _expect(dungeon.active() and dungeon.active_key == "snow_cave", "Can enter the Ice Cave")
    dungeon.leave()
    for i in 3:
        await physics_frame
    _expect(not dungeon.active(), "Can leave the Ice Cave")


func _check_chest_save(game: Main) -> void:
    var id := "snow_chest_01"
    var chest: TreasureChest = game.r9_root.chests.get(id)
    _expect(chest != null, "Chest exists")
    if chest == null:
        return
    game.player.global_position = chest.global_position + Vector3(1, 0.5, 1)
    game.char_stats.add_item(ItemDB.get_item("key_basic"))
    game._claim_snow_chest(id)
    _expect(chest.opened and game._swamp_claims.has(id), "Chest opens with a key")
    var saved: Dictionary = game._save_data() if game.has_method("_save_data") else {}
    if not saved.is_empty():
        _expect((saved.get("map_exploration", {}) as Dictionary).has("r9_snowfield"), "Map exploration saved")


func _talk(game: Main, id: String) -> void:
    var npc_name: String = str(game.world_data.poi(id).get("name", ""))
    for npc: Dictionary in game.npcs:
        if npc.get("npc_name") == npc_name:
            var action: Callable = npc["action"]
            action.call()
            if game.dialogue_overlay != null:
                game.dialogue_overlay._accept()
                game.dialogue_overlay = null
                return
            break
    _expect(false, "Expected a quest dialogue with " + npc_name)


func _fight_boss(game: Main, archetype: String, poi: String, quest: String) -> void:
    for zone: Dictionary in game.spawn_zones:
        if archetype in zone["enemy_table"] and zone["id"] == poi:
            game.player.global_position = game._spawn_at(zone) + Vector3.UP
            game._load_forest_floor()
            game._sync_overworld_spawns()
            break
    var boss: PrototypeEnemy = null
    for enemy: PrototypeEnemy in game.enemies:
        if enemy.archetype_id == archetype and not enemy.dead:
            boss = enemy
    _expect(boss != null, "Spawned boss " + archetype)
    if boss != null:
        boss.take_damage(boss.maximum_health * 2.0, game.player.global_position)
    _expect(game.quest_manager.get_status(quest) == QuestManager.COMPLETED, "Boss death completes " + quest)


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        printerr("[snowfield] FAIL · " + message)
