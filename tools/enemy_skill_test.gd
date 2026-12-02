extends SceneTree

const Route := preload("res://tools/dungeon_test_route.gd")

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    SaveSystem.enabled = false
    var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(scene)
    scene.quest_manager.from_dict({"rewarded": true})
    scene._enter_dungeon()
    Route.clear_guards(scene)
    Route.enter_large_room(scene)
    Route.clear_guards(scene)
    Route.enter_boss_room(scene)
    var bosses: Array = scene.enemies.filter(func(enemy: PrototypeEnemy): return enemy.rank == "boss")
    if bosses.size() != 1:
        _fail("Boss missing")
        return
    var boss: PrototypeEnemy = bosses[0]
    var player: PrototypePlayer = scene.player
    boss.set_physics_process(false)
    player.set_physics_process(false)
    player.stats = null
    player.invulnerable_time = 0.0
    var warned: Array[String] = []
    var landed: Array[String] = []
    boss.skill_telegraph_started.connect(func(id: String, _windup: float, _radius: float): warned.append(id))
    boss.skill_damage_applied.connect(func(id: String, _amount: float): landed.append(id))
    var boss_at := boss.global_position
    for id in ["ground_slam", "summon_guards", "dark_rain"]:
        var hp := player.health
        player.global_position = boss_at + Vector3(0, 0, 2.0)
        if not boss.force_skill(id) or not is_instance_valid(boss.skill_telegraph):
            _fail("Missing telegraph for %s" % id)
            return
        var windup := boss.skill_windup
        boss._process_skill(windup * 0.5)
        if player.health != hp or not is_instance_valid(boss.skill_telegraph):
            _fail("Damage arrived before the windup ended")
            return
        if id == "dark_rain":
            player.global_position += Vector3(5, 0, 0)
        boss._process_skill(windup)
        boss._process_skill(0.01)
        if id == "ground_slam" and player.health >= hp:
            _fail("The phase-1 hit dealt no damage inside its warning")
            return
        if id == "summon_guards":
            if scene.enemies.filter(func(enemy: PrototypeEnemy): return enemy.has_meta("boss_guard")).size() != 2:
                _fail("Phase 2 did not summon exactly two guards")
                return
        if id == "dark_rain" and player.health != hp:
            _fail("Leaving the warning during windup still dealt damage")
            return
        if id == "ground_slam":
            boss._apply_damage(boss.health - boss.maximum_health * 0.6, false)
        elif id == "summon_guards":
            boss._apply_damage(boss.health - boss.maximum_health * 0.25, false)
    if warned != ["ground_slam", "summon_guards", "dark_rain"] or landed != ["ground_slam"] or boss.boss_phase != 3:
        _fail("Unexpected telegraph or damage events")
        return
    print("[enemy_skill] phases=1,2,3 telegraph_before_damage=true two_guards=true dodged=true")
    quit(0)

func _fail(message: String) -> void:
    push_error(message)
    quit(1)
