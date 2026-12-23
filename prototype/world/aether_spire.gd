extends Node
## Tháp Aether 100 tầng (Đợt B5): đấu trường một phòng tốc độ cao (1–2 phút/tầng), dựng từ phòng boss
## của 9 hầm Blender, đổi theme mỗi 10 tầng (đấu trường được tái dùng giữa các tầng cùng theme).
## Cứ 5 tầng gặp 1 Boss nguyên tố luân phiên (Lửa → Nước → Mộc → Đất → Kim → Quang → Ám).
## Lưu spire_highest_floor (khóa save "endgame"); mốc 10/20/30/50/75/100 thưởng MỘT lần:
## danh hiệu (thành tựu spire_* trong achievements.json), Điểm Sao, Rương UR, hào quang nhân vật.

const Arena := preload("res://prototype/world/endgame_arena.gd")
const DATA_PATH := "res://data/world/aether_spire.json"

signal floor_cleared(floor_number: int)

var game: Node
var config: Dictionary = {}
var origin: Vector3 = Vector3(2000, 0, 600)
var highest_floor: int = 0
## Mốc đã nhận thưởng.
var claimed: Array[int] = []
## Hào quang Tháp: 0 chưa có, 1 mốc 50, 2 mốc 100.
var aura_tier: int = 0
var running: bool = false
var current_floor: int = 0
var floor_done: bool = false
var boss: PrototypeEnemy
var arena: Node3D
var popup: Control
var _arena_theme: String = ""
var _arena_slot: int = 0
var _back: Dictionary = {}
var _floor_started: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(host: Node) -> void:
    game = host
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if parsed is Dictionary:
        config = parsed
    var at: Array = config.get("origin", [2000, 0, 600])
    origin = Vector3(float(at[0]), float(at[1]), float(at[2]))
    _rng.randomize()


func max_floor() -> int:
    return int(config.get("max_floor", 100))


func unlock_level() -> int:
    return int(config.get("unlock_level", 20))


func unlocked() -> bool:
    return game.char_stats.level >= unlock_level()


func to_save() -> Dictionary:
    return {"spire_highest_floor": highest_floor, "spire_claimed": claimed.duplicate(), "spire_aura": aura_tier}


func restore(data: Variant) -> void:
    var d: Dictionary = data if data is Dictionary else {}
    highest_floor = clampi(int(d.get("spire_highest_floor", 0)), 0, max_floor())
    claimed.clear()
    var saved: Variant = d.get("spire_claimed", [])
    if saved is Array:
        for value: Variant in saved:
            var mark: int = int(value)
            if config.get("milestones", {}).has(str(mark)) and mark not in claimed:
                claimed.append(mark)
    aura_tier = clampi(int(d.get("spire_aura", 0)), 0, 2)


func milestone_floors() -> Array[int]:
    var out: Array[int] = []
    for key: String in config.get("milestones", {}):
        out.append(int(key))
    out.sort()
    return out


func is_boss_floor(floor_number: int) -> bool:
    return floor_number % int(config.get("boss_every", 5)) == 0


## Boss nguyên tố của tầng boss (luân phiên theo thứ tự rotation).
func boss_for(floor_number: int) -> Dictionary:
    var rotation: Array = config.get("boss_rotation", [])
    if rotation.is_empty():
        return {}
    var index: int = (floor_number / int(config.get("boss_every", 5)) - 1) % rotation.size()
    return rotation[maxi(0, index)]


func theme_for(floor_number: int) -> String:
    var themes: Array = config.get("themes", ["lighthouse"])
    var band: int = (maxi(1, floor_number) - 1) / int(config.get("theme_band", 10))
    return str(themes[band % themes.size()])


func level_for(floor_number: int) -> int:
    return int(config.get("base_level", 14)) + floor_number


# --- Cổng ------------------------------------------------------------------------------

func open_gate() -> void:
    if running or game.in_instance():
        return
    if not unlocked():
        game._show_combat_text(Loc.t("Tháp Aether · Cần đạt cấp %d") % unlock_level())
        return
    var next: int = mini(highest_floor + 1, max_floor())
    var lines: Array[String] = [Loc.t("Đấu trường một phòng, 1–2 phút mỗi tầng. Cứ 5 tầng gặp một Boss nguyên tố."),
        Loc.t("Tầng cao nhất: %d/%d") % [highest_floor, max_floor()]]
    var marks: Array[String] = []
    for mark: int in milestone_floors():
        if mark not in claimed:
            marks.append(str(mark))
    if not marks.is_empty():
        lines.append(Loc.t("Mốc thưởng còn lại: tầng %s") % ", ".join(PackedStringArray(marks)))
    var confirm := ModalPopup.confirm(game.popup_layer, "Tháp Aether", "\n".join(PackedStringArray(lines)),
        start.bind(next), Loc.t("Leo tầng %d") % next)
    confirm.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())


# --- Leo tháp ------------------------------------------------------------------------------

func start(floor_number: int = -1) -> bool:
    if running or game.in_instance():
        return false
    var target: int = floor_number if floor_number > 0 else highest_floor + 1
    target = clampi(target, 1, max_floor())
    running = true
    _ensure_arena(target)
    _back = Arena.enter(game, arena, self)
    _begin_floor(target)
    return true


func _ensure_arena(floor_number: int) -> void:
    var theme: String = theme_for(floor_number)
    if is_instance_valid(arena) and theme == _arena_theme:
        return
    Arena.free_arena(game, arena)
    _arena_slot = 1 - _arena_slot
    _arena_theme = theme
    arena = Arena.build_room(game, theme, "boss", origin + Vector3(40.0 * _arena_slot, 0.0, 0.0), Loc.t("THÁP AETHER"))
    Arena.add_exit(game, arena, "Rời Tháp", leave)


func _begin_floor(floor_number: int) -> void:
    current_floor = floor_number
    floor_done = false
    boss = null
    _floor_started = Time.get_ticks_msec() / 1000.0
    var label: Label3D = arena.get_meta("label") as Label3D
    if is_instance_valid(label):
        label.text = "%s · %s %d" % [Loc.t("THÁP AETHER"), Loc.t("TẦNG"), floor_number]
    Arena.place_player(game, arena)
    var level: int = level_for(floor_number)
    var scale_hp: float = 1.0 + float(config.get("hp_per_floor", 0.02)) * floor_number
    var scale_attack: float = 1.0 + float(config.get("attack_per_floor", 0.012)) * floor_number
    var roster: Array[String] = Arena.roster(theme_for(floor_number))
    var points: Array[Vector3]
    if is_boss_floor(floor_number):
        _spawn_boss(floor_number, level, scale_hp, scale_attack)
        points = Arena.spawn_points(arena, 2, _rng)
        game._show_combat_text("%s %d · %s" % [Loc.t("TẦNG"), floor_number, Loc.t(str(boss_for(floor_number).get("name", ""))).to_upper()])
    else:
        var count: int = mini(7, 4 + floor_number / 25)
        points = Arena.spawn_points(arena, count, _rng)
        if floor_number % 3 == 0:
            var elite_id: String = roster[_rng.randi_range(0, roster.size() - 1)]
            Arena.spawn_mob(game, elite_id, Arena.boss_point(arena), level, "elite", "SpireElite", scale_hp, scale_attack)
        game._show_combat_text("%s %d/%d" % [Loc.t("TẦNG"), floor_number, max_floor()])
    for index in points.size():
        var id: String = roster[_rng.randi_range(0, roster.size() - 1)]
        Arena.spawn_mob(game, id, points[index], level, "normal", "SpireMob_%d" % index, scale_hp, scale_attack)


func _spawn_boss(floor_number: int, level: int, scale_hp: float, scale_attack: float) -> void:
    var info: Dictionary = boss_for(floor_number)
    var archetype: String = str(info.get("archetype", "stone_sentinel"))
    var ref: Dictionary = Arena.reference_stats(level)
    var hp: float = float(ref["hp"]) * 18.0 * float(config.get("boss_hp", 0.6)) * scale_hp
    var attack: float = float(ref["attack"]) * 2.4 * float(config.get("boss_attack", 0.95)) * scale_attack
    var display: String = "%s · %s %d" % [Loc.t(str(info.get("name", "Vệ Tháp"))), Loc.t("Tầng"), floor_number]
    boss = Arena.spawn_boss(game, archetype, Arena.boss_point(arena), level + 1, display, hp, attack, 1.5, "SpireBoss")
    boss.set_meta("spire_element", str(info.get("element", "")))
    if Elements.valid(str(info.get("element", ""))):
        boss.set_meta("element_override", str(info.get("element", "")))
    boss.phase_changed.connect(func(phase: int) -> void:
        if is_instance_valid(boss) and is_instance_valid(game.boss_name_label):
            game.boss_name_label.text = "%s  ·  %s" % [boss.enemy_name.to_upper(), Loc.t("PHA %d") % phase])
    Sfx.stinger(&"boss_intro")


func update(_delta: float) -> void:
    pass


func owns(node: Node) -> bool:
    return is_instance_valid(arena) and arena.is_ancestor_of(node)


func on_enemy_defeated(enemy: PrototypeEnemy) -> void:
    game.enemies.erase(enemy)
    var stats: CharacterStats = game.char_stats
    var earned: int = enemy.experience_for(stats.level)
    stats.add_exp(earned)
    game._show_combat_text("+%d EXP" % earned)
    game.quest_manager.record_kill(enemy.archetype_id, [] as Array[String])
    if enemy == boss:
        boss = null
        if is_instance_valid(game.boss_frame):
            game.boss_frame.queue_free()
        for other: Variant in game.enemies.duplicate():
            if is_instance_valid(other) and (other as Node).has_meta("summoned_minion"):
                game._remove_enemy(other)
    if not running or floor_done:
        return
    for other: Variant in game.enemies:
        if is_instance_valid(other) and not (other as PrototypeEnemy).dead and (other as Node).has_meta("endgame_enemy"):
            return
    _on_floor_cleared()


func _on_floor_cleared() -> void:
    floor_done = true
    var seconds: int = roundi(Time.get_ticks_msec() / 1000.0 - _floor_started)
    var first_time: bool = current_floor > highest_floor
    highest_floor = maxi(highest_floor, current_floor)
    var gold: int = 30 + current_floor * (12 if first_time else 4)
    game.char_stats.gold += gold
    var lines: Array[String] = [Loc.t("Thời gian: %d:%02d") % [seconds / 60, seconds % 60], "+%d %s" % [gold, Loc.t("Vàng")]]
    lines.append_array(check_milestones())
    game.char_stats.changed.emit()
    floor_cleared.emit(current_floor)
    if game.has_method("_season_record"):
        game._season_record("spire_floor")  # Season pass C2
    game._save_game()
    Sfx.stinger(&"victory")
    popup = ModalPopup.open(game.popup_layer, Loc.t("Tầng %d hoàn thành") % current_floor, 820)
    (popup as ModalPopup).panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    var text := Label.new()
    text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    text.text = "\n".join(PackedStringArray(lines))
    (popup as ModalPopup).body.add_child(text)
    (popup as ModalPopup).add_action("Rời Tháp", leave, false)
    if current_floor < max_floor():
        (popup as ModalPopup).add_action(Loc.t("Lên tầng %d") % (current_floor + 1), next_floor, true)


## Trao mọi mốc đã đạt mà chưa nhận (mỗi mốc đúng một lần). Trả về các dòng mô tả.
func check_milestones() -> Array[String]:
    var lines: Array[String] = []
    for mark: int in milestone_floors():
        if mark <= highest_floor and mark not in claimed:
            lines.append_array(_grant_milestone(mark))
    return lines


func _grant_milestone(mark: int) -> Array[String]:
    var def: Dictionary = config.get("milestones", {}).get(str(mark), {})
    claimed.append(mark)
    var stats: CharacterStats = game.char_stats
    var lines: Array[String] = [Loc.t("Mốc Tháp tầng %d!") % mark]
    var stars: int = int(def.get("star_points", 0))
    if stars > 0:
        stats.star_points += stars
        lines.append("+%d %s" % [stars, Loc.t("Điểm Sao")])
    for index in int(def.get("ur_chest", 0)):
        lines.append(Loc.t("Rương UR") + ": " + ", ".join(PackedStringArray(Arena.grant_bundle(game, config.get("ur_chest", []), "", _rng))))
    var achievement: String = str(def.get("achievement", ""))
    if not achievement.is_empty() and achievement not in stats.achievements_done:
        stats.achievements_done.append(achievement)
        for value: Variant in Achievements.defs():
            if str((value as Dictionary)["id"]) == achievement and not str((value as Dictionary).get("title", "")).is_empty():
                lines.append("%s: %s" % [Loc.t("Danh hiệu"), Loc.t(str((value as Dictionary)["title"]))])
    var aura: int = int(def.get("aura", 0))
    if aura > aura_tier:
        aura_tier = aura
        lines.append(Loc.t("Hào Quang Tháp Aether") if aura < 2 else Loc.t("Hào Quang Đỉnh Tháp"))
        if game.has_method("_endgame_sync_aura"):
            game._endgame_sync_aura()
    game._show_progress_banner(Loc.t("Tháp Aether · Mốc tầng %d") % mark)
    return lines


func next_floor() -> void:
    if not running or not floor_done or current_floor >= max_floor():
        return
    if is_instance_valid(popup) and not popup.is_queued_for_deletion():
        (popup as ModalPopup).close()
    popup = null
    Arena.clear_enemies(game)
    var target: int = current_floor + 1
    _ensure_arena(target)
    _begin_floor(target)


func leave() -> void:
    if not running:
        return
    running = false
    if is_instance_valid(popup) and not popup.is_queued_for_deletion():
        (popup as ModalPopup).close()
    popup = null
    boss = null
    Arena.leave(game, arena, _back)
    arena = null
    _arena_theme = ""
    floor_done = false
    current_floor = 0
    game._queue_save()


func on_player_defeated() -> void:
    if running:
        game._show_combat_text(Loc.t("Thất bại ở tầng %d · quay về cổng Tháp") % current_floor)
        leave.call_deferred()
