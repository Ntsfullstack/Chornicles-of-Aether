extends Node
## Rạn Nứt Aether (Đợt B4): ván roguelite 5 phòng nối tiếp, mỗi phòng lấy theme/quái của một trong 9 hầm
## Blender (3 phòng quái nhanh + 1 Tinh Anh + 1 Boss Biến Thể, scale theo cấp người chơi).
## Sau mỗi phòng chọn 1/3 Chúc Phúc Đột Biến (data/world/aether_rift.json). Chúc phúc chỉ sống trong ván:
## sát thương/kháng đi qua hệ food_buffs sẵn có của player, −HP là bộ nhân tạm trên max_health, các hiệu ứng
## cơ chế là đòn phụ bám tín hiệu (action_fired, dodge_success, element_hit_number) — không sửa chỉ số kỹ năng.
## Thưởng vào thẳng túi sau mỗi phòng nên thua/thoát giữa chừng không mất gì; luôn quay về cổng.
## Mở khi đạt Cấp 15 HOẶC có cờ cốt truyện "aether_rift_unlocked" (agent story bật sau Chương 9).

const Arena := preload("res://prototype/world/endgame_arena.gd")
const BlessingPopup := preload("res://prototype/ui/rift_blessing_popup.gd")
const DATA_PATH := "res://data/world/aether_rift.json"
const BUFF_ID := "rift_blessings"
const NEXT_ROOM_DELAY := 0.6

signal run_finished(completed: bool)

var game: Node
var config: Dictionary = {}
var blessings: Dictionary = {}
var origin: Vector3 = Vector3(1600, 0, 600)
var arena: Node3D
var running: bool = false
## Phòng của ván hiện tại: [{type, theme, title, count}].
var rooms: Array[Dictionary] = []
var room_index: int = -1
var room_cleared: bool = false
var picked: Array[String] = []
var offers: Array[String] = []
var boss: PrototypeEnemy
var boss_variant: Dictionary = {}
## Thưởng đã trao trong ván (id -> số lượng) để hiện tổng kết.
var run_rewards: Dictionary = {}
const Release := preload("res://prototype/rpg/release_gate.gd")
var popup: Control
## Thống kê lưu (khóa save "endgame" → "rift").
var runs_started: int = 0
var runs_completed: int = 0
var best_rooms: int = 0
var _back: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _attack_bonus: float = 0.0
var _resist: float = 0.0
var _hp_scale: float = 1.0
var _hp_clock: float = 0.0
var _evade_clock: float = 0.0
var _reaction_clock: float = 0.0
var _signals_on: bool = false


func setup(host: Node) -> void:
    game = host
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if parsed is Dictionary:
        config = parsed
    for value: Variant in config.get("blessings", []):
        var def: Dictionary = value
        blessings[str(def["id"])] = def
    var at: Array = config.get("origin", [1600, 0, 600])
    origin = Vector3(float(at[0]), float(at[1]), float(at[2]))
    _rng.randomize()


func to_save() -> Dictionary:
    return {"runs": runs_started, "clears": runs_completed, "best_rooms": best_rooms}


func restore(data: Variant) -> void:
    var d: Dictionary = data if data is Dictionary else {}
    runs_started = maxi(0, int(d.get("runs", 0)))
    runs_completed = maxi(0, int(d.get("clears", 0)))
    best_rooms = clampi(int(d.get("best_rooms", 0)), 0, 5)


# --- Mở khóa / cổng ------------------------------------------------------------------

func unlock_level() -> int:
    return int(config.get("unlock_level", 15))


## Cờ cốt truyện do agent story bật sau Chương 9. Dò nhiều nơi để không phụ thuộc cách lưu cờ.
func story_flag_set() -> bool:
    var flag: String = str(config.get("unlock_flag", "aether_rift_unlocked"))
    for owner: Variant in [game, game.get("quest_manager"), game.get("char_stats")]:
        if owner == null or not is_instance_valid(owner):
            continue
        if (owner as Object).has_method("is_aether_rift_unlocked") and (owner as Object).call("is_aether_rift_unlocked") == true:
            return true
        for method: String in ["has_story_flag", "story_flag", "has_flag", "_story_has_flag"]:
            # story_flag() trả null khi chưa có cờ → so sánh == true thay vì ép kiểu bool(null).
            if (owner as Object).has_method(method) and (owner as Object).call(method, flag) == true:
                return true
        var flags: Variant = (owner as Object).get("story_flags")
        if flags is Dictionary and (flags as Dictionary).get(flag, false) == true:
            return true
        if flags is Array and flag in flags:
            return true
    return false


func unlocked() -> bool:
    return game.char_stats.level >= unlock_level() or story_flag_set()


func open_gate() -> void:
    if running or game.in_instance():
        return
    if not unlocked():
        game._show_combat_text(Loc.t("%s · Cần đạt cấp %d") % [Loc.t("Rạn Nứt Aether"), unlock_level()])
        return
    var body: String = "%s\n%s\n%s" % [Loc.t("5 phòng nối tiếp từ nhiều hầm ngục: 3 phòng quái nhanh, 1 Tinh Anh, 1 Boss Biến Thể."),
        Loc.t("Sau mỗi phòng chọn 1 trong 3 Chúc Phúc Đột Biến; hiệu ứng chỉ tồn tại trong ván."),
        Loc.t("Thua hoặc rời giữa chừng sẽ quay về cổng, giữ nguyên phần thưởng đã nhận.")]
    if runs_completed > 0:
        body += "\n" + Loc.t("Đã vượt Rạn Nứt %d lần.") % runs_completed
    var confirm := ModalPopup.confirm(game.popup_layer, "Rạn Nứt Aether", body, start_run, "Vào Rạn Nứt")
    confirm.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    if Release.feature("rift_weekly"):
        _liveops_gate(confirm)  # LiveOps C2: Đột Biến Tuần + Bảng Xếp Hạng
    preload("res://prototype/ui/endgame_shop_popup.gd").add_entry_button(game, confirm.body, "rift")  # Đợt D: Cửa Hàng Rạn Nứt


# --- Vòng đời ván --------------------------------------------------------------------

func start_run(seed_value: int = -1) -> bool:
    if running or game.in_instance():
        return false
    if seed_value >= 0:
        _rng.seed = seed_value
    else:
        _rng.randomize()
    var themes: Array = (config.get("themes", []) as Array).filter(func(id: Variant) -> bool: return Release.dungeon(str(id)))
    for index in range(themes.size() - 1, 0, -1):
        var swap: int = _rng.randi_range(0, index)
        var temp: Variant = themes[index]
        themes[index] = themes[swap]
        themes[swap] = temp
    rooms.clear()
    var plan: Array = config.get("rooms", [])
    for index in plan.size():
        var room: Dictionary = (plan[index] as Dictionary).duplicate()
        room["theme"] = str(themes[index % themes.size()])
        rooms.append(room)
    picked.clear()
    offers.clear()
    run_rewards.clear()
    room_index = -1
    running = true
    runs_started += 1
    liveops_mutators.begin(self, weekly)  # LiveOps C2: Đột Biến Tuần (chỉ ván tuần)
    _recompute_blessings()
    _connect_signals(true)
    _build_room(0)
    _back = Arena.enter(game, arena, self)
    _spawn_room()
    return true


func _build_room(index: int) -> void:
    if is_instance_valid(arena):
        Arena.clear_enemies(game)
        Arena.free_arena(game, arena)
        arena = null
    room_index = index
    room_cleared = false
    boss = null
    var room: Dictionary = rooms[index]
    var theme: String = str(room["theme"])
    var template: String = "boss" if str(room["type"]) == "boss" else "combat_large"
    var title: String = "%s · %s %d/%d" % [Loc.t("RẠN NỨT AETHER"), Loc.t("PHÒNG"), index + 1, rooms.size()]
    # Phòng mới dựng lệch dần sang đông để node cũ (đang queue_free) không chồng va chạm.
    arena = Arena.build_room(game, theme, template, origin + Vector3(40.0 * index, 0.0, 0.0), title)
    Arena.add_exit(game, arena, "Rời Rạn Nứt", leave.bind(false))
    _liveops_room_banner(title)  # fixC: dòng Đột Biến Tuần dưới tiêu đề phòng (chỉ ván tuần)


func _spawn_room() -> void:
    var room: Dictionary = rooms[room_index]
    var theme: String = str(room["theme"])
    var level: int = maxi(1, int(game.char_stats.level))
    var roster: Array[String] = Arena.roster(theme)
    var count: int = int(room.get("count", 5))
    var points: Array[Vector3] = Arena.spawn_points(arena, count, _rng)
    var type: String = str(room["type"])
    var hp_scale: float = float(config.get("mob_hp", 0.85))
    var attack_scale: float = float(config.get("mob_attack", 0.9))
    if type == "elite":
        var elite_id: String = roster[_rng.randi_range(0, roster.size() - 1)]
        var elite: PrototypeEnemy = Arena.spawn_mob(game, elite_id, Arena.boss_point(arena), level, "elite",
            "RiftElite", float(config.get("elite_hp", 1.0)), attack_scale)
        _track_enemy(elite)
    if type == "boss":
        _spawn_boss(theme, level)
    for index in points.size():
        var id: String = roster[_rng.randi_range(0, roster.size() - 1)]
        var mob: PrototypeEnemy = Arena.spawn_mob(game, id, points[index], level, "normal",
            "RiftMob_%d_%d" % [room_index, index], hp_scale, attack_scale)
        _track_enemy(mob)
    var label: String = str(room.get("title", "Phòng"))
    game._show_combat_text("%s %d/%d · %s" % [Loc.t("PHÒNG"), room_index + 1, rooms.size(), Loc.t(label).to_upper()])


func _spawn_boss(theme: String, level: int) -> void:
    var info: Dictionary = Arena.boss_info(theme)
    var variants: Array = config.get("boss_variants", [])
    boss_variant = variants[_rng.randi_range(0, variants.size() - 1)] if not variants.is_empty() else {}
    var archetype: String = str(info["archetype"])
    var ref: Dictionary = Arena.reference_stats(level)
    # Độ trâu boss hầm so với quái thường của chính hầm đó, chuyển sang cấp người chơi.
    var ratio_hp: float = 18.0
    var ratio_attack: float = 2.4
    if info.has("hp"):
        var native: Dictionary = Arena.reference_stats(Arena.dungeon_level(theme))
        ratio_hp = clampf(float(info["hp"]) / maxf(1.0, float(native["hp"])), 8.0, 40.0)
        ratio_attack = clampf(float(info["attack"]) / maxf(1.0, float(native["attack"])), 1.5, 4.0)
    var hp: float = float(ref["hp"]) * ratio_hp * float(config.get("boss_hp", 0.55)) * float(boss_variant.get("hp", 1.0))
    var attack: float = float(ref["attack"]) * ratio_attack * float(config.get("boss_attack", 0.9))
    var display: String = "%s %s" % [Loc.t(str(info["name"])), Loc.t("Biến Thể")]
    boss = Arena.spawn_boss(game, archetype, Arena.boss_point(arena), level + 1, display, hp, attack,
        1.45 * float(boss_variant.get("scale", 1.0)), "RiftBoss")
    boss.set_meta("rift_variant", str(boss_variant.get("id", "")))
    Arena.apply_affix(boss, boss_variant)
    boss.phase_changed.connect(_on_boss_phase)
    _track_enemy(boss)
    Sfx.stinger(&"boss_intro")


func _on_boss_phase(phase: int) -> void:
    if is_instance_valid(boss) and is_instance_valid(game.boss_name_label):
        game.boss_name_label.text = "%s  ·  %s" % [boss.enemy_name.to_upper(), Loc.t("PHA %d") % phase]


func _track_enemy(enemy: PrototypeEnemy) -> void:
    if enemy == null:
        return
    enemy.set_meta("rift_enemy", true)
    enemy.element_hit_number.connect(_on_enemy_hit.bind(enemy))
    liveops_mutators.track(enemy)  # LiveOps C2


func update(delta: float) -> void:
    if not running:
        return
    _evade_clock = maxf(0.0, _evade_clock - delta)
    _reaction_clock = maxf(0.0, _reaction_clock - delta)
    _hp_clock -= delta
    if _hp_clock <= 0.0:
        _hp_clock = 0.5
        _enforce_hp_scale()


func owns(node: Node) -> bool:
    return is_instance_valid(arena) and arena.is_ancestor_of(node)


func on_enemy_defeated(enemy: PrototypeEnemy) -> void:
    game.enemies.erase(enemy)
    var stats: CharacterStats = game.char_stats
    var earned: int = enemy.experience_for(stats.level)
    stats.add_exp(earned)
    game._show_combat_text("+%d EXP" % earned)
    game.quest_manager.record_kill(enemy.archetype_id, [] as Array[String])
    _on_kill(enemy)
    liveops_mutators.on_kill(enemy)  # LiveOps C2: quái tự nổ
    if enemy == boss:
        boss = null
        if is_instance_valid(game.boss_frame):
            game.boss_frame.queue_free()
        for other: Variant in game.enemies.duplicate():
            if is_instance_valid(other) and (other as Node).has_meta("summoned_minion"):
                game._remove_enemy(other)
    if not running or room_cleared:
        return
    for other: Variant in game.enemies:
        if is_instance_valid(other) and not (other as PrototypeEnemy).dead and (other as Node).has_meta("endgame_enemy"):
            return
    _on_room_cleared()


func _on_room_cleared() -> void:
    room_cleared = true
    var room: Dictionary = rooms[room_index]
    var region: String = _region_of(str(room["theme"]))
    var rewards: Dictionary = config.get("rewards", {})
    var lines: Array[String] = Arena.grant_bundle(game, rewards.get("room", []), region, _rng)
    _count_rewards(rewards.get("room", []))
    if str(room["type"]) == "elite":
        lines.append_array(Arena.grant_bundle(game, rewards.get("elite", []), region, _rng))
        _count_rewards(rewards.get("elite", []))
    for id: String in picked:
        var def: Dictionary = blessings[id]
        if str(def.get("trigger", "")) == "room" and def.has("heal"):
            _heal_fraction(float(def["heal"]))
    best_rooms = maxi(best_rooms, room_index + 1)
    game.char_stats.changed.emit()
    if room_index >= rooms.size() - 1:
        _complete_run(region)
        return
    offers = roll_offers(liveops_mutators.offer_count(3))  # LiveOps C2: blessing_offers
    var room_text: String = "%s %d/%d · %s" % [Loc.t("Phòng"), room_index + 1, rooms.size(), ", ".join(PackedStringArray(lines))]
    var cards: Array = []
    for id: String in offers:
        cards.append({"id": id, "group": blessings[id]["group"], "name": Loc.t(str(blessings[id]["name"])),
            "description": Loc.t(str(blessings[id]["description"]))})
    var groups: Dictionary = {}
    var names: Dictionary = config.get("groups", {})
    for key: String in names:
        groups[key] = Loc.t(str(names[key]))
    popup = BlessingPopup.open(game.popup_layer, cards, groups, choose_blessing, room_text)


## 3 chúc phúc chưa chọn, cố gắng khác nhóm nhau.
func roll_offers(count: int) -> Array[String]:
    var pool: Array[String] = []
    for id: String in blessings:
        if id not in picked:
            pool.append(id)
    var out: Array[String] = []
    var used_groups: Array[String] = []
    while out.size() < count and not pool.is_empty():
        var fresh: Array[String] = pool.filter(func(id: String) -> bool: return str(blessings[id]["group"]) not in used_groups)
        var source: Array[String] = fresh if not fresh.is_empty() else pool
        var id: String = source[_rng.randi_range(0, source.size() - 1)]
        out.append(id)
        pool.erase(id)
        used_groups.append(str(blessings[id]["group"]))
    return out


func choose_blessing(id: String) -> void:
    if not running or not room_cleared or not blessings.has(id) or id in picked:
        return
    picked.append(id)
    offers.clear()
    _recompute_blessings()
    if is_instance_valid(popup) and not popup.is_queued_for_deletion():
        (popup as ModalPopup).close()
    popup = null
    game._show_combat_text(Loc.t("Chúc Phúc · %s") % Loc.t(str(blessings[id]["name"])))
    advance()


## Sang phòng kế (gọi sau khi chọn chúc phúc).
func advance() -> void:
    if not running or not room_cleared or room_index >= rooms.size() - 1:
        return
    _build_room(room_index + 1)
    Arena.place_player(game, arena)
    SkillVFX.portal(game, game.player.global_position + Vector3(0, -0.5, -0.6), [Color("#D9B6FF"), Color("#5B2FA8")], 1.05, 1.2)
    _spawn_room()


func _complete_run(region: String) -> void:
    var bundle: Array = (config.get("rewards", {}) as Dictionary).get("clear", [])
    var lines: Array[String] = Arena.grant_bundle(game, bundle, region, _rng)
    _count_rewards(bundle)
    runs_completed += 1
    if game.has_method("_season_record"):
        game._season_record("rift_run")  # Season pass C2
    Sfx.stinger(&"victory")
    game._show_progress_banner(Loc.t("Rạn Nứt Aether · Đã khép"))
    var summary := ModalPopup.open(game.popup_layer, "Rạn Nứt Aether đã khép", 860)
    summary.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    var text := Label.new()
    text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    text.text = "%s\n%s" % [Loc.t("Phần thưởng vượt Rạn Nứt:"), ", ".join(PackedStringArray(lines))]
    summary.body.add_child(text)
    summary.add_action("Về cổng", Callable(), true)
    leave(true)


## Rời ván (thắng, thua hoặc thoát giữa chừng): luôn về cổng, gỡ mọi chúc phúc, giữ đồ đã nhận.
func leave(completed: bool = false) -> void:
    if not running:
        return
    running = false
    if is_instance_valid(popup) and not popup.is_queued_for_deletion():
        (popup as ModalPopup).close()
    popup = null
    _connect_signals(false)
    picked.clear()
    offers.clear()
    liveops_mutators.end()  # LiveOps C2: gỡ Đột Biến Tuần
    _recompute_blessings()
    boss = null
    Arena.leave(game, arena, _back)
    arena = null
    room_index = -1
    room_cleared = false
    if not completed:
        game._show_combat_text(Loc.t("Rạn Nứt đã khép · quay về cổng"))
    run_finished.emit(completed)
    weekly = false  # LiveOps C2
    game._queue_save()


## Thua trong Rạn Nứt: ván kết thúc, về cổng (chờ hết khung xử lý chết của player).
func on_player_defeated() -> void:
    if running:
        leave.call_deferred(false)


func _count_rewards(bundle: Array) -> void:
    for entry: Variant in bundle:
        var pair: Array = entry
        run_rewards[str(pair[0])] = int(run_rewards.get(str(pair[0]), 0)) + int(pair[1])


func _region_of(theme: String) -> String:
    return str(Arena.dungeons().get(theme, {}).get("region", "r1_forest"))


# --- Chúc phúc -----------------------------------------------------------------------

## Gộp chúc phúc đã chọn: ST/kháng đặt vào food_buffs (hệ buff sẵn có), HP nhân tạm lên max_health.
func _recompute_blessings() -> void:
    _attack_bonus = 0.0
    _resist = 0.0
    _hp_scale = 1.0
    for id: String in picked:
        var def: Dictionary = blessings[id]
        _attack_bonus += float(def.get("attack", 0.0))
        _resist += float(def.get("resist", 0.0))
        _hp_scale *= float(def.get("hp_scale", 1.0))
    _hp_scale = maxf(0.3, _hp_scale)
    var player: PrototypePlayer = game.player
    if _attack_bonus > 0.0 or _resist > 0.0:
        var resist: Dictionary = {}
        if _resist > 0.0:
            for element: String in ["fire", "water", "wood", "earth", "metal", "light", "dark"]:
                resist[element] = _resist
        player.food_buffs[BUFF_ID] = {"remaining": 86400.0, "effect": {"attack": _attack_bonus, "resist": resist, "rift": true}}
    else:
        player.food_buffs.erase(BUFF_ID)
    player.refresh_stats(false)
    _enforce_hp_scale()


func _enforce_hp_scale() -> void:
    var player: PrototypePlayer = game.player
    if _hp_scale >= 0.999 or not running:
        return
    var want: float = float(game.char_stats.derived().hp) * _hp_scale
    if absf(player.max_health - want) > 0.5:
        player.max_health = want
        player.health = minf(player.health, want)
        player.health_changed.emit(player.health, player.max_health)


func hp_scale() -> float:
    return _hp_scale


func attack_bonus() -> float:
    return _attack_bonus


func _connect_signals(on: bool) -> void:
    var player: PrototypePlayer = game.player
    if on == _signals_on:
        return
    _signals_on = on
    if on:
        player.action_fired.connect(_on_action)
        player.dodge_success.connect(_on_evade)
    else:
        if player.action_fired.is_connected(_on_action):
            player.action_fired.disconnect(_on_action)
        if player.dodge_success.is_connected(_on_evade):
            player.dodge_success.disconnect(_on_evade)


func _has_trigger(trigger: String) -> Array[Dictionary]:
    var out: Array[Dictionary] = []
    for id: String in picked:
        var def: Dictionary = blessings[id]
        if str(def.get("trigger", "")) == trigger:
            out.append(def)
    return out


func _on_action(action: String) -> void:
    if not running:
        return
    var triggers: Array[String] = []
    match action:
        "skill_1":
            triggers = ["skill_1", "skill_any"]
        "skill_2":
            triggers = ["skill_2", "skill_any"]
        "ultimate":
            triggers = ["ultimate", "skill_any"]
        "dodge":
            triggers = ["dodge"]
        _:
            return
    for trigger: String in triggers:
        for def: Dictionary in _has_trigger(trigger):
            _run_effect(def, action)


func _on_evade() -> void:
    if not running or _evade_clock > 0.0:
        return
    _evade_clock = 0.5
    for def: Dictionary in _has_trigger("evade"):
        _run_effect(def, "evade")


func _on_enemy_hit(_amount: int, _at: Vector3, _crit: bool, hit: Dictionary, enemy: PrototypeEnemy) -> void:
    if not running or str(hit.get("reaction_id", "")).is_empty() or not is_instance_valid(enemy):
        return
    var damage: float = float(hit.get("damage", _amount))
    for def: Dictionary in _has_trigger("reaction"):
        _run_reaction(def, enemy, damage)


func _on_kill(enemy: PrototypeEnemy) -> void:
    if not running:
        return
    for def: Dictionary in _has_trigger("kill"):
        if def.has("heal"):
            _heal_fraction(float(def["heal"]))
        if def.has("aoe"):
            _aoe(enemy.global_position, float(def.get("radius", 3.0)), float(def["aoe"]), Color("#FF8A5B"))


## Hiệu ứng dạng đòn phụ cho kỹ năng/né.
func _run_effect(def: Dictionary, action: String) -> void:
    var player: PrototypePlayer = game.player
    var at: Vector3 = player.global_position
    if def.has("aoe"):
        var delay: float = float(def.get("delay", 0.0))
        var radius: float = float(def.get("radius", 3.0))
        var power: float = float(def["aoe"])
        if delay > 0.0:
            get_tree().create_timer(delay, false).timeout.connect(func() -> void:
                if running:
                    _aoe(game.player.global_position, radius, power, Color("#B07CFF")))
        else:
            _aoe(at, radius, power, Color("#B07CFF"))
    if def.has("pull"):
        for enemy: PrototypeEnemy in _enemies_near(at, float(def["pull"])):
            if enemy.rank == "boss":
                continue
            var to_player: Vector3 = at - enemy.global_position
            to_player.y = 0.0
            var step: float = maxf(0.0, to_player.length() - 1.6)
            enemy.global_position += to_player.normalized() * minf(step, 3.0)
    if def.has("mana"):
        player.energy = minf(player.max_energy, player.energy + float(def["mana"]))
        player.energy_changed.emit(player.energy, player.max_energy)
    if def.has("chain"):
        var targets: Array[PrototypeEnemy] = _enemies_near(at, float(def.get("radius", 8.0)))
        targets.sort_custom(func(a: PrototypeEnemy, b: PrototypeEnemy) -> bool:
            return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
        for index in mini(int(def["chain"]), targets.size()):
            _hit(targets[index], float(def.get("power", 0.45)))
            SkillVFX.impact(game, targets[index].global_position + Vector3.UP, Color("#9FD8FF"))
    if def.has("status"):
        for enemy: PrototypeEnemy in _enemies_near(at, float(def.get("radius", 4.0))):
            Elements.apply_skill_status(enemy, str(def["status"]), float(def.get("status_time", 2.0)))
    if def.has("swap_cooldown"):
        var other_slot: String = "skill_two" if action == "skill_1" else ("skill_one" if action == "skill_2" else "")
        if not other_slot.is_empty():
            _reduce_cooldowns(float(def["swap_cooldown"]), _slot_cooldown_ids(other_slot))
    if def.has("heal"):
        _heal_fraction(float(def["heal"]))
    if def.has("counter"):
        var near: Array[PrototypeEnemy] = _enemies_near(at, float(def.get("radius", 5.0)))
        if not near.is_empty():
            near.sort_custom(func(a: PrototypeEnemy, b: PrototypeEnemy) -> bool:
                return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
            _hit(near[0], float(def["counter"]))
    if def.has("cooldown"):
        _reduce_cooldowns(float(def["cooldown"]), [])


func _run_reaction(def: Dictionary, enemy: PrototypeEnemy, damage: float) -> void:
    if def.has("splash"):
        for other: PrototypeEnemy in _enemies_near(enemy.global_position, float(def.get("radius", 3.0))):
            if other != enemy:
                other.take_damage(damage * float(def["splash"]), enemy.global_position, false, "", game.player)
    if def.has("echo") and not enemy.dead:
        enemy.take_damage(damage * float(def["echo"]), game.player.global_position, false, "", game.player)
    if def.has("heal") and _reaction_clock <= 0.0:
        _reaction_clock = 0.3
        _heal_fraction(float(def["heal"]))
    if def.has("mana"):
        var player: PrototypePlayer = game.player
        player.energy = minf(player.max_energy, player.energy + float(def["mana"]))
        player.energy_changed.emit(player.energy, player.max_energy)
    if def.has("status"):
        for other: PrototypeEnemy in _enemies_near(enemy.global_position, float(def.get("radius", 4.0))):
            Elements.apply_skill_status(other, str(def["status"]), float(def.get("status_time", 3.0)))
    if def.has("stun_chance") and not enemy.dead and _rng.randf() < float(def["stun_chance"]):
        Elements.stun(enemy.element_state, float(def.get("stun", 0.8)))


func _slot_cooldown_ids(slot: String) -> Array[String]:
    var player: PrototypePlayer = game.player
    var ids: Array[String] = []
    var profile: Dictionary = player.martial_profile_for_button(slot)
    if not profile.is_empty():
        ids.append(str(profile.get("id", "")))
        var recipe: String = str(profile.get("vfx_recipe", ""))
        if recipe.begins_with("legacy:"):
            ids.append(recipe.substr(7))
    var index: int = 0 if slot == "skill_one" else 1
    if index < player.active_skill_ids.size():
        ids.append(str(player.active_skill_ids[index]))
    return ids


## Giảm hồi chiêu (ids rỗng = mọi kỹ năng). Chỉ chạm bộ đếm hồi chiêu đang chạy, không đổi chỉ số kỹ năng.
func _reduce_cooldowns(seconds: float, ids: Array[String]) -> void:
    var player: PrototypePlayer = game.player
    for key: Variant in player.cooldowns.keys():
        if ids.is_empty() or str(key) in ids:
            player.cooldowns[key] = maxf(0.0, float(player.cooldowns[key]) - seconds)


func _heal_fraction(fraction: float) -> void:
    var player: PrototypePlayer = game.player
    player.health = minf(player.max_health, player.health + player.max_health * fraction)
    player.health_changed.emit(player.health, player.max_health)


func _enemies_near(at: Vector3, radius: float) -> Array[PrototypeEnemy]:
    var out: Array[PrototypeEnemy] = []
    for other: Variant in game.enemies:
        if not is_instance_valid(other):
            continue
        var enemy: PrototypeEnemy = other
        if enemy.dead or not (enemy.has_meta("endgame_enemy") or enemy.has_meta("summoned_minion")):
            continue
        var flat := Vector2(enemy.global_position.x - at.x, enemy.global_position.z - at.z)
        if flat.length() <= radius:
            out.append(enemy)
    return out


## Đòn phụ theo % Công (không nguyên tố để không tự kích phản ứng lặp).
func _hit(enemy: PrototypeEnemy, power: float) -> void:
    if not is_instance_valid(enemy) or enemy.dead:
        return
    var d: Dictionary = game.char_stats.derived()
    var amount: float = float(d.atk) * float(d.get("damage_scale", 1.0)) * power * (1.0 + _attack_bonus)
    enemy.take_damage(amount, game.player.global_position, false, "", game.player)


func _aoe(at: Vector3, radius: float, power: float, color: Color) -> void:
    if DisplayServer.get_name() != "headless":
        SkillVFX.shockwave(game, at, color, radius, 0.5)
    for enemy: PrototypeEnemy in _enemies_near(at, radius):
        _hit(enemy, power)


# ---------- LiveOps net (Đợt C2): Rạn Nứt Tuần + Đột Biến Tuần ----------
## Ván tuần: seed chung cả tuần (mọi người cùng 5 phòng), áp 2 luật Đột Biến Tuần (prototype/net/rift_mutators.gd),
## hoàn thành thì nộp điểm bảng "rift_week". Ván thường giữ nguyên như cũ.
const RiftMutators := preload("res://prototype/net/rift_mutators.gd")
const LiveOpsRules := preload("res://prototype/net/liveops.gd")
var weekly: bool = false
var liveops_mutators := RiftMutators.new()


func start_weekly_run() -> bool:
    if running or game.in_instance():
        return false
    weekly = true
    var ok: bool = start_run(int(LiveOpsRules.current_mutators().get("seed", 0)))
    if not ok:
        weekly = false
    return ok


## Ván tuần: thêm dòng nhỏ "Đột Biến Tuần: …" ngay dưới nhãn 3D tiêu đề phòng ("RẠN NỨT AETHER · PHÒNG n/5").
func _liveops_room_banner(title: String) -> void:
    if not liveops_mutators.active or not is_instance_valid(arena):
        return
    var head: Label3D = null
    for node: Node in arena.find_children("*", "Label3D", true, false):
        if (node as Label3D).text == Loc.t(title).to_upper():
            head = node as Label3D
            break
    if head == null:
        return
    var line := Label3D.new()
    line.name = "WeeklyMutatorsLine"
    line.text = LiveOpsRules.mutators_line(liveops_mutators.info)
    line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # đã dịch qua Loc.t
    line.font_size = head.font_size
    line.outline_size = head.outline_size + 2
    line.pixel_size = head.pixel_size
    line.modulate = Color("#EBD6FF")
    line.outline_modulate = Color("#2A1546")
    line.billboard = head.billboard
    line.position = Vector3(0.0, -0.5, 0.0)
    head.add_child(line)


func _liveops_gate(confirm: ModalPopup) -> void:
    var line := Label.new()
    line.name = "WeeklyMutators"
    line.text = LiveOpsRules.mutators_line()
    line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    CozyTheme.label_style(line, 24, Color("#7A3FB8"), false, 0)
    confirm.body.add_child(line)
    var hint := Label.new()
    hint.text = Loc.t("Rạn Nứt Tuần: cùng 5 phòng cho mọi người trong tuần, áp 2 luật trên, tính điểm Bảng Xếp Hạng.")
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.theme_type_variation = &"MutedLabel"
    confirm.body.add_child(hint)
    if game.has_method("_liveops_open_leaderboard") and Release.feature("leaderboard"):
        var board := Button.new()
        board.name = "LeaderboardButton"
        board.text = "Bảng Xếp Hạng"
        board.custom_minimum_size = Vector2(300, 64)
        board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        board.theme_type_variation = &"GhostButton"
        board.pressed.connect(func() -> void:
            confirm.close()
            game._liveops_open_leaderboard("rift_week"))
        confirm.body.add_child(board)
    var weekly_button: Button = confirm.add_action("Rạn Nứt Tuần", start_weekly_run, true)
    weekly_button.name = "WeeklyRunButton"
