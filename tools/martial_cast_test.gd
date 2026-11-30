extends SceneTree

const SCHOOL := "barbarian_martial_2"
const DASH := SCHOOL + "_04"
const FIELD := SCHOOL + "_05"
var failed: bool = false

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var world := Node3D.new()
    root.add_child(world)
    var floor_body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(22, 1, 22)
    collision.shape = shape
    collision.position.y = -0.5
    floor_body.add_child(collision)
    world.add_child(floor_body)

    var stats := CharacterStats.new()
    stats.configure_character("barbarian")
    stats.skill_points = 20
    for node_id: String in [SCHOOL + "_01", SCHOOL + "_02"]:
        for i in (5 if node_id.ends_with("_02") else 3):
            _expect(stats.learn_martial_node(SCHOOL, node_id), "prerequisite")
    _expect(stats.learn_martial_node(SCHOOL, DASH), "learn dash")
    _expect(stats.learn_martial_node(SCHOOL, FIELD), "learn field")
    _expect(stats.equip_martial_node(SCHOOL, DASH, "skill_one"), "bind dash")
    _expect(stats.equip_martial_node(SCHOOL, FIELD, "skill_two"), "bind field")
    _expect(not stats.equip_martial_node(SCHOOL, FIELD, "ultimate"), "reject active in ultimate")
    var restored := CharacterStats.new()
    restored.from_dict(stats.to_dict())
    _expect(restored.equipped_martial_node("skill_two") == FIELD, "saved binding")

    var player := PrototypePlayer.new()
    player.position = Vector3(0, 0.25, 0)
    player.move_bounds = Rect2(-10, -10, 20, 20)
    var player_shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    player_shape.position.y = 1.0
    player_shape.shape = capsule
    player.add_child(player_shape)
    world.add_child(player)
    player.bind_stats(restored)

    var enemy := PrototypeEnemy.new()
    enemy.position = Vector3(0, 0.1, -2.8)
    enemy.maximum_health = 1500.0
    enemy.health = enemy.maximum_health
    world.add_child(enemy)
    enemy.set_physics_process(false)
    player.setup(func(): return enemy, func(): return [enemy])

    await physics_frame
    var origin: Vector3 = player.global_position
    var dash_cost: float = float(restored.martial_cast_profile("skill_one").stats.mana)
    var mana: float = player.energy
    player.skill(0)
    _expect(is_equal_approx(player.energy, mana - dash_cost), "mana cost")
    _expect(float(player.cooldowns.get(DASH, 0.0)) > 1.0, "cooldown started")
    player.skill(0)
    _expect(is_equal_approx(player.energy, mana - dash_cost), "cooldown blocks a repeated cast")
    await create_timer(0.39).timeout
    _expect(player.global_position.z < origin.z - 2.0, "dash moved")
    _expect(enemy.health < enemy.maximum_health, "dash hit a passed enemy")

    var previous: float = enemy.health
    player.skill(1)
    var zone: Node3D = world.get_node_or_null("MartialField")
    _expect(is_instance_valid(zone) and zone.get_child_count() > 0, "field and its FX spawned")
    await create_timer(0.62).timeout
    _expect(enemy.health < previous, "field dealt its first tick")
    var next: float = enemy.health
    await create_timer(0.54).timeout
    _expect(enemy.health < next, "field dealt a second tick")
    await create_timer(3.1).timeout
    _expect(not is_instance_valid(zone), "field and FX dismissed")
    print("[martial_cast] lưu/gán, nội lực, hồi chiêu, lướt trúng, vùng gây sát thương và tự tắt")
    world.queue_free()
    await process_frame
    quit(1 if failed else 0)

func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[martial_cast] " + message)
