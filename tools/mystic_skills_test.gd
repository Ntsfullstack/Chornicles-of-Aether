extends SceneTree
## 5 Bí Thuật mới: học từ đúng NPC sau nhiệm vụ, mở 4 loại rương Bí Thuật,
## Lướt Thuỷ đi trên nước sâu R5, Thuần Thú cưỡi ngựa (nhanh hơn, đánh là xuống ngựa), lưu/tải.

var failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.path = OS.get_environment("TMPDIR").path_join("mystic_%d.json" % OS.get_process_id())
    SaveSystem.enabled = false
    var game: Node3D = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var caches: MysticCaches = game.mystic_caches
    var stats: CharacterStats = game.char_stats
    var quests: QuestManager = game.quest_manager
    var player: PrototypePlayer = game.player
    _expect(caches.nodes.size() >= 40, "mystic caches loaded (%d)" % caches.nodes.size())
    var by_kind: Dictionary = {}
    for id: String in caches.specs:
        var kind: String = str(caches.specs[id]["kind"])
        if not by_kind.has(kind):
            by_kind[kind] = id
    _expect(by_kind.size() == 4, "all four cache kinds exist")
    _expect(not caches.nodes[by_kind["hidden"]].visible, "hidden cache invisible before Linh Nhãn")
    caches.use(by_kind["locked"])
    _expect(not by_kind["locked"] in caches.claimed, "locked cache needs Khai Khoá")
    _expect(not caches.try_teach("Morten"), "Morten does not teach before the pirate fort")
    for quest_id: String in ["ch2_pirates", "ch3_crypt", "ch4_mirrors", "ch5_charts", "ch3_after_boss"]:
        quests.states[quest_id] = QuestManager.REWARDED
    _expect(caches.try_teach("Morten") and stats.mystic_skills["lockpick"], "Morten teaches Khai Khoá")
    caches.use(by_kind["locked"])
    _expect(by_kind["locked"] in caches.claimed, "Khai Khoá opens a golden chest")
    _expect(caches.try_teach("Thương Nhân Elf Seren") and caches.nodes[by_kind["hidden"]].visible, "Linh Nhãn reveals hidden caches")
    caches.use(by_kind["hidden"])
    _expect(by_kind["hidden"] in caches.claimed, "hidden cache opens")
    _expect(caches.try_teach("Học Giả Orin"), "Orin teaches Thổ Ấn")
    caches.use(by_kind["earth"])
    _expect(by_kind["earth"] in caches.claimed, "Thổ Ấn lowers the stone slab")
    # Lướt Thuỷ: rương trôi giữa nước sâu R5 trở nên đứng được.
    var water_node: Node3D = caches.nodes[by_kind["water"]]
    player.global_position = water_node.global_position + Vector3(0, 40, 0)
    game._load_forest_floor()
    for frame: int in 20:
        await physics_frame
    var before: float = _ground_y(game, water_node.global_position)
    _expect(before > 2.5, "deep water is a wall before Lướt Thuỷ (y=%.2f)" % before)
    _expect(caches.try_teach("Nhà Vẽ Bản Đồ Tobin") and stats.mystic_skills["water_walk"], "Tobin teaches Lướt Thuỷ")
    await physics_frame
    var after: float = _ground_y(game, water_node.global_position)
    _expect(after < 0.5 and after > -0.5, "Lướt Thuỷ lowers deep water to the surface (y=%.2f)" % after)
    player.global_position = water_node.global_position + Vector3(0, 1.5, 1.6)
    player.velocity = Vector3.ZERO
    for frame: int in 60:
        await physics_frame
    _expect(player.global_position.y > -0.3 and player.global_position.y < 1.0, "player stands on the water (y=%.2f)" % player.global_position.y)
    game._update_npcs(0.0)
    caches.use(by_kind["water"])
    _expect(by_kind["water"] in caches.claimed, "floating chest opens")
    # Thuần Thú.
    _expect(not stats.mystic_skills["taming"], "taming not learned yet")
    _expect(caches.try_teach_stables() and stats.mystic_skills["taming"], "stables teach Thuần Thú after chapter 3")
    player.global_position = game.world_data.poi_position("coast_crossroads") + Vector3.UP
    game._load_forest_floor()
    player.velocity = Vector3.ZERO
    for frame: int in 30:
        await physics_frame
    var walk: float = await _run_distance(player)
    _expect(player.activate_mystic_skill("taming") and player.mounted, "mount summons the horse")
    var ride: float = await _run_distance(player)
    _expect(ride > walk * 1.35, "riding is faster (walk %.1f, ride %.1f)" % [walk, ride])
    player.attack()
    _expect(not player.mounted, "attacking dismounts")
    # Lưu và tải lại.
    SaveSystem.enabled = true
    game._save_game()
    var saved: Dictionary = SaveSystem.load_data()
    _expect((saved.get("mystic_caches", []) as Array).size() == 4, "claimed caches saved")
    _expect(bool(saved.get("stats", {}).get("mystic_skills", {}).get("water_walk", false)), "learned mystic saved")
    SaveSystem.wipe()
    print("[mystic] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


func _run_distance(player: PrototypePlayer) -> float:
    var start: Vector3 = player.global_position
    player.set_move_input(Vector2(1, 0))
    for frame: int in 90:
        await physics_frame
    player.set_move_input(Vector2.ZERO)
    var moved: float = Vector2(player.global_position.x - start.x, player.global_position.z - start.z).length()
    player.global_position = start
    player.velocity = Vector3.ZERO
    await physics_frame
    return moved


func _ground_y(game: Node3D, at: Vector3) -> float:
    var space := game.get_world_3d().direct_space_state
    var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, 30.0, at.z), Vector3(at.x, -20.0, at.z), 8)
    var hit: Dictionary = space.intersect_ray(ray)
    return (hit["position"] as Vector3).y if not hit.is_empty() else -99.0


func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[mystic] " + message)
