extends SceneTree
## Endgame B5: 3 độ khó cho cả 9 hầm (Thường giữ nguyên chỉ số; Tinh Anh ×1.8 máu ×1.45 công +1 phụ tố;
## Ác Mộng ×3 máu ×2 công + boss tăng tốc pha 2–3), khóa Tinh Anh/Ác Mộng theo điều kiện, thưởng rơi thêm.
## Tháp Aether: lên tầng, boss nguyên tố mỗi 5 tầng, đấu trường tái dùng, lưu/load spire_highest_floor,
## mốc 10/20/30/50/75/100 thưởng đúng một lần.

const GameScene = preload("res://prototype/prototype_main.tscn")

var failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("endgame-spire-test-%d.json" % OS.get_process_id())
    var game: Node = GameScene.instantiate()
    root.add_child(game)
    await process_frame
    await process_frame
    var dungeon: InstanceDungeon = game.instance_dungeon
    var stats: CharacterStats = game.char_stats
    stats.level = 99
    stats.invalidate_derived()
    game.player.refresh_stats(true)
    var keys: Array[String] = dungeon.difficulty_keys()
    _expect(keys.size() == 11 and "lighthouse" in keys, "difficulty covers all 11 dungeons %s" % [keys])
    _expect(dungeon.defs.size() == 10, "region dungeon list unchanged (10 gates)")
    var full_flow: Array[String] = [str(dungeon.defs.keys()[0]), "lighthouse"]
    for key: String in keys:
        await _check_dungeon(game, dungeon, key, key in full_flow)
    await _check_popup(game, dungeon)
    await _check_spire(game)
    print("[endgame_spire_difficulty] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


# --- Độ khó hầm ---------------------------------------------------------------------------

func _check_dungeon(game: Node, dungeon: InstanceDungeon, key: String, full: bool) -> void:
    var replay: bool = dungeon.replay_defs.has(key)
    var data: Dictionary = dungeon.spec(key)
    _expect(not data.is_empty(), "%s has dungeon data" % key)
    _expect(not dungeon.difficulty_unlocked(key, "elite") or (replay and bool(game.dungeon_cleared)), "%s elite locked before a normal win" % key)
    _expect(not dungeon.difficulty_unlocked(key, "nightmare"), "%s nightmare locked before an elite win" % key)
    var normal: Dictionary = {}
    if replay:
        _expect(not dungeon.difficulty_unlocked(key, "normal"), "%s normal stays the one-time story run" % key)
        game.quest_manager.states["ch1_boss"] = QuestManager.REWARDED  # chinh phục Hải Đăng cốt truyện
        _expect(bool(game.dungeon_cleared), "%s story clear registered" % key)
        normal = _expected_normal(dungeon, key)
    else:
        _expect(dungeon.difficulty_unlocked(key, "normal"), "%s normal open" % key)
        dungeon.enter(key)
        await physics_frame
        _expect(dungeon.difficulty == "normal", "%s default difficulty is normal" % key)
        normal = _snapshot(game, dungeon)
        var expected: Dictionary = _expected_normal(dungeon, key)
        for id: String in expected["mobs"]:
            _expect(normal["mobs"].has(id) and absf(float(normal["mobs"][id][0]) - float(expected["mobs"][id][0])) < 0.01
                and absf(float(normal["mobs"][id][1]) - float(expected["mobs"][id][1])) < 0.01, "%s normal mob %s keeps base stats" % [key, id])
        _expect(absf(float(normal["boss"][0]) - float(expected["boss"][0])) < 0.01, "%s normal boss HP unchanged" % key)
        _expect(not normal["affixed"], "%s normal has no monster affix" % key)
        dungeon.leave()
        await physics_frame
        dungeon.clears[key] = 1  # thắng Thường
    _expect(dungeon.difficulty_unlocked(key, "elite"), "%s elite unlocks after normal win" % key)
    _expect(not dungeon.difficulty_unlocked(key, "nightmare"), "%s nightmare still locked" % key)
    for level_of_difficulty: String in ["elite", "nightmare"]:
        var def: Dictionary = dungeon.difficulty_defs[level_of_difficulty]
        dungeon.enter(key, level_of_difficulty)
        await physics_frame
        _expect(dungeon.active() and dungeon.difficulty == level_of_difficulty, "%s entered on %s" % [key, level_of_difficulty])
        if replay:
            var player: PrototypePlayer = game.player
            _expect(player.move_bounds.has_point(Vector2(player.global_position.x, player.global_position.z)), "%s replay bounds contain the player" % key)
            _expect(player.global_position.x > 1400.0, "%s replay is built away from the story dungeon" % key)
        var snap: Dictionary = _snapshot(game, dungeon)
        var expected: Dictionary = _expected_normal(dungeon, key) if replay else normal
        for id: String in expected["mobs"]:
            if not snap["mobs"].has(id):
                continue
            var hp_ratio: float = float(snap["mobs"][id][0]) / float(expected["mobs"][id][0])
            var attack_ratio: float = float(snap["mobs"][id][1]) / float(expected["mobs"][id][1])
            _expect(absf(hp_ratio - float(def["hp"])) < 0.001 and absf(attack_ratio - float(def["attack"])) < 0.001,
                "%s %s mob %s ×%.2f HP ×%.2f ATK" % [key, level_of_difficulty, id, hp_ratio, attack_ratio])
        _expect(snap["all_affixed"], "%s %s every monster has +1 affix" % [key, level_of_difficulty])
        var boss_ratio: float = float(snap["boss"][0]) / float(expected["boss"][0])
        _expect(absf(boss_ratio - float(def["hp"])) < 0.001, "%s %s boss HP ×%.2f" % [key, level_of_difficulty, boss_ratio])
        var boss: PrototypeEnemy = dungeon.boss
        if level_of_difficulty == "nightmare":
            var speed: float = boss.attack_speed
            boss.phase_changed.emit(2)
            _expect(boss.attack_speed > speed * 1.2, "%s nightmare boss speeds up in phase 2" % key)
            boss.phase_changed.emit(3)
            _expect(int(boss.get_meta("nightmare_haste", 0)) == 2, "%s nightmare boss speeds up in phase 3" % key)
        if full:
            var loot_before: Array = game.loot_nodes.duplicate()
            boss.take_damage(boss.maximum_health * 10.0, game.player.global_position)
            for frame in 3:
                await physics_frame
            _expect(dungeon.difficulty_clear_count(key, level_of_difficulty) == 1, "%s %s win recorded" % [key, level_of_difficulty])
            if not replay:
                _expect(int(dungeon.clears[key]) == 1, "%s %s win does not touch normal clears" % [key, level_of_difficulty])
            var dropped: Array[String] = []
            for node: Variant in game.loot_nodes:
                if is_instance_valid(node) and node not in loot_before:
                    dropped.append(str((node as Node).get_meta("item_id", "")))
            if level_of_difficulty == "elite":
                _expect("reforge_stone" in dropped, "%s elite drops Đá Tái Rèn %s" % [key, dropped])
                _expect(dropped.any(func(id: String) -> bool: return ItemDB.get_item(id) != null and ItemDB.get_item(id).rarity == "SSR" and ItemDB.get_item(id).category == "equipment"),
                    "%s elite drops SSR gear %s" % [key, dropped])
            else:
                _expect("stone_affix_lock" in dropped, "%s nightmare drops Đá Khóa Dòng %s" % [key, dropped])
                _expect(dropped.any(func(id: String) -> bool: return id.begins_with("frag_") and id.ends_with("_ur")),
                    "%s nightmare drops UR weapon fragments %s" % [key, dropped])
        else:
            dungeon._record_difficulty_clear(key, level_of_difficulty)
        dungeon.leave()
        await physics_frame
        for drop: Variant in game.loot_nodes.duplicate():
            if is_instance_valid(drop):
                game._discard_drop(drop)
        _expect(not dungeon.active() and dungeon.difficulty == "normal", "%s left %s cleanly" % [key, level_of_difficulty])
        if level_of_difficulty == "elite":
            _expect(dungeon.difficulty_unlocked(key, "nightmare"), "%s nightmare unlocks after elite win" % key)
    # Save khóa "endgame" giữ số lần thắng độ khó; save cũ thiếu khóa → rỗng an toàn.
    var saved: Dictionary = dungeon.difficulty_to_save()
    _expect(int(saved.get(key, {}).get("elite", 0)) >= 1 and int(saved.get(key, {}).get("nightmare", 0)) >= 1, "%s difficulty clears saved" % key)


## Chỉ số Thường kỳ vọng tính thẳng từ dữ liệu (để so Thường không đổi và tỉ lệ độ khó).
func _expected_normal(dungeon: InstanceDungeon, key: String) -> Dictionary:
    var data: Dictionary = dungeon.spec(key)
    var level: int = int(data["level"])
    var first: Dictionary = data["rooms"][0]
    var mobs: Dictionary = {}
    var elite_index: int = int(first.get("elite", -1))
    var roster: Array = first.get("enemies", [])
    for index in roster.size():
        var id: String = str(roster[index]["id"])
        var stats: Dictionary = EnemyDB.scaled_stats(id, level, "elite" if index == elite_index else str(EnemyDB.get_def(id).get("rank", "normal")))
        mobs["%s_%d" % [id, index]] = [float(stats["hp"]), float(stats["attack"])]
    var info: Dictionary = data["boss"]
    var boss_hp: float = float(info["hp"]) if info.has("hp") else float(EnemyDB.scaled_stats(str(info["archetype"]), level + 1, "boss")["hp"])
    return {"mobs": mobs, "boss": [boss_hp]}


## Quái phòng đầu + boss (gọi _spawn_boss trực tiếp) của lượt hầm đang chạy.
func _snapshot(game: Node, dungeon: InstanceDungeon) -> Dictionary:
    var mobs: Dictionary = {}
    var affixed: bool = false
    var all_affixed: bool = true
    for value: Variant in game.enemies:
        if not is_instance_valid(value) or not (value as Node).has_meta("instance_enemy"):
            continue
        var enemy: PrototypeEnemy = value
        var index: String = str(enemy.name).get_slice("_", str(enemy.name).get_slice_count("_") - 1)
        mobs["%s_%s" % [enemy.archetype_id, index]] = [enemy.maximum_health, enemy.attack_damage]
        affixed = affixed or enemy.has_meta("affix")
        all_affixed = all_affixed and enemy.has_meta("affix")
    for value: Variant in game.enemies.duplicate():
        if is_instance_valid(value) and (value as Node).has_meta("instance_enemy"):
            game._remove_enemy(value)
    dungeon._encounter = ""
    dungeon._spawn_boss()
    var boss: PrototypeEnemy = dungeon.boss
    affixed = affixed or boss.has_meta("affix")
    all_affixed = all_affixed and boss.has_meta("affix")
    return {"mobs": mobs, "boss": [boss.maximum_health, boss.attack_damage], "affixed": affixed, "all_affixed": all_affixed}


func _check_popup(game: Node, dungeon: InstanceDungeon) -> void:
    var key: String = str(dungeon.defs.keys()[1])
    dungeon.clears.erase(key)
    dungeon.difficulty_clears.erase(key)
    dungeon.confirm(key)
    await process_frame
    var row: Node = game.popup_layer.find_child("DifficultyRow", true, false)
    _expect(row != null, "entry popup shows the difficulty row")
    if row != null:
        _expect(not (row.get_node("Difficulty_normal") as Button).disabled, "popup: normal selectable")
        _expect((row.get_node("Difficulty_elite") as Button).disabled, "popup: elite locked before normal win")
        _expect((row.get_node("Difficulty_nightmare") as Button).disabled, "popup: nightmare locked")
        _expect((row.get_node("Difficulty_normal") as Button).button_pressed, "popup: normal preselected")
    for child: Node in game.popup_layer.get_children():
        if child is ModalPopup:
            child.queue_free()
    await process_frame


# --- Tháp Aether ----------------------------------------------------------------------------

func _check_spire(game: Node) -> void:
    var spire: Node = game.aether_spire
    var stats: CharacterStats = game.char_stats
    var player: PrototypePlayer = game.player
    _expect(spire != null, "spire node created")
    stats.level = 10
    stats.invalidate_derived()
    spire.open_gate()
    _expect(not spire.running, "spire locked below its unlock level")
    stats.level = 99
    stats.invalidate_derived()
    player.refresh_stats(true)
    _expect(spire.start(1), "spire starts at floor 1")
    await physics_frame
    _expect(game.in_instance() and not player.open_world, "spire counts as instance")
    var first_arena: Node3D = spire.arena
    var rotation: Array = spire.config["boss_rotation"]
    for floor_number in range(1, 12):
        _expect(spire.current_floor == floor_number, "on floor %d" % floor_number)
        var foes: Array = _foes(game)
        _expect(not foes.is_empty(), "floor %d spawned enemies" % floor_number)
        var bosses: Array = foes.filter(func(e: PrototypeEnemy) -> bool: return e.rank == "boss")
        if floor_number % 5 == 0:
            var element: String = str(rotation[(floor_number / 5 - 1) % rotation.size()]["element"])
            _expect(bosses.size() == 1 and str(bosses[0].get_meta("spire_element", "")) == element,
                "floor %d has the %s elemental boss" % [floor_number, element])
        else:
            _expect(bosses.is_empty(), "floor %d has no boss" % floor_number)
        if floor_number <= 10:
            _expect(spire.arena == first_arena, "floor %d reuses the arena" % floor_number)
        else:
            _expect(spire.arena != first_arena, "floor 11 switches to the next theme arena")
        for foe: PrototypeEnemy in foes:
            foe.take_damage(foe.maximum_health * 10.0, player.global_position)
        for frame in 3:
            await physics_frame
        for other: Variant in _foes(game):
            (other as PrototypeEnemy).take_damage((other as PrototypeEnemy).maximum_health * 10.0, player.global_position)
        for frame in 2:
            await physics_frame
        _expect(spire.floor_done and spire.highest_floor == floor_number, "floor %d cleared (highest %d)" % [floor_number, spire.highest_floor])
        if floor_number == 10:
            _expect(10 in spire.claimed and "spire_10" in stats.achievements_done, "floor 10 milestone: title granted")
        if floor_number < 11:
            spire.next_floor()
            await physics_frame
    _expect(not is_instance_valid(first_arena) or first_arena.is_queued_for_deletion(), "old theme arena freed")
    # Mốc chỉ nhận một lần.
    var stars_mid: int = stats.star_points
    _expect(spire.check_milestones().is_empty() and stats.star_points == stars_mid, "milestone 10 not granted twice")
    var exits: Array = game.npcs.filter(func(n: Dictionary) -> bool: return str(n.get("prompt", "")) == "Rời Tháp")
    _expect(exits.size() == 1, "spire arena has exactly one exit interaction")
    (exits[0].action as Callable).call()
    await physics_frame
    _expect(not game.in_instance() and player.open_world and not spire.running, "left the spire")
    _expect(game.npcs.filter(func(n: Dictionary) -> bool: return str(n.get("prompt", "")) == "Rời Tháp").is_empty(),
        "spire exit interaction removed")
    await create_timer(0.3).timeout
    _expect(root.find_children("EndgameArena*", "", true, false).is_empty(), "spire arena cleaned up")
    # Lưu / load spire_highest_floor.
    var saved: Dictionary = game._endgame_to_save()
    _expect(int(saved.get("spire_highest_floor", 0)) == 11, "spire_highest_floor saved (%s)" % saved.get("spire_highest_floor"))
    SaveSystem.enabled = true
    game._save_game()
    SaveSystem.enabled = false
    var on_disk: Dictionary = {}
    if FileAccess.file_exists(SaveSystem.path):
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.path))
        on_disk = parsed if parsed is Dictionary else {}
    _expect(int(on_disk.get("endgame", {}).get("spire_highest_floor", -1)) == 11, "save file has endgame.spire_highest_floor")
    spire.restore({})
    _expect(spire.highest_floor == 0 and spire.claimed.is_empty(), "old saves without endgame data default safely")
    spire.highest_floor = 10
    var stars_ten: int = stats.star_points
    spire.check_milestones()
    _expect(stats.star_points - stars_ten == 2, "floor 10 milestone: +2 star points")
    game._endgame_load(on_disk)
    _expect(spire.highest_floor == 11 and 10 in spire.claimed, "load restores floor and claimed milestones")
    _expect(int(game.instance_dungeon.difficulty_clear_count("lighthouse", "elite")) == 1, "load restores difficulty clears")
    # Lên đỉnh: mọi mốc còn lại thưởng đúng một lần (Rương UR, hào quang).
    var core_before: int = stats.count_of("aether_core")
    var stars_top: int = stats.star_points
    spire.highest_floor = 100
    var lines: Array[String] = spire.check_milestones()
    _expect(not lines.is_empty() and spire.claimed.size() == 6, "all six milestones claimed")
    _expect(stats.star_points - stars_top == 2 + 3 + 3 + 4 + 6, "remaining milestone star points granted once")
    _expect(stats.count_of("aether_core") - core_before == 5, "UR chests granted (5 total)")
    _expect(spire.aura_tier == 2, "top aura unlocked")
    for id: String in ["spire_30", "spire_75", "spire_100"]:
        _expect(id in stats.achievements_done, "title achievement %s" % id)
    _expect(spire.check_milestones().is_empty() and stats.count_of("aether_core") - core_before == 5, "no milestone repeats")
    # Chết trong tháp → về cổng, giữ tầng cao nhất.
    _expect(spire.start(), "spire restarts from the next floor")
    await physics_frame
    _expect(spire.current_floor == 100, "restart clamps to the top floor")
    player.defeated.emit()
    for frame in 3:
        await physics_frame
    _expect(not spire.running and not game.in_instance(), "defeat in the spire returns to the gate")
    _expect(spire.highest_floor == 100, "highest floor kept after defeat")


func _foes(game: Node) -> Array:
    return game.enemies.filter(func(e: Variant) -> bool:
        return is_instance_valid(e) and not (e as PrototypeEnemy).dead and ((e as Node).has_meta("endgame_enemy") or (e as Node).has_meta("summoned_minion")))


func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[endgame_spire_difficulty] " + message)
