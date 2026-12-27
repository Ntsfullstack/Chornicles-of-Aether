extends Node
## Đợt A — Day 0 FTUE (A2 · A3 · A7), gắn vào prototype_main.gd bằng vài dòng móc (xem mục
## "FTUE Đợt A" cuối prototype_main.gd).
##  • A2 Cảnh mở màn Hố Sao Băng: Chơi mới đứng ở rìa nam Hố Sao Băng (khe đường mòn về Cổng Bắc),
##    2 Sói Lam Vụ 40 HP lao tới → nhặt Mảnh Aether phát sáng → Eira (đứng đón ở Cổng Bắc) dẫn vào làng.
##  • A2 HUD: nút chính hiện đủ NGAY từ đầu (giấu dần làm người chơi tưởng game lỗi). Chỉ nút phụ (Ấn Lửa, Cưỡi)
##    và thanh gợi ý còn theo bậc: Control trong group "tutorial_hud_<n>" chỉ hiện khi tutorial_stage >= n.
##  • A3 Thẻ "Mặc ngay", quà Eira cuối ch1_return (3 điểm kỹ năng + 1 điểm sao, một lần) + chấm sáng chỉ đường.
##  • A7 Chấm đỏ có số trên nút Túi đồ + thanh "Hành Trình Trưởng Thành" dưới Quest Tracker.

const SmartBadges := preload("res://prototype/ui/smart_badges.gd")
const QuickEquipBannerScript := preload("res://prototype/ui/quick_equip_banner.gd")
const GrowthHintBarScript := preload("res://prototype/ui/growth_hint_bar.gd")
const QuestGuideScript := preload("res://prototype/ui/quest_guide.gd")
const R1Layout := preload("res://prototype/world/regions/r1_layout.gd")

const OPENING_QUEST := "ch0_awakening"
const OPENING_TAG := "ch0_opening"
const OPENING_ARCHETYPE := "forest_wolf"
const OPENING_HP: float = 40.0
## Chỗ đứng: cách tâm Hố Sao Băng 7,5 m theo hướng đường mòn về Cổng Bắc (khe đá phía nam-đông nam).
const SPAWN_RIM: float = 7.5
## Eira đứng đón ở mép làng cạnh đường chính trong lúc mở màn (~27 m tới chỗ đứng), xong ch1_intro thì về cổng.
const EIRA_MEET := Vector3(-3.8, 0.0, -31.0)
const EIRA_WALK_SPEED: float = 3.2
## Đường Eira dẫn về cổng: theo đường chính của làng.
const EIRA_ROUTE: Array[Vector3] = [Vector3(-1.2, 0.0, -30.0), Vector3(-0.6, 0.0, -15.0), Vector3(-1.8, 0.0, -4.0)]
const MAX_STAGE: int = 4
const DONE_STAGE: int = 99
const HUD_GROUP := "tutorial_hud_%d"
const BADGE_INTERVAL: float = 0.5
const BADGE_FORCE_INTERVAL: float = 5.0

var game: Node
var stats: CharacterStats
var guide: Node3D  # mũi tên chỉ đường + gợi ý bấm nút
var fresh_opening: bool = false
var opening_hits: int = 0
var opening_enemies: Array[PrototypeEnemy] = []
var shard_node: Node3D
var spawn_point: Vector3 = Vector3.INF
var quick_equip: PanelContainer
var growth_bar: Button
var badge_total: int = 0
var _badge_label: Label
var _badge_dirty: bool = true
var _badge_clock: float = 0.0
var _badge_force_clock: float = 0.0
var _hud_clock: float = 0.0
var _eira: Dictionary = {}
var _eira_home: Vector3 = Vector3.INF
var _eira_home_yaw: float = 0.0
var _eira_escort: bool = false
var _eira_walking: bool = false
var _eira_walk_started: int = 0
var _eira_tween: Tween
var _eira_activity: Variant = null
var _toast: Label
var _started: bool = false


# ---------------------------------------------------------------- khởi tạo
## Gọi ngay sau _build_player (save đã nạp, chưa nạp nền rừng).
func setup(main: Node, opening: bool) -> void:
    game = main
    stats = main.char_stats
    fresh_opening = opening
    if bool(main.training_mode):
        stats.tutorial_stage = DONE_STAGE
    elif opening:
        stats.tutorial_stage = 0
        spawn_point = opening_spawn()
        var player: PrototypePlayer = main.player
        player.position = spawn_point + Vector3.UP * 0.1
        player.rotation.y = _yaw_toward(spawn_point, _crater())
        player.respawn_point = spawn_point + Vector3.UP * 0.3


## Gọi ngay sau _build_ui: gắn nhóm cho các nút HUD và dựng thẻ "Mặc ngay" + thanh gợi ý.
func build_hud() -> void:
    var hud: Control = game.hud_root
    var buttons: Dictionary = game.action_buttons
    _tag(0, [hud.get_node_or_null("PlayerStatusBg"), hud.get_node_or_null("PlayerStatus"), game.joystick, buttons.get("attack"),
        buttons.get("skill_one"), buttons.get("dodge"), game.minimap, buttons.get("potion_health"), buttons.get("potion_mana"),
        hud.get_node_or_null("Bag"), hud.get_node_or_null("Map"), hud.get_node_or_null("Quest"), hud.get_node_or_null("Gear"),
        game.quest_panel, buttons.get("skill_two"), buttons.get("ultimate")])
    # Nút phụ: tự ẩn/hiện theo mở khoá mỗi khung hình trong prototype_main._process (AND với bậc HUD).
    for key: String in ["fire_seal", "mount"]:
        var button: Control = buttons.get(key)
        if button != null:
            button.add_to_group(HUD_GROUP % MAX_STAGE)
            button.set_meta("ftue_self_managed", true)
    quick_equip = QuickEquipBannerScript.new()
    quick_equip.setup(stats)
    game._set_hud_rect(quick_equip, 1.0, 1.0, 1.0, 1.0, -1080.0, -330.0, -590.0, -214.0)
    hud.add_child(quick_equip)
    quick_equip.equipped.connect(_on_quick_equipped)
    growth_bar = GrowthHintBarScript.new()
    growth_bar.set_meta("ftue_self_managed", true)
    growth_bar.add_to_group(HUD_GROUP % 2)
    hud.add_child(growth_bar)
    game._set_hud_rect(growth_bar, 0.0, 0.0, 0.0, 0.0, 28.0, 402.0, 418.0, 454.0)
    growth_bar.open_tab.connect(func(tab: int) -> void: game._open_inventory(tab))
    _toast = CozyTheme.label_style(Label.new(), 30, CozyTheme.CREAM, true, 8)
    _toast.name = "FtueToast"
    _toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
    game._set_hud_rect(_toast, 0.5, 0.0, 0.5, 0.0, -520.0, 104.0, 520.0, 196.0)
    _toast.visible = false
    hud.add_child(_toast)
    var bag_badge: Control = game.bag_badge
    if bag_badge != null:
        _badge_label = CozyTheme.label_style(Label.new(), 15, CozyTheme.CREAM, true, 3)
        _badge_label.name = "Count"
        _badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        _badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _badge_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
        bag_badge.add_child(_badge_label)
        _badge_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    apply_hud()


## Gọi khi tín hiệu nhiệm vụ đã nối (cuối _ready): bật nhiệm vụ mở màn, sinh quái, đặt Eira đón.
func start() -> void:
    _started = true
    var quests: QuestManager = game.quest_manager
    quests.quest_updated.connect(_on_quest_updated)
    stats.leveled_up.connect(_on_level_up)
    stats.changed.connect(mark_badges_dirty)
    if fresh_opening and quests.begin_opening():
        # Banner nhỏ phía trên (không dùng banner lớn giữa màn: che người chơi và 2 con sói đang lao tới).
        _show_compact_banner(str(quests.get_quest(OPENING_QUEST).get("title", "")), 2.4)
        _show_toast("Hạ 2 Sói Lam Vụ đang lao tới!", 3.5)
    _sync_stage_with_progress()
    _restore_opening_world()
    apply_hud()
    mark_badges_dirty()
    if not bool(game.training_mode):
        guide = QuestGuideScript.new()
        game.add_child(guide)
        guide.setup(game, self)


# ---------------------------------------------------------------- Hố Sao Băng
func _crater() -> Vector3:
    return (game.world_data as WorldData).poi_position("meteor_crater")


## Hướng từ tâm hố ra đường mòn về Cổng Bắc (khe đá không có tảng).
func _trail_dir() -> Vector2:
    var crater: Vector3 = _crater()
    var entrance: Vector3 = (game.world_data as WorldData).poi_position("forest_entrance")
    return Vector2(entrance.x - crater.x, entrance.z - crater.z).normalized()


func _ground(x: float, z: float) -> Vector3:
    var streamer: WorldStreamer = game.world_streamer
    var heights: Image = game._forest_heights
    if heights == null:
        heights = (load(R1Layout.DIR + "heightmap.png") as Texture2D).get_image()
    var origin: Vector2 = streamer.bounds.position if streamer != null else Vector2(-80.0, -195.0)
    return Vector3(x, R1Layout.baked_height(heights, Vector2(x, z) - origin), z)


func opening_spawn() -> Vector3:
    var crater: Vector3 = _crater()
    var dir: Vector2 = _trail_dir()
    return _ground(crater.x + dir.x * SPAWN_RIM, crater.z + dir.y * SPAWN_RIM)


func _yaw_toward(from: Vector3, to: Vector3) -> float:
    # Thân người chơi nhìn theo −Z khi yaw = 0.
    return atan2(-(to.x - from.x), -(to.z - from.z))


func _wolf_positions() -> Array[Vector3]:
    var crater: Vector3 = _crater()
    var dir: Vector2 = _trail_dir()
    var side := Vector2(dir.y, -dir.x)
    var result: Array[Vector3] = []
    for sign_value: float in [1.0, -1.0]:
        var at: Vector2 = Vector2(crater.x, crater.z) + dir * 1.2 + side * 1.7 * sign_value
        result.append(_ground(at.x, at.y) + Vector3.UP * 0.22)
    return result


func _restore_opening_world() -> void:
    var quests: QuestManager = game.quest_manager
    if quests.get_status(OPENING_QUEST) == QuestManager.ACTIVE:
        var killed: int = quests.objective_progress(OPENING_QUEST, 0)
        var positions: Array[Vector3] = _wolf_positions()
        for index: int in range(killed, 2):
            _spawn_opening_enemy(positions[index], index)
        if killed >= 2 and quests.objective_progress(OPENING_QUEST, 1) == 0:
            _spawn_shard()
    _sync_eira_escort()


func _spawn_opening_enemy(at: Vector3, index: int) -> void:
    var enemy: PrototypeEnemy = game._create_enemy(OPENING_ARCHETYPE, at, 1, "Ch0Wolf_%d" % (index + 1), "ftue_opening")
    if enemy == null:
        return
    # Chỉ hai con mở màn yếu đi: giữ nguyên chỉ số gốc của archetype Sói Lam Vụ.
    enemy.maximum_health = OPENING_HP
    enemy.health = OPENING_HP
    enemy.spawn_index = -1
    enemy.awakened = true
    if enemy.health_bar != null:
        enemy.health_bar.max_value = OPENING_HP
        enemy.health_bar.value = OPENING_HP
    enemy.use_terrain_navigation()
    enemy.element_hit_number.connect(_on_opening_hit)
    opening_enemies.append(enemy)


func _on_opening_hit(_amount: int, _at: Vector3, _crit: bool, _hit: Dictionary) -> void:
    opening_hits += 1
    if opening_hits >= 2 and stats.tutorial_stage < 1:
        set_stage(1)


## prototype_main._on_enemy_defeated gọi cho quái mở màn (không rơi đồ vùng, không hồi sinh).
func on_opening_enemy_defeated(enemy: PrototypeEnemy) -> void:
    game.enemies.erase(enemy)
    opening_enemies.erase(enemy)
    var earned: int = enemy.experience_for(stats.level)
    stats.add_exp(earned)
    game._show_combat_text("+%d EXP" % earned)
    game._spawn_coin_drop(enemy.global_position, 6)
    var tags: Array[String] = [OPENING_TAG]
    game.quest_manager.record_kill(enemy.archetype_id, tags)
    var quests: QuestManager = game.quest_manager
    if quests.get_status(OPENING_QUEST) == QuestManager.ACTIVE and quests.objective_progress(OPENING_QUEST, 0) >= 2:
        _spawn_shard(enemy.global_position)
        _show_toast("Nhặt Mảnh Aether đang phát sáng", 3.5)


func _spawn_shard(near: Vector3 = Vector3.INF) -> void:
    if is_instance_valid(shard_node):
        return
    var crater: Vector3 = _crater()
    var dir: Vector2 = _trail_dir()
    var at: Vector3 = _ground(crater.x + dir.x * 3.0, crater.z + dir.y * 3.0) if not near.is_finite() else near
    if near.is_finite():
        at = _ground(near.x, near.z)
    shard_node = game._spawn_item_drop(at + Vector3.UP * 0.1, "aether_shard")
    if shard_node == null:
        return
    shard_node.set_meta("quest_drop", true)
    var light := OmniLight3D.new()
    light.name = "AetherGlow"
    light.light_color = Color("#62CDE9")
    light.light_energy = 2.2
    light.omni_range = 4.5
    light.shadow_enabled = false
    shard_node.add_child(light)


## prototype_main._collect_drop gọi sau khi nhặt một món (đã vào túi).
func on_item_collected(item: ItemData) -> void:
    mark_badges_dirty()
    if item == null or item.category != "equipment" or bool(game.training_mode) or quick_equip == null:
        return
    var entry: Dictionary = {}
    for index: int in range(stats.inventory.size() - 1, -1, -1):
        if stats.inventory[index].item == item:
            entry = stats.inventory[index]
            break
    if entry.is_empty():
        return
    var gain: Dictionary = SmartBadges.gear_gain(stats, entry)
    if float(gain.get("score", 0.0)) > 0.5:
        quick_equip.offer(entry, gain)


func _on_quick_equipped(_slot: String, entry: Dictionary) -> void:
    game._show_combat_text(Loc.t("Đã mặc %s") % Loc.t(CharacterStats.entry_name(entry)))
    Sfx.ui(&"ui_open")
    mark_badges_dirty()


# ---------------------------------------------------------------- Eira đón ở Cổng Bắc
func _eira_entry() -> Dictionary:
    if not _eira.is_empty():
        return _eira
    for entry: Dictionary in game.npcs:
        if str(entry.get("npc_name", "")) == "Eira" and is_instance_valid(entry.get("node")):
            _eira = entry
            var node: Node3D = entry.node
            _eira_home = node.global_position
            _eira_home_yaw = float(entry.get("home_yaw", node.rotation.y))
            break
    return _eira


func _escort_wanted() -> bool:
    var quests: QuestManager = game.quest_manager
    if stats.tutorial_stage >= 2:
        return false
    return quests.get_status(OPENING_QUEST) in [QuestManager.ACTIVE, QuestManager.COMPLETED] \
        or quests.get_status("ch1_intro") in [QuestManager.ACTIVE, QuestManager.COMPLETED]


func _sync_eira_escort() -> void:
    var entry: Dictionary = _eira_entry()
    if entry.is_empty():
        return
    var node: Node3D = entry.node
    if _escort_wanted() and not _eira_escort:
        _eira_escort = true
        node.global_position = Vector3(EIRA_MEET.x, _eira_home.y, EIRA_MEET.z)
        entry["home_yaw"] = PI  # nhìn về phía rừng, nơi người chơi tới
        node.rotation.y = PI
    elif not _escort_wanted() and _eira_escort and not _eira_walking:
        _walk_eira_home()


## Xong ch1_intro: Eira đi trước dẫn về cổng làng, men theo đường chính (không xuyên nhà).
func _walk_eira_home() -> void:
    var entry: Dictionary = _eira_entry()
    if entry.is_empty():
        return
    var node: Node3D = entry.node
    _eira_walking = true
    _eira_walk_started = Time.get_ticks_msec()
    entry.erase("home_yaw")
    _eira_activity = node.get("activity")
    if _eira_activity != null:
        node.set("activity", str(node.get("motion_clip")) if node.get("motion_clip") != null else "Walking_A")
    _eira_tween = node.create_tween()
    var from: Vector3 = node.global_position
    for point: Vector3 in EIRA_ROUTE + [_eira_home]:
        var to := Vector3(point.x, _eira_home.y, point.z)
        var leg: Vector3 = to - from
        if leg.length() < 0.2:
            continue
        _eira_tween.tween_callback(func() -> void: node.rotation.y = atan2(leg.x, leg.z))
        _eira_tween.tween_property(node, "global_position", to, leg.length() / EIRA_WALK_SPEED)
        from = to
    _eira_tween.tween_callback(_finish_eira_walk)


## Kết thúc (hoặc rút gọn) đoạn Eira đi về: đặt đúng chỗ cũ, trả hướng nhìn và hoạt động.
func _finish_eira_walk() -> void:
    var entry: Dictionary = _eira_entry()
    if entry.is_empty() or not _eira_escort:
        return
    var node: Node3D = entry.node
    if _eira_tween != null and _eira_tween.is_valid():
        _eira_tween.kill()
    _eira_tween = null
    node.global_position = _eira_home
    node.rotation.y = _eira_home_yaw
    if _eira_activity != null:
        node.set("activity", _eira_activity)
    entry["home_yaw"] = _eira_home_yaw
    _eira_escort = false
    _eira_walking = false


## Mũi tên HUD trong lúc mở màn: quái → mảnh Aether → Eira đang đứng đón.
func quest_target_override() -> Vector3:
    if not _started:
        return Vector3.INF
    var quests: QuestManager = game.quest_manager
    var opening: String = quests.get_status(OPENING_QUEST)
    if opening == QuestManager.ACTIVE:
        var player_at: Vector3 = game.player.global_position
        var best: Vector3 = Vector3.INF
        for enemy: PrototypeEnemy in opening_enemies:
            if is_instance_valid(enemy) and not enemy.dead and (not best.is_finite()
                    or enemy.global_position.distance_squared_to(player_at) < best.distance_squared_to(player_at)):
                best = enemy.global_position
        if best.is_finite():
            return best
        if is_instance_valid(shard_node):
            return shard_node.global_position
    if _eira_escort and not _eira_walking and (opening == QuestManager.COMPLETED
            or quests.get_status("ch1_intro") in [QuestManager.ACTIVE, QuestManager.COMPLETED]):
        var entry: Dictionary = _eira_entry()
        if not entry.is_empty():
            return (entry.node as Node3D).global_position
    return Vector3.INF


# ---------------------------------------------------------------- bậc HUD
func set_stage(value: int) -> void:
    var next: int = clampi(value, 0, DONE_STAGE)
    if next <= stats.tutorial_stage:
        return
    var previous: int = stats.tutorial_stage
    stats.tutorial_stage = next
    if game.has_method("_analytics_track"): game._analytics_track("tutorial_stage", {"stage": next})  # Analytics (Đợt D)
    apply_hud()
    if previous < 1 and next >= 1 and next < DONE_STAGE:
        _pulse([game.action_buttons.get("skill_one"), game.action_buttons.get("dodge")], 6.0)
    if next == 3:
        _pulse([game.action_buttons.get("skill_two"), game.action_buttons.get("ultimate")], 6.0)
    game._queue_save()


## Save đang dở hướng dẫn: không để bậc HUD tụt sau tiến độ thật.
func _sync_stage_with_progress() -> void:
    if stats.tutorial_stage >= DONE_STAGE:
        return
    var quests: QuestManager = game.quest_manager
    if quests.get_status("ch1_intro") == QuestManager.REWARDED:
        set_stage(2)
    if stats.tutorial_stage >= 2 and stats.level >= 2:
        set_stage(3)
    if quests.get_status("ch1_return") == QuestManager.REWARDED:
        set_stage(MAX_STAGE)


func _on_level_up(_level: int) -> void:
    if stats.tutorial_stage >= 2 and stats.level >= 2:
        set_stage(3)
    mark_badges_dirty()


func _on_quest_updated(id: String) -> void:
    var quests: QuestManager = game.quest_manager
    var status: String = quests.get_status(id)
    if id == OPENING_QUEST and status == QuestManager.COMPLETED:
        _eira_calls.call_deferred()
    elif id == OPENING_QUEST and status == QuestManager.REWARDED:
        game.player.respawn_point = (game.world_data as WorldData).poi_position("village_spawn")
        _show_toast("Eira đang đợi ở Cổng Bắc", 3.0)
    elif id == "ch1_intro" and status == QuestManager.REWARDED:
        set_stage(2)
        if stats.level >= 2:
            set_stage(3)
    elif id == "ch1_return" and status == QuestManager.REWARDED:
        _grant_eira_gift()
        set_stage(MAX_STAGE)
    # Nhiệm vụ kế tiếp đã chạy (vd tới nghĩa địa) mà Eira còn đang đi: cho về chỗ ngay để trả/nhận nhiệm vụ.
    if _eira_walking and Time.get_ticks_msec() - _eira_walk_started > 1000:
        _finish_eira_walk()
    _sync_eira_escort()
    mark_badges_dirty()


## Nhặt xong mảnh Aether: tiếng Eira gọi (hội thoại trả nhiệm vụ mở màn).
func _eira_calls() -> void:
    var quests: QuestManager = game.quest_manager
    if quests.get_status(OPENING_QUEST) != QuestManager.COMPLETED:
        return
    if game.dialogue_overlay != null or game.character_menu != null:
        game._grant_quest_reward(OPENING_QUEST)
        return
    game._talk_to_quest_npc("Eira")


func _grant_eira_gift() -> void:
    if stats.ftue_flag("eira_gift"):
        return
    stats.ftue_flags["eira_gift"] = true
    stats.ftue_flags["guide"] = "martial"
    stats.skill_points += 3
    stats.star_points += 1
    stats.changed.emit()
    _show_toast("Eira trao 3 Điểm Kỹ Năng + 1 Điểm Sao · Mở Túi đồ → Chiến Kỹ → Chòm Sao", 5.0)


# ---------------------------------------------------------------- Progressive HUD
func tutorial_allows(control: Node) -> bool:
    if control == null or stats == null:
        return true
    for n: int in range(MAX_STAGE + 1):
        if control.is_in_group(HUD_GROUP % n):
            return stats.tutorial_stage >= n
    return true


## Ẩn mọi Control trong "tutorial_hud_<n>" khi tutorial_stage < n; hiện lại đúng những nút đã ẩn.
func apply_hud() -> void:
    if stats == null or not is_inside_tree():
        return
    var stage: int = stats.tutorial_stage
    for n: int in range(MAX_STAGE + 1):
        for node: Node in get_tree().get_nodes_in_group(HUD_GROUP % n):
            var item := node as CanvasItem
            if item == null or node.has_meta("ftue_self_managed"):
                continue
            if stage < n:
                if item.visible:
                    item.visible = false
                    item.set_meta("ftue_hidden", true)
            elif item.has_meta("ftue_hidden"):
                item.remove_meta("ftue_hidden")
                item.visible = true
                item.modulate.a = 0.0
                item.create_tween().tween_property(item, "modulate:a", 1.0, 0.45)


func _tag(stage: int, controls: Array) -> void:
    for value: Variant in controls:
        var control := value as Control
        if control != null:
            control.add_to_group(HUD_GROUP % stage)


func _pulse(controls: Array, seconds: float) -> void:
    for value: Variant in controls:
        var control := value as Control
        if control == null:
            continue
        SmartBadges.set_glow(control, true)
        get_tree().create_timer(seconds).timeout.connect(func() -> void:
            if is_instance_valid(control) and not (control == game.hud_root.get_node_or_null("Bag") and not str(stats.ftue_flags.get("guide", "")).is_empty()):
                SmartBadges.set_glow(control, false))


## Banner tiêu đề nhiệm vụ cỡ nhỏ ở mép trên (dưới dòng thông báo), tự mờ dần.
func _show_compact_banner(text: String, seconds: float) -> void:
    if game == null or game.hud_root == null or text.is_empty():
        return
    var banner := PanelContainer.new()
    banner.name = "FtueQuestBanner"
    banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    banner.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(14))
    var title := CozyTheme.label_style(Label.new(), 34, CozyTheme.INK)
    title.text = text
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    banner.add_child(title)
    game._set_hud_rect(banner, 0.5, 0.0, 0.5, 0.0, -400.0, 204.0, 400.0, 270.0)
    banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
    game.hud_root.add_child(banner)
    var tween: Tween = banner.create_tween()
    tween.tween_interval(seconds)
    tween.tween_property(banner, "modulate:a", 0.0, 0.35)
    tween.tween_callback(banner.queue_free)


## Trong lúc ch0_awakening còn chạy: ẩn gợi ý tương tác (hái lá, rương, nói chuyện) quanh chỗ đứng mở màn
## để nút "Hái …"/"Nói chuyện" không bật lên giữa trận sói đầu tiên. Xong ch0 thì hiện lại như cũ.
const OPENING_CLEAR_RADIUS: float = 10.0

func hides_interaction(node: Node3D) -> bool:
    if node == null or game == null or game.quest_manager == null:
        return false
    if (game.quest_manager as QuestManager).get_status(OPENING_QUEST) != QuestManager.ACTIVE:
        return false
    if not spawn_point.is_finite():
        spawn_point = opening_spawn()
    var at: Vector3 = node.global_position
    return Vector2(at.x - spawn_point.x, at.z - spawn_point.z).length() < OPENING_CLEAR_RADIUS


func _show_toast(text: String, seconds: float) -> void:
    if _toast == null:
        return
    _toast.text = text
    _toast.visible = true
    _toast.modulate.a = 1.0
    var tween: Tween = _toast.create_tween()
    tween.tween_interval(seconds)
    tween.tween_property(_toast, "modulate:a", 0.0, 0.4)
    tween.tween_callback(func() -> void:
        if _toast.text == text:
            _toast.visible = false)


# ---------------------------------------------------------------- chấm đỏ + gợi ý (tính lười)
func mark_badges_dirty() -> void:
    _badge_dirty = true


func refresh_badges() -> void:
    _badge_dirty = false
    _badge_force_clock = 0.0
    badge_total = SmartBadges.total(stats)
    var bag_badge: Control = game.bag_badge
    if bag_badge != null:
        bag_badge.visible = badge_total > 0
        if _badge_label != null:
            _badge_label.text = str(badge_total)
    var bag: Control = game.hud_root.get_node_or_null("Bag") if game.hud_root != null else null
    if bag != null:
        SmartBadges.set_glow(bag, not str(stats.ftue_flags.get("guide", "")).is_empty())
    if growth_bar != null:
        var has_hint: bool = growth_bar.refresh(stats)
        growth_bar.visible = has_hint and tutorial_allows(growth_bar)


func _process(delta: float) -> void:
    if game == null or stats == null or not bool(game.booted):
        return
    _badge_clock -= delta
    _badge_force_clock += delta
    if _badge_clock <= 0.0:
        _badge_clock = BADGE_INTERVAL
        if _badge_dirty or _badge_force_clock >= BADGE_FORCE_INTERVAL:
            refresh_badges()
        _hud_clock += BADGE_INTERVAL
        if _hud_clock >= 1.0:
            _hud_clock = 0.0
            apply_hud()
    if growth_bar != null and growth_bar.visible and game.quest_panel != null:
        var panel: Control = game.quest_panel
        growth_bar.position.y = panel.position.y + panel.size.y + 8.0
