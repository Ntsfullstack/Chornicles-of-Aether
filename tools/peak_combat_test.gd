extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const Layout = preload("res://prototype/world/regions/r4_layout.gd")
const Builder = preload("res://prototype/world/regions/r4_peak_builder.gd")

var failed: bool = false


func _initialize() -> void:
    SaveSystem.enabled = false  # Save v2: không đọc/ghi account_save.json thật (Cộng Hưởng) → test tất định
    _run.call_deferred()


func _run() -> void:
    var game: Node3D = Main.new()
    var arena: Node3D = Node3D.new()
    root.add_child(arena)
    var player: PrototypePlayer = PrototypePlayer.new()
    player.stats = CharacterStats.new()
    arena.add_child(player)
    player.set_physics_process(false)
    _check_spawns(game)
    _check_fights(arena, player)
    _check_gear()
    _check_cold(game, player)
    game.free()
    arena.queue_free()
    await process_frame
    print("[peak_combat] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


func _check_spawns(game: Node3D) -> void:
    var levels: Array[int] = [43, 46, 49, 52, 54]
    var regular: int = 0
    var zones: Array[Dictionary] = game.world_data.pois_of_type("r4_peak", "spawn_zone")
    for zone: Dictionary in zones:
        if not str(zone.id).begins_with("peak_spawn_"):
            continue
        var index: int = str(zone.id).get_slice("_", 2).to_int() - 1
        _expect(index >= 0 and index < levels.size(), "ID của trại")
        if index < 0 or index >= levels.size():
            continue
        regular += 1
        _expect(int(zone.level) == levels[index] and int(zone.max_alive) == 3 and zone.local_spawn, zone.id)
        var center: Vector3 = game.world_data.poi_position(zone.id)
        var point: Vector2 = Vector2(center.x, center.z)
        _expect(Layout.path_distance(point) >= 6.0, "trại cách đường: " + zone.id)
        for direction: int in 32:
            var offset: Vector2 = Vector2.RIGHT.rotated(TAU * direction / 32) * 2.0
            _expect(absf(Layout.height(point + offset) - Layout.height(point)) < 0.6, "độ dốc trại: " + zone.id)
        for slot: int in 3:
            zone["member"] = slot
            var at: Vector3 = game._spawn_at(zone)
            _expect(absf(at.y - Layout.height(Vector2(at.x, at.z))) <= 0.5, "cao độ spawn: " + zone.id)
    _expect(regular == 5 and zones.size() == 7, "5 trại, 1 elite, 1 boss")
    _expect(game.world_data.poi_position("peak_boss") == game.world_data.poi_position("peak_boss_spawn"), "tâm đấu trường")


func _check_fights(arena: Node3D, player: PrototypePlayer) -> void:
    var mobs: Dictionary = {}
    var ids: Array[String] = ["peak_golem", "peak_warden", "peak_wisp", "peak_hunter", "peak_bronze_guard", "peak_star_keeper"]
    for id: String in ids:
        _expect(id in EnemyDB.ids(), "archetype " + id)
        var enemy: PrototypeEnemy = PrototypeEnemy.new()
        enemy.configure_archetype(id, EnemyDB.level_for(id))
        arena.add_child(enemy)
        enemy.set_physics_process(false)
        enemy.build_body()
        enemy.setup(player)
        _expect(enemy.visual is MonsterKit, "model " + id)
        _expect(not EnemySkills.for_enemy(enemy.rank, 1, id).is_empty(), "kỹ năng " + id)
        mobs[id] = enemy

    var boss: PrototypeEnemy = mobs["peak_star_keeper"]
    var adds: Array[String] = []
    boss.minions_requested.connect(func(_caster: PrototypeEnemy, archetype: String, count: int) -> void:
        for index: int in count:
            adds.append(archetype)
    )
    boss.take_damage(boss.maximum_health * 0.5 - 1.0, boss.global_position)
    _expect(boss.boss_phase == 1 and adds.is_empty(), "boss trên 50%")
    boss.take_damage(1.0, boss.global_position)
    _expect(boss.boss_phase == 2 and adds == ["peak_wisp", "peak_wisp"], "pha 2 tại 50% và hai tinh linh")
    boss.take_damage(boss.maximum_health * 0.25, boss.global_position)
    _expect(boss.boss_phase == 2 and adds.size() == 2, "pha 2 chỉ kích hoạt một lần")
    player.position = Vector3(0.0, 0.0, -3.0)
    _expect(boss.force_skill("peak_ice_rain"), "pha 2 có Mưa Sao Băng")
    _expect(boss.skill_duration >= 1.0 and boss._ice_rain_points.size() == 5, "cảnh báo năm vòng tròn")
    boss._cancel_skill()

    var guard: PrototypeEnemy = mobs["peak_bronze_guard"]
    var health_before: float = guard.health
    guard.take_damage(100.0, guard.global_position)
    _expect(is_equal_approx(health_before - guard.health, 50.0), "giáp giảm một nửa sát thương")
    guard.take_damage(25.0, guard.global_position, false, "fire", player)
    guard.take_damage(25.0, guard.global_position, false, "wood", player)
    _expect(is_equal_approx(guard._reaction_armor_open, 6.0), "phản ứng mở giáp trong 6 giây")
    health_before = guard.health
    guard.take_damage(100.0, guard.global_position)
    _expect(is_equal_approx(health_before - guard.health, 100.0), "giáp mở nhận đủ sát thương")
    guard._physics_process(6.0)
    _expect(is_equal_approx(guard._reaction_armor_scale(), 0.5), "giáp hồi lại")


func _check_gear() -> void:
    var stats: CharacterStats = CharacterStats.new()
    var baseline: Dictionary = stats.derived()
    var pieces: Array = SetDB.definition("starstone")["items"]
    for index: int in pieces.size():
        var item: ItemData = ItemDB.get_item(pieces[index])
        stats.add_item(item)
        stats.equip(stats.inventory.back())
        var derived: Dictionary = stats.derived()
        _expect(is_equal_approx(float(derived.crit_dmg), float(baseline.crit_dmg) * (1.15 if index >= 1 else 1.0)), "chí mạng Bộ Đá Sao")
        _expect(is_equal_approx(float(derived.skill_power), float(baseline.skill_power) * (1.15 if index == 3 else 1.0)), "sát thương kỹ năng Bộ Đá Sao")
        _expect(is_equal_approx(stats.skill_mana_cost(20.0), 18.0 if index == 3 else 20.0), "mana Bộ Đá Sao")
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 18
    var found: bool = false
    for step: int in 20:
        var drops: Array[String] = SetDB.roll_loot("r4_peak", false, true, rng)
        _expect(drops.has("aether_shard"), "boss luôn rơi Mảnh Aether")
        for id: String in drops:
            found = found or SetDB.set_for_item(id) == "starstone"
    _expect(found, "boss R4 có thể rơi Bộ Đá Sao")
    var high_tier: bool = false
    for step: int in 20:
        var weapon: Dictionary = WeaponLoot.choose("r4_peak", "knight", true, false, rng)
        _expect(not str(weapon.get("item_id", "")).is_empty(), "bảng vũ khí R4 hợp lệ")
        high_tier = high_tier or int(weapon.get("tier", 0)) == 7
    _expect(high_tier, "bảng R4 có vũ khí bậc 7")


func _check_cold(game: Node3D, player: PrototypePlayer) -> void:
    var builder: Node3D = Builder.new()
    game.player = player
    game.r4_root = builder
    player.position = Vector3(6.0, Layout.SNOW_LINE - 3.0, -293.0)
    game._update_peak_cold(12.0, true)
    _expect(player.cold_stacks == 0, "không tích tại ngưỡng cao độ")
    player.position.y += 1.0
    game._update_peak_cold(5.99, true)
    _expect(player.cold_stacks == 0, "chưa đủ 6 giây")
    game._update_peak_cold(0.02, true)
    _expect(player.cold_stacks == 1, "tích sau 6 giây")
    game._update_peak_cold(30.0, true)
    _expect(player.cold_stacks == 5 and is_equal_approx(player.cold_movement_scale(), 0.70), "tối đa 5 tầng, giảm tốc 30%")
    var cold_damage: float = player._damage_bonus("none")
    builder.warm_points.append(player.position)
    game._update_peak_cold(2.0, true)
    _expect(player.cold_stacks == 3, "lửa làm tan 1 tầng mỗi giây")
    builder.warm_points.clear()
    player.apply_food_effect(ItemDB.get_item("potion_warmth"))
    _expect(player.cold_stacks == 0 and player.has_buff_flag("warmth"), "uống thuốc xóa lạnh ngay")
    _expect(is_equal_approx(cold_damage, 0.75 * player._damage_bonus("none")), "5 tầng giảm 25% sát thương")
    game._update_peak_cold(30.0, true)
    _expect(player.cold_stacks == 0, "thuốc chặn tích lạnh")
    player.food_buffs.clear()
    game._update_peak_cold(6.0, true)
    game._update_peak_cold(0.0, false)
    _expect(player.cold_stacks == 0, "rời R4 xóa lạnh")
    builder.free()


func _expect(value: bool, message: String) -> void:
    if not value:
        failed = true
        printerr("[peak_combat] FAIL · " + message)
