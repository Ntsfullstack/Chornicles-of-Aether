extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
const BOSS: String = "highland_ancient_dragon"
const KEEPER: String = "highland_keeper"
const SMITH: String = "highland_smith"
const ENDING_BANNER: String = "Hải Đăng Thiên Không bừng sáng"

var _failures: int = 0

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-chapter7-%d.json" % OS.get_process_id())
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    await _check_opening(game)
    _check_side_quest(game)
    _check_runes_and_boss(game)
    await _check_ending(game)
    await _check_reload_and_early_runes(game)
    print("[chapter7] %s · cổng, rune, Ignaros, hồi kết và lò rèn" % ("PASS" if _failures == 0 else "FAIL"))
    quit(0 if _failures == 0 else 1)

func _check_opening(game: Main) -> void:
    var quests: QuestManager = game.quest_manager
    _expect(quests.chapter_title(9) == "Cao Nguyên Rồng Ngủ", "Tên chương 7")
    quests.from_dict({"states": {"ch6_boss": QuestManager.REWARDED}, "current_chapter": 8})
    _expect(not game._highland_unlocked() and not game.r6_root._dawn_gate_veil.visible, "Cổng Bình Minh khép trước lời tiên tri")
    _talk(game, "temple_priest")
    _expect(quests.get_status("ch6_epilogue") == QuestManager.ACTIVE and game.r6_root._dawn_gate_veil.visible,
        "Nhận lời tiên tri mở Cổng Bình Minh")
    _talk(game, "temple_priest")
    _expect(quests.get_status("ch6_epilogue") == QuestManager.REWARDED and quests.tracked_id == "ch7_opening"
        and quests.current_chapter == 9, "Trả lời tiên tri bắt đầu chương 7")
    var gate: String = "temple_dawn_gate"
    _expect(game._quest_target() == game.world_data.poi_position(gate), "Chỉ đường tới Cổng Bình Minh")
    _reach(game, gate)
    _talk(game, KEEPER)
    _expect(quests.objective_progress("ch7_opening", 2) == 0, "Phải tới bến trước khi gặp Brann")
    for entry: Dictionary in game.npcs:
        if entry.get("node") == game.r6_root.get_node("DawnGateBoard"):
            entry["action"].call()
            break
    await create_timer(1.55).timeout
    _expect(game._current_map_area() == game.r7_map, "Cổng Bình Minh đưa người chơi lên cao nguyên")
    game._record_quest_location()
    _expect(quests.objective_progress("ch7_opening", 1) == 1, "Tới bến cao nguyên")
    _reach(game, KEEPER)
    _check_marker(game, KEEPER, "!")
    _talk(game, KEEPER)
    _expect(quests.get_status("ch7_opening") == QuestManager.REWARDED and quests.tracked_id == "ch7_runes",
        "Brann giao nhiệm vụ ba Đá Rune")

func _check_side_quest(game: Main) -> void:
    var quests: QuestManager = game.quest_manager
    _reach(game, SMITH)
    _check_marker(game, SMITH, "!")
    _talk(game, SMITH)
    _expect(quests.get_status("side_highland_forge") == QuestManager.ACTIVE and quests.tracked_id == "ch7_runes",
        "Durgan giao nhiệm vụ phụ, vẫn theo dõi nhiệm vụ chính")
    quests.record_kill("highland_golem", [], 7)
    _expect(quests.get_status("side_highland_forge") == QuestManager.ACTIVE, "Bảy Người Đá vẫn chưa đủ")
    quests.record_kill("highland_golem", [])
    _check_marker(game, SMITH, "?")
    var shards: int = game.char_stats.count_of("aether_shard")
    var gold: int = game.char_stats.gold
    _talk(game, SMITH)
    _expect(quests.get_status("side_highland_forge") == QuestManager.REWARDED
        and game.char_stats.count_of("frag_dragonscale_charm") == 1
        and game.char_stats.count_of("aether_shard") - shards == 2 and game.char_stats.gold > gold, "Phần thưởng lò rèn")

func _check_runes_and_boss(game: Main) -> void:
    var quests: QuestManager = game.quest_manager
    _expect(game._quest_text().contains("Đánh thức ba Đá Rune") and _rune_target(game, "stone"), "HUD chỉ rune đầu tiên")
    game._touch_highland_rune("stone")
    _expect(_rune_target(game, "wind"), "HUD chuyển sang rune gió")
    game._touch_highland_rune("fire")
    _expect(_rune_target(game, "stone") and game.r7_root.lit_rune_count() == 0, "Sai thứ tự tắt rune và đặt lại chỉ đường")
    game._touch_highland_rune("stone")
    game._touch_highland_rune("wind")
    _expect(_rune_target(game, "fire") and not game._dragon_unlocked(), "Rune lửa là mục tiêu cuối")
    game._touch_highland_rune("fire")
    _expect(quests.get_status("ch7_runes") == QuestManager.COMPLETED, "Đủ rune hoàn thành nhiệm vụ")
    _enter_spawn(game, "highland_boss_spawn")
    _expect(not game._dragon_unlocked() and _find_enemy(game, BOSS) == null, "Ignaros chưa xuất hiện khi mới giải rune")
    _reach(game, KEEPER)
    _talk(game, KEEPER)
    _expect(quests.tracked_id == "ch7_warden" and game._quest_target() == game.world_data.poi_position("highland_elite"),
        "Chỉ đường tới Hộ Vệ Lửa Cổ")
    _enter_spawn(game, "highland_elite")
    _defeat(game, "highland_flame_warden")
    _expect(quests.get_status("ch7_warden") == QuestManager.COMPLETED, "Hạ hộ vệ hoàn thành nhiệm vụ")
    _reach(game, KEEPER)
    _talk(game, KEEPER)
    _expect(quests.get_status("ch7_boss") == QuestManager.ACTIVE and game._dragon_unlocked()
        and game._quest_target() == game.world_data.poi_position("highland_caldera"), "Trả nhiệm vụ hộ vệ mở trận với Ignaros")
    _reach(game, "highland_caldera")
    _enter_spawn(game, "highland_boss_spawn")
    _defeat(game, BOSS)
    _expect(quests.get_status("ch7_boss") == QuestManager.COMPLETED, "Tới lòng chảo và đánh bại Ignaros")

func _check_ending(game: Main) -> void:
    var quests: QuestManager = game.quest_manager
    _reach(game, KEEPER)
    _talk(game, KEEPER)
    _expect(quests.tracked_id == "ch7_epilogue" and not game.story_complete, "Trả nhiệm vụ Ignaros mở đoạn kết")
    var stats: CharacterStats = game.char_stats
    var gold: int = stats.gold
    var experience: int = stats.total_exp_earned
    var shards: int = stats.count_of("aether_shard")
    game._update_forest_mood(1.0, false, false, true)
    var swamp_fog: float = game.world_environment.fog_density
    SaveSystem.enabled = true
    _talk(game, KEEPER)
    var toast: Label = game.hud_layer.get_node_or_null("StoryEpilogue")
    _expect(game.story_complete and quests.get_status("ch7_epilogue") == QuestManager.REWARDED
        and toast != null and _banner_count(game) == 1, "Hồi kết bắt đầu khi nhận thưởng")
    _expect(stats.gold - gold == 7200 and stats.total_exp_earned - experience == int(quests.get_quest("ch7_epilogue")["rewards"]["exp"])
        and stats.count_of("aether_shard") - shards == 6
        and stats.count_of("frag_ignaros_greatsword_ur") == 2 and stats.count_of("frag_dragonscale_ring") == 1, "Phần thưởng hồi kết")
    game._grant_quest_reward("ch7_epilogue")
    _expect(_banner_count(game) == 1 and game.hud_layer.get_node_or_null("StoryEpilogue") == toast
        and stats.gold - gold == 7200, "Gọi nhận thưởng lần hai không lặp hồi kết")
    _expect(SaveSystem.load_data().get("story_complete", false), "Hồi kết được lưu ngay khi trả nhiệm vụ")
    game._update_forest_mood(1.0, false, false, true)
    _expect(game.world_environment.fog_density < swamp_fog, "Sương Mực rút sau hồi kết")
    if toast != null:
        await create_timer(3.2).timeout
        _expect(toast.text.begins_with("Ignaros"), "Dòng đầu kể về chuyến bay của Ignaros")
        await create_timer(3.0).timeout
        _expect(toast.text.contains("Sương Mực"), "Dòng thứ hai kể về ánh sáng và sương tan")
        await create_timer(3.0).timeout
        _expect(toast.text.contains("trời quang"), "Dòng thứ ba: những con đường mở ra")
        await create_timer(3.0).timeout
        # Bản có Chương 10 thì câu cuối dẫn sang sa mạc, bản 2.0/2.1 thì khép lại câu chuyện.
        var closing: String = "cát đang hóa thành gương" if load("res://prototype/rpg/release_gate.gd").chapter(10) else "rộng mở"
        _expect(toast.text.contains(closing), "Dòng cuối: %s" % closing)
        await create_timer(3.0).timeout
        _expect(not is_instance_valid(toast) and not paused and game._current_map_area() == game.r7_map, "Có thể tiếp tục khám phá sau hồi kết")

func _check_reload_and_early_runes(game: Main) -> void:
    game.queue_free()
    await process_frame
    var reloaded: Main = GameScene.instantiate()
    root.add_child(reloaded)
    reloaded.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    var quests: QuestManager = reloaded.quest_manager
    _expect(reloaded.story_complete and quests.get_status("ch7_epilogue") == QuestManager.REWARDED
        and _banner_count(reloaded) == 0 and reloaded.hud_layer.get_node_or_null("StoryEpilogue") == null,
        "Tải lại giữ hồi kết, không phát lại")
    _expect(reloaded.r7_root.all_runes_lit(), "Tải lại giữ cả ba rune")
    SaveSystem.wipe()
    SaveSystem.enabled = false
    quests.from_dict({"states": {"ch6_epilogue": QuestManager.REWARDED}, "tracked_id": "ch6_epilogue", "current_chapter": 8})
    _expect(quests.get_status("ch7_opening") == QuestManager.ACTIVE, "Bản lưu cũ đã xong chương 6 tự mở chương 7")
    quests.record_reach("temple_dawn_gate")
    quests.record_reach("highland_dock")
    _talk(reloaded, KEEPER)
    _expect(quests.get_status("ch7_runes") == QuestManager.COMPLETED, "Rune đã thắp trước được tính khi bắt đầu nhiệm vụ")

func _banner_count(game: Main) -> int:
    var count: int = 0
    for label: Label in game.hud_layer.find_children("*", "Label", true, false):
        if label.text == ENDING_BANNER:
            count += 1
    return count

func _rune_target(game: Main, rune: String) -> bool:
    return game._quest_target() == game.world_data.poi_position("highland_rune_" + rune)

func _talk(game: Main, poi: String) -> void:
    var entry: Dictionary = _npc(game, poi)
    if not entry.is_empty():
        entry["action"].call()
    _expect(game.dialogue_overlay != null, "Có hội thoại ở " + poi)
    if game.dialogue_overlay != null:
        game.dialogue_overlay._accept()

func _npc(game: Main, poi: String) -> Dictionary:
    var name: String = str(game.world_data.poi(poi).get("name", ""))
    for entry: Dictionary in game.npcs:
        if entry.get("npc_name") == name:
            return entry
    return {}

func _check_marker(game: Main, poi: String, text: String) -> void:
    game._update_npcs(0.0)
    var marker: Label3D = _npc(game, poi).get("quest_marker")
    _expect(marker != null and marker.visible and marker.text == text, "Dấu nhiệm vụ của " + poi)

func _reach(game: Main, poi: String) -> void:
    var at: Vector3 = game.world_data.poi_position(poi)
    var layout: GDScript = Main.R6Layout if poi == "temple_dawn_gate" else Main.R7Layout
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
    _expect(false, "Thiếu bãi quái " + poi)

func _find_enemy(game: Main, archetype: String) -> PrototypeEnemy:
    for enemy: PrototypeEnemy in game.enemies:
        if enemy.archetype_id == archetype and not enemy.dead:
            return enemy
    return null

func _defeat(game: Main, archetype: String) -> void:
    var enemy: PrototypeEnemy = _find_enemy(game, archetype)
    _expect(enemy != null, "Đã xuất hiện " + archetype)
    if enemy != null:
        enemy.take_damage(enemy.health * 10.0, game.player.global_position)

func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        printerr("[chapter7] FAIL · " + message)
