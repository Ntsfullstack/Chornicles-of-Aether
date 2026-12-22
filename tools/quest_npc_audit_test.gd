extends SceneTree
## Soát NPC nhiệm vụ: có trong danh sách npcs không, có dấu !/? không, mũi tên (poi) lệch NPC thật bao xa.
const GameScene = preload("res://prototype/prototype_main.tscn")
func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-audit-%d.json" % OS.get_process_id())
    var game: Node = GameScene.instantiate()
    root.add_child(game)
    game.ensure_all_regions_built()  # vùng R2–R9 dựng lười: test cần NPC/rương mọi vùng
    for i: int in 5:
        await process_frame
    var qm: QuestManager = game.quest_manager
    var by_name: Dictionary = {}
    for n: Dictionary in game.npcs:
        var nm: String = str(n.get("npc_name", ""))
        if nm.is_empty():
            continue
        if not by_name.has(nm):
            by_name[nm] = []
        by_name[nm].append(n)
    var seen: Dictionary = {}
    var problems: int = 0
    for id: String in qm.definitions:
        var q: Dictionary = qm.get_quest(id)
        var refs: Array = []
        if str(q.get("giver_npc", "")) != "":
            refs.append([str(q["giver_npc"]), "giver", {}])
        for o: Dictionary in q.get("objectives", []):
            if o.get("type") == "talk":
                refs.append([qm.talk_target(o), "talk", o])
        for r: Array in refs:
            var nm: String = r[0]
            var list: Array = by_name.get(nm, [])
            var msg: String = ""
            if list.is_empty():
                msg = "KHÔNG CÓ NPC tên này trong npcs"
            else:
                var n: Dictionary = list[0]
                if game._quest_marker_for(n) == null:
                    msg += "không gắn được dấu !/? · "
                if r[1] == "talk":
                    var at: Vector3 = qm.objective_position(r[2])
                    var real: Vector3 = (n.node as Node3D).global_position
                    var d: float = Vector2(at.x - real.x, at.z - real.z).length() if at.is_finite() else INF
                    if d > 3.0:
                        msg += "mũi tên lệch %.1f m (poi %s, npc %s) · " % [d, at, real.snapped(Vector3.ONE * 0.1)]
            if msg != "":
                var key: String = nm + "|" + msg
                if seen.has(key):
                    continue
                seen[key] = true
                problems += 1
                print("[audit] %-22s %-6s %-28s %s" % [id, r[1], nm, msg])
    print("[audit] %s · %d vấn đề" % ["PASS" if problems == 0 else "FAIL", problems])
    quit(0 if problems == 0 else 1)
