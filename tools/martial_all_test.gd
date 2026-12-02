extends SceneTree
## Tung lần lượt mọi Chiến Kỹ chủ động/biến thể/tuyệt kỹ của 5 lớp vào 2 hình nộm:
## mỗi chiêu phải gây sát thương hoặc tạo hiệu ứng hỗ trợ (khiên/buff/hồi máu/bất tử),
## và nếu params ghi trạng thái (choáng/chậm/bỏng/độc) thì trạng thái đó phải xuất hiện.

var failed: bool = false
var checked: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    Engine.time_scale = 4.0
    Engine.physics_ticks_per_second = 240
    Engine.max_physics_steps_per_frame = 32
    var world := Node3D.new()
    root.add_child(world)
    var floor_body := StaticBody3D.new()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(60, 1, 60)
    collision.shape = shape
    collision.position.y = -0.5
    floor_body.add_child(collision)
    world.add_child(floor_body)
    for character: String in CharacterDB.ORDER:
        var stats := CharacterStats.new()
        stats.configure_character(character)
        stats.level = 100
        for school_value: Variant in MartialArtsDB.schools(character):
            var school: Dictionary = school_value
            for node_value: Variant in school.get("nodes", []):
                var node: Dictionary = node_value
                var kind: String = str(node.get("kind", ""))
                if kind == "passive" or str(node.get("vfx_recipe", "")).begins_with("legacy:"):
                    continue
                await _check(world, stats, str(school.id), node)
    await _check_passives(world)
    Engine.time_scale = 1.0
    print("[martial_all] checked=%d %s" % [checked, "FAIL" if failed else "PASS"])
    quit(1 if failed else 0)


func _check(world: Node3D, stats: CharacterStats, school: String, node: Dictionary) -> void:
    var node_id: String = str(node.id)
    stats.martial_node_levels[node_id] = 1
    var slot: String = "ultimate" if str(node.kind) == "ultimate" else "skill_one"
    stats.martial_bindings = {"skill_one": "", "skill_two": "", "ultimate": ""}
    if not stats.equipped_martial_arts.has(school):
        stats.equipped_martial_arts.clear()
        stats.equipped_martial_arts.append(school)
    if not stats.equip_martial_node(school, node_id, slot):
        _expect(false, "%s cannot be bound to %s" % [node_id, slot])
        return
    var player := PrototypePlayer.new()
    player.position = Vector3(0, 0.25, 0)
    player.move_bounds = Rect2(-25, -25, 50, 50)
    var player_shape := CollisionShape3D.new()
    player_shape.position.y = 1.0
    player_shape.shape = CapsuleShape3D.new()
    player.add_child(player_shape)
    world.add_child(player)
    player.bind_stats(stats)
    var enemies: Array = []
    for at: Vector3 in [Vector3(0, 0.1, -2.6), Vector3(1.6, 0.1, -3.4)]:
        var enemy := PrototypeEnemy.new()
        enemy.position = at
        enemy.maximum_health = 1.0e7
        enemy.health = enemy.maximum_health
        world.add_child(enemy)
        enemy.set_physics_process(false)
        enemies.append(enemy)
    player.setup(func(): return enemies[0], func(): return enemies)
    await physics_frame
    player.energy = player.max_energy
    player.health = player.max_health * 0.5
    var hp_before: float = player.health
    if slot == "ultimate":
        player.ultimate()
    else:
        player.skill(0)
    var params: Dictionary = node.get("params", {})
    var want: String = str(params.get("status", ""))
    var seen_status: bool = want.is_empty()
    var support: bool = false
    for frame: int in 240:
        await physics_frame
        support = support or player._martial_shield > 0.0 or player._martial_buff_time > 0.0 \
            or player.invulnerable_time > 0.0 or player._martial_parry_time > 0.0 or player.health > hp_before + 0.5
        if not seen_status:
            for enemy: PrototypeEnemy in enemies:
                seen_status = seen_status or _has_status(enemy, want)
    var damaged: bool = false
    for enemy: PrototypeEnemy in enemies:
        damaged = damaged or enemy.health < enemy.maximum_health
    var mechanic: String = str(stats.martial_cast_profile(slot).get("mechanic", ""))
    if mechanic in ["buff", "counter"]:
        _expect(support, "%s (%s) gave no self effect" % [node_id, mechanic])
    else:
        _expect(damaged, "%s (%s) dealt no damage" % [node_id, mechanic])
        _expect(seen_status, "%s never applied %s" % [node_id, want])
    if params.has("heal") or params.has("shield") or params.has("invulnerable"):
        _expect(support, "%s promised heal/shield/invulnerability" % node_id)
    checked += 1
    for effect: Node3D in player._martial_effects.duplicate():
        if is_instance_valid(effect):
            effect.queue_free()
    player.queue_free()
    for enemy: PrototypeEnemy in enemies:
        enemy.queue_free()
    await physics_frame
    await physics_frame


func _check_passives(world: Node3D) -> void:
    var stats := CharacterStats.new()
    stats.configure_character("knight")
    stats.level = 100
    var school: String = stats.martial_node_school("knight_martial_3_09")
    stats.equipped_martial_arts.append(school)
    stats.martial_node_levels["knight_martial_3_09"] = 1
    var player := PrototypePlayer.new()
    world.add_child(player)
    player.bind_stats(stats)
    await physics_frame
    player.receive_element_damage(player.max_health * 5.0, true)
    _expect(player.health > 0.0 and absf(player.health - player.max_health * 0.3) < 1.0, "knight revive passive keeps you at 30%")
    player.queue_free()
    var brute := CharacterStats.new()
    brute.configure_character("barbarian")
    brute.level = 100
    brute.equipped_martial_arts.append(brute.martial_node_school("barbarian_martial_1_09"))
    brute.martial_node_levels["barbarian_martial_1_09"] = 1
    var berserker := PrototypePlayer.new()
    world.add_child(berserker)
    berserker.bind_stats(brute)
    await physics_frame
    var full: float = berserker._damage_bonus("none")
    berserker.health = berserker.max_health * 0.45
    _expect(berserker._damage_bonus("none") >= full + 0.149, "barbarian rage passive: +3%% per 10%% missing health")
    berserker.queue_free()
    await physics_frame

func _has_status(enemy: PrototypeEnemy, status: String) -> bool:
    match status:
        "stun":
            return Elements.is_stunned(enemy.element_state) or enemy.element_state.has("stun_immune")
        "slow":
            return Elements.marked(enemy.element_state, "water")
        "burn":
            return Elements.marked(enemy.element_state, "fire")
        "poison":
            return Elements.marked(enemy.element_state, "poison")
        "root":
            return enemy.element_state.has("root")
    return true


func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[martial_all] " + message)
