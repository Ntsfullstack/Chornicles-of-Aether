extends SceneTree
## Chạy từng nhiệm vụ phụ do NPC giao: nhận → hạ quái/giao đồ → trả, kiểm tra thưởng EXP/vàng;
## quái mục tiêu phải thực sự xuất hiện ở bãi được chỉ (trong max_alive con đầu của bảng quái).
const GameScene = preload("res://prototype/prototype_main.tscn")
var fails: Array[String] = []

func _initialize() -> void:
    _run.call_deferred()

func _expect(ok: bool, msg: String) -> void:
    if not ok:
        fails.append(msg)
        print("[side] SAI · ", msg)

func _accept(game: Node) -> void:
    if game.dialogue_overlay != null:
        game.dialogue_overlay._accept()
        for i in 3:
            await process_frame

func _spawn_members(game: Node, poi_id: String) -> Array:
    var poi: Dictionary = game.world_data.poi(poi_id)
    var table: Array = poi.get("enemy_table", [])
    return table.slice(0, int(poi.get("max_alive", table.size())))

func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-side-%d.json" % OS.get_process_id())
    var game: Node = GameScene.instantiate()
    root.add_child(game)
    for i in 5:
        await process_frame
    var qm: QuestManager = game.quest_manager
    var stats: CharacterStats = game.char_stats
    var checked: int = 0
    for id: String in qm.definitions:
        var q: Dictionary = qm.get_quest(id)
        if q.get("type") != "side" or str(q.get("giver_npc", "")).is_empty() or id == "side_forge_ore":
            continue
        # Chỉ bật đúng nhiệm vụ đang thử (và tiền đề), để NPC không bận nhiệm vụ khác.
        qm.states.clear()
        for pre: Variant in q.get("prerequisites", []):
            qm.states[str(pre)] = QuestManager.REWARDED
        qm.states[id] = QuestManager.AVAILABLE
        var giver: String = q["giver_npc"]
        _expect(game._npc_quest(giver) == id, "%s: %s không đưa nhiệm vụ (đưa '%s')" % [id, giver, game._npc_quest(giver)])
        game._talk_to_quest_npc(giver)
        await _accept(game)
        _expect(qm.get_status(id) == QuestManager.ACTIVE, id + ": không nhận được")
        var gold: int = stats.gold
        var exp_before: int = stats.total_exp_earned
        var level_before: int = stats.level
        var achievements_before: int = stats.achievements_done.size()
        for o: Dictionary in q.get("objectives", []):
            match str(o.get("type")):
                "kill":
                    if o.has("archetype"):
                        if o.has("poi"):
                            _expect(_spawn_members(game, str(o["poi"])).has(o["archetype"]), "%s: %s không xuất hiện ở %s" % [id, o["archetype"], o["poi"]])
                        var tags: Array[String] = []
                        qm.record_kill(str(o["archetype"]), tags, int(o.get("count", 1)))
                    else:
                        qm.record_event("kill_tag", str(o.get("tag", "")), int(o.get("count", 1)))
                "talk":
                    var target: String = qm.talk_target(o)
                    _expect(game._npc_quest(target) == id, "%s: %s không có dấu giao đồ" % [id, target])
                    game._talk_to_quest_npc(target)
                    await _accept(game)
                "collect":
                    qm.record_collect(str(o.get("item_id", "")), int(o.get("count", 1)))
        if qm.get_status(id) == QuestManager.COMPLETED:
            _expect(game._npc_quest(giver) == id, id + ": người giao không hiện dấu ?")
            game._talk_to_quest_npc(giver)
            await _accept(game)
        _expect(qm.get_status(id) == QuestManager.REWARDED, id + ": chưa trả được (" + qm.get_status(id) + ")")
        var want_exp: int = int(q["rewards"].get("exp", 0))
        _expect(stats.total_exp_earned - exp_before == want_exp or stats.level >= 100, "%s: EXP %d ≠ %d" % [id, stats.total_exp_earned - exp_before, want_exp])
        # Lên cấp hoặc thành tựu (kiểm tra định kỳ) có thể thưởng thêm vàng.
        var gold_ok: bool = stats.gold - gold == int(q["rewards"].get("gold", 0)) \
            or ((stats.level != level_before or stats.achievements_done.size() != achievements_before) \
                and stats.gold - gold > int(q["rewards"].get("gold", 0)))
        _expect(gold_ok, "%s: vàng sai (%d, thưởng %d, cấp %d→%d)" % [id, stats.gold - gold, int(q["rewards"].get("gold", 0)), level_before, stats.level])
        checked += 1
    print("[side] %d nhiệm vụ phụ đã chạy" % checked)
    print("[side] " + ("PASS" if fails.is_empty() and checked >= 25 else "FAIL"))
    quit(0 if fails.is_empty() and checked >= 25 else 1)
