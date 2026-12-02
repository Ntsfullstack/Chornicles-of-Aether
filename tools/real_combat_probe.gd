extends SceneTree
## Isolate one overworld archetype at a time on a dry floor in PrototypeMain.

const Main = preload("res://prototype/prototype_main.gd")
const Model = preload("res://tools/region_combat_model.gd")
const PLAYER_START: Vector3 = Vector3(0.0, 121.0, 0.0)
const ENEMY_START: Vector3 = Vector3(0.0, 120.1, -1.4)
const TICK: float = 1.0 / 60.0
const FIGHT_SECONDS: int = 60
# Separate standing measurement avoids a zero DPS sample when the player
# kills an enemy before its first windup ends.
const INCOMING_SECONDS: int = 45

var model: Model = Model.new()
var game: Main
var player: PrototypePlayer
var damage_taken: float = 0.0
var last_health: float = 0.0
var failed: bool = false


func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()


func _run() -> void:
    root.get_node("/root/Router").set("_busy", true)
    var scene: PackedScene = load("res://prototype/prototype_main.tscn")
    game = scene.instantiate()
    root.add_child(game)
    await process_frame
    game.set_process(false)
    game.set_physics_process(false)
    game.spawn_zones.clear()
    game._spawn_alive.clear()
    for enemy: PrototypeEnemy in game.enemies.duplicate():
        game._remove_enemy(enemy)
    player = game.player
    player.open_world = false
    player.move_bounds = Rect2(-48.0, -48.0, 96.0, 96.0)
    player.respawn_point = PLAYER_START
    var floor_body: StaticBody3D = StaticBody3D.new()
    var floor_shape: CollisionShape3D = CollisionShape3D.new()
    var box: BoxShape3D = BoxShape3D.new()
    box.size = Vector3(100.0, 1.0, 100.0)
    floor_shape.shape = box
    floor_body.position.y = 119.5
    floor_body.add_child(floor_shape)
    game.add_child(floor_body)
    await physics_frame

    # Keep the in-game physics delta while speeding up the headless run.
    Engine.time_scale = 8.0
    Engine.physics_ticks_per_second = 480
    Engine.max_physics_steps_per_frame = 64
    var rows: Dictionary = {}
    print("[probe] region L class real_ttk sim_ttk ratio real_dps_in sim_dps_in ratio")
    for region: String in Model.CHECKPOINTS:
        var checkpoint: Dictionary = Model.CHECKPOINTS[region]
        for level: int in checkpoint.enemies:
            var id: String = checkpoint.enemies[level]
            var in_camp: bool = false
            for zone: Dictionary in game.world_data.pois_of_type(region, "spawn_zone"):
                if id in zone.enemy_table and Model.spawn_rank(zone, id) == "normal":
                    in_camp = true
                    break
            if not in_camp:
                print("[probe] FAIL %s is no longer a normal camp enemy in %s" % [id, region])
                quit(1)
                return
            for character: String in Model.PROBE_CLASSES:
                var build: CharacterStats = model.build_player(character, level, checkpoint.previous)
                game.char_stats = build
                player.bind_stats(build)
                var times: Array[float] = []
                for attempt: int in 3:
                    seed(23100 + level + attempt)
                    times.append(await _trial(id, level, true))
                times.sort()
                var ttk: float = times[1]
                seed(23100 + level)
                var incoming: float = await _trial(id, level, false)
                var key: String = Model.probe_key(region, level, character)
                rows[key] = {"enemy": id, "ttk": ttk, "dps_in": incoming}
                var estimate: Dictionary = model.sample(build, "normal", [{"id": id, "level": level}])
                var dps: float = float(build.derived().hp) / float(estimate.ttd)
                var passed: bool = Model.within_drift(ttk, estimate.ttk) and Model.within_drift(incoming, dps)
                print("[probe] %s %d %s %.3f %.3f %.3f %.3f %.3f %.3f%s" % [
                    region, level, character, ttk, estimate.ttk, float(estimate.ttk) / ttk,
                    incoming, dps, dps / maxf(incoming, 0.001), "" if passed else " FAIL",
                ])
                failed = failed or not passed
    if "--record" in OS.get_cmdline_user_args() and not failed:
        var file: FileAccess = FileAccess.open(Model.REFERENCE_PATH, FileAccess.WRITE)
        if file == null:
            failed = true
            print("[probe] FAIL unable to write reference")
        else:
            file.store_string(JSON.stringify(rows, "  ", true) + "\n")
    game.queue_free()
    await process_frame
    quit(1 if failed else 0)


func _trial(id: String, level: int, attack: bool) -> float:
    # Let lingering zones / delayed ground hits from the previous trial finish first.
    for effect: Node3D in player._martial_effects.duplicate():
        if is_instance_valid(effect):
            effect.queue_free()
    player._martial_effects.clear()
    player.attack_serial += 1
    for settle: int in 240:
        await physics_frame
    player.global_position = PLAYER_START
    player.rotation = Vector3.ZERO
    player.velocity = Vector3.ZERO
    player.move_input = Vector2.ZERO
    player.element_state.clear()
    player._skill_impulse = Vector3.ZERO
    player.since_hit = 99.0
    player.attack_cooldown = 0.0
    player.skill_lock_time = 0.0
    player.combo_time = 0.0
    player.invulnerable_time = 0.0
    player.cooldowns.clear()
    player.refresh_stats(true)
    var enemy: PrototypeEnemy = game._create_enemy(id, ENEMY_START, level, "ProbeEnemy", "overworld", "normal")
    enemy.defeated.disconnect(game._on_enemy_defeated)
    # Presentation hit-stop changes Engine.time_scale, which is accelerated here.
    enemy.element_hit_number.disconnect(game._on_damage_number)
    enemy.awakened = true
    damage_taken = 0.0
    last_health = player.health
    player.health_changed.connect(_measure_damage)
    var ticks: int = 0
    var expired: bool = true
    var duration: int = FIGHT_SECONDS if attack else INCOMING_SECONDS
    for index: int in int(duration / TICK):
        await physics_frame
        ticks = index + 1
        if enemy.dead:
            expired = false
            break
        if attack:
            _fight(enemy)
    player.health_changed.disconnect(_measure_damage)
    player.attack_serial += 1
    game._remove_enemy(enemy)
    await process_frame
    await process_frame
    if not attack:
        return damage_taken / (ticks * TICK)
    return INF if expired else ticks * TICK


func _fight(enemy: PrototypeEnemy) -> void:
    var offset: Vector3 = enemy.global_position - player.global_position
    var profile: Dictionary = WeaponTypes.profile(player.stats.active_weapon_class())
    player.move_input = Vector2(offset.x, offset.z).normalized() if offset.length() > float(profile.reach) * 0.8 else Vector2.ZERO
    # Avoid canceling a basic attack's delayed hit with a skill.
    if player.attack_cooldown > 0.0:
        return
    for index: int in PrototypePlayer.BUTTON_NAMES.size():
        var id: String = player.skill_id_for_button(PrototypePlayer.BUTTON_NAMES[index])
        if player.can_cast(id) and offset.length() < float(player.stats.skill_definition(id).get("range", 0.0)):
            if index == 2:
                player.ultimate()
            else:
                player.skill(index)
            return
    if offset.length() <= float(profile.reach):
        player.attack()


func _measure_damage(health: float, _maximum: float) -> void:
    damage_taken += maxf(0.0, last_health - health)
    last_health = health
