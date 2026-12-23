extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const Layout = preload("res://prototype/world/regions/r6_layout.gd")
const Builder = preload("res://prototype/world/regions/r6_temple_builder.gd")
const REGION: String = "r6_temple"

var failed: bool = false


func _initialize() -> void:
    SaveSystem.enabled = false  # Save v2: không đọc/ghi account_save.json thật (Cộng Hưởng) → test tất định
    _run.call_deferred()


func _run() -> void:
    var game: Main = Main.new()
    game.quest_manager = QuestManager.new(game.world_data)
    game.r6_root = Builder.new()
    var arena: Node3D = Node3D.new()
    root.add_child(arena)
    arena.add_child(game.r6_root)
    game.r6_root.add_child(game.r6_root.streamer)
    game.r6_root.streamer.bounds = Layout.BOUNDS
    game.r6_root.streamer.chunk_size = Layout.CHUNK_SIZE
    var player: PrototypePlayer = PrototypePlayer.new()
    player.stats = CharacterStats.new()
    arena.add_child(player)
    player.set_physics_process(false)
    game.player = player
    var actors: Dictionary = _check_spawns(game, arena)
    var boss_zone: Dictionary = game.world_data.poi("temple_boss_spawn")
    _check_boss_gate(game, boss_zone)
    if actors.has("temple_twin_gods"):
        _check_boss(actors["temple_twin_gods"], player)
    if actors.has("temple_eclipse_knight"):
        _check_knight(actors["temple_eclipse_knight"])
    if actors.has("temple_sun_gargoyle"):
        var gargoyle: PrototypeEnemy = actors["temple_sun_gargoyle"]
        player.position = gargoyle.position + Vector3.RIGHT * 3.0
        _expect(gargoyle.force_skill("temple_sun_slam") and gargoyle.skill_duration >= 0.8, "Cảnh báo cú nhảy ít nhất 0,8 giây")
        gargoyle._cancel_skill()
    _check_eclipse(player.stats)
    game.free()
    arena.queue_free()
    await process_frame
    print("[temple_combat] %s" % ("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)


func _check_spawns(game: Main, arena: Node3D) -> Dictionary:
    var zones: Array[Dictionary] = game.world_data.pois_of_type(REGION, "spawn_zone")
    _expect(zones.size() == 7, "Có bảy bãi xuất hiện")
    var actors: Dictionary = {}
    for zone: Dictionary in zones:
        var table: Array = zone["enemy_table"]
        _expect(not table.is_empty() and table.size() == int(zone.max_alive), str(zone.id))
        for slot: int in table.size():
            var id: String = str(table[slot])
            _expect(id in EnemyDB.ids(), "Có archetype " + id)
            zone["member"] = slot
            var at: Vector3 = game._spawn_at(zone)
            var xz: Vector2 = Vector2(at.x, at.z)
            _expect(Layout.walkable(xz) and absf(at.y - Layout.height(xz)) <= 0.5, "Vị trí trên mặt đảo " + id)
            if actors.has(id) or id not in EnemyDB.ids():
                continue
            var enemy: PrototypeEnemy = PrototypeEnemy.new()
            enemy.position = at
            enemy.configure_archetype(id, int(zone.level))
            arena.add_child(enemy)
            enemy.set_physics_process(false)
            enemy.build_body()
            enemy.setup(game.player)
            _expect(enemy.visual != null and not enemy.visual.animation_player.get_animation_list().is_empty(), "Scene và clip " + id)
            actors[id] = enemy
    _expect(actors.size() == 6, "Có sáu archetype R6")
    return actors


func _check_boss_gate(game: Main, zone: Dictionary) -> void:
    var at: Vector3 = game._spawn_at(zone)
    game.player.position = at + Vector3.RIGHT * 4.0
    var streamer: WorldStreamer = game.r6_root.streamer
    streamer.active_chunks[streamer.chunk_coord(at)] = game.r6_root
    var quest: QuestManager = game.quest_manager
    quest.definitions.erase("ch6_boss")
    _expect(not game._overworld_spawn_eligible(zone, at, false), "Boss chờ hai bàn thờ")
    game.r6_root.set_altar_lit("sun", true, true)
    _expect(not game._overworld_spawn_eligible(zone, at, false), "Một bàn thờ vẫn chưa đủ")
    game.r6_root.set_altar_lit("moon", true, true)
    _expect(game._overworld_spawn_eligible(zone, at, false), "Hai bàn thờ mở boss khi chưa có nhiệm vụ")
    quest.definitions["ch6_boss"] = {"id": "ch6_boss"}
    for state: String in [QuestManager.LOCKED, QuestManager.AVAILABLE, QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]:
        quest.states["ch6_boss"] = state
        var unlocked: bool = state in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]
        _expect(game._overworld_spawn_eligible(zone, at, false) == unlocked, "Cổng boss theo nhiệm vụ " + state)
    game.player.position.y = 0.0
    _expect(not game._overworld_spawn_eligible(zone, at, false), "Boss chỉ xuất hiện trên bản đồ R6")


func _check_boss(boss: PrototypeEnemy, player: PrototypePlayer) -> void:
    player.position = boss.position + Vector3.RIGHT * 4.0
    _expect(boss.force_skill("temple_sun_beam") and boss.skill_duration >= 1.0, "Cảnh báo tia Mặt Trời")
    if is_instance_valid(boss.skill_telegraph):
        _expect(boss.skill_origin.distance_to(boss.skill_target_position) >= 15.0, "Dải tia dài qua đấu trường")
        _expect(boss.skill_telegraph.global_position.y > 60.0, "Cảnh báo nằm ở cao độ R6")
        _expect(boss.skill_telegraph.get_child_count() == 2, "Có ba dải cảnh báo tia sáng")
        boss._process_skill(1.01)
        boss._process_skill(0.01)
        _expect(boss._strikes_left == 2 and is_instance_valid(boss.skill_telegraph), "Tia thứ nhất quét trước hai tia còn lại")
        boss._process_skill(0.21)
        boss._process_skill(0.21)
        _expect(boss._strikes_left == 0 and boss.skill_telegraph == null, "Tia thứ ba kết thúc chuỗi quét")
    _expect(boss.force_skill("temple_sun_orb"), "Có quả cầu Mặt Trời ở pha một")
    _expect(not boss.force_skill("temple_eclipse_circle"), "Nhật Thực chỉ ở pha hai")
    var adds: Array[int] = []
    boss.minions_requested.connect(func(_caster: PrototypeEnemy, id: String, count: int) -> void:
        if id == "temple_moon_wraith":
            adds.append(count)
    )
    boss.take_damage(boss.maximum_health * 0.5 - 1.0, boss.position)
    _expect(boss.boss_phase == 1 and adds.is_empty(), "Pha một trên 50% máu")
    boss.take_damage(1.0, boss.position)
    _expect(boss.boss_phase == 2 and adds == [2] and boss.combat_element() == "dark", "Pha hai và hai hồn ma tại 50%")
    _expect(not boss.force_skill("temple_sun_beam") and boss.force_skill("temple_moon_crescent"), "Pha hai dùng Sóng Trăng")
    _expect(boss.force_skill("temple_eclipse_circle") and is_equal_approx(boss.skill_duration, 1.5), "Nhật Thực báo trước 1,5 giây")
    _expect(boss.skill_target_position.is_equal_approx(player.position), "Vòng Nhật Thực nhắm vị trí người chơi")
    boss._cancel_skill()


func _check_knight(knight: PrototypeEnemy) -> void:
    var changes: Array[bool] = []
    knight.eclipse_stance_changed.connect(func(sun: bool) -> void: changes.append(sun))
    knight.awakened = true
    knight.target.position = knight.position + Vector3.RIGHT * 2.0
    for weakness: String in ["dark", "light"]:
        for element: String in ["", "fire", "light", "dark"]:
            knight.element_state.clear()
            var before: float = knight.health
            var balance: float = 1.0 if element.is_empty() else Elements.multiplier(element, knight.combat_element())
            knight.take_damage(100.0, knight.position, false, element)
            var expected: float = 100.0 * balance * (1.0 if element == weakness else 0.5)
            _expect(is_equal_approx(before - knight.health, expected), "Giảm sát thương ở thế yếu " + weakness + " trước đòn " + element)
        knight._physics_process(7.9)
        _expect(knight.eclipse_sun_stance == (weakness == "dark"), "Giữ thế đủ 8 giây")
        knight._physics_process(0.11)
    _expect(changes == [false, true], "Đổi thế Trăng rồi Mặt Trời")


func _check_eclipse(stats: CharacterStats) -> void:
    var slots: Array[String] = ["armor", "accessory_1", "accessory_2", "ring"]
    var pieces: Array = SetDB.definition("eclipse")["items"]
    var base: Dictionary = stats.derived()
    for index: int in pieces.size():
        var item: ItemData = ItemDB.get_item(pieces[index])
        _expect(item != null and item.rarity == "UR", str(pieces[index]) + " có bậc UR")
        if item == null:
            continue
        stats.equipped[slots[index]] = {"item": item}
        var bonus: float = 0.15 if index >= 1 else 0.0
        _expect(is_equal_approx(stats.elemental_bonus("light"), bonus) and is_equal_approx(stats.elemental_bonus("dark"), bonus), "Hai mảnh tăng sát thương Ánh sáng và Bóng tối")
        var now: Dictionary = stats.derived()
        _expect(is_equal_approx(float(now.skill_power), float(base.skill_power) * (1.12 if index == 3 else 1.0)), "Bốn mảnh tăng 12% sát thương kỹ năng")
        _expect(is_equal_approx(float(now.crit) - float(base.crit), 10.0 if index == 3 else 0.0), "Bốn mảnh cộng 10 điểm phần trăm chí mạng")

    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 21
    var set_drops: int = 0
    for roll: int in 200:
        var drops: Array[String] = SetDB.roll_loot(REGION, false, true, rng)
        _expect("aether_shard" in drops, "Boss luôn rơi mảnh Aether")
        for id: String in drops:
            set_drops += 1 if id in pieces else 0
    _expect(set_drops >= 50 and set_drops <= 90, "Bộ Nhật Nguyệt rơi khoảng 35%")
    _expect(not FragmentDB.pick(REGION).is_empty(), "R6 có mảnh")
    _expect(FragmentDB.specs().get("eclipse_wand_ur", {}).get("boss") == "temple_twin_gods", "Mảnh đũa gắn với boss")
    _expect(ItemDB.get_item("eclipse_wand_ur") != null and ItemDB.get_item("frag_eclipse_wand_ur") != null, "Đũa và mảnh đũa UR tồn tại")


func _expect(value: bool, message: String) -> void:
    if not value:
        failed = true
        print("[temple_combat] FAIL " + message)
