extends SceneTree
## Đợt A — Day 0 FTUE (A2 · A3 · A7): Chơi mới ở rìa Hố Sao Băng, đánh quái trong < 30 s mô phỏng,
## ch0_awakening → ch1_intro, Progressive HUD 4 bước, save cũ (thiếu tutorial_stage → 99, HUD đủ),
## "Mặc ngay" 1 chạm, quà Eira cuối ch1_return một lần, tinh luyện +1 miễn phí lần đầu, chấm đỏ & gợi ý.
##   godot --headless --path . --script res://tools/day0_ftue_test.gd

const Main = preload("res://prototype/prototype_main.gd")
const GameScene = preload("res://prototype/prototype_main.tscn")
const SmartBadges = preload("res://prototype/ui/smart_badges.gd")
const PHYSICS_DT: float = 1.0 / 60.0

var _failures: int = 0


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-day0-%d.json" % OS.get_process_id())
    SaveSystem.enabled = false
    SaveSystem.wipe()
    var game: Main = GameScene.instantiate()
    game.start_fresh = true
    root.add_child(game)
    for i: int in 8:
        await physics_frame
    var stats: CharacterStats = game.char_stats
    var quests: QuestManager = game.quest_manager
    var ftue: Node = game.ftue

    # ---- 1. Chỗ đứng ở rìa Hố Sao Băng ----
    var crater: Vector3 = game.world_data.poi_position("meteor_crater")
    var at: Vector3 = game.player.global_position
    var rim: float = _flat(at, crater)
    _expect(rim > 5.0 and rim < 11.0, "spawn on the crater rim (%.1f m from centre)" % rim)
    _expect(game.r1_map.bounds.has_point(Vector2(at.x, at.z)), "spawn inside Rừng Lam Vụ")
    var eira: Node3D = _npc(game, "Eira")
    var eira_distance: float = _flat(at, eira.global_position)
    _expect(eira_distance > 22.0 and eira_distance < 34.0, "Eira waits ~28 m away (%.1f m)" % eira_distance)
    var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 3.0)
    down.exclude = [game.player.get_rid()]
    var ground: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(down)
    _expect(not ground.is_empty() and game.player.is_on_floor(), "spawn stands on a floor")
    _expect(stats.tutorial_stage == 0, "new game starts at tutorial stage 0")
    _expect(quests.tracked_id == "ch0_awakening" and quests.get_status("ch0_awakening") == QuestManager.ACTIVE
        and quests.get_status("ch1_intro") == QuestManager.LOCKED, "ch0_awakening comes before ch1_intro")
    _expect(ftue.opening_enemies.size() == 2, "two opening wolves spawn")
    for wolf: PrototypeEnemy in ftue.opening_enemies:
        _expect(wolf.archetype_id == "forest_wolf" and is_equal_approx(wolf.maximum_health, 40.0) and wolf.awakened,
            "opening wolf has 40 HP and charges")
    _expect(EnemyDB.scaled_stats("forest_wolf", 1)["hp"] > 100.0, "archetype base HP untouched")
    _expect_stage_hud(game, 0)

    # ---- 2. Save giữa màn mở đầu rồi Tiếp tục: không mất tiến độ ----
    stats.player_name = "Lu"
    SaveSystem.enabled = true
    game._save_game()
    var resumed: Main = GameScene.instantiate()
    root.add_child(resumed)
    SaveSystem.enabled = false
    for i: int in 4:
        await physics_frame
    _expect(resumed.char_stats.tutorial_stage == 0 and resumed.quest_manager.get_status("ch0_awakening") == QuestManager.ACTIVE
        and resumed.ftue.opening_enemies.size() == 2, "resume mid-opening keeps stage, quest and wolves")
    resumed.queue_free()
    await process_frame
    await process_frame

    # ---- 3. Vào đánh trong < 30 s mô phỏng ----
    var elapsed: float = 0.0
    var first_hit: float = -1.0
    while elapsed < 60.0 and not ftue.opening_enemies.is_empty():
        var target: PrototypeEnemy = _nearest_alive(ftue.opening_enemies, game.player.global_position)
        if target == null:
            break
        var offset: Vector3 = target.global_position - game.player.global_position
        offset.y = 0.0
        game.player.set_move_input(Vector2(offset.x, offset.z).normalized() if offset.length() > 2.2 else Vector2.ZERO)
        game.player.begin_attack()
        game.player.release_attack()
        await physics_frame
        elapsed += PHYSICS_DT
        if first_hit < 0.0 and ftue.opening_hits > 0:
            first_hit = elapsed
        if elapsed > 30.0 and first_hit < 0.0:
            break
    game.player.set_move_input(Vector2.ZERO)
    print("[day0] first hit after %.2f s simulated, Eira %.1f m from spawn" % [first_hit, eira_distance])
    _expect(first_hit >= 0.0 and first_hit < 30.0, "first hit lands in %.1f s (< 30 s)" % first_hit)
    for wolf: PrototypeEnemy in ftue.opening_enemies.duplicate():
        if is_instance_valid(wolf) and not wolf.dead:
            wolf.take_damage(9999.0, game.player.global_position)
    await process_frame
    _expect(stats.tutorial_stage >= 1, "two hits open stage 1")
    _expect_stage_hud(game, 1)
    _expect(quests.objective_progress("ch0_awakening", 0) == 2, "both wolves count for ch0")

    # ---- 4. Mảnh Aether phát sáng → Eira gọi → ch1_intro ----
    _expect(is_instance_valid(ftue.shard_node) and ftue.shard_node.get_node_or_null("AetherGlow") != null, "glowing shard drops")
    _expect(game._quest_target().distance_to(ftue.shard_node.global_position) < 0.5, "HUD arrow points at the shard")
    game.player.global_position = ftue.shard_node.global_position
    game._update_loot_pickup()
    _expect(quests.get_status("ch0_awakening") == QuestManager.COMPLETED, "picking the shard completes ch0")
    await process_frame
    await process_frame
    _expect(game.dialogue_overlay != null, "Eira calls the player")
    if game.dialogue_overlay != null:
        game.dialogue_overlay._accept()
    await process_frame
    _expect(quests.get_status("ch0_awakening") == QuestManager.REWARDED and quests.get_status("ch1_intro") == QuestManager.ACTIVE
        and quests.tracked_id == "ch1_intro", "ch0 reward starts ch1_intro")
    _expect(game._quest_target().distance_to(eira.global_position) < 0.5, "HUD arrow leads to Eira at the north gate")
    game.player.global_position = eira.global_position + Vector3(0.0, 0.5, -2.0)
    game._talk_to_quest_npc("Eira")
    if game.dialogue_overlay != null:
        game.dialogue_overlay._accept()
    await process_frame
    _expect(quests.get_status("ch1_intro") == QuestManager.REWARDED and quests.tracked_id == "ch1_graveyard", "Eira hands out the graveyard quest")
    _expect(stats.tutorial_stage == 2, "meeting Eira opens stage 2")
    _expect_stage_hud(game, 2)

    # ---- 5. Lên cấp 2 → bậc 3; nút phụ chỉ hiện khi đã mở khoá ----
    stats.add_exp(CharacterStats.exp_to_next(stats.level) - stats.xp)
    await process_frame
    _expect(stats.tutorial_stage == 3, "level 2 opens stage 3")
    _expect_stage_hud(game, 3)
    stats.mystic_skills["fire_seal"] = true
    await process_frame
    _expect(not game.action_buttons["fire_seal"].visible, "unlocked fire seal still waits for stage 4")
    stats.mystic_skills["fire_seal"] = false

    # ---- 6. Quà Eira cuối ch1_return (một lần) + chỉ đường Chiến Kỹ → Chòm Sao ----
    quests.states["ch1_graveyard"] = QuestManager.REWARDED
    quests.start("ch1_return")
    var sp_before: int = stats.skill_points
    var star_before: int = stats.star_points
    var level_before: int = stats.level
    game._talk_to_quest_npc("Eira")
    if game.dialogue_overlay != null:
        game.dialogue_overlay._accept()
    if quests.get_status("ch1_return") == QuestManager.COMPLETED:
        game._talk_to_quest_npc("Eira")
        if game.dialogue_overlay != null:
            game.dialogue_overlay._accept()
    await process_frame
    var levels: int = stats.level - level_before
    _expect(quests.get_status("ch1_return") == QuestManager.REWARDED, "ch1_return rewarded")
    _expect(stats.skill_points - sp_before - levels == 3 and stats.star_points - star_before - levels == 1,
        "Eira grants 3 skill points + 1 star point")
    var sp_after: int = stats.skill_points
    quests.quest_updated.emit("ch1_return")
    ftue._grant_eira_gift()
    _expect(stats.skill_points == sp_after and stats.ftue_flag("eira_gift"), "Eira's gift is given only once")
    _expect(stats.tutorial_stage == 4, "end of ch1_return opens stage 4")
    stats.mystic_skills["fire_seal"] = true
    await process_frame
    _expect(game.action_buttons["fire_seal"].visible and not game.action_buttons["mount"].visible,
        "stage 4: fire seal shows once unlocked, mount stays hidden while locked")
    stats.mystic_skills["fire_seal"] = false
    await process_frame
    _expect(str(stats.ftue_flags.get("guide", "")) == "martial", "guide points at Chiến Kỹ")
    game._open_inventory()
    await process_frame
    var menu: CharacterMenu = game.character_menu
    _expect(menu != null and menu._tab_buttons[3].get_node_or_null("GuideGlow") != null, "Chiến Kỹ tab glows")
    if menu != null:
        menu._switch(3)
        _expect(menu._tab_buttons[5].get_node_or_null("GuideGlow") != null and str(stats.ftue_flags.get("guide", "")) == "stars",
            "then the Chòm Sao tab glows")
        _expect(menu._tab_buttons[3].get_node_or_null("Badge").visible, "Chiến Kỹ badge with unspent points")
        menu._switch(5)
        _expect(not stats.ftue_flags.has("guide"), "guide ends at Chòm Sao")
        menu._close_menu()
    await process_frame
    paused = false

    # ---- 7. "Mặc ngay" 1 chạm ----
    var banner: Control = ftue.quick_equip
    _expect(stats.equipped.get("ring") == null, "ring slot starts empty")
    game.player.global_position = game.world_data.poi_position("village_spawn") + Vector3.UP * 0.5
    game._spawn_item_drop(game.player.global_position, "ring_silver")
    game._update_loot_pickup()
    _expect(banner.visible and str(banner.entry.item.id) == "ring_silver", "better ring shows the Mặc ngay card")
    _expect(banner.find_child("EquipNow", true, false) != null, "card has a Mặc ngay button")
    (banner.find_child("EquipNow", true, false) as Button).pressed.emit()
    var ring: Variant = stats.equipped.get("ring")
    _expect(ring != null and (ring as Dictionary).item.id == "ring_silver" and not banner.visible, "Mặc ngay equips the ring in one tap")
    var worse_count: int = stats.inventory.size()
    game._spawn_item_drop(game.player.global_position, "ore_iron")
    game._update_loot_pickup()
    _expect(not banner.visible and stats.inventory.size() >= worse_count, "materials never show the card")

    # ---- 8. Tinh luyện +1 miễn phí lần đầu ở Lò Rèn Hagan ----
    var weapon: Dictionary = stats.equipped["weapon"]
    stats.gold = 0
    var plus_before: int = int(weapon.get("plus", 0))
    _expect(stats.free_upgrade_available(weapon) and not stats.can_upgrade(weapon), "free first refine available without materials")
    var shop: ShopMenu = ShopMenu.open(root, stats, "forge")
    await process_frame
    var refine: Button = shop.find_child("RefineButton", true, false)
    _expect(refine != null and not refine.disabled and shop.find_child("FreeForgeNote", true, false) != null,
        "forge shows Miễn phí lần đầu")
    if refine != null:
        refine.pressed.emit()
    _expect(int(weapon.get("plus", 0)) == plus_before + 1 and stats.gold == 0 and stats.ftue_flag("free_forge_used"),
        "free refine gives +1 without cost")
    await process_frame
    refine = shop.find_child("RefineButton", true, false)
    _expect(refine != null and refine.disabled and shop.find_child("FreeForgeNote", true, false) == null,
        "second refine costs materials again")
    shop.queue_free()
    await process_frame
    paused = false

    # ---- 9. Chấm đỏ thông minh + gợi ý Hành Trình Trưởng Thành ----
    stats.skill_points = 0
    stats.star_points = 0
    stats.attribute_points = 4
    # Đồ khởi đầu (Đèn Lồng, La Bàn) lấp ô phụ kiện trống nên tự bật chấm Trang bị: bỏ khỏi túi để kiểm từng điều kiện.
    var kept: Array[Dictionary] = []
    for entry: Dictionary in stats.inventory:
        if entry.item.category != "equipment":
            kept.append(entry)
    stats.inventory = kept
    var badges: Dictionary = SmartBadges.tab_badges(stats)
    _expect(not badges.has(SmartBadges.TAB_MARTIAL) and not badges.has(SmartBadges.TAB_STARS)
        and not badges.has(SmartBadges.TAB_EQUIP), "no badges without points (4 attribute points < 5)")
    stats.attribute_points = 5
    stats.skill_points = 1
    stats.star_points = 1
    badges = SmartBadges.tab_badges(stats)
    _expect(badges.has(SmartBadges.TAB_EQUIP) and badges.has(SmartBadges.TAB_MARTIAL) and badges.has(SmartBadges.TAB_STARS),
        "badges for 5 attribute points, a learnable martial node and an affordable star")
    stats.attribute_points = 0
    stats.unequip("ring")
    _expect(SmartBadges.tab_badges(stats).has(SmartBadges.TAB_EQUIP), "better gear in the bag lights the Trang bị tab")
    stats.achievements_done.append("test_achievement")
    _expect(SmartBadges.tab_badges(stats).has(SmartBadges.TAB_ACHIEVEMENTS), "new achievement lights Thành Tựu")
    stats.changed.emit()
    ftue.refresh_badges()
    _expect(game.bag_badge.visible and ftue.badge_total == SmartBadges.total(stats)
        and game.bag_badge.get_node("Count").text == str(ftue.badge_total), "Túi đồ button shows the badge count")
    game._open_inventory(SmartBadges.TAB_ACHIEVEMENTS)
    await process_frame
    _expect(game.character_menu != null and game.character_menu._tab == SmartBadges.TAB_ACHIEVEMENTS
        and SmartBadges.new_achievements(stats) == 0, "opening Thành Tựu marks achievements seen")
    if game.character_menu != null:
        game.character_menu._close_menu()
    await process_frame
    paused = false
    # Gợi ý ≥ 70%: thiếu vài cấp kỹ năng để mở một Biến thể.
    stats.skill_points = 0
    stats.star_points = 0
    stats.attribute_points = 0
    stats.xp = 0
    var variant: Dictionary = _variant_near(stats)
    _expect(not variant.is_empty(), "class has a skill-gated variant node")
    if not variant.is_empty():
        var hint: Dictionary = SmartBadges.growth_hint(stats)
        _expect(int(hint.get("tab", -1)) == SmartBadges.TAB_MARTIAL and float(hint.get("ratio", 0.0)) >= 0.7,
            "growth hint names the variant (%s)" % str(hint.get("text", "")))
        ftue.refresh_badges()
        _expect(ftue.growth_bar.visible, "growth hint bar visible under the quest tracker")
        ftue.growth_bar.pressed.emit()
        await process_frame
        _expect(game.character_menu != null and game.character_menu._tab == SmartBadges.TAB_MARTIAL, "tapping the hint opens Chiến Kỹ")
        if game.character_menu != null:
            game.character_menu._close_menu()
        await process_frame
        paused = false
    game.queue_free()
    await process_frame

    # ---- 10. Save cũ (thiếu tutorial_stage) → 99, HUD đủ, không có màn mở đầu ----
    SaveSystem.enabled = true
    SaveSystem.save({"stats": {"character_id": "rogue", "level": 5, "player_name": "Cu"}, "quest_manager": {
        "states": {"ch1_intro": QuestManager.REWARDED, "ch1_graveyard": QuestManager.ACTIVE},
        "tracked_id": "ch1_graveyard", "current_chapter": 1}})
    var legacy: Main = GameScene.instantiate()
    root.add_child(legacy)
    SaveSystem.enabled = false
    for i: int in 4:
        await process_frame
    _expect(legacy.char_stats.tutorial_stage == 99 and legacy.quest_manager.get_status("ch0_awakening") == QuestManager.REWARDED
        and legacy.quest_manager.tracked_id == "ch1_graveyard", "legacy save: stage 99, ch0 counted as done")
    _expect(legacy.ftue.opening_enemies.is_empty(), "legacy save spawns no opening wolves")
    _expect_stage_hud(legacy, 99)
    var home_eira: Node3D = _npc(legacy, "Eira")
    _expect(_flat(home_eira.global_position, legacy.world_data.poi_position("npc_eira")) < 2.0, "legacy Eira stays at the gate")
    var restored := CharacterStats.new()
    var saved_dict: Dictionary = legacy.char_stats.to_dict()
    saved_dict["tutorial_stage"] = 2
    restored.from_dict(saved_dict)
    _expect(restored.tutorial_stage == 2 and saved_dict.has("ftue_flags"), "tutorial_stage round-trips through the save")
    legacy.queue_free()
    await process_frame
    SaveSystem.wipe()
    print("day0_ftue_test: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
    quit(0 if _failures == 0 else 1)


## Kiểm hiển thị nút HUD theo bậc (bậc 4+ = đủ, nút phụ vẫn theo mở khoá).
func _expect_stage_hud(game: Main, stage: int) -> void:
    var hud: Control = game.hud_root
    var buttons: Dictionary = game.action_buttons
    var always: Array = [game.joystick, buttons["attack"], hud.get_node("PlayerStatus")]
    for control: Control in always:
        _expect(control.visible, "stage %d: %s visible" % [stage, control.name])
    var by_stage: Dictionary = {
        1: [buttons["skill_one"], buttons["dodge"]],
        2: [buttons["potion_health"], buttons["potion_mana"], hud.get_node("Bag"), hud.get_node("Map"), game.quest_panel, hud.get_node("Gear")],
        3: [buttons["skill_two"], buttons["ultimate"]],
    }
    for needed: int in by_stage:
        for control: Control in by_stage[needed]:
            _expect(control.visible == (stage >= needed), "stage %d: %s %s" % [stage, control.name, "visible" if stage >= needed else "hidden"])
    _expect(buttons["fire_seal"].visible == (stage >= 4 and game.player.can_use_mystic("fire_seal")), "stage %d: fire seal follows unlock" % stage)
    _expect(buttons["mount"].visible == (stage >= 4 and game.player.can_use_mystic("taming")), "stage %d: mount follows unlock" % stage)
    _expect(not buttons.has("double_jump"), "no double jump button")


## Đặt một kỹ năng lớp ở 70% cấp cần để mở một Biến thể; trả về nút đó.
func _variant_near(stats: CharacterStats) -> Dictionary:
    for school: Dictionary in MartialArtsDB.schools(stats.character_id):
        for node: Dictionary in school.get("nodes", []):
            if str(node.get("kind", "")) != "variant":
                continue
            var reqs: Array = node.get("requires", [])
            if reqs.size() != 1 or not (reqs[0] as Dictionary).has("skill"):
                continue
            var skill: String = str(reqs[0]["skill"])
            var need: int = int(reqs[0].get("level", 1))
            if need < 4 or skill not in SkillDB.skill_ids(stats.character_id):
                continue
            stats.skill_levels[skill] = ceili(need * 0.7)
            if stats.skill_level(skill) >= need:
                continue
            return node
    return {}


func _npc(game: Main, npc_name: String) -> Node3D:
    for entry: Dictionary in game.npcs:
        if str(entry.get("npc_name", "")) == npc_name:
            return entry.node
    return null


func _nearest_alive(list: Array, at: Vector3) -> PrototypeEnemy:
    var best: PrototypeEnemy = null
    for enemy: PrototypeEnemy in list:
        if is_instance_valid(enemy) and not enemy.dead and (best == null or enemy.global_position.distance_to(at) < best.global_position.distance_to(at)):
            best = enemy
    return best


func _flat(a: Vector3, b: Vector3) -> float:
    return Vector2(a.x - b.x, a.z - b.z).length()


func _expect(condition: bool, message: String) -> void:
    if not condition:
        _failures += 1
        push_error("FAIL: " + message)
        print("FAIL: " + message)
