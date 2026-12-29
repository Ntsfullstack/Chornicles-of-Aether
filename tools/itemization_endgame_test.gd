extends SceneTree
## Đợt B (items): B3 Gợi ý Build + Mốc Mở Khóa, B6 nội tại vũ khí UR + Khóa Dòng Affix + Codex Stat Bonus.

const ItemsItemization := preload("res://prototype/rpg/itemization.gd")
var failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("fantasty-itemization-%d.json" % OS.get_process_id())
    _test_presets_data()
    await _test_build_hint_ui()
    await _test_milestones()
    await _test_unique_passives()
    await _test_affix_lock()
    await _test_codex()
    _test_old_save()
    MartialTab.hint_build_id = ""
    MartialTab.hint_class_id = ""
    print("[itemization] preset build · popup + đánh dấu nhánh (cây giữ nguyên) · mốc mở khóa · 5 nội tại UR · khóa dòng affix · codex · save cũ")
    quit(1 if failed else 0)


# ------------------------------------------------------------ B3: dữ liệu preset
func _test_presets_data() -> void:
    var errors: Array[String] = ItemsItemization.validate_presets()
    _expect(errors.is_empty(), "preset sai: %s" % ", ".join(errors))
    for class_id: String in CharacterDB.ORDER:
        var list: Array = ItemsItemization.presets(class_id)
        _expect(list.size() >= 2 and list.size() <= 3, "%s có %d build" % [class_id, list.size()])


# ------------------------------------------------------------ B3: popup + đánh dấu, cây không đổi
func _martial_tab(menu: Node) -> MartialTab:
    for node: Node in menu.find_children("*", "HBoxContainer", true, false):
        if node is MartialTab and not node.is_queued_for_deletion():
            return node
    return null


func _node_positions(menu: Node) -> Dictionary:
    var out: Dictionary = {}
    for button: Node in menu.find_children("MartialNode_*", "Button", true, false):
        if not button.is_queued_for_deletion():
            out[button.name] = (button as Control).position
    return out


func _same_positions(a: Dictionary, b: Dictionary) -> bool:
    if a.size() != b.size():
        return false
    for key: Variant in a:
        if not b.has(key) or (a[key] as Vector2).distance_to(b[key] as Vector2) > 0.5:
            return false
    return true


func _test_build_hint_ui() -> void:
    for class_id: String in CharacterDB.ORDER:
        MartialTab.hint_build_id = ""
        MartialTab.school_id = ""
        var stats := CharacterStats.new()
        stats.configure_character(class_id)
        var host := Control.new()
        root.add_child(host)
        host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        var menu := CharacterMenu.open(host, stats, Callable(), 3)
        await process_frame
        await process_frame
        # Vị trí 13 ô của từng trường phái trước khi đụng tới Gợi ý Build.
        var before: Dictionary = {}
        for school: Dictionary in MartialArtsDB.schools(class_id):
            (menu.find_child("School_" + str(school.id), true, false) as Button).pressed.emit()
            await process_frame
            await process_frame
            before[str(school.id)] = _node_positions(menu)
            _expect((before[str(school.id)] as Dictionary).size() == 13, "%s: %d ô" % [str(school.id), (before[str(school.id)] as Dictionary).size()])
        var hint_button := menu.find_child("BuildHintButton", true, false) as Button
        _expect(hint_button != null, "%s: thiếu nút Gợi ý Build" % class_id)
        if hint_button == null:
            host.queue_free()
            continue
        var current_school: String = MartialTab.school_id
        hint_button.pressed.emit()
        await process_frame
        var popup := menu.find_child("BuildHintPopup", true, false)
        _expect(popup != null, "%s: popup không mở" % class_id)
        var builds: Array = ItemsItemization.presets(class_id)
        _expect(menu.find_children("BuildCard_*", "", true, false).size() == builds.size(), "%s: số thẻ build" % class_id)
        _expect(_same_positions(_node_positions(menu), before[current_school]), "%s: mở popup làm lệch cây" % class_id)
        var build: Dictionary = builds[0]
        var mark := menu.find_child("MarkBuild_" + str(build.id), true, false) as Button
        _expect(mark != null, "%s: thiếu nút Đánh dấu nhánh" % class_id)
        if mark != null:
            mark.pressed.emit()
        await process_frame
        await process_frame
        await process_frame
        _expect(MartialTab.hint_build_id == str(build.id), "%s: chưa đánh dấu build" % class_id)
        var build_schools: Array[String] = ItemsItemization.preset_school_ids(build)
        var first_school: String = current_school if current_school in build_schools else build_schools[0]
        _expect(MartialTab.school_id == first_school, "%s: không chuyển sang trường phái của build" % class_id)
        var after: Dictionary = _node_positions(menu)
        _expect(after.size() == 13, "%s: số ô sau đánh dấu %d" % [class_id, after.size()])
        _expect(_same_positions(after, before[first_school]), "%s: đánh dấu nhánh làm đổi vị trí ô" % class_id)
        var tab: MartialTab = _martial_tab(menu)
        _expect(tab != null and tab._build_focus().size() >= 4, "%s: nhánh gợi ý trống" % class_id)
        var active := menu.find_child("BuildHintActive", true, false) as Label
        _expect(active != null and active.text.contains(str(build.name)), "%s: không hiện build đang đánh dấu" % class_id)
        host.queue_free()
        await process_frame
    MartialTab.hint_build_id = ""


# ------------------------------------------------------------ B3: Mốc Mở Khóa
func _texts(items: Array) -> String:
    var parts: Array[String] = []
    for item: Variant in items:
        parts.append(str((item as Dictionary).text))
    return " | ".join(parts)


func _test_milestones() -> void:
    var stats := CharacterStats.new()
    stats.configure_character("rogue")
    stats.level = 1
    var next: Dictionary = ItemsItemization.next_milestone(stats)
    _expect(int(next.get("level", 0)) == 5, "cấp 1 → mốc 5")
    _expect(_texts(next.items).contains("Chém Chớp Nhoáng"), "mốc 5 thiếu kỹ năng cấp 5: " + _texts(next.items))
    stats.level = 12
    next = ItemsItemization.next_milestone(stats)
    var t20: String = _texts(next.items)
    _expect(int(next.level) == 20, "cấp 12 → mốc 20")
    _expect(t20.contains("Rạn Nứt Aether"), "mốc 20 thiếu Rạn Nứt cấp 15: " + t20)
    _expect(t20.contains("Dây Bẫy") and t20.contains("Chuyển Chức") and t20.contains("Đột phá lên"), "mốc 20 thiếu mục: " + t20)
    _expect(not t20.contains("Ấn Dòng Chảy"), "Ấn Ký cấp 12 đã mở không được liệt kê lại")
    stats.level = 45
    next = ItemsItemization.next_milestone(stats)
    var t50: String = _texts(next.items)
    _expect(int(next.level) == 50 and t50.contains("Chiến Kỹ Bậc 50"), "mốc 50: " + t50)
    stats.level = 69
    _expect(_texts(ItemsItemization.next_milestone(stats).items).contains("Chiến Kỹ Bậc 70"), "mốc 70 thiếu Chiến Kỹ Bậc 70")
    stats.level = 70
    _expect(ItemsItemization.next_milestone(stats).is_empty(), "qua cấp 70 không còn mốc")
    # Bản 1.0 (trần 35): không hứa mốc vượt trần.
    var gate: GDScript = load("res://prototype/rpg/release_gate.gd")
    gate.use("1.0")
    stats.level = 31
    var capped: Dictionary = ItemsItemization.next_milestone(stats)
    _expect(int(capped.get("level", 0)) == 35, "bản 1.0 cấp 31 → mốc 35: " + str(capped))
    stats.level = 35
    _expect(ItemsItemization.next_milestone(stats).is_empty(), "bản 1.0 chạm trần không còn mốc")
    gate.use(gate.FULL)
    # Thẻ trong tab Trang bị.
    stats.level = 12
    var host := Control.new()
    root.add_child(host)
    host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var menu := CharacterMenu.open(host, stats, Callable(), 1)
    await process_frame
    var title := menu.find_child("UnlockMilestoneTitle", true, false) as Label
    _expect(title != null and title.text.contains("Cấp 20"), "thẻ Mốc Mở Khóa không có trong tab Trang bị")
    _expect(menu.find_child("UnlockMilestoneLine0", true, false) != null, "thẻ Mốc Mở Khóa không có dòng nào")
    host.queue_free()
    await process_frame


# ------------------------------------------------------------ B6: nội tại vũ khí UR
var _world: Node3D
var _player: PrototypePlayer
var _enemies: Array = []


func _make_enemy(at: Vector3) -> PrototypeEnemy:
    var enemy := PrototypeEnemy.new()
    enemy.position = at
    enemy.maximum_health = 50000.0
    enemy.health = enemy.maximum_health
    _world.add_child(enemy)
    enemy.set_physics_process(false)
    _enemies.append(enemy)
    return enemy


func _setup_world(class_id: String) -> CharacterStats:
    if is_instance_valid(_world):
        _world.queue_free()
    _enemies = []
    _world = Node3D.new()
    root.add_child(_world)
    var stats := CharacterStats.new()
    stats.configure_character(class_id)
    _player = PrototypePlayer.new()
    _player.position = Vector3(0, 0.25, 0)
    _player.move_bounds = Rect2(-20, -20, 40, 40)
    var shape := CollisionShape3D.new()
    shape.position.y = 1.0
    shape.shape = CapsuleShape3D.new()
    _player.add_child(shape)
    _world.add_child(_player)
    _player.bind_stats(stats)
    _player.setup(func(): return _enemies[0] if not _enemies.is_empty() else null, func(): return _enemies)
    return stats


func _hold(stats: CharacterStats, item_id: String) -> void:
    var item: ItemData = ItemDB.get_item(item_id)
    _expect(item != null, "không có vũ khí " + item_id)
    stats.equipped["weapon"] = stats._new_item_entry(item) if item != null else null
    stats.invalidate_derived()


func _test_unique_passives() -> void:
    for id: String in ["ignaros_greatsword_ur", "eclipse_wand_ur", "tide_trident_ur", "mire_fang_ur", "long_bow_ur"]:
        var passive: Dictionary = ItemsItemization.unique_passive_for_item(ItemDB.get_item(id))
        _expect(not passive.is_empty() and not str(passive.get("description", "")).is_empty(), "%s thiếu unique_passive" % id)
    _expect(ItemsItemization.unique_passive_for_item(ItemDB.get_item("long_bow_ssr")).is_empty(), "bậc SSR không được có nội tại")
    _expect(ItemsItemization.unique_passive_for_item(ItemDB.get_item("greatsword_ur")).is_empty(), "vũ khí UR thường không có nội tại")

    # Đại Kiếm Ignaros: chí mạng → sóng lửa 4 m.
    var stats := _setup_world("barbarian")
    var a := _make_enemy(Vector3(0, 0.1, -2.0))
    var b := _make_enemy(Vector3(2.5, 0.1, -2.0))
    var far := _make_enemy(Vector3(0, 0.1, -12.0))
    await physics_frame
    _player._after_hit(a, true, true, true)
    _expect(is_equal_approx(b.health, b.maximum_health), "không cầm Ignaros mà vẫn có sóng lửa")
    _hold(stats, "ignaros_greatsword_ur")
    _player._after_hit(a, true, false, true)
    _expect(is_equal_approx(b.health, b.maximum_health), "đòn thường không chí mạng không được tạo sóng lửa")
    _player._after_hit(a, true, true, true)
    _expect(b.health < b.maximum_health, "chí mạng không tạo sóng lửa lan 4 m")
    _expect(is_equal_approx(far.health, far.maximum_health), "sóng lửa lan quá 4 m")
    _expect(int(_player.unique_passive_procs.get("ignaros_flame_wave", 0)) == 1, "đếm kích hoạt Ignaros")
    _hold(stats, "greatsword_ssr")
    var hp_b: float = b.health
    _player._unique_last_proc.clear()
    _player._after_hit(a, true, true, true)
    _expect(is_equal_approx(b.health, hp_b), "Đại kiếm SSR không được có sóng lửa")

    # Đũa Nhật Thực: 35% tia sáng + giảm 2 giây hồi chiêu.
    stats = _setup_world("mage")
    a = _make_enemy(Vector3(0, 0.1, -3.0))
    await physics_frame
    _player.cooldowns = {"fire_bolt": 5.0, "frost_ring": 1.0}
    _expect(not _player._unique_passive_on_skill(0.1), "không cầm Đũa Nhật Thực mà vẫn kích hoạt")
    _expect(is_equal_approx(float(_player.cooldowns.fire_bolt), 5.0), "không cầm mà hồi chiêu vẫn giảm")
    _hold(stats, "eclipse_wand_ur")
    _expect(not _player._unique_passive_on_skill(0.9), "roll 0.9 ≥ 35% không được kích hoạt")
    _expect(_player._unique_passive_on_skill(0.1), "roll 0.1 < 35% phải kích hoạt")
    _expect(is_equal_approx(float(_player.cooldowns.fire_bolt), 3.0) and is_equal_approx(float(_player.cooldowns.frost_ring), 0.0), "giảm 2 giây hồi chiêu")
    _expect(a.health < a.maximum_health, "tia sáng không trúng kẻ địch gần nhất")

    # Đinh Ba Sấm Triều: đòn thường thứ 3 kéo quái vào tâm.
    stats = _setup_world("knight")
    a = _make_enemy(Vector3(0, 0.1, -2.0))
    b = _make_enemy(Vector3(4.0, 0.1, -2.0))
    await physics_frame
    _hold(stats, "tide_trident_ur")
    var start_gap: float = b.global_position.distance_to(a.global_position)
    for i: int in 2:
        _player.attack_serial += 1
        _player._after_hit(a, true, false, true)
    _expect(is_equal_approx(b.global_position.distance_to(a.global_position), start_gap), "chưa tới đòn thứ 3 đã kéo quái")
    _player._after_hit(a, true, false, true)  # cùng nhịp vung → không tính thêm
    _expect(is_equal_approx(b.global_position.distance_to(a.global_position), start_gap), "một nhịp quét bị đếm nhiều lần")
    _player.attack_serial += 1
    _player._after_hit(a, true, false, true)
    _expect(b.global_position.distance_to(a.global_position) < start_gap - 1.0, "đòn thứ 3 không kéo quái vào tâm")
    _expect(b.health < b.maximum_health, "sóng xoáy không gây sát thương")

    # Nanh Độc Đầm Lầy: đòn thường gây độc; trúng mục tiêu đang độc → nọc bùng phát.
    stats = _setup_world("rogue")
    a = _make_enemy(Vector3(0, 0.1, -2.0))
    b = _make_enemy(Vector3(2.0, 0.1, -2.0))
    await physics_frame
    _player._after_hit(a, true, false, true)
    _expect(not Elements.marked(a.element_state, "poison"), "không cầm Nanh Độc mà vẫn gây độc")
    _hold(stats, "mire_fang_ur")
    _player._after_hit(a, true, false, true)
    _expect(Elements.marked(a.element_state, "poison"), "đòn thường không gây độc")
    _expect(is_equal_approx(b.health, b.maximum_health), "lần đầu chưa độc không được bùng phát")
    _player._after_hit(a, true, false, true)
    _expect(b.health < b.maximum_health, "trúng mục tiêu đang độc không bùng phát 3 m")
    _player._after_hit(a, true, false, false)
    _expect(int(_player.unique_passive_procs.get("mire_venom_burst", 0)) == 1, "đòn kỹ năng không được kích hoạt nọc")

    # Cung dài UR: bắn trúng từ 7 m hồi 4 Mana.
    stats = _setup_world("ranger")
    var near := _make_enemy(Vector3(0, 0.1, -3.0))
    far = _make_enemy(Vector3(0, 0.1, -9.0))
    await physics_frame
    _hold(stats, "long_bow_ssr")
    _player.energy = 10.0
    _player._after_hit(far, true, false, true)
    _expect(is_equal_approx(_player.energy, 10.0), "cung SSR không được hồi mana")
    _hold(stats, "long_bow_ur")
    _player._after_hit(near, true, false, true)
    _expect(is_equal_approx(_player.energy, 10.0), "bắn gần không được hồi mana")
    _player._after_hit(far, true, false, true)
    _expect(is_equal_approx(_player.energy, 14.0), "bắn xa 7 m+ phải hồi 4 mana")
    _expect(far.health < far.maximum_health, "mũi tên nước thêm không gây sát thương")
    # Không cầm vũ khí: không đổi chỉ số.
    stats.equipped["weapon"] = null
    stats.invalidate_derived()
    _expect(_player.equipped_unique_passive().is_empty(), "tay không vẫn có nội tại")

    # Mô tả nội tại hiện trong chi tiết vũ khí.
    stats.add_item(ItemDB.get_item("ignaros_greatsword_ur"))
    var host := Control.new()
    root.add_child(host)
    host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var menu := CharacterMenu.open(host, stats, Callable(), 0)
    await process_frame
    var detail: Control = menu._item_detail(stats.inventory[stats.inventory.size() - 1])
    host.add_child(detail)
    var text_label := detail.find_child("UniquePassiveText", true, false) as Label
    _expect(text_label != null and text_label.text.contains("4 m"), "tooltip vũ khí thiếu mô tả nội tại")
    host.queue_free()
    _world.queue_free()
    await process_frame


# ------------------------------------------------------------ B6: Khóa 1 Dòng Affix
func _test_affix_lock() -> void:
    _expect(ItemDB.get_item(ItemsItemization.LOCK_STONE) != null, "thiếu vật phẩm Đá Khóa Dòng")
    var stats := CharacterStats.new()
    stats.configure_character("barbarian")
    stats.add_item(ItemDB.get_item("ignaros_greatsword_ur"))
    var entry: Dictionary = stats.inventory[stats.inventory.size() - 1]
    entry["appraised"] = true
    var affixes: Dictionary = entry.get("affixes", {})
    _expect(affixes.size() >= 2, "vũ khí UR cần ≥ 2 dòng ẩn")
    var locked: String = str(affixes.keys()[1])
    var locked_value: int = int(affixes[locked])
    stats.gold = 50000
    stats.add_item(ItemDB.get_item("reforge_stone"), 3)
    _expect(not ItemsItemization.can_lock_reforge(stats, entry, locked), "không có Đá Khóa Dòng vẫn tẩy được")
    _expect(ItemsItemization.lock_reforge(stats, entry, locked).is_empty(), "không đá mà vẫn tẩy")
    stats.add_item(ItemDB.get_item(ItemsItemization.LOCK_STONE), 1)
    var old: Dictionary = affixes.duplicate()
    var result: Dictionary = ItemsItemization.lock_reforge(stats, entry, locked)
    _expect(not result.is_empty(), "khóa dòng tẩy lại thất bại")
    var now: Dictionary = entry.get("affixes", {})
    _expect(now.has(locked) and int(now[locked]) == locked_value, "dòng khóa không được giữ nguyên")
    _expect(now.keys().find(locked) == 1, "dòng khóa đổi vị trí hiển thị")
    _expect(now.size() == old.size(), "số dòng thay đổi")
    var changed: bool = false
    for id: String in old:
        if id != locked and (not now.has(id) or int(now[id]) != int(old[id])):
            changed = true
    _expect(changed, "các dòng còn lại không được tẩy lại")
    _expect(stats.count_of(ItemsItemization.LOCK_STONE) == 0, "không trừ Đá Khóa Dòng")
    _expect(stats.count_of("reforge_stone") == 2, "không trừ Đá Tái Rèn")
    _expect(int(entry.get("reforges", 0)) == 1, "không tăng số lần rèn lại")
    # Qua giao diện Lò Rèn Hagan.
    stats.add_item(ItemDB.get_item(ItemsItemization.LOCK_STONE), 1)
    var host := Control.new()
    root.add_child(host)
    var shop := ShopMenu.open(host, stats, "forge")
    shop._forge_option = 7
    shop._selected = entry
    shop._affix_line = str((entry.affixes as Dictionary).keys()[0])
    shop._reforge_entry = entry
    shop._refresh()
    await process_frame
    var lock_button := shop.find_child("LockRerollButton", true, false) as Button
    _expect(lock_button != null and not lock_button.disabled, "Lò Rèn thiếu nút Khóa dòng")
    var ui_locked: String = shop._affix_line
    var ui_value: int = int((entry.affixes as Dictionary)[ui_locked])
    if lock_button != null:
        lock_button.pressed.emit()
    _expect(int((entry.affixes as Dictionary).get(ui_locked, -1)) == ui_value, "nút Khóa dòng không giữ dòng đã chọn")
    _expect(stats.count_of(ItemsItemization.LOCK_STONE) == 0, "nút Khóa dòng không trừ đá")
    host.queue_free()
    await process_frame


# ------------------------------------------------------------ B6: Codex
func _test_codex() -> void:
    var stats := CharacterStats.new()
    stats.configure_character("knight")
    var base: Dictionary = stats.codex_bonus()
    _expect(float(base.atk_percent) == 0.0 and float(base.hp_percent) == 0.0 and float(base.crit) == 0.0, "codex mặc định phải 0")
    stats.invalidate_derived()
    var d0: Dictionary = stats.derived().duplicate()
    var species: Array[String] = []
    for id: String in EnemyDB.ids():
        if str(EnemyDB.get_def(id).get("variant_of", "")).is_empty() and species.size() < 19:
            species.append(id)
    for i: int in 9:
        stats.bestiary_kills[species[i]] = 200
    _expect(float(stats.codex_bonus().atk_percent) == 0.0, "9 loài chưa đủ +1% ATK")
    stats.bestiary_kills[species[9]] = 200
    stats.bestiary_kills[species[10]] = 0  # chưa đạt mốc săn → không tính
    _expect(float(stats.codex_bonus().atk_percent) == 1.0, "10 loài phải +1% ATK")
    var fish: int = 0
    for item: ItemData in ItemDB.all():
        if Fishing.is_catch(item.id) and fish < 5:
            stats.fishing_catches[item.id] = 1
            fish += 1
    _expect(fish == 5 and float(stats.codex_bonus().hp_percent) == 2.0, "5 loài cá phải +2% HP")
    var totals: Dictionary = ItemsItemization.region_totals()
    var r1: Dictionary = totals["r1_forest"]
    _expect(ItemsItemization.regions_complete((r1.crystals as Array).slice(1), r1.caches) == 0, "thiếu 1 Tinh Thể chưa hoàn tất vùng")
    _expect(ItemsItemization.regions_complete(r1.crystals, (r1.caches as Array).slice(1)) == (1 if (r1.caches as Array).is_empty() else 0), "thiếu 1 Rương chưa hoàn tất vùng")
    _expect(ItemsItemization.regions_complete(r1.crystals, r1.caches) == 1, "đủ Tinh Thể + Rương Rừng Lam Vụ = 1 vùng")
    stats.codex_regions_complete = 1
    stats.invalidate_derived()
    var d1: Dictionary = stats.derived()
    _expect(absf(float(d1.atk) - float(d0.atk) * 1.01) <= 1.0, "ATK codex %s → %s" % [d0.atk, d1.atk])
    _expect(absf(float(d1.hp) - float(d0.hp) * 1.02) <= 1.5, "HP codex %s → %s" % [d0.hp, d1.hp])
    _expect(is_equal_approx(float(d1.crit), float(d0.crit) + 1.0), "Chí mạng codex %s → %s" % [d0.crit, d1.crit])
    _expect(absf(float(d1.skill_power) - float(d0.skill_power) - 0.01) < 0.0001, "Sức mạnh kỹ năng codex")
    # Tổng thưởng hiện trong Sổ Tay.
    var host := Control.new()
    root.add_child(host)
    host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var menu := CharacterMenu.open(host, stats, Callable(), 7)
    await process_frame
    var line := menu.find_child("CodexBonusLine0", true, false) as Label
    _expect(line != null and line.text.contains("+1%"), "Sổ Tay không hiện tổng thưởng Codex")
    host.queue_free()
    await process_frame


# ------------------------------------------------------------ save cũ
func _test_old_save() -> void:
    var stats := CharacterStats.new()
    stats.configure_character("mage")
    var saved: Dictionary = stats.to_dict()
    for key: String in ["codex_regions_complete", "codex_bonus", "items"]:
        saved.erase(key)
    var restored := CharacterStats.new()
    restored.from_dict(saved)
    _expect(restored.codex_regions_complete == 0, "save cũ: codex vùng phải 0")
    _expect(float(restored.codex_bonus().atk_percent) == 0.0, "save cũ: codex phải 0")
    _expect(float(restored.derived().atk) > 0.0, "save cũ: derived lỗi")


func _expect(ok: bool, message: String) -> void:
    if not ok:
        failed = true
        push_error("[itemization] " + message)
