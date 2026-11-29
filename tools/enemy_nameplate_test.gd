extends SceneTree

var _failed: bool = false

func _initialize() -> void:
    _run.call_deferred()

func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[enemy_nameplate] " + message)

func _run() -> void:
    var arena: Node3D = Node3D.new()
    root.add_child(arena)
    var player: PrototypePlayer = PrototypePlayer.new()
    arena.add_child(player)
    player.setup(Callable())
    player.set_physics_process(false)
    player.global_position = Vector3.ZERO
    for entry: Array in [["bone_grunt", "normal"], ["orc_chief", "elite"], ["stone_sentinel", "boss"]]:
        var enemy: PrototypeEnemy = PrototypeEnemy.new()
        arena.add_child(enemy)
        enemy.configure_archetype(str(entry[0]), 7, str(entry[1]))
        enemy.build_body()
        enemy.setup(player)
        enemy.set_physics_process(false)
        var label: Label3D = enemy.nameplate
        _expect(label != null, str(entry[0]) + " has no nameplate")
        _expect(label.text.contains(enemy.enemy_name) and label.text.contains("Lv 7"),
            str(entry[0]) + " nameplate text is wrong: " + (label.text if label != null else "<none>"))
        if entry[1] == "elite":
            _expect(label.text.contains("★") and label.modulate.g > label.modulate.b, "elite style is missing")
        if entry[1] == "boss":
            _expect(label.modulate.r > label.modulate.g, "boss style is missing")
        player.global_position = enemy.global_position
        enemy._update_nameplate()
        _expect(label.visible, str(entry[0]) + " hidden while nearby")
        player.global_position = enemy.global_position + Vector3(30.0, 0.0, 0.0)
        enemy._update_nameplate()
        _expect(not label.visible, str(entry[0]) + " visible at a distance")
        player.global_position = enemy.global_position + Vector3(20.0, 0.0, 0.0)
        enemy.mark_targeted()
        enemy._update_nameplate()
        _expect(label.visible, str(entry[0]) + " did not reveal while targeted")
        enemy.dead = true
        enemy._update_nameplate()
        _expect(not label.visible, str(entry[0]) + " remained visible after death")
        enemy.free()
    print("[enemy_nameplate] normal, elite, boss text, distance, target reveal and death checked")
    arena.free()
    quit(1 if _failed else 0)
