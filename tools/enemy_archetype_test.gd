extends SceneTree

var _failed := false

func _initialize() -> void:
    _run.call_deferred()

func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failed = true
        push_error(message)

func _run() -> void:
    seed(42)
    SaveSystem.enabled = false
    var arena := Node3D.new()
    root.add_child(arena)
    var player := PrototypePlayer.new()
    arena.add_child(player)
    player.setup(Callable())
    player.set_physics_process(false)
    _test_definitions(arena, player)
    _test_roles(arena, player)
    arena.free()
    await _test_encounters()
    if not _failed:
        print("[enemy_archetype] models=", EnemyDB.ids().size(), " roles=6 camps=3 peak=", PrototypeEnemy.MAX_ACTIVE)
    quit(1 if _failed else 0)

func _make_enemy(arena: Node3D, player: PrototypePlayer, id: String, at: Vector3) -> PrototypeEnemy:
    var enemy := PrototypeEnemy.new()
    enemy.configure_archetype(id, 1)
    enemy.position = at
    arena.add_child(enemy)
    enemy.build_body()
    enemy.setup(player)
    enemy.set_physics_process(false)
    return enemy

func _test_definitions(arena: Node3D, player: PrototypePlayer) -> void:
    var ids := EnemyDB.ids()
    _expect(ids.size() >= 18, "Need at least 18 archetypes")
    var skill_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EnemySkills.DATA_PATH))
    var last_material: ShaderMaterial
    for id in ids:
        var definition := EnemyDB.get_def(id)
        var enemy := _make_enemy(arena, player, id, Vector3.ZERO)
        for skill_id: String in definition["skills"]:
            _expect(skill_data["skills"].has(skill_id), id + " missing skill " + skill_id)
        _expect(not EnemySkills.for_enemy(enemy.rank, 1, id).is_empty(), id + " has no runtime skills")
        _expect(Elements.valid(enemy.combat_element()), id + " invalid element")
        _expect(is_instance_valid(enemy.visual) and enemy.visual.model != null, id + " missing model")
        if not is_instance_valid(enemy.visual):
            enemy.free()
            continue
        var scale_factor := float(definition["scale"])
        var body := enemy.get_node("BodyCollision") as CollisionShape3D
        var hurtbox := enemy.get_node("Hurtbox").get_child(0) as CollisionShape3D
        _expect(enemy.visual.scale.is_equal_approx(Vector3.ONE * scale_factor)
            and is_equal_approx((body.shape as CapsuleShape3D).height, 1.8 * scale_factor)
            and is_equal_approx((hurtbox.shape as CapsuleShape3D).radius, 0.85 * scale_factor), id + " scale mismatch")
        for slot: String in ["weapon", "offhand"]:
            if not definition.has(slot):
                continue
            var item: Dictionary = definition[slot]
            var sockets := enemy.visual.find_children("*", "BoneAttachment3D", true, false)
            var attached := _has_attachment(sockets, item)
            _expect(attached, id + " failed to attach " + slot)
        var emissions := enemy.find_children("*", "CPUParticles3D", true, false)
        _expect(emissions.size() == int(definition.has("aura")), id + " wrong aura particle budget")
        if definition.has("tint"):
            var mesh := enemy.visual.model.find_children("*", "MeshInstance3D", true, false).front() as MeshInstance3D
            var material := mesh.material_override as ShaderMaterial
            _expect(material.shader.resource_path.ends_with("enemy_recolor.gdshader")
                and material.get_shader_parameter("tint") == Color(str(definition["tint"]))
                and material != last_material, id + " incorrect or shared recolor")
            last_material = material
        enemy.free()

func _has_attachment(sockets: Array[Node], item: Dictionary) -> bool:
    for socket: Node in sockets:
        if not socket is BoneAttachment3D:
            continue
        var attachment := socket as BoneAttachment3D
        if attachment.bone_name != "handslot." + str(item["hand"]) or attachment.get_child_count() != 1:
            continue
        var child := attachment.get_child(0) as Node3D
        if child != null and child.scale.is_equal_approx(Vector3.ONE * float(item["scale"])):
            return true
    return false

func _test_roles(arena: Node3D, player: PrototypePlayer) -> void:
    player.global_position = Vector3(0.0, 0.5, 0.0)
    player.health = 1000.0
    player.max_health = 1000.0
    var kite := _make_enemy(arena, player, "bone_crossbow", Vector3(0, 0.5, 2))
    kite.awakened = true
    kite.attack_timer = 0.0
    var initial_distance := kite.position.distance_to(player.position)
    for step in 20:
        kite._physics_process(1.0 / 60)
    _expect(kite.velocity.z > 0.0 and kite.combat_state != "windup"
        and kite.position.distance_to(player.position) > initial_distance, "Kite did not retreat")
    kite.position = Vector3(0, 0.5, 6.3)
    kite._physics_process(1.0 / 60)
    _expect(kite.combat_state == "windup" and is_instance_valid(kite.skill_telegraph), "Kite did not fire from range")
    kite._cancel_skill()
    kite.free()

    var bomber := _make_enemy(arena, player, "bone_bomber", Vector3(0, 0.5, 1.8))
    bomber.awakened = true
    bomber.attack_timer = 0.0
    bomber._process_skill(0.01)
    var hp := player.health
    var warned := bomber.combat_state == "windup" and is_instance_valid(bomber.skill_telegraph)
    var windup := bomber.skill_windup
    bomber._process_skill(windup * 0.5)
    _expect(warned and not bomber.dead and player.health == hp, "Exploder hit before its warning")
    bomber._process_skill(windup)
    bomber._process_skill(0.01)
    _expect(bomber.dead and player.health < hp, "Exploder failed to deal damage and die")
    bomber.free()

    var charger := _make_enemy(arena, player, "bone_storm", Vector3(0, 0.5, 5))
    charger.awakened = true
    charger.attack_timer = 0.0
    charger._process_skill(0.01)
    _expect(charger.active_skill.get("id") == "thunder_dash" and is_instance_valid(charger.skill_telegraph),
        "Charger did not warn before its dash")
    _finish_skill(charger)
    _expect(charger.position.z < 4.0, "Charger did not advance")
    charger.free()

    var cultist := _make_enemy(arena, player, "cultist", Vector3(0, 0.5, 5))
    var tank := _make_enemy(arena, player, "fallen_knight", Vector3(0, 0.5, 3))
    var before := tank.health
    tank.take_damage(100.0, tank.position + Vector3.FORWARD)
    _expect(is_equal_approx(before - tank.health, 40.0), "Tank did not block 60% from the front")
    before = tank.health
    tank.take_damage(100.0, tank.position + Vector3.BACK)
    _expect(is_equal_approx(before - tank.health, 100.0), "Tank blocked a rear hit")
    before = tank.health
    cultist.awakened = true
    cultist.attack_timer = 0.0
    cultist._process_skill(0.01)
    _expect(cultist.active_skill.get("id") == "support_pulse" and is_instance_valid(cultist.skill_telegraph),
        "Support did not telegraph healing")
    _finish_skill(cultist)
    _expect(tank.health > before and tank.support_buff_time > 0.0, "Support did not heal and buff the ally")
    cultist.free()
    tank.free()

func _finish_skill(enemy: PrototypeEnemy) -> void:
    enemy._process_skill(enemy.skill_windup + 0.01)
    enemy._process_skill(0.01)

func _test_encounters() -> void:
    var scene: Node = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(scene)
    var camps := {}
    for zone: Dictionary in scene.spawn_zones:
        var camp := str(zone.get("camp", ""))
        if not camps.has(camp):
            camps[camp] = {}
        var role: String = EnemyDB.get_def(str(zone["enemy_table"][0]))["role"]
        camps[camp][role] = true
    _expect(camps.size() == 3 and camps.values().all(func(roles: Dictionary): return roles.size() >= 2), "Expected three mixed camps")
    scene.quest_manager.from_dict({"rewarded": true})
    scene._enter_dungeon()
    var room_one := _room_ids(scene)
    _expect(room_one == ["bone_grunt", "bone_crossbow"], "Incorrect first room roster")
    for enemy: PrototypeEnemy in scene.enemies.duplicate():
        if enemy.has_meta("dungeon_enemy"):
            enemy.take_damage(99999.0, scene.player.global_position)
    await create_timer(0.78).timeout
    var room_two := _room_ids(scene)
    _expect(room_two.size() == 4 and room_two.has("bone_bomber") and room_two.has("bone_necromancer"),
        "Incorrect second room roster")
    var necromancer: PrototypeEnemy
    for enemy: PrototypeEnemy in scene.enemies:
        enemy.set_physics_process(false)
        if enemy.archetype_id == "bone_necromancer":
            necromancer = enemy
    if is_instance_valid(necromancer):
        # Fill two fewer than the cap so the summon exercises the last two slots.
        while scene.enemies.size() < PrototypeEnemy.MAX_ACTIVE - 2:
            var filler: PrototypeEnemy = scene._create_enemy("bone_grunt", scene.DUNGEON_ORIGIN,
                1, "BudgetDummy", "dungeon_enemy")
            filler.set_physics_process(false)
        scene.player.global_position = necromancer.global_position + Vector3.FORWARD * 5
        scene.player.set_physics_process(false)
        necromancer.attack_timer = 0.0
        necromancer._process_skill(0.01)
        _expect(necromancer.active_skill.get("id") == "summon_minions" and is_instance_valid(necromancer.skill_telegraph),
            "Summoner did not telegraph its summon")
        _finish_skill(necromancer)
        _expect(necromancer.summoned_minions.size() == 2 and scene.enemies.size() == PrototypeEnemy.MAX_ACTIVE,
            "Summoner did not spawn two minions within the scene cap")
        if necromancer.force_skill("summon_minions"):
            _finish_skill(necromancer)
        _expect(necromancer.summoned_minions.size() == 2 and scene.enemies.size() <= 12, "Summon exceeded its limit")
        _expect(scene._create_enemy("bone_swarm", Vector3.ZERO, 1, "OverBudget", "dungeon_enemy") == null,
            "Spawn exceeded the shared limit")
        if necromancer.summoned_minions.size() == 2:
            var minion := necromancer.summoned_minions[0]
            minion.take_damage(99999.0, scene.player.global_position)
            if necromancer.force_skill("summon_minions"):
                _finish_skill(necromancer)
            _expect(necromancer.summoned_minions.size() == 2 and scene.enemies.size() <= 12,
                "Summoner failed to refill one free slot")
    scene.queue_free()
    await process_frame

func _room_ids(scene: Node) -> Array[String]:
    var ids: Array[String] = []
    for enemy: PrototypeEnemy in scene.enemies:
        if enemy.has_meta("dungeon_enemy"):
            ids.append(enemy.archetype_id)
    return ids
