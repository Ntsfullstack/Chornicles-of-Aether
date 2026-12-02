extends SceneTree
## Chơi thử đầu game (CẦN cửa sổ): godot --path . --resolution 1280x720 --script res://tools/_review_early_game.gd -- <dir> <class>
## Nhân vật mới cấp 1, đồ khởi đầu: đánh nghĩa địa làng (cấp 1) rồi trại cướp R1 (cấp 2). Không đánh thức cả bản đồ.
func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _shot(out: String, name: String) -> void:
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _fight(game: Node, out: String, label: String, seconds: float) -> void:
    var p: PrototypePlayer = game.player
    var t: float = 0.0
    var kills0: int = game.overworld_kills
    var lowest: float = p.health
    var deaths: int = 0
    var taken: float = 0.0
    var prev_hp: float = p.health
    var kill_at: Array[float] = []
    var last_kills: int = kills0
    var shot_taken: bool = false
    var skill_clock: float = 0.0
    while t < seconds:
        var target: Node3D = game._nearest_enemy()
        if target != null and target.global_position.distance_to(p.global_position) < 20.0:
            var to: Vector3 = target.global_position - p.global_position
            to.y = 0
            p.set_move_input(Vector2(to.x, to.z).normalized() if to.length() > 2.0 else Vector2.ZERO)
            if to.length() < 7.0:
                skill_clock -= 0.1
                if skill_clock <= 0.0:
                    skill_clock = 1.0
                    p.skill(0)
                    p.skill(1)
                p.attack()
                if not shot_taken:
                    shot_taken = true
                    await _shot(out, label + "_fight")
        else:
            p.set_move_input(Vector2.ZERO)
        if game.overworld_kills > last_kills:
            kill_at.append(snappedf(t, 0.1))
            last_kills = game.overworld_kills
        if p.health < prev_hp:
            taken += prev_hp - p.health
        if p.health > prev_hp + 50.0 and prev_hp < 30.0:
            deaths += 1
        prev_hp = p.health
        lowest = minf(lowest, p.health)
        await create_timer(0.1).timeout
        t += 0.1
    p.set_move_input(Vector2.ZERO)
    print("[early] %s kills=%d at=%s deaths=%d taken=%d (%.1f/s) lowest=%d/%d lv=%d" % [label, game.overworld_kills - kills0, str(kill_at), deaths, roundi(taken), taken / seconds, roundi(lowest), roundi(p.max_health), game.char_stats.level])
    for e in game.enemies:
        if is_instance_valid(e) and not e.dead and e.global_position.distance_to(p.global_position) < 25.0:
            print("[early]   near %s lv%d hp=%d/%d atk=%.0f" % [e.archetype_id, e.enemy_level, roundi(e.health), roundi(e.maximum_health), e.attack_damage])

func _run() -> void:
    var args: PackedStringArray = OS.get_cmdline_user_args()
    var out: String = args[0]
    var router: Node = root.get_node("/root/Router")
    router._busy = true
    if args.size() > 1:
        router.params = {"character_id": args[1]}
    var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(2.0).timeout
    print("[early] class=", game.selected_character_id, " hp=", game.player.max_health)
    await _shot(out, "e0_village")
    game.player.global_position = Vector3(15, 0.8, -10)
    await create_timer(1.0).timeout
    await _fight(game, out, "e1_graveyard", 45.0)
    await _shot(out, "e1_after")
    game.player.health = game.player.max_health
    game.player.global_position = Vector3(20, 2.5, -122)
    game._load_forest_floor()
    await create_timer(1.5).timeout
    await _fight(game, out, "e2_bandits", 60.0)
    await _shot(out, "e2_after")
    quit()
