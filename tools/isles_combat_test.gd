extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const Layout = preload("res://prototype/world/regions/r5_layout.gd")
const REGION: String = "r5_isles"

var failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    var game: Node3D = Main.new()
    game.quest_manager = QuestManager.new(game.world_data)
    var arena: Node3D = Node3D.new()
    root.add_child(arena)
    var player: PrototypePlayer = PrototypePlayer.new()
    player.stats = CharacterStats.new()
    arena.add_child(player)
    player.set_physics_process(false)
    var actors: Dictionary = _check_spawns(game, arena, player)
    _check_kraken(game, actors["isles_kraken"], player)
    _check_ironbeard(actors["isles_ironbeard"], player)
    var bomber: PrototypeEnemy = actors["isles_bomber"]
    _expect(bomber.force_skill("isles_bomb_lob") and bomber.skill_duration >= 0.8, "vòng bom báo trước ít nhất 0,8 giây")
    bomber._cancel_skill()
    _check_coral(actors["isles_deckhand"], player)
    game.free()
    arena.queue_free()
    await process_frame
    print("[isles_combat] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


func _check_spawns(game: Node3D, arena: Node3D, player: PrototypePlayer) -> Dictionary:
    var zones: Array[Dictionary] = game.world_data.pois_of_type(REGION, "spawn_zone")
    _expect(zones.size() == 7, "số bãi xuất hiện")
    var actors: Dictionary = {}
    for zone: Dictionary in zones:
        var table: Array = zone["enemy_table"]
        _expect(not table.is_empty(), str(zone.id))
        _expect(int(zone.max_alive) == table.size(), "mỗi quái có một ô xuất hiện: " + str(zone.id))
        for slot: int in table.size():
            var id: String = str(table[slot])
            _expect(id in EnemyDB.ids(), "archetype " + id)
            zone["member"] = slot
            var at: Vector3 = game._spawn_at(zone)
            var terrain: float = Layout.height(Vector2(at.x, at.z))
            _expect(absf(at.y - maxf(terrain, -0.4)) <= 0.5, "cao độ " + id)
            if id == "isles_kraken":
                _expect(is_equal_approx(at.y, maxf(terrain, Layout.WATER_Y - 0.2)), "Kraken ở mặt nước")
            else:
                _expect(Layout.walkable(Vector2(at.x, at.z)), "có thể tiếp cận " + id)
            if id == "isles_tentacle":
                _expect(absf(terrain - Layout.WATER_Y) < 1.0, "xúc tu ở mép nước")
            if actors.has(id):
                continue
            var enemy: PrototypeEnemy = PrototypeEnemy.new()
            enemy.position = at
            enemy.configure_archetype(id, int(zone.level))
            arena.add_child(enemy)
            enemy.set_physics_process(false)
            enemy.build_body()
            enemy.setup(player)
            _expect(enemy.visual != null and not enemy.visual.animation_player.get_animation_list().is_empty(), "scene và clip " + id)
            actors[id] = enemy
    _expect(actors.size() == 7, "số archetype R5")
    return actors


func _check_kraken(game: Node3D, boss: PrototypeEnemy, player: PrototypePlayer) -> void:
    var quest: QuestManager = game.quest_manager
    var previous: Dictionary = quest.get_quest("ch5_kraken")
    quest.definitions.erase("ch5_kraken")
    _expect(game._kraken_unlocked(), "mở boss khi chưa có nhiệm vụ")
    quest.definitions["ch5_kraken"] = {"id": "ch5_kraken"}
    for state: String in [QuestManager.LOCKED, QuestManager.AVAILABLE, QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]:
        quest.states["ch5_kraken"] = state
        _expect(game._kraken_unlocked() == (state in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]), "trạng thái nhiệm vụ " + state)
    if not previous.is_empty():
        quest.definitions["ch5_kraken"] = previous

    var beach: Vector2 = Layout.BOSS_BEACH
    player.position = Vector3(beach.x, Layout.height(beach), beach.y)
    var original: Vector3 = boss.position
    boss.velocity = Vector3(4.0, -7.0, 0.0)
    boss._physics_process(0.1)
    _expect(boss.position == original and boss.velocity == Vector3.ZERO and boss.terrain_agent == null, "boss đứng yên")
    _expect(boss.awakened, "boss hoạt động từ bãi cát")
    var shoreline: Vector2 = beach + Vector2(0.0, -10.0)
    player.position = Vector3(shoreline.x, Layout.height(shoreline), shoreline.y)
    player.look_at(Vector3(original.x, player.position.y, original.z))
    _expect(Layout.walkable(shoreline) and player.basic_attack_would_hit(boss), "đánh cận chiến được từ mép bãi")
    player.position = Vector3(beach.x, Layout.height(beach), beach.y)
    _expect(boss.force_skill("isles_kraken_slam") and boss.skill_duration >= 1.0, "cảnh báo đập xúc tu")
    _expect(not boss.force_skill("isles_tsunami"), "chỉ có Sóng Thần ở pha hai")
    var adds: Array[int] = []
    boss.minions_requested.connect(func(_caster: PrototypeEnemy, id: String, count: int) -> void:
        if id == "isles_tentacle":
            adds.append(count)
    )
    boss.take_damage(boss.maximum_health * 0.5 - 1.0, original)
    _expect(boss.boss_phase == 1 and adds.is_empty(), "pha một trên 50%")
    boss.take_damage(1.0, original)
    _expect(boss.boss_phase == 2 and adds == [3], "pha hai và ba xúc tu tại 50%")
    _expect(boss.force_skill("isles_tsunami") and is_equal_approx(boss.skill_duration, 1.2), "cảnh báo Sóng Thần 1,2 giây")
    _expect(boss.skill_origin.distance_to(boss.skill_target_position) >= 18.0, "Sóng Thần đi dọc bãi")
    boss._cancel_skill()


func _check_ironbeard(elite: PrototypeEnemy, player: PrototypePlayer) -> void:
    var before: float = elite.health
    elite.take_damage(100.0, elite.position)
    _expect(is_equal_approx(before - elite.health, 60.0), "giáp giảm sát thương 40%")
    elite.take_damage(10.0, elite.position, false, "fire", player)
    _expect(Elements.marked(elite.element_state, "fire") and is_equal_approx(elite._reaction_armor_open, 5.0), "Lửa đốt trong 5 giây")
    before = elite.health
    elite.take_damage(100.0, elite.position)
    _expect(is_equal_approx(before - elite.health, 100.0), "giáp mất hiệu lực khi cháy")
    _expect(elite.force_skill("isles_cannon_support"), "Pháo Yểm Trợ")
    _expect(elite._cannon_strike_points.size() == 3 and is_equal_approx(elite.skill_duration, 1.0), "ba vòng pháo báo trước một giây")
    _expect(is_equal_approx(float(elite.skill_cooldowns["isles_cannon_support"]), 10.0), "pháo hồi sau 10 giây")
    elite._cancel_skill()


func _check_coral(enemy: PrototypeEnemy, player: PrototypePlayer) -> void:
    var stats: CharacterStats = player.stats
    var slots: Array[String] = ["armor", "accessory_1", "accessory_2", "ring"]
    var pieces: Array = SetDB.definition("coral")["items"]
    var base_fire: float = stats.elemental_bonus("fire")
    for index: int in pieces.size():
        var item: ItemData = ItemDB.get_item(pieces[index])
        stats.equipped[slots[index]] = {"item": item}
        _expect(is_equal_approx(stats.elemental_bonus("fire") - base_fire, 0.15 if index >= 1 else 0.0), "hai mảnh tăng sát thương Lửa")
        _expect(is_equal_approx(stats.wading_damage_scale(true), 1.1 if index == 3 else 1.0), "bốn mảnh tăng sát thương khi lội nước")

    var before: float = enemy.health
    player.in_stream = false
    enemy.take_damage(100.0, enemy.position, false, "", player)
    _expect(is_equal_approx(before - enemy.health, 100.0), "sát thương trên cạn")
    before = enemy.health
    player.in_stream = true
    enemy.take_damage(100.0, enemy.position, false, "", player)
    _expect(is_equal_approx(before - enemy.health, 110.0), "sát thương khi lội nước")

    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 20
    var coral_drops: int = 0
    for roll: int in 200:
        var drops: Array[String] = SetDB.roll_loot(REGION, false, true, rng)
        _expect("aether_shard" in drops, "boss luôn rơi mảnh Aether")
        for id: String in drops:
            coral_drops += 1 if id in pieces else 0
    _expect(coral_drops >= 50 and coral_drops <= 90, "tỉ lệ rơi San Hô Đỏ khoảng 35%")
    _expect(not FragmentDB.pick(REGION).is_empty(), "mảnh từ R5")
    _expect(FragmentDB.pick(REGION, rng, "blade") == "frag_ember_blade_ur", "mảnh vũ khí UR")


func _expect(value: bool, message: String) -> void:
    if not value:
        failed = true
        print("[isles_combat] FAIL " + message)
