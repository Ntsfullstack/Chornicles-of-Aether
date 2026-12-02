extends SceneTree

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
const Layout = preload("res://prototype/world/regions/r7_layout.gd")
const BOSS: String = "highland_ancient_dragon"

var _failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    var game: Main = GameScene.instantiate()
    root.add_child(game)
    _check_spawns(game)
    _check_boss(game)
    _check_loot_and_set()
    print("[highland_combat] %s · bãi quái, Ignaros, kháng lửa và chiến lợi phẩm" % ("PASS" if _failures == 0 else "FAIL"))
    quit(0 if _failures == 0 else 1)


func _check_spawns(game: Main) -> void:
    var zones: Array[Dictionary] = game.world_data.pois_of_type(Layout.ID, "spawn_zone")
    _expect(zones.size() == 7, "Có bảy bãi quái")
    var checked: Dictionary = {}
    for zone: Dictionary in zones:
        var table: Array = zone.enemy_table
        _expect(not table.is_empty() and table.size() == int(zone.max_alive), "Bảng quái " + zone.id)
        for slot: int in table.size():
            zone["member"] = slot
            var at: Vector3 = game._spawn_at(zone)
            var id: String = table[slot]
            var xz: Vector2 = Vector2(at.x, at.z)
            _expect(Layout.walkable(xz) and absf(at.y - Layout.height(xz) - 0.22) <= 0.5, "Cao độ spawn " + id)
            if checked.has(id):
                continue
            checked[id] = true
            _expect(id in EnemyDB.ids(), "Có archetype " + id)
            var enemy: PrototypeEnemy = game._create_enemy(id, at, int(zone.level), id, "overworld")
            enemy.set_physics_process(false)
            _expect(enemy.visual != null and not enemy.visual.animation_player.get_animation_list().is_empty(), "Scene và clip " + id)
            if id == "highland_flame_warden":
                _check_warden(enemy)
            game._remove_enemy(enemy)
    _expect(checked.size() == 6, "Có sáu archetype R7")


func _check_boss(game: Main) -> void:
    var zone: Dictionary = game.world_data.poi("highland_boss_spawn")
    var at: Vector3 = game._spawn_at(zone)
    game.player.global_position = at + Vector3.RIGHT * 6.0
    var streamer: WorldStreamer = game.r7_root.streamer
    var coord: Vector2i = streamer.chunk_coord(at)
    streamer.active_chunks[coord] = game.r7_root
    _expect(not game._overworld_spawn_eligible(zone, at, false), "Boss bị khóa trước khi thắp rune")
    _expect(game.r7_root.get_node("SleepingDragon").visible, "Rồng ngủ hiện trước trận")
    for rune: String in ["stone", "wind", "fire"]:
        game._touch_highland_rune(rune)
    var quests: QuestManager = game.quest_manager
    _expect(not quests.get_quest("ch7_boss").is_empty() and not game._overworld_spawn_eligible(zone, at, false),
        "Đủ rune vẫn phải chờ nhiệm vụ Ignaros")
    for state: String in [QuestManager.LOCKED, QuestManager.AVAILABLE, QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]:
        quests.states["ch7_boss"] = state
        _expect(game._overworld_spawn_eligible(zone, at, false) == (state in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]), "Điều kiện nhiệm vụ " + state)
    game._sync_overworld_spawns()
    var boss: PrototypeEnemy
    for enemy: PrototypeEnemy in game.enemies:
        if enemy.archetype_id == BOSS:
            boss = enemy
            break
    _expect(is_instance_valid(boss) and not game.r7_root.get_node("SleepingDragon").visible, "Boss đang sống thay thế rồng ngủ")
    if boss != null:
        _check_phases(boss)
    streamer.active_chunks.erase(coord)
    game._sync_overworld_spawns()
    _expect(game.r7_root.get_node("SleepingDragon").visible and not game.enemies.has(boss), "Rồng ngủ hiện lại sau khi boss rời vùng tải")


func _check_phases(boss: PrototypeEnemy) -> void:
    _expect(boss.force_skill("highland_dragon_breath") and boss.skill_duration >= 1.0
        and boss.skill_telegraph.get_child_count() == 2, "Hơi lửa pha một quét ba dải")
    _expect(boss.force_skill("highland_dragon_tail") and boss.active_skill.get("rear_half", false), "Pha một quét đuôi phía sau")
    boss.take_damage(boss.maximum_health * 0.40 - 1.0, boss.position)
    _expect(boss.boss_phase == 1, "Boss ở pha một trên 60%")
    boss.take_damage(1.0, boss.position)
    _expect(boss.boss_phase == 2 and boss.visual.current_animation == "Dragon_Flying"
        and is_equal_approx(boss.visual.position.y, 3.0) and boss.summoned_minions.size() == 2, "Boss bay và gọi hai rồng non tại 60%")
    _expect(boss.force_skill("highland_dragon_meteor") and is_equal_approx(boss.skill_duration, 1.2)
        and boss._meteor_points.size() == 5, "Năm vùng thiên thạch báo trước 1,2 giây")
    boss.take_damage(boss.maximum_health * 0.35 - 1.0, boss.position)
    _expect(boss.boss_phase == 2, "Boss còn bay trên 25% và vẫn nhận sát thương")
    boss.take_damage(1.0, boss.position)
    _expect(boss.boss_phase == 3 and is_zero_approx(boss.visual.position.y)
        and is_equal_approx(boss.attack_speed, 1.25), "Boss đáp đất và cuồng nộ tại 25%")
    _expect(boss.force_skill("highland_dragon_doom") and is_equal_approx(boss.skill_duration, 1.6), "Hơi Thở Diệt Vong báo trước 1,6 giây")


func _check_warden(warden: PrototypeEnemy) -> void:
    var before: float = warden.health
    var balance: float = Elements.multiplier("fire", warden.combat_element())
    warden.take_damage(100.0, warden.position, false, "fire")
    _expect(is_equal_approx(before - warden.health, 60.0 * balance), "Hộ Vệ giảm 40% sát thương lửa")
    var zone: Dictionary = EnemySkills.by_id(warden.rank, 1, "highland_warden_zone", warden.archetype_id)
    _expect(int(zone.strikes) == 3 and is_equal_approx(float(zone.cooldown), 4.5), "Vùng lửa có ba nhịp, hồi 4,5 giây")


func _check_loot_and_set() -> void:
    var stats: CharacterStats = CharacterStats.new()
    var base: Dictionary = stats.derived()
    var slots: Array[String] = ["armor", "accessory_1", "accessory_2", "ring"]
    var pieces: Array = SetDB.definition("dragonscale")["items"]
    var hp: float = base.hp
    var armor: float = base.armor
    for index: int in pieces.size():
        var item: ItemData = ItemDB.get_item(pieces[index])
        _expect(item != null and item.rarity == "UR", "Mảnh UR " + str(pieces[index]))
        stats.equipped[slots[index]] = {"item": item}
        hp += float(item.stats.get("hp", 0.0))
        armor += float(item.stats.get("armor", 0.0))
        var now: Dictionary = stats.derived()
        _expect(is_equal_approx(stats.elemental_bonus("fire"), 0.15 if index >= 1 else 0.0), "Hai mảnh tăng sát thương Lửa")
        _expect(is_equal_approx(float(now.armor), armor * (1.10 if index >= 1 else 1.0)), "Hai mảnh tăng 10% giáp")
        _expect(absf(float(now.hp) - roundf(hp * (1.15 if index == 3 else 1.0))) <= 1.0
            and is_equal_approx(float(now.damage_scale), 1.12 if index == 3 else 1.0), "Bốn mảnh tăng 15% máu và 12% sát thương")
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = 22
    var set_drops: int = 0
    for roll: int in 200:
        var drops: Array[String] = SetDB.roll_loot(Layout.ID, false, true, rng)
        _expect(drops.count("aether_shard") == 3, "Boss luôn rơi ba mảnh Aether")
        for id: String in drops:
            set_drops += 1 if id in pieces else 0
    _expect(set_drops >= 56 and set_drops <= 104, "Boss rơi bộ Vảy Rồng khoảng 40%")
    _expect(not FragmentDB.pick(Layout.ID, rng).is_empty(), "Có mảnh ghép R7")
    var tier_eight: Dictionary = WeaponLoot.choose(Layout.ID, "rogue", false, true, rng)
    _expect(tier_eight.tier == 8 and ItemDB.get_item(tier_eight.item_id) != null, "Loot vũ khí boss R7 đạt bậc 8")
    var signature_weapon: ItemData = ItemDB.get_item("ignaros_greatsword_ur")
    _expect(signature_weapon != null and signature_weapon.weapon_class == "two_hand"
        and signature_weapon.weapon_element == "fire", "Đại Kiếm Ignaros là vũ khí hai tay hệ Lửa")


func _expect(condition: bool, label: String) -> void:
    if not condition:
        _failures += 1
        print("[highland_combat] FAIL · " + label)
