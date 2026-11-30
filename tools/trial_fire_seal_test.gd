extends SceneTree

const Game := preload("res://prototype/prototype_main.tscn")
var failed: bool = false

func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()

func _run() -> void:
    var game := Game.instantiate()
    root.add_child(game)
    var player: PrototypePlayer = game.player
    var stats: CharacterStats = game.char_stats
    var initial: Vector3 = player.global_position
    stats.level = 10
    stats.add_item(ItemDB.get_item("realm_seed"), 2)
    game._on_breakthrough_pressed()
    _expect(is_instance_valid(game._trial_enemy), "trial arena and mirror spawn")
    game._on_breakthrough_pressed()
    _expect(stats.realm_index == 0, "second press cannot win")
    player.receive_element_damage(player.max_health + 5.0)
    await process_frame
    _expect(not stats.breakthrough_trial_active and stats.realm_index == 0, "loss closes trial")
    _expect(stats.count_of("realm_seed") == 2 and player.global_position.distance_to(initial) < 0.5, "loss preserves item")
    game._on_breakthrough_pressed()
    var mirror: PrototypeEnemy = game._trial_enemy
    _expect(is_instance_valid(mirror), "retry respawns mirror")
    if is_instance_valid(mirror):
        mirror.take_damage(mirror.maximum_health + 1.0, player.global_position)
    await process_frame
    _expect(stats.realm_index == 1 and stats.count_of("realm_seed") == 1, "mirror advances realm")
    _expect(not is_instance_valid(game._trial_arena), "victory closes arena")
    game._talk_swamp_elf("swamp_elf_trader", "Thử Hỏa Ấn")
    _expect(player.can_use_mystic("fire_seal"), "elf teaches Hỏa Ấn")
    for id: String in ["forest_chest_02", "swamp_chest_02"]:
        var growth: StaticBody3D = game._growth_by_chest.get(id)
        _expect(is_instance_valid(growth), "vine collider " + id)
        if not is_instance_valid(growth):
            continue
        player.global_position = growth.global_position + Vector3(0, 0, 2.0)
        player._fire_seal_cooldown = 0.0
        _expect(player.activate_mystic_skill("fire_seal"), "cast Hỏa Ấn " + id)
        _expect(growth.collision_layer == 0 and not game._growth_by_chest.has(id), "chest cleared " + id)
    print("[trial_fire_seal] thua, thử lại, thắng, mở dây leo R1/R3")
    game.queue_free()
    await process_frame
    quit(1 if failed else 0)

func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[trial_fire_seal] " + message)
