extends RefCounted
## Advances existing combat tests to the next encounter with the normal room triggers.

static func clear_guards(game: Node) -> void:
    for guard: PrototypeEnemy in game.enemies.duplicate():
        if guard.has_meta("dungeon_enemy"):
            guard.take_damage(99999.0, game.player.global_position)

static func enter_large_room(game: Node) -> void:
    var player: PrototypePlayer = game.player
    var element := player.combat_element()
    for torch: Node3D in game.dungeon_root.torches:
        var at := torch.global_position + Vector3(0, 1, 1)
        player.element_strike.emit(at, Vector3.FORWARD, 3.0, false, element)
    player.global_position = game.dungeon_root.rooms["combat_large"].global_position + Vector3.UP
    player.velocity = Vector3.ZERO
    game._update_dungeon_room()

static func enter_boss_room(game: Node) -> void:
    var player: PrototypePlayer = game.player
    player.global_position = game.dungeon_root.boss_gate_position() + Vector3(0, 1, 0.8)
    game._update_dungeon_room()
    player.global_position = game.dungeon_root.rooms["boss"].global_position + Vector3(0, 1, 7.0)
    player.velocity = Vector3.ZERO
    game._update_dungeon_room()
