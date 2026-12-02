extends SceneTree

const GAME: PackedScene = preload("res://prototype/prototype_main.tscn")
const RED := Color("#ff3b22")
const ORANGE := Color("#ffb51b")

var _failed: bool = false

func _initialize() -> void:
    _run.call_deferred()

func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[reach_ring] " + message)

func _run() -> void:
    SaveSystem.enabled = false
    var game: Node3D = GAME.instantiate()
    root.add_child(game)
    game.set_process(false)
    for enemy: PrototypeEnemy in game.enemies.duplicate():
        game._remove_enemy(enemy)

    var ground := StaticBody3D.new()
    var collider := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(50.0, 1.0, 50.0)
    collider.shape = box
    ground.position = Vector3(0.0, 99.5, 0.0)
    ground.add_child(collider)
    game.add_child(ground)

    var player: PrototypePlayer = game.player
    player.set_physics_process(false)
    player.stats.configure_character("ranger")
    player.stats.equip_new(ItemDB.get_item("dagger_traveler"))
    player.global_position = Vector3(0.0, 100.25, 0.0)
    var enemy: PrototypeEnemy = game._create_enemy(
        "bone_grunt", player.position + Vector3.FORWARD * 4.0, 1, "RangeTestEnemy", "test")
    if enemy == null:
        push_error("[reach_ring] failed to spawn enemy")
        game.queue_free()
        quit(1)
        return
    enemy.set_physics_process(false)
    var ring: MeshInstance3D = game.attack_range_ring
    var material := ring.material_override as ShaderMaterial

    await _update_ring()
    _expect(ring.visible and material.get_shader_parameter("ring_color") == RED, "out of reach should be red")
    _expect(not player.basic_attack_would_hit(enemy), "out of reach should miss")
    _expect(is_equal_approx(ring.global_position.y, 100.12), "ring should follow the ground below the enemy")

    enemy.global_position = player.global_position + Vector3.FORWARD * 1.2
    await _update_ring()
    _expect(ring.visible and material.get_shader_parameter("ring_color") == ORANGE, "facing within reach should be orange")
    _expect(player.basic_attack_would_hit(enemy), "facing within reach should hit")

    player.rotation.y = PI
    await _update_ring()
    # Sát người (trong thân + 0,9 m) thì luôn trúng, kể cả khi quay lưng.
    _expect(player.basic_attack_would_hit(enemy), "point blank should hit even facing away")
    player.rotation.y = 0.0
    enemy.global_position = player.global_position + Vector3.FORWARD * 2.1
    await _update_ring()
    _expect(player.basic_attack_would_hit(enemy), "facing within reach (outside point blank) should hit")
    player.rotation.y = PI
    await _update_ring()
    _expect(ring.visible and material.get_shader_parameter("ring_color") == RED, "facing away should be red")
    _expect(not player.basic_attack_would_hit(enemy), "facing away should miss")

    player.rotation.y = 0.0
    enemy.global_position = player.global_position + Vector3.FORWARD * 10.0
    await _update_ring()
    _expect(not ring.visible, "enemy outside the dagger search radius should hide the ring")
    player.stats.equip_new(ItemDB.get_item("class_bow"))
    await _update_ring()
    _expect(ring.visible and material.get_shader_parameter("ring_color") == ORANGE, "bow should show the same ring in orange at 10 m")
    _expect(player.basic_attack_would_hit(enemy), "bow reach should update")

    paused = true
    _expect(not ring.visible, "pause should hide the ring")
    paused = false
    await _update_ring()
    _expect(ring.visible, "resuming should restore the ring")

    var popup := ModalPopup.open(game.popup_layer, "Test")
    _expect(not ring.visible, "opening a menu should hide the ring")
    await _update_ring()
    _expect(not ring.visible, "the ring should stay hidden while the menu is open")
    popup.queue_free()
    await process_frame
    await _update_ring()
    _expect(ring.visible, "closing the menu should restore the ring")

    enemy.take_damage(enemy.maximum_health * 2.0, player.global_position)
    await _update_ring()
    _expect(not ring.visible, "enemy death should hide the ring")
    _expect(not player.basic_attack_would_hit(enemy), "dead enemy should miss")
    print("[reach_ring] ground, colors, reach, arc, weapon switch, pause, menu and death checked")
    game.queue_free()
    await process_frame
    quit(1 if _failed else 0)

func _update_ring() -> void:
    await physics_frame
    await process_frame
