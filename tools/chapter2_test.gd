extends SceneTree
## Chuỗi chương 2 mới: Hải Đăng → Đồn Hải Quân → Vũng Xương Trắng → Pháo Đài Hải Tặc
## → Hang Triều Đen (hầm vùng) → về Hải Đăng → mở chương 3. Tổng EXP chương giữ 47 500.

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")

var _failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    await process_frame
    var quests: QuestManager = game.quest_manager
    var total: int = 0
    for id: String in quests.definitions:
        var quest: Dictionary = quests.get_quest(id)
        if str(quest.get("type", "")) == "main" and int(quest.get("chapter", 0)) == 2:
            total += int(quest.get("rewards", {}).get("exp", 0))
    _expect(total == 35700, "chapter 2 EXP total stays 35700 (got %d)" % total)
    var chapters: Array[int] = []
    quests.chapter_started.connect(func(chapter: int) -> void: chapters.append(chapter))
    var states: Dictionary = {}
    for id: String in ["ch1_intro", "ch1_graveyard", "ch1_return", "ch1_gate", "ch1_room_1", "ch1_room_2", "ch1_boss", "ch1_after_boss"]:
        states[id] = QuestManager.REWARDED
    quests.from_dict({"states": states, "tracked_id": "ch1_after_boss", "current_chapter": 1})
    quests.start("ch2_opening")
    quests.record_reach("coast_lighthouse")
    _talk(game, "coast_keeper")
    if quests.get_status("ch2_opening") == QuestManager.COMPLETED:
        _talk(game, "coast_keeper")
    _expect(quests.tracked_id == "ch2_navy", "lighthouse leads to the navy post")
    _talk(game, "coast_guard")
    _expect(quests.tracked_id == "ch2_tidepool", "captain Vu sends you to the tidepool")
    quests.record_kill("coast_drowned", [], 5)
    _talk(game, "coast_guard")
    _expect(quests.tracked_id == "ch2_pirates", "tidepool leads to the pirate fort")
    quests.record_kill("coast_raider_axe", [], 4)
    quests.record_kill("coast_raider_archer", [], 3)
    _talk(game, "coast_guard")
    _expect(quests.tracked_id == "ch2_grotto", "pirate fort opens the grotto dungeon")
    _expect(game._quest_target().is_finite(), "grotto quest has a map marker")
    quests.record_boss_defeat("coast_grotto_boss")
    _talk(game, "coast_guard")
    _expect(quests.tracked_id == "ch2_epilogue", "grotto boss leads back to the keeper")
    _talk(game, "coast_keeper")
    _expect(chapters.has(3) and quests.tracked_id == "ch3_swamp_opening", "keeper opens chapter 3")
    print("[chapter2] %s" % ("FAIL" if _failures > 0 else "PASS"))
    quit(1 if _failures > 0 else 0)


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


func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failures += 1
        push_error("[chapter2] FAIL · " + message)
