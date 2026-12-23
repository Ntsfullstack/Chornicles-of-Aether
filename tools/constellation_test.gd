extends SceneTree

var _failed: bool = false


func _initialize() -> void:
    SaveSystem.enabled = false  # Save v2: không đọc/ghi account_save.json thật (Cộng Hưởng) → test tất định
    _run.call_deferred()


func _run() -> void:
    _test_progression()
    _test_board()
    _test_major_effects()
    await _test_layout(Vector2i(1280, 720))
    await _test_layout(Vector2i(1920, 1080))
    if not _failed:
        print("[constellation_test] PASS · 168 sao, chi phí, hiệu ứng, save cũ/mới, UI 1280×720 và 1920×1080")
    quit(int(_failed))


func _test_progression() -> void:
    var stats: CharacterStats = CharacterStats.new()
    var gained: int = stats.add_exp(100000)
    _expect(gained == 9 and stats.star_points == 9, "one point per level")
    stats.add_item(ItemDB.get_item(stats.breakthrough_item()), stats.breakthrough_cost())
    _expect(stats.breakthrough() and stats.star_points == 12, "three points per breakthrough")
    _expect(not stats.breakthrough() and stats.star_points == 12, "failed breakthrough gave points")
    stats.from_dict({"level": 10, "realm_index": 1})
    _expect(stats.star_points == 12, "legacy grant")
    _expect(stats.unlock_star("owl", 0), "spend migrated points")
    var migrated: Dictionary = JSON.parse_string(JSON.stringify(stats.to_dict()))
    stats.from_dict(migrated)
    _expect(stats.star_points == 11 and stats.constellation_count("owl") == 1, "migrated points regranted")
    stats.from_dict({"level": 37})
    _expect(stats.star_points == 45, "legacy realm inference")


func _test_board() -> void:
    var total: int = 0
    for id: String in ConstellationDB.IDS:
        var stars: Array[Dictionary] = ConstellationDB.stars(id)
        var def: Dictionary = ConstellationDB.definition(id)
        total += stars.size()
        _expect(stars.size() == 21 and stars == ConstellationDB.stars(id), "fixed constellation data")
        for i: int in stars.size():
            var star: Dictionary = stars[i]
            var position: Vector2 = star.position
            _expect(position.clamp(Vector2.ZERO, Vector2.ONE) == position, "position outside canvas")
            _expect(star.major == (i == 20), "major must be last")
            var expected: String = def.major_stat if i == 20 else def.main if i % 2 == 0 else def.secondary
            _expect(star.stat == expected, "stat order")
    _expect(total == 168, "star count")

    var stats: CharacterStats = CharacterStats.new()
    stats.star_points = 24
    var old_atk: float = stats.derived().atk
    _expect(not stats.unlock_star("lion", 1) and not stats.unlock_star("invalid", 0), "invalid unlock")
    _expect(stats.unlock_star("lion", 0), "first unlock")
    _expect(stats.star_points == 23 and stats.derived().atk == old_atk + 1.0, "minor cost and effect")
    _expect(not stats.unlock_star("lion", 0), "repeated unlock")
    for i: int in range(1, 20):
        _expect(stats.unlock_star("lion", i), "ordered minor unlock")
    _expect(stats.star_points == 4 and not stats.unlock_star("lion", 20), "major requires five points")
    stats.star_points = 5
    old_atk = stats.derived().atk
    _expect(stats.unlock_star("lion", 20), "major unlock")
    _expect(stats.derived().atk == roundf(old_atk * 1.12), "lion major effect")
    var restored: CharacterStats = CharacterStats.new()
    restored.from_dict(JSON.parse_string(JSON.stringify(stats.to_dict())))
    _expect(restored.constellation_count("lion") == 21 and restored.star_points == 0, "save round trip")
    _expect(restored.derived().atk == stats.derived().atk, "restored major effect")


func _test_major_effects() -> void:
    for id: String in ConstellationDB.IDS:
        var stats: CharacterStats = CharacterStats.new()
        stats.from_dict({"stars": {id: 20}, "star_points": 5})
        var before: Dictionary = stats.derived()
        var damage: float = stats.incoming_damage(10000.0, 1.0, false)
        var cooldown: float = stats.skill_cooldown(10.0)
        _expect(stats.unlock_star(id, 20), id + " major unlock")
        var after: Dictionary = stats.derived()
        match id:
            "bear":
                _expect(after.hp == roundf(before.hp * 1.12), "bear max hp")
            "turtle":
                _expect(absf(stats.incoming_damage(10000.0, 1.0, false) - damage * 0.92) < 1.0, "turtle incoming damage")
            "owl":
                _expect(is_equal_approx(after.mana_regen, before.mana_regen * 1.25), "owl mana regen")
            "eagle":
                _expect(is_equal_approx(after.crit_dmg, before.crit_dmg * 1.30), "eagle crit damage")
            "fox":
                _expect(is_equal_approx(stats.skill_cooldown(10.0), cooldown * 0.85), "fox skill cooldown")
                _expect(is_equal_approx(after.move_speed, 1.05), "fox move speed")
            "dragon":
                _expect(is_equal_approx(stats.elemental_bonus("fire"), 0.05), "dragon elemental damage")
                _expect(is_equal_approx(stats.constellation_bonus("reaction_power"), 20.0), "dragon reaction power")
            "deer":
                _expect(is_equal_approx(after.healing_power, before.healing_power * 1.20), "deer healing")


func _test_layout(resolution: Vector2i) -> void:
    var viewport: SubViewport = SubViewport.new()
    viewport.size = resolution
    root.add_child(viewport)
    var host: Control = Control.new()
    viewport.add_child(host)
    host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var stats: CharacterStats = CharacterStats.new()
    stats.star_points = 1
    var menu: CharacterMenu = CharacterMenu.open(host, stats, Callable(), 5)
    await process_frame
    await process_frame
    var frame: Rect2 = Rect2(Vector2.ZERO, Vector2(resolution))
    var cards: Array[Node] = menu.find_children("Constellation_*", "Button", true, false)
    _expect(cards.size() == 8, "eight cards")
    for card: Button in cards:
        _expect(frame.encloses(card.get_global_rect()) and card.size.y >= 88.0, "visible touch card at %s" % resolution)
    var canvas: Control = menu.find_child("ConstellationCanvas", true, false)
    _expect(frame.encloses(canvas.get_global_rect()) and canvas.size.y >= 200.0, "visible canvas at %s" % resolution)
    var badge: Panel = menu._tab_buttons[5].get_node("Badge")
    _expect(badge.visible and frame.encloses(badge.get_global_rect()), "visible point badge")
    var eagle: Button = menu.find_child("Constellation_eagle", true, false)
    eagle.pressed.emit()
    var unlock: Button = menu.find_child("UnlockStar", true, false)
    _expect(frame.encloses(unlock.get_global_rect()) and unlock.size.y >= 88.0, "visible touch unlock at %s" % resolution)
    unlock.pressed.emit()
    await process_frame
    _expect(stats.constellation_count("eagle") == 1 and not badge.visible, "selection, unlock and badge refresh")
    viewport.queue_free()
    await process_frame


func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[constellation_test] FAIL " + message)
