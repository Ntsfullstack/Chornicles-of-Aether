extends SceneTree
## Rạn Nứt Aether (B4): mở khóa Cấp 15, ván 5 phòng (3 quái nhanh + Tinh Anh + Boss Biến Thể) theo theme
## 9 hầm, chọn 1/3 Chúc Phúc sau mỗi phòng, hiệu ứng áp trong ván và gỡ sạch sau ván, thưởng vào túi,
## thoát giữa chừng / chết giữa chừng về cổng không mất đồ, đấu trường được dọn khi rời.

const GameScene = preload("res://prototype/prototype_main.tscn")

var failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("aether-rift-test-%d.json" % OS.get_process_id())
    var game: Node = GameScene.instantiate()
    root.add_child(game)
    await process_frame
    await process_frame
    var rift: Node = game.aether_rift
    var stats: CharacterStats = game.char_stats
    var player: PrototypePlayer = game.player
    _expect(rift != null, "rift node created")
    # --- Dữ liệu chúc phúc ---
    var groups: Dictionary = {}
    for id: String in rift.blessings:
        var group: String = str(rift.blessings[id]["group"])
        groups[group] = int(groups.get(group, 0)) + 1
    _expect(rift.blessings.size() >= 24, "at least 24 blessings (%d)" % rift.blessings.size())
    _expect(groups.size() == 4 and groups.values().all(func(n: int) -> bool: return n >= 5), "4 blessing groups with >=5 each %s" % groups)
    for id: String in rift.blessings:
        var def: Dictionary = rift.blessings[id]
        if def["group"] == "cursed":
            _expect(is_equal_approx(float(def.get("attack", 0.0)), 0.45) and is_equal_approx(float(def.get("hp_scale", 1.0)), 0.8),
                "cursed %s is +45%% dmg / -20%% HP" % id)
    # --- Mở khóa ---
    stats.level = 10
    stats.invalidate_derived()
    if not rift.story_flag_set():
        _expect(not rift.unlocked(), "locked below level 15 without story flag")
        rift.open_gate()
        _expect(not rift.running, "gate refuses to open while locked")
    if game.has_method("_story_set_flag") and not rift.story_flag_set():
        game.call("_story_set_flag", "aether_rift_unlocked", true)
        _expect(rift.story_flag_set() and rift.unlocked(), "story flag unlocks the rift below level 15")
        game.call("_story_set_flag", "aether_rift_unlocked", false)
    stats.level = 30
    stats.invalidate_derived()
    player.refresh_stats(true)
    _expect(rift.unlocked(), "unlocked at level 15+")
    var base_hp: float = float(stats.derived().hp)
    # --- Ván đầy đủ 5 phòng ---
    var before_points: int = stats.count_of("rift_point")
    var before_stone: int = stats.count_of("reforge_stone")
    var before_tome: int = stats.count_of("martial_tome_fragment")
    var before_ur: int = _ur_fragments(stats)
    var gate_spot: Vector3 = player.global_position
    _expect(rift.start_run(7), "run starts")
    await physics_frame
    _expect(game.in_instance() and game.instance_dungeon.active(), "rift counts as instance")
    _expect(not player.open_world, "player inside arena (closed world)")
    _expect(rift.rooms.size() == 5, "5 rooms")
    var types: Array = rift.rooms.map(func(r: Dictionary) -> String: return str(r["type"]))
    _expect(types.count("swarm") == 3 and types.count("elite") == 1 and types.count("boss") == 1 and types[4] == "boss",
        "3 quick + 1 elite + 1 variant boss last: %s" % [types])
    var themes: Array = rift.rooms.map(func(r: Dictionary) -> String: return str(r["theme"]))
    var valid_themes: Array = rift.config["themes"]
    var distinct: Dictionary = {}
    for theme: String in themes:
        distinct[theme] = true
        _expect(theme in valid_themes, "theme %s from the 9 Blender dungeons" % theme)
    _expect(distinct.size() == 5, "5 different dungeon themes in one run")
    var picks: Array[String] = ["cursed_blood", "nova_ult", "dodge_mana", "reaction_echo"]
    for index in 5:
        _expect(rift.room_index == index, "room %d active" % (index + 1))
        var foes: Array = _foes(game)
        _expect(not foes.is_empty(), "room %d spawned enemies" % (index + 1))
        for foe: PrototypeEnemy in foes:
            _expect(foe.enemy_level >= 30, "room %d enemies scale to player level (lv%d)" % [index + 1, foe.enemy_level])
        if types[index] == "elite":
            _expect(foes.any(func(e: PrototypeEnemy) -> bool: return e.rank == "elite"), "elite room has an elite")
        if types[index] == "boss":
            var bosses: Array = foes.filter(func(e: PrototypeEnemy) -> bool: return e.rank == "boss")
            _expect(bosses.size() == 1 and not str(bosses[0].get_meta("rift_variant", "")).is_empty(), "variant boss spawned")
            _expect(is_instance_valid(game.boss_frame), "boss frame shown")
        if index == 3:
            # Chúc phúc Tuyệt Kỹ Bùng Nổ (chọn ở phòng 2): tuyệt kỹ gây thêm vụ nổ quanh người.
            var target: PrototypeEnemy = foes[0]
            target.global_position = player.global_position + Vector3(1.2, 0.0, 0.0)
            var hp_before: float = target.health
            player.action_fired.emit("ultimate")
            _expect(target.health < hp_before, "nova_ult blessing deals extra damage on ultimate")
            var mana_before: float = player.energy
            player.energy = 0.0
            player.action_fired.emit("dodge")
            _expect(player.energy > 0.0, "dodge_mana blessing restores mana on dodge")
            player.energy = mana_before
        for foe: PrototypeEnemy in foes:
            if is_instance_valid(foe) and not foe.dead:
                foe.take_damage(foe.maximum_health * 10.0, player.global_position)
        for frame in 4:
            await physics_frame
        for other: Variant in _foes(game):
            (other as PrototypeEnemy).take_damage((other as PrototypeEnemy).maximum_health * 10.0, player.global_position)
        for frame in 3:
            await physics_frame
        if index < 4:
            _expect(rift.room_cleared, "room %d cleared" % (index + 1))
            _expect(rift.offers.size() == 3, "3 blessing offers after room %d" % (index + 1))
            var unique: Dictionary = {}
            for id: String in rift.offers:
                unique[id] = true
            _expect(unique.size() == 3, "offers are distinct")
            _expect(is_instance_valid(rift.popup), "blessing popup shown")
            rift.choose_blessing(picks[index])
            await physics_frame
            _expect(picks[index] in rift.picked, "picked %s" % picks[index])
            if index == 0:
                var buff: Dictionary = player.food_buffs.get("rift_blessings", {})
                _expect(is_equal_approx(float(buff.get("effect", {}).get("attack", 0.0)), 0.45), "cursed +45% damage applied via buff")
                _expect(absf(player.max_health - base_hp * 0.8) < 1.0, "cursed -20%% max HP applied (%d vs %d)" % [player.max_health, base_hp])
                _expect(player._damage_bonus("") >= 1.44, "damage bonus includes the blessing")
    for frame in 3:
        await physics_frame
    _expect(not rift.running, "run finished after boss")
    _expect(rift.runs_completed == 1, "run counted as completed")
    _expect(not game.in_instance() and player.open_world, "back at the gate after the run")
    _expect(player.global_position.distance_to(gate_spot) < 6.0, "returned next to the rift gate")
    _expect(not player.food_buffs.has("rift_blessings"), "blessing buff removed after the run")
    _expect(absf(player.max_health - float(stats.derived().hp)) < 1.0, "max HP restored after the run")
    _expect(rift.picked.is_empty(), "blessings cleared")
    _expect(_foes(game).is_empty(), "no rift enemies left")
    _expect(not is_instance_valid(rift.arena), "arena freed")
    var gained_points: int = stats.count_of("rift_point") - before_points
    _expect(gained_points == 2 * 5 + 2 + 10, "rift points granted (%d)" % gained_points)
    _expect(stats.count_of("reforge_stone") - before_stone == 3, "reforge stones granted")
    _expect(stats.count_of("martial_tome_fragment") - before_tome == 3, "ancient tome pages granted")
    _expect(_ur_fragments(stats) - before_ur == 4, "UR forge fragments granted")
    await create_timer(0.3).timeout
    _expect(root.find_children("EndgameArena*", "", true, false).is_empty(), "arena nodes cleaned from the tree")
    # --- Thoát giữa chừng: về cổng, gỡ chúc phúc, giữ thưởng đã nhận ---
    var points_mid: int = stats.count_of("rift_point")
    _expect(rift.start_run(11), "second run starts")
    await physics_frame
    for foe: PrototypeEnemy in _foes(game):
        foe.take_damage(foe.maximum_health * 10.0, player.global_position)
    for frame in 4:
        await physics_frame
    _expect(rift.room_cleared, "second run room 1 cleared")
    rift.choose_blessing("cursed_frenzy")
    await physics_frame
    _expect(player.max_health < float(stats.derived().hp) - 1.0, "second run cursed HP applied")
    var exits: Array = game.npcs.filter(func(n: Dictionary) -> bool: return str(n.get("prompt", "")) == "Rời Rạn Nứt")
    _expect(exits.size() == 1, "rift room has one exit interaction")
    (exits[0].action as Callable).call()
    await physics_frame
    _expect(not game.in_instance() and player.open_world, "leaving mid-run returns to the gate")
    _expect(game.npcs.filter(func(n: Dictionary) -> bool: return str(n.get("prompt", "")) == "Rời Rạn Nứt").is_empty(),
        "rift exit interaction removed after leaving")
    _expect(not player.food_buffs.has("rift_blessings") and absf(player.max_health - float(stats.derived().hp)) < 1.0,
        "leaving mid-run removes blessing effects")
    _expect(stats.count_of("rift_point") - points_mid == 2, "rewards from the cleared room are kept")
    _expect(_foes(game).is_empty(), "no enemies after leaving mid-run")
    # --- Chết giữa chừng ---
    _expect(rift.start_run(12), "third run starts")
    await physics_frame
    player.defeated.emit()
    for frame in 3:
        await physics_frame
    _expect(not rift.running and not game.in_instance(), "defeat ends the run at the gate")
    # --- Lưu ---
    var saved: Dictionary = game._endgame_to_save()
    _expect(saved.has("rift") and int(saved["rift"]["clears"]) == 1 and int(saved["rift"]["runs"]) == 3, "rift stats saved %s" % [saved.get("rift")])
    rift.restore({})
    _expect(rift.runs_completed == 0, "old saves without rift data load safely")
    print("[aether_rift] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


func _foes(game: Node) -> Array:
    return game.enemies.filter(func(e: Variant) -> bool:
        return is_instance_valid(e) and not (e as PrototypeEnemy).dead and ((e as Node).has_meta("endgame_enemy") or (e as Node).has_meta("summoned_minion")))


func _ur_fragments(stats: CharacterStats) -> int:
    var total: int = 0
    for target: String in FragmentDB.specs():
        if target.ends_with("_ur"):
            total += stats.count_of("frag_" + target)
    return total


func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[aether_rift] " + message)
