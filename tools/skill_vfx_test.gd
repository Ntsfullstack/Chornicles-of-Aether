extends SceneTree

const Route := preload("res://tools/dungeon_test_route.gd")
## godot --path . --resolution 1920x1080 --script res://tools/skill_vfx_test.gd -- <out_dir>

const GAME: PackedScene = preload("res://prototype/prototype_main.tscn")
var out_dir := "user://skill_vfx_shots"
var can_shot := true
var cases := 0
var casts := 0
var shots := 0
var failed := false

func _initialize() -> void:
    SaveSystem.enabled = false
    can_shot = DisplayServer.get_name() != "headless"
    var args := OS.get_cmdline_user_args()
    if not args.is_empty():
        out_dir = args[0]
    if can_shot:
        can_shot = DirAccess.make_dir_recursive_absolute(out_dir) == OK
    if not can_shot:
        print("[skill_vfx_test] bỏ qua lưu ảnh")
    _run.call_deferred()

func _shot(id: String) -> void:
    if not can_shot:
        return
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image != null and image.save_png(out_dir.path_join(id + ".png")) == OK:
        shots += 1

func _wait(seconds: float) -> void:
    await create_timer(seconds).timeout

func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error(message)

func _models(parent: Node, packed: PackedScene) -> int:
    var count := 0
    for child in parent.find_children("*", "Node3D", true, false):
        if child.scene_file_path != packed.resource_path or child.is_queued_for_deletion():
            continue
        count += 1
        for geometry: Node in child.find_children("*", "GeometryInstance3D", true, false):
            _expect(geometry.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "KayKit model casts a shadow")
    return count

func _capture(id: String, action: Callable, middle := 0.28, finish := 0.7) -> void:
    cases += 1
    action.call()
    await _wait(0.12)
    await _shot(id + "_01_start")
    await _wait(middle)
    await _shot(id + "_02_mid")
    await _wait(finish)
    await _shot(id + "_03_end")

func _spawn_game(id: String) -> Node:
    var router := root.get_node("/root/Router")
    router._busy = true
    router.params = {"character_id": id}
    var scene := GAME.instantiate()
    root.add_child(scene)
    for enemy: PrototypeEnemy in scene.enemies:
        enemy.set_physics_process(false)
    return scene

func _capture_class(id: String) -> void:
    var scene := _spawn_game(id)
    var player: PrototypePlayer = scene.player
    var stats: CharacterStats = scene.char_stats
    var target: PrototypeEnemy = scene.enemies[0]
    var park := Vector3(14.0, 0.65, -12.0)
    player.global_position = park
    player.look_at(park + Vector3.FORWARD)
    target.global_position = park + Vector3.FORWARD * 2.8
    target.health = 100000.0
    stats.level = 3
    for skill_id: String in stats.skill_ids():
        if stats.skill_definition(skill_id).get("kind") == "active":
            stats.skill_levels[skill_id] = 1
    await _wait(0.35)
    await _capture(id + "_attack", func():
        player.attack()
        if id == "ranger":
            _expect(_models(scene, SkillVFX.RANGER_ARROW) == 1, "Ranger basic projectile missing"))
    await _capture(id + "_dodge", func():
        player.dodge()
        player.take_damage(1.0, target.global_position)
        if id == "rogue":
            _expect(_models(scene, SkillVFX.SMOKE_BOMB) == 1, "Rogue smoke bomb missing"))
    player.global_position = park
    for skill_id: String in stats.skill_ids():
        if stats.skill_definition(skill_id).get("kind") != "active":
            continue
        if skill_id in stats.skill_two_options() and skill_id != stats.equipped_skill_two():
            _expect(stats.equip_skill_two(skill_id), "Cannot equip " + skill_id)
            var restored := CharacterStats.new()
            restored.from_dict(stats.to_dict())
            _expect(restored.equipped_skill_two() == skill_id, "KN2 selection did not round trip")
        player.energy = player.max_energy
        if bool(stats.skill_definition(skill_id).get("ultimate", false)):
            player.active_skill_ids[2] = skill_id
        var slot := player.active_skill_ids.find(skill_id)
        _expect(slot >= 0, "No combat slot for " + skill_id)
        if slot < 0:
            continue
        await _capture(id + "_" + skill_id, func():
            if slot == 2:
                player.ultimate()
            else:
                player.skill(slot)
            var cast := float(player.cooldowns.get(skill_id, 0.0)) > 0.0
            _expect(cast, "Cast did not start: " + skill_id)
            casts += int(cast)
            match skill_id:
                "aether_citadel":
                    _expect(_models(scene, SkillVFX.SHIELD_MODEL) == 4, "Citadel needs four shields")
                "lighthouse_fall":
                    _expect(_models(scene, SkillVFX.SPELLBOOK) == 1, "Meteor spellbook missing")
                "charged_shot", "multi_shot":
                    var expected := 1 if skill_id == "charged_shot" else 5
                    _expect(_models(scene, SkillVFX.RANGER_ARROW) == expected, "Incorrect arrow count")
        , 0.33, 1.27 if slot == 2 else 0.55)
        _expect(_models(scene, SkillVFX.RANGER_ARROW) == 0, "Arrows outlived their flight")
    if id == "rogue":
        await _capture("enemy_death", func(): target.take_damage(1000000.0, player.global_position, true))
    scene.hide()
    # Keep the parent alive until the last delayed VFX callback has fired.
    scene.process_mode = Node.PROCESS_MODE_DISABLED
    await process_frame

func _capture_enemies() -> void:
    var scene := _spawn_game("rogue")
    var player: PrototypePlayer = scene.player
    var ranged: PrototypeEnemy = scene.enemies[0]
    ranged.archetype_id = "bone_mage"
    player.global_position = ranged.global_position + Vector3(0.0, 0.2, 5.0)
    await _wait(0.35)
    await _capture("enemy_bone_throw", func():
        _expect(ranged.force_skill("bone_throw"), "Cannot start bone throw")
        ranged.set_physics_process(true)
    , 0.6, 0.45)
    ranged.set_physics_process(false)

    scene.quest_manager.from_dict({"rewarded": true})
    scene._enter_dungeon()
    Route.clear_guards(scene)
    Route.enter_large_room(scene)
    Route.clear_guards(scene)
    Route.enter_boss_room(scene)
    var bosses: Array[PrototypeEnemy] = scene.enemies.filter(func(enemy: PrototypeEnemy): return enemy.rank == "boss")
    _expect(bosses.size() == 1, "Boss missing from the dungeon")
    if bosses.size() != 1:
        return
    var boss := bosses[0]
    player.global_position = boss.global_position + Vector3(0.0, 0.15, 4.0)
    await _capture_boss(boss, "ground_slam")
    await _capture_boss(boss, "fan_slash")
    boss._apply_damage(boss.health - boss.maximum_health * 0.6, false)
    await _capture_boss(boss, "charge")
    await _capture_boss(boss, "summon_guards")
    for enemy: PrototypeEnemy in scene.enemies:
        if enemy.has_meta("boss_guard"):
            enemy.set_physics_process(false)
    boss._apply_damage(boss.health - boss.maximum_health * 0.25, false)
    await _capture_boss(boss, "dark_rain")
    await _capture_boss(boss, "evil_area")
    await _capture("boss_death", func(): boss.take_damage(99999.0, player.global_position))
    await _capture("portal_return", scene._leave_dungeon)

func _capture_boss(boss: PrototypeEnemy, id: String) -> void:
    _expect(boss.force_skill(id), "Cannot start boss skill " + id)
    boss.set_physics_process(true)
    cases += 1
    await _wait(boss.skill_duration * 0.35)
    await _shot("boss_" + id + "_01_warning")
    await _wait(boss.skill_duration * 0.39)
    if id == "dark_rain":
        _expect(_models(boss.skill_telegraph, SkillVFX.SKULL) == 5, "Boss rain skulls missing")
    if id == "summon_guards":
        _expect(_models(boss.skill_telegraph, SkillVFX.PORTAL) == 2, "Guard portals missing")
    await _shot("boss_" + id + "_02_windup")
    await _wait(boss.skill_duration * 0.26 + 0.22)
    await _shot("boss_" + id + "_03_release")
    boss.set_physics_process(false)

func _run() -> void:
    for id: String in CharacterDB.ORDER:
        await _capture_class(id)
    await _capture_enemies()
    var expected: int = 0
    for id: String in CharacterDB.ORDER:
        expected += SkillDB.active_ids(id).size()
    _expect(casts == expected, "Every active class skill must cast")
    print("[skill_vfx_test] cases=%d casts=%d shots=%d" % [cases, casts, shots])
    if shots > 0:
        print("[skill_vfx_test] ảnh: ", out_dir)
    quit(1 if failed else 0)
