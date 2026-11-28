extends SceneTree
## Review hiển thị hệ thuộc tính (CẦN cửa sổ):
##   godot --path . --resolution 1920x1080 --script res://tools/_review_elements.gd -- <thư_mục>

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(path: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(path)
    print("[review] ", path)

func _alive(s: Node) -> Array:
    return s.enemies.filter(func(e): return is_instance_valid(e) and not e.dead)

func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    root.get_node("/root/Router")._busy = true
    var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(s)
    await create_timer(1.5).timeout
    var foes := _alive(s)
    var e: PrototypeEnemy = foes[0]
    s.player.global_position = e.global_position + Vector3(0, 0, 3.2)
    await create_timer(0.6).timeout
    # Thủy (đánh dấu Ướt) rồi Kim -> Điện lan; sau đó Hỏa khắc… tuỳ hành quái.
    e.take_damage(6.0, s.player.global_position, false, "water", s.player)
    await create_timer(0.25).timeout
    await _shot(out.path_join("1_mark_water.png"))
    e.take_damage(8.0, s.player.global_position, false, "metal", s.player)
    await create_timer(0.15).timeout
    await _shot(out.path_join("2_reaction_chain.png"))
    await create_timer(0.8).timeout
    print("[review] enemy element=", e.combat_element())
    var adv := ""
    for el in ["metal", "wood", "water", "fire", "earth", "light", "dark"]:
        if Elements.relation(el, e.combat_element()) == "advantage":
            adv = el
    if adv != "":
        e.take_damage(7.0, s.player.global_position, false, adv, s.player)
        await create_timer(0.15).timeout
        await _shot(out.path_join("3_advantage.png"))
    await create_timer(0.8).timeout
    # Boss có khiên.
    s.quest_manager.from_dict({"rewarded": true})
    s._enter_dungeon()
    await create_timer(1.0).timeout
    for room in 2:
        for g in s.enemies.filter(func(x): return is_instance_valid(x) and bool(x.get_meta("dungeon_enemy", false))):
            g.take_damage(99999.0, s.player.global_position)
        await create_timer(1.2).timeout
    await create_timer(2.5).timeout
    var boss: Array = s.enemies.filter(func(x): return is_instance_valid(x) and x.rank == "boss")
    if boss.is_empty():
        print("[review] no boss")
        quit()
        return
    var b: PrototypeEnemy = boss[0]
    b.take_damage(b.maximum_health * 0.4, s.player.global_position)
    await create_timer(1.5).timeout
    print("[review] boss phase=", b.boss_phase, " shield=", b.element_shield, " el=", b.combat_element())
    await _shot(out.path_join("4_boss_shield.png"))
    b.take_damage(10.0, s.player.global_position, false, "water", s.player)
    await create_timer(0.15).timeout
    await _shot(out.path_join("5_boss_shield_resist.png"))
    for i in 12:
        if b.element_shield.is_empty():
            break
        b.take_damage(40.0, s.player.global_position, false, "fire", s.player)
        await create_timer(0.05).timeout
    await create_timer(0.1).timeout
    await _shot(out.path_join("6_boss_shield_broken.png"))
    quit()
