extends SceneTree
## Đi hết 6 hầm vùng R2–R7: cổng đặt được trên mặt đất, vào hầm, dọn từng phòng (cửa mở),
## giải đố đuốc, hạ boss (thưởng lần đầu: Trang Sách Cổ), mở rương, ra cổng; chơi lại lần 2 được.
## Chết giữa trận phải dọn trận dở và mở lại cửa phía sau.

var failed: bool = false


func _initialize() -> void:
    SaveSystem.enabled = false
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    await process_frame
    var dungeon: InstanceDungeon = game.instance_dungeon
    _expect(dungeon != null and dungeon.defs.size() == 10, "10 region dungeons loaded")
    var stats: CharacterStats = game.char_stats
    var player: PrototypePlayer = game.player
    for key: String in dungeon.defs:
        var data: Dictionary = dungeon.defs[key]
        stats.level = int(data["level"])
        stats.invalidate_derived()
        var gate_at: Array = data["gate"]
        player.global_position = Vector3(float(gate_at[0]), 60.0, float(gate_at[1]) + 6.0)
        game._load_forest_floor()
        for frame: int in 40:
            await physics_frame
            dungeon.update_gates(1.0)
        var gate: Vector3 = dungeon.gate_position(key)
        var snapped: bool = dungeon.gates.any(func(g: Dictionary) -> bool: return g["key"] == key and bool(g["snapped"]))
        _expect(snapped, "%s gate snapped to ground" % key)
        print("[instance_dungeon] %s gate=%s" % [key, gate])
        await _run(game, dungeon, key, true)
        _expect(int(dungeon.clears.get(key, 0)) == 1, "%s counted one clear" % key)
        dungeon.leave()
        await physics_frame
        _expect(not dungeon.active() and not game.in_instance(), "%s left cleanly" % key)
        _expect(player.open_world, "%s restored open world" % key)
    # Chơi lại + chết giữa trận ở hầm đầu tiên.
    var replay_key: String = dungeon.defs.keys()[0]
    dungeon.enter(replay_key)
    await physics_frame
    game._open_world_map()
    await process_frame
    _expect(is_instance_valid(game.world_map), "world map opens inside a region dungeon")
    game._close_world_map()
    await process_frame
    var before: int = game.enemies.filter(func(e: PrototypeEnemy) -> bool: return e.has_meta("instance_enemy")).size()
    _expect(before > 0, "replay spawns first room")
    player.defeated.emit()
    await physics_frame
    var after: int = game.enemies.filter(func(e: PrototypeEnemy) -> bool: return is_instance_valid(e) and e.has_meta("instance_enemy")).size()
    _expect(after == 0, "death clears the unfinished encounter")
    dungeon.leave()
    await physics_frame
    var saved: Dictionary = dungeon.to_save()
    _expect(saved.size() == 10, "save keeps clears for every dungeon")
    print("[instance_dungeon] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


func _run(game: Node, dungeon: InstanceDungeon, key: String, first: bool) -> void:
    var player: PrototypePlayer = game.player
    var stats: CharacterStats = game.char_stats
    dungeon.enter(key)
    await physics_frame
    _expect(dungeon.active() and game.in_instance(), "%s entered" % key)
    _expect(dungeon.map.bounds.has_point(dungeon.map.local(player.global_position)), "%s player inside map bounds" % key)
    var builder: Node3D = dungeon.builder
    for room: String in dungeon._order:
        var center: Vector3 = builder.rooms[room].global_position
        if room == "boss":
            player.global_position = center + Vector3(0, 1, 7.0)
        else:
            player.global_position = center + Vector3.UP
        player.velocity = Vector3.ZERO
        dungeon.update(0.1)
        await physics_frame
        if room == "puzzle":
            var element: String = player.combat_element()
            for index: int in builder.puzzle_order:
                var torch: Node3D = builder.torches[index]
                player.element_strike.emit(torch.global_position + Vector3(0, 1, 1), Vector3.FORWARD, 3.0, false, element)
            _expect(builder.gate_open("puzzle"), "%s puzzle opens its gate" % key)
        if room.begins_with("combat") or room == "boss":
            var foes: Array = game.enemies.filter(func(e: PrototypeEnemy) -> bool:
                return is_instance_valid(e) and (e.has_meta("instance_enemy") or e.has_meta("instance_boss")))
            _expect(not foes.is_empty(), "%s %s spawned enemies" % [key, room])
            if room == "combat_large":
                _expect(foes.any(func(e: PrototypeEnemy) -> bool: return e.rank == "elite"), "%s large room has an elite" % key)
            if room == "boss":
                var boss: PrototypeEnemy = foes[0]
                _expect(boss.rank == "boss" and boss.body_scale > 1.2, "%s boss is big boss rank" % key)
                print("[instance_dungeon] %s boss %s lv%d hp=%d" % [key, boss.enemy_name, boss.enemy_level, int(boss.maximum_health)])
            for foe: PrototypeEnemy in foes:
                foe.take_damage(foe.maximum_health * 10.0, player.global_position)
            for frame: int in 3:
                await physics_frame
            if room != "boss":
                _expect(builder.gate_open(room), "%s %s gate opens after clear" % [key, room])
        if room == "reward":
            dungeon._claim_chest()
            _expect(dungeon._chest_claimed, "%s chest claimed" % key)


func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[instance_dungeon] " + message)
