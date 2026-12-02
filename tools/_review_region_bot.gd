extends SceneTree
## Bot chơi thử R3–R7 trong cảnh thật (headless được):
##   godot --headless --path . --script res://tools/_review_region_bot.gd -- [elite] [class ...]
## Mỗi vùng: dựng nhân vật đúng cấp bãi + đồ chuẩn của region_combat_model, dịch chuyển tới
## bãi thường đầu, bãi thường cuối và bãi tinh anh, tự đánh (đòn thường + 3 kỹ năng) rồi in kết quả.
## Không uống thuốc, không né: số chết là cận trên, người chơi thật sẽ dễ thở hơn.

const Model = preload("res://tools/region_combat_model.gd")
const REGIONS: Array[String] = ["r3_swamp", "r4_peak", "r5_isles", "r6_temple", "r7_highland"]
const PREVIOUS: Dictionary = {
    "r3_swamp": "r2_coast", "r4_peak": "r3_swamp", "r5_isles": "r4_peak",
    "r6_temple": "r5_isles", "r7_highland": "r6_temple",
}
const NORMAL_SECONDS: float = 30.0
const ELITE_SECONDS: float = 75.0

var game: Node
var model: Model = Model.new()
var deaths: int = 0
var debug: bool = false


func _initialize() -> void:
    SaveSystem.enabled = false
    _run.call_deferred()


func _run() -> void:
    var classes: Array[String] = []
    var elites_only: bool = false
    var only_region: String = ""
    for arg: String in OS.get_cmdline_user_args():
        if arg == "elite":
            elites_only = true
        elif arg == "debug":
            debug = true
        elif arg.begins_with("r") and arg in REGIONS:
            only_region = arg
        else:
            classes.append(arg)
    if classes.is_empty():
        classes.assign(CharacterDB.ORDER)
    root.get_node("/root/Router").set("_busy", true)
    game = load("res://prototype/prototype_main.tscn").instantiate()
    root.add_child(game)
    await create_timer(2.0).timeout
    game.player.defeated.connect(func(): deaths += 1)
    Engine.time_scale = 8.0
    Engine.physics_ticks_per_second = 480
    Engine.max_physics_steps_per_frame = 64
    print("[bot] region zone L class kills deaths taken/s ttd_s first_kill_s fight_s hp")
    for region: String in REGIONS:
        if not only_region.is_empty() and region != only_region:
            continue
        var zones: Array[Dictionary] = game.world_data.pois_of_type(region, "spawn_zone")
        var normals: Array[Dictionary] = zones.filter(func(z: Dictionary) -> bool:
            return str(z.get("rank", "")) not in ["elite", "boss"])
        normals.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.level) < int(b.level))
        var picks: Array[Dictionary] = []
        if not elites_only:
            picks.append(normals.front())
            picks.append(normals.back())
        for zone: Dictionary in zones:
            if str(zone.get("rank", "")) == "elite":
                picks.append(zone)
        for character: String in classes:
            for zone: Dictionary in picks:
                await _fight(region, zone, character)
    Engine.time_scale = 1.0
    quit(0)


func _clear_enemies() -> void:
    for enemy: PrototypeEnemy in game.enemies.duplicate():
        game._remove_enemy(enemy)
    game._spawn_alive.clear()
    game._spawn_cooldowns.clear()


func _fight(region: String, zone: Dictionary, character: String) -> void:
    var level: int = int(zone.level)
    var elite: bool = str(zone.get("rank", "")) == "elite"
    var build: CharacterStats = model.build_player(character, level, PREVIOUS[region])
    var p: PrototypePlayer = game.player
    game.char_stats = build
    p.bind_stats(build)
    p.cooldowns.clear()
    _clear_enemies()
    var pos: Array = zone.pos
    var site: Vector3 = Vector3(float(pos[0]), 0.0, float(pos[2]))
    var probe: Dictionary = zone.duplicate()
    probe["member"] = 0
    site.y = game._spawn_at(probe).y + 1.0
    var start: Vector3 = site + Vector3(0.0, 0.0, 9.0)
    p.global_position = start
    p.respawn_point = start
    p.velocity = Vector3.ZERO
    game._load_forest_floor()
    await create_timer(0.6).timeout
    game._sync_overworld_spawns()
    p.health = p.max_health
    p.energy = p.max_energy
    deaths = 0
    var kills0: int = game.overworld_kills
    var seconds: float = ELITE_SECONDS if elite else NORMAL_SECONDS
    var t: float = 0.0
    var taken: float = 0.0
    var prev_hp: float = p.health
    var first_kill: float = -1.0
    var skill_clock: float = 0.0
    while t < seconds:
        var target: Node3D = game._nearest_enemy()
        if elite:
            target = _elite_target(zone)
        if target != null and target.global_position.distance_to(p.global_position) < 26.0:
            var to: Vector3 = target.global_position - p.global_position
            to.y = 0.0
            p.set_move_input(Vector2(to.x, to.z).normalized() if to.length() > 2.0 else Vector2.ZERO)
            if to.length() < 7.0:
                skill_clock -= 0.1
                if skill_clock <= 0.0:
                    skill_clock = 1.0
                    p.skill(0)
                    p.skill(1)
                    p.skill(2)
                p.attack()
        else:
            p.set_move_input(Vector2.ZERO)
        if first_kill < 0.0 and game.overworld_kills > kills0:
            first_kill = t
        if p.health < prev_hp:
            taken += prev_hp - p.health
        prev_hp = p.health
        await create_timer(0.1).timeout
        t += 0.1
        if debug and elite and is_equal_approx(fmod(t, 1.0), 0.0) or (debug and elite and fmod(t, 1.0) < 0.1):
            var e: PrototypeEnemy = _elite_target(zone)
            if e != null:
                print("[dbg] t=%.1f dist=%.1f state=%s skill=%s stun=%.2f awake=%s ret=%s atk_t=%.2f hp=%d" % [t, e.global_position.distance_to(p.global_position),
                    e.combat_state, str(e.active_skill.get("id", "")), float(e.element_state.get("stun", 0.0)), e.awakened, e._returning, e.attack_timer, roundi(e.health)])
        if elite and game.overworld_kills > kills0 and _elite_target(zone) == null:
            break
    p.set_move_input(Vector2.ZERO)
    var rate: float = taken / maxf(t, 0.1)
    if first_kill < 0.0 and game.overworld_kills > kills0:
        first_kill = t
    print("[bot] %s %s %d %s %d %d %.0f %.1f %.1f %.1f %d" % [
        region, zone.id, level, character, game.overworld_kills - kills0, deaths, rate,
        p.max_health / maxf(rate, 0.01), first_kill, t, roundi(p.max_health)])


func _elite_target(zone: Dictionary) -> PrototypeEnemy:
    for enemy: PrototypeEnemy in game.enemies:
        if is_instance_valid(enemy) and not enemy.dead and enemy.get_meta("pack", "") == zone.id:
            return enemy
    return null
