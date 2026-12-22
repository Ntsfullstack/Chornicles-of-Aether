extends SceneTree

var _failed := false
var _arena := Node3D.new()
var _player := PrototypePlayer.new()

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    seed(23)
    SaveSystem.enabled = false
    root.add_child(_arena)
    _arena.add_child(_player)
    _player.setup(Callable())
    _player.set_physics_process(false)
    _test_matchups()
    _test_marks()
    _test_reactions()
    _test_shield()
    _test_saved_build()
    await _test_combat_paths()
    await process_frame
    _arena.free()
    if not _failed:
        print("[elements] 64 hệ số, 7 phản ứng hai chiều, combo runtime 5 class, dấu, khiên và save cũ/mới đạt")
    quit(1 if _failed else 0)

func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failed = true
        push_error(message)

func _near(actual: float, expected: float, message: String) -> void:
    _expect(is_equal_approx(actual, expected), "%s. Nhận %.2f, cần %.2f" % [message, actual, expected])

func _enemy(at := Vector3.ZERO, rank := "normal", archetype := "bone_grunt") -> PrototypeEnemy:
    var enemy := PrototypeEnemy.new()
    enemy.position = at
    enemy.rank = rank
    enemy.archetype_id = archetype
    enemy.maximum_health = 500.0
    enemy.health = 500.0
    _arena.add_child(enemy)
    enemy.setup(_player)
    enemy.set_physics_process(false)
    return enemy

func _test_matchups() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Elements.DATA_PATH))
    var ids := ["none", "metal", "wood", "water", "fire", "earth", "light", "dark"]
    var matchups := [
        ["n", "n", "n", "n", "n", "n", "n", "n"],
        ["n", "s", "a", "n", "d", "n", "n", "n"],
        ["n", "d", "s", "n", "n", "a", "n", "n"],
        ["n", "n", "n", "s", "a", "d", "n", "n"],
        ["n", "a", "n", "d", "s", "n", "n", "n"],
        ["n", "n", "d", "a", "n", "s", "n", "n"],
        ["n", "n", "n", "n", "n", "n", "s", "a"],
        ["n", "n", "n", "n", "n", "n", "a", "s"],
    ]
    var names := {"n": "neutral", "s": "same", "a": "advantage", "d": "disadvantage"}
    _expect(data["elements"].size() == ids.size(), "Sai số hành trong dữ liệu")
    for a in ids.size():
        for b in ids.size():
            var relation: String = names[matchups[a][b]]
            _expect(Elements.relation(ids[a], ids[b]) == relation, "Sai quan hệ %s / %s" % [ids[a], ids[b]])
            _near(Elements.multiplier(ids[a], ids[b]), float(data["relations"][relation]), "%s / %s" % [ids[a], ids[b]])

func _test_marks() -> void:
    var enemy := _enemy(Vector3(20, 0, 0))
    Elements.apply_hit(enemy, "fire", 0.0, _player)
    Elements.tick(enemy, 6.1)
    _near(enemy.health, 482.0, "Bỏng trừ máu sáu nhịp")
    _expect(not Elements.marked(enemy.element_state, "fire"), "Dấu hết sau sáu giây")
    Elements.apply_hit(enemy, "water", 0.0, _player)
    _near(Elements.movement_scale(enemy), 0.85, "Ướt làm chậm 15%")
    enemy.element_state.clear()
    for i in 3:
        Elements.apply_hit(enemy, "metal", 0.0, _player)
        _expect(Elements.is_stunned(enemy.element_state) == (i == 2), "Kim chỉ choáng ở lần ba")
    _near(float(enemy.element_state["stun"]), 1.0, "Choáng Kim một giây")
    Elements.tick(enemy, 1.01)
    _expect(not Elements.is_stunned(enemy.element_state), "Hết choáng Kim")
    for rank: String in ["normal", "elite", "boss"]:
        enemy.rank = rank
        enemy.element_state.clear()
        Elements.apply_hit(enemy, "wood", 0.0, _player)
        _near(Elements.movement_scale(enemy), 0.0 if rank == "normal" else 1.0, "Miễn rễ của " + rank)
    enemy.rank = "normal"
    enemy.element_state.clear()
    Elements.apply_hit(enemy, "earth", 0.0, _player)
    _near(float(Elements.apply_hit(enemy, "none", 20.0)["damage"]), 15.0, "Giáp đá giảm sát thương")
    Elements.apply_hit(enemy, "dark", 0.0, _player)
    _near(float(Elements.apply_hit(enemy, "none", 20.0)["damage"]), 16.0, "Ăn mòn làm yếu giáp đá")
    Elements.apply_hit(enemy, "none", 70.0)
    _expect(not Elements.marked(enemy.element_state, "earth") and Elements.is_stunned(enemy.element_state), "Đòn nặng phá Giáp đá")
    Elements.apply_hit(enemy, "light", 0.0, _player)
    Elements.apply_hit(enemy, "light", 0.0, _player)
    _near(float(Elements.apply_hit(enemy, "none", 20.0)["damage"]), 22.0, "Soi sáng thêm 10%")

func _test_reactions() -> void:
    var center := _enemy()
    var wet := _enemy(Vector3(2, 0, 0))
    var dry := _enemy(Vector3(3, 0, 0))
    var far := _enemy(Vector3(4.1, 0, 0))
    Elements.apply_hit(wet, "water", 0.0, _player)
    Elements.apply_hit(far, "water", 0.0, _player)
    _reaction(center, "water", "metal", "chain_lightning")
    _near(wet.health, 487.0, "Điện lan sang quái Ướt trong 4m")
    _near(dry.health, 500.0, "Điện lan bỏ qua quái khô")
    _near(far.health, 500.0, "Điện lan bỏ qua quái ngoài 4m")
    _reaction(center, "fire", "wood", "wildfire")
    _near(dry.health, 490.0, "Cháy lan gây sát thương gần")
    _expect(Elements.marked(dry.element_state, "fire"), "Cháy lan đặt Bỏng lên quái gần")
    _near(far.health, 500.0, "Cháy lan giữ bán kính")
    _reaction(center, "water", "fire", "steam")
    _expect(Elements.attack_misses(center.element_state), "Hơi nước làm đòn quái trượt")
    Elements.tick(center, 2.01)
    _expect(not Elements.attack_misses(center.element_state), "Hơi nước hết mù sau hai giây")
    _reaction(center, "earth", "water", "mud")
    _near(Elements.movement_scale(dry), 0.6, "Bùn chậm quái khác 40%")
    _near(Elements.movement_scale(far), 0.85, "Quái ngoài vùng bùn chỉ chịu Ướt")
    var shatter := _reaction(center, "earth", "metal", "shatter")
    _near(float(shatter["damage"]), 40.0, "Vỡ giáp nhân đôi một đòn")
    _expect(not Elements.marked(center.element_state, "earth"), "Vỡ giáp xoá Giáp đá")
    _near(float(Elements.apply_hit(center, "none", 20.0)["damage"]), 20.0, "Đòn sau Vỡ giáp trở về bình thường")
    _player.health = 80.0
    _reaction(center, "wood", "water", "growth")
    _near(_player.health, 88.0, "Sinh trưởng hồi máu người chơi")
    center.element_state.clear()
    Elements.apply_hit(center, "earth", 0.0, _player)
    Elements.apply_hit(center, "light", 0.0, _player)
    var purify := Elements.apply_hit(center, "dark", 20.0, _player)
    _expect(purify["reaction_id"] == "purify" and not Elements.marked(center.element_state, "earth"), "Tịnh hoá xoá buff Giáp đá")
    _near(float(purify["damage"]), 33.0, "Tịnh hoá nhận hệ số Soi sáng")
    center.element_state.clear()
    var first := Elements.apply_hit(center, "metal", 20.0, _player)
    var wrong_pair := Elements.apply_hit(center, "dark", 20.0, _player)
    _expect(first["reaction"] == "" and wrong_pair["reaction"] == "", "Không phản ứng khi thiếu dấu tương ứng")
    var aliases := [
        ["water", "metal", "chain_lightning"], ["fire", "wood", "wildfire"],
        ["water", "fire", "steam"], ["earth", "water", "mud"],
        ["wood", "water", "growth"], ["earth", "metal", "shatter"],
        ["dark", "light", "purify"],
    ]
    for pair: Array in aliases:
        var forward := _reaction(center, str(pair[0]), str(pair[1]), str(pair[2]))
        _expect(forward["reaction_id"] == str(pair[2]), "Phản ứng thuận " + str(pair[2]))
        var reverse := _reaction(center, str(pair[1]), str(pair[0]), str(pair[2]))
        _expect(reverse["reaction_id"] == str(pair[2]), "Alias đảo " + str(pair[2]))

func _reaction(target: PrototypeEnemy, mark: String, element: String, id: String) -> Dictionary:
    target.element_state.clear()
    Elements.apply_hit(target, mark, 0.0, _player)
    var hit := Elements.apply_hit(target, element, 20.0, _player)
    _expect(hit["reaction_id"] == id and not str(hit["reaction"]).is_empty(), "Thiếu phản ứng " + id)
    return hit

func _test_shield() -> void:
    var boss := _enemy(Vector3(32, 0, 0), "boss", "stone_sentinel")
    _expect(boss.combat_element() == "light", "Boss pha 1 hành Quang")
    boss.take_damage(180.0, Vector3.ZERO, false, "none", _player)
    _expect(boss.boss_phase == 2 and boss.element_shield.get("element") == "metal", "Boss pha 2 có khiên Kim")
    var before := boss.health
    var neutral := Elements.apply_hit(boss, "water", 20.0, _player)
    var counter := Elements.apply_hit(boss, "fire", 20.0, _player)
    _near(float(neutral["shield_damage"]), 4.0, "Hành khác gây 20% lên khiên")
    _near(float(counter["shield_damage"]), 20.0, "Hỏa gây 100% lên khiên Kim")
    boss.take_damage(96.0, Vector3.ZERO, false, "fire", _player)
    _expect(boss.element_shield.is_empty() and Elements.is_stunned(boss.element_state), "Vỡ khiên choáng")
    _near(boss.health, before, "Khiên chặn máu của đòn phá")
    _near(float(boss.element_state["stun"]), 3.0, "Khiên choáng ba giây")
    _near(float(Elements.apply_hit(boss, "none", 20.0)["damage"]), 25.0, "Vỡ khiên nhận thêm 25%")
    Elements.tick(boss, 3.01)
    _near(float(Elements.apply_hit(boss, "none", 20.0)["damage"]), 20.0, "Hết cộng sát thương sau ba giây")
    boss.take_damage(180.0, Vector3.ZERO, false, "none", _player)
    _expect(boss.boss_phase == 3 and boss.combat_element() == "dark", "Boss pha 3 đổi Ám")

func _test_saved_build() -> void:
    var old_path := SaveSystem.path
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-elements-%d.json" % OS.get_process_id())
    SaveSystem.enabled = true
    SaveSystem.save({"stats": {"character_id": "mage", "level": 2}})
    var stats := CharacterStats.new()
    stats.from_dict(SaveSystem.load_data().get("stats", {}))
    _expect(stats.level == 2 and stats.attack_element() == "fire", "Save cũ nhận hành class")
    _expect(SkillDB.element_for("aether_beam", "mage") == "light", "Tia Aether mang hành Quang")
    _expect(SkillDB.element_for("frost_ring", "mage") == "water", "Vòng Băng mang hành Thủy")
    stats.weapon_element = "metal"
    SaveSystem.save({"stats": stats.to_dict()})
    var loaded := CharacterStats.new()
    loaded.from_dict(SaveSystem.load_data().get("stats", {}))
    _expect(loaded.attack_element() == "metal", "Save mới giữ hành vũ khí")
    SaveSystem.wipe()
    SaveSystem.path = old_path
    SaveSystem.enabled = false

func _test_combat_paths() -> void:
    var enemy := _enemy(Vector3(45, 0, 0), "normal", "bone_grunt")
    var prior := enemy.health
    var hits := 0
    while not enemy.dead and hits < 40:
        enemy.take_damage(20.0, Vector3.ZERO, false, "none", _player)
        hits += 1
    var baseline_hits := ceili(prior / 20.0)
    _expect(absf(float(hits - baseline_hits)) / baseline_hits <= 0.1, "Đòn trung tính giữ số đòn hạ quái trong 10%")

    _player.element_state.clear()
    _player.stats = null
    _player.health = 100.0
    _player.take_damage(10.0, Vector3.ZERO, "fire", enemy)
    _near(_player.health, 90.0, "Đòn quái ghi sát thương lên người chơi")
    _expect(Elements.marked(_player.element_state, "fire"), "Đòn quái đặt dấu lên người chơi")
    _player.element_state.clear()
    var stats := CharacterStats.new()
    stats.configure_character("rogue")
    stats.attributes["agi"] = 0
    _player.bind_stats(stats)
    var before := _player.health
    var taken := _player.take_damage(10.0, Vector3.ZERO, "earth", enemy)
    _near(before - _player.health, taken, "Đường nhận sát thương quái trả lượng HP mất")
    _near(taken, stats.incoming_damage(15.0, 1.0, false), "Thổ khắc người chơi Thủy trước khi tính giáp")

    var training_target := _enemy(Vector3(0, 0, -2))
    _player.target_provider = func(): return training_target
    _player.attack()
    await create_timer(0.25).timeout
    _expect(Elements.marked(training_target.element_state, "water"), "Đòn thường dùng hành class")
    training_target.element_state.clear()
    stats.configure_character("mage")
    stats.skill_levels["aether_beam"] = 1
    stats.equip_skill_two("aether_beam")
    _player.refresh_stats(true)
    _player.skill(1)
    await create_timer(0.32).timeout
    _expect(Elements.marked(training_target.element_state, "light"), "KN2 Tia Aether đặt dấu Quang")
    await _test_class_combos(training_target)

func _test_class_combos(target: PrototypeEnemy) -> void:
    var cases := [
        ["rogue", "whirlwind", 1, "water", "metal", "chain_lightning", false],
        ["knight", "shield_bash", 0, "earth", "metal", "shatter", true],
        ["knight", "shield_bash", 0, "metal", "earth", "shatter", false],
        ["mage", "frost_ring", 1, "water", "fire", "steam", true],
        ["mage", "frost_ring", 1, "fire", "water", "steam", false],
        ["ranger", "multi_shot", 1, "wood", "fire", "wildfire", false],
        ["barbarian", "heavy_chop", 0, "earth", "metal", "shatter", false],
    ]
    _player.enemies_provider = func(): return [target]
    var hits: Array[Dictionary] = []
    target.element_hit_number.connect(func(_amount: int, _at: Vector3, _crit: bool, hit: Dictionary): hits.append(hit))
    for item: Array in cases:
        var character_id: String = item[0]
        var skill_id: String = item[1]
        var button: int = item[2]
        var skill_first: bool = item[6]
        var stats := CharacterStats.new()
        stats.configure_character(character_id)
        stats.skill_levels[skill_id] = 1
        if character_id == "ranger":
            stats.equip_skill_two(skill_id)
        _player.bind_stats(stats)
        _player.element_state.clear()
        _player.cooldowns.clear()
        _player.attack_cooldown = 0.0
        target.element_state.clear()
        target.health = target.maximum_health
        hits.clear()
        _expect(_player.active_skill_ids[button] == skill_id, character_id + " gắn đúng ô kỹ năng")
        if skill_first:
            _player.skill(button)
        else:
            _player.attack()
        await create_timer(0.3).timeout
        _expect(Elements.marked(target.element_state, item[3]), character_id + " đặt dấu " + str(item[3]))
        _player.attack_cooldown = 0.0
        if character_id == "mage" and skill_first:
            _player.skill(0)
        elif skill_first:
            _player.attack()
        else:
            _player.skill(button)
        await create_timer(0.3).timeout
        var hit: Dictionary = hits.back() if hits.size() == 2 else {}
        _expect(hit.get("element") == item[4] and hit.get("reaction_id") == item[5],
            "%s %s → %s kích %s trong runtime" % [character_id, item[3], item[4], item[5]])
