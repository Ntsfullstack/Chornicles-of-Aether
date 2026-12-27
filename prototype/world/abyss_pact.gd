extends Node
## Khế Ước Vực Thẳm (bản 2.5): đấu lại cái bóng của trùm các vùng, người chơi tự chọn điều khoản bất lợi cho mình.
## Mỗi điều khoản có "sức nặng"; thắng với tổng sức nặng N thì trùm đó được N + 1 Dấu Khế Ước (giữ kỷ lục cao nhất).
## Tổng Dấu của mọi trùm mở các mốc quà nhận một lần. Mỗi tuần một trùm được chọn, thắng nó với sức nặng đủ cao thì có gói tuần.
## Mọi hiệu ứng chỉ sống trong trận: không sửa chỉ số kỹ năng hay công thức gốc. Lưu ở khóa save "endgame" → "pact".

const Arena := preload("res://prototype/world/endgame_arena.gd")
const Week := preload("res://prototype/net/week.gd")
const PactPopup := preload("res://prototype/ui/abyss_pact_popup.gd")
const DATA_PATH := "res://data/world/abyss_pact.json"
const SHADE := "abyss_shade"
const INK := Color("#6E4BD8")

signal pact_won(boss_id: String, heat: int, seconds: int)

var game: Node
var config: Dictionary = {}
var origin := Vector3(2000, 0, 920)
## {trùm: Dấu cao nhất (= sức nặng + 1)}, thời gian thắng nhanh nhất ở kỷ lục đó, số mốc quà đã nhận, tuần đã nhận gói.
var marks: Dictionary = {}
var best_times: Dictionary = {}
var claimed: int = 0
var week_claimed: String = ""
## Điều khoản đang chọn {id: bậc}, trùm đang chọn.
var chosen: Dictionary = {}
var boss_id: String = ""

var running: bool = false
var fight_time: float = 0.0
var boss: PrototypeEnemy
var arena: Node3D
var popup: Control
var _heat: int = 0
var _levels: Dictionary = {}
var _strikes: Array[Dictionary] = []
var _strike_clock: float = 0.0
var _last_hp: float = -1.0
var _granting: bool = false
var _shown_second: int = -1
var _back: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func setup(host: Node) -> void:
	game = host
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		config = parsed
	var at: Array = config.get("origin", [2000, 0, 920])
	origin = Vector3(float(at[0]), float(at[1]), float(at[2]))
	_rng.randomize()


# --- Dữ liệu ---------------------------------------------------------------------------

func boss_ids() -> Array[String]:
	var out: Array[String] = []
	for def: Dictionary in config.get("bosses", []):
		out.append(str(def["id"]))
	return out


func pacts() -> Array:
	return config.get("pacts", [])


func pact(id: String) -> Dictionary:
	for def: Dictionary in pacts():
		if str(def["id"]) == id:
			return def
	return {}


func level_of(id: String) -> int:
	return int(chosen.get(id, 0))


func set_level(id: String, level: int) -> void:
	var top: int = (pact(id).get("values", []) as Array).size()
	chosen[id] = clampi(level, 0, top)


func heat_of(levels: Dictionary) -> int:
	var total: int = 0
	for def: Dictionary in pacts():
		total += int(def["heat"]) * int(levels.get(str(def["id"]), 0))
	return total


func max_heat() -> int:
	var total: int = 0
	for def: Dictionary in pacts():
		total += int(def["heat"]) * (def["values"] as Array).size()
	return total


## Giá trị của điều khoản ở bậc đang áp dụng (0 = không chọn).
func value_of(id: String, levels: Dictionary) -> float:
	var level: int = int(levels.get(id, 0))
	return float((pact(id)["values"] as Array)[level - 1]) if level > 0 else 0.0


func pact_text(id: String, level: int) -> String:
	var def: Dictionary = pact(id)
	return Loc.t(str(def["text"])) % int((def["values"] as Array)[maxi(0, level - 1)])


func total_marks() -> int:
	var total: int = 0
	for id: Variant in marks:
		total += int(marks[id])
	return total


func milestones() -> Array:
	return config.get("milestones", [])


## Trùm của tuần: cùng một trùm cho mọi máy, tính từ số tuần nên không cần mạng.
func weekly_boss() -> String:
	var ids: Array[String] = boss_ids()
	var week: Dictionary = Week.iso_week_of(Week.now_unix())
	return ids[Week.seed_of(int(week["iso_year"]), int(week["iso_week"])) % ids.size()] if not ids.is_empty() else ""


func weekly_ready() -> bool:
	return week_claimed != Week.current_week_id()


func unlocked() -> bool:
	return game.quest_manager.get_status(str(config.get("unlock_quest", ""))) == QuestManager.REWARDED


func to_save() -> Dictionary:
	return {"marks": marks.duplicate(), "best": best_times.duplicate(), "claimed": claimed, "week": week_claimed,
		"pacts": chosen.duplicate(), "boss": boss_id}


func restore(data: Variant) -> void:
	var d: Dictionary = data if data is Dictionary else {}
	marks = {}
	best_times = {}
	chosen = {}
	var saved: Dictionary = d.get("marks", {}) if d.get("marks", {}) is Dictionary else {}
	var times: Dictionary = d.get("best", {}) if d.get("best", {}) is Dictionary else {}
	for id: String in boss_ids():
		if int(saved.get(id, 0)) > 0:
			marks[id] = mini(int(saved[id]), max_heat() + 1)
			best_times[id] = maxi(1, int(times.get(id, 1)))
	var picks: Dictionary = d.get("pacts", {}) if d.get("pacts", {}) is Dictionary else {}
	for def: Dictionary in pacts():
		set_level(str(def["id"]), int(picks.get(str(def["id"]), 0)))
	claimed = clampi(int(d.get("claimed", 0)), 0, milestones().size())
	week_claimed = str(d.get("week", ""))
	boss_id = str(d.get("boss", ""))
	if boss_id not in boss_ids():
		boss_id = boss_ids()[0] if not boss_ids().is_empty() else ""


# --- Cổng ------------------------------------------------------------------------------

func open_gate() -> void:
	if running or game.in_instance():
		return
	if not unlocked():
		game._show_combat_text("Khế Ước Vực Thẳm · Hoàn thành Chương 11 để mở")
		return
	popup = PactPopup.open(game, self)


# --- Trận đấu --------------------------------------------------------------------------

func start(id: String = "") -> bool:
	if running or game.in_instance():
		return false
	if not id.is_empty():
		boss_id = id
	var def: Dictionary = {}
	for entry: Dictionary in config.get("bosses", []):
		if str(entry["id"]) == boss_id:
			def = entry
	if def.is_empty():
		return false
	running = true
	fight_time = 0.0
	_shown_second = -1
	_levels = chosen.duplicate()
	_heat = heat_of(_levels)
	_strikes.clear()
	_strike_clock = 0.0
	arena = Arena.build_room(game, str(def["theme"]), "boss", origin, Loc.t("KHẾ ƯỚC VỰC THẲM"))
	Arena.add_exit(game, arena, "Bỏ cuộc", leave)
	_back = Arena.enter(game, arena, self)
	_enforce_burden()
	var player: PrototypePlayer = game.player
	player.health = player.max_health
	player.health_changed.emit(player.health, player.max_health)
	_last_hp = player.health
	if value_of("wounds", _levels) > 0.0:
		player.health_changed.connect(_on_player_health)
	_spawn()
	return true


func _spawn() -> void:
	var level: int = maxi(90, game.char_stats.level)
	var ref: Dictionary = Arena.reference_stats(level)
	var hp: float = float(ref["hp"]) * 18.0 * float(config.get("boss_hp", 1.0)) * (1.0 + value_of("blood", _levels) * 0.01)
	var attack: float = float(ref["attack"]) * 2.4 * float(config.get("boss_attack", 1.0)) * (1.0 + value_of("fangs", _levels) * 0.01)
	var display: String = Loc.t("Bóng của %s") % Loc.t(str(EnemyDB.get_def(boss_id).get("name", "")))
	boss = Arena.spawn_boss(game, boss_id, Arena.boss_point(arena), level + 1, display, hp, attack, 1.0, "PactBoss")
	boss.set_meta("arena_center", arena.global_position)
	boss.phase_changed.connect(_on_phase)
	_apply_haste()
	game._show_combat_text(display.to_upper())
	Sfx.stinger(&"boss_intro")


func _apply_haste() -> void:
	var haste: float = 1.0 + value_of("haste", _levels) * 0.01
	if boss.boss_phase == 1:
		boss.move_speed *= haste
	boss.attack_speed = maxf(boss.attack_speed, haste)


func _on_phase(_phase: int) -> void:
	if not is_instance_valid(boss):
		return
	_apply_haste()
	_shown_second = -1
	for i: int in int(value_of("brood", _levels)):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		Arena.spawn_mob(game, SHADE, arena.global_position + Vector3(6.0 * side, 0.5, 1.0), game.char_stats.level, "normal", "PactShade", 0.6, 0.6)


func update(delta: float) -> void:
	if not running or not is_instance_valid(boss) or boss.dead:
		return
	fight_time += delta
	_enforce_burden()
	_update_strikes(delta)
	if not running or not is_instance_valid(boss) or boss.dead:
		return
	var limit: float = value_of("hourglass", _levels)
	if limit > 0.0 and fight_time >= limit:
		game._show_combat_text(Loc.t("Cát đã chảy hết · quay về cổng"))
		leave.call_deferred()
		return
	var second: int = ceili(limit - fight_time) if limit > 0.0 else int(fight_time)
	if second != _shown_second and is_instance_valid(game.boss_name_label):
		_shown_second = second
		game.boss_name_label.text = "%s  ·  %s  ·  %d:%02d" % [boss.enemy_name.to_upper(), Loc.t("PHA %d") % boss.boss_phase, second / 60, second % 60]


## Bóng Đè: máu tối đa bị ép xuống trong trận (refresh_stats của người chơi đặt lại, nên phải giữ mỗi khung hình).
func _enforce_burden() -> void:
	var cut: float = value_of("burden", _levels)
	if cut <= 0.0:
		return
	var player: PrototypePlayer = game.player
	var want: float = float(game.char_stats.derived().hp) * (1.0 - cut * 0.01)
	if absf(player.max_health - want) > 0.5:
		player.max_health = want
		player.health = minf(player.health, want)
		player.health_changed.emit(player.health, player.max_health)


## Vết Thương Hở: bớt phần máu vừa hồi. Hồi từ 0 (hồi sinh) luôn cho qua.
func _on_player_health(health: float, _maximum: float) -> void:
	if _granting or not running:
		_last_hp = health
		return
	if health > _last_hp + 0.01 and _last_hp > 0.0:
		_granting = true
		var player: PrototypePlayer = game.player
		player.health = _last_hp + (health - _last_hp) * (1.0 - value_of("wounds", _levels) * 0.01)
		_last_hp = player.health
		player.health_changed.emit(player.health, player.max_health)
		_granting = false
		return
	_last_hp = health


## Vực Nứt: vòng báo dưới chân, hết giờ thì nổ. Đứng yên là dính.
func _update_strikes(delta: float) -> void:
	var every: float = value_of("quake", _levels)
	if every <= 0.0:
		return
	var radius: float = float(config.get("quake_radius", 2.2))
	var windup: float = float(config.get("quake_windup", 1.1))
	_strike_clock += delta
	if _strike_clock >= every:
		_strike_clock = 0.0
		var at: Vector3 = game.player.global_position
		at.y = arena.global_position.y + 0.05
		_strikes.append({"at": at, "left": windup, "ring": SkillVFX.telegraph(arena, at, Vector2.ONE * radius * 2.0, "circle", 0.0, "dark", radius)})
	for strike: Dictionary in _strikes.duplicate():
		strike["left"] = float(strike["left"]) - delta
		var ring: MeshInstance3D = strike["ring"]
		if float(strike["left"]) > 0.0:
			if is_instance_valid(ring):
				(ring.material_override as ShaderMaterial).set_shader_parameter("progress", 1.0 - float(strike["left"]) / windup)
			continue
		_strikes.erase(strike)
		if is_instance_valid(ring):
			ring.queue_free()
		var at: Vector3 = strike["at"]
		if DisplayServer.get_name() != "headless":
			SkillVFX.shockwave(game, at, INK, radius, 0.45)
		var player: PrototypePlayer = game.player
		if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() <= radius and player.health > 0.0:
			player.take_damage(player.max_health * float(config.get("quake_damage", 0.14)), at, "dark", null)
			if not running:
				return


func owns(node: Node) -> bool:
	return is_instance_valid(arena) and arena.is_ancestor_of(node)


func on_enemy_defeated(enemy: PrototypeEnemy) -> void:
	game.enemies.erase(enemy)
	var earned: int = enemy.experience_for(game.char_stats.level)
	game.char_stats.add_exp(earned)
	game._show_combat_text("+%d EXP" % earned)
	game.quest_manager.record_kill(enemy.archetype_id, [] as Array[String])
	if enemy != boss or not running:
		return
	boss = null
	_clear_strikes()
	Arena.clear_enemies(game)
	_on_won()


func _on_won() -> void:
	var stats: CharacterStats = game.char_stats
	var seconds: int = maxi(1, roundi(fight_time))
	var before: int = int(marks.get(boss_id, 0))
	var now: int = _heat + 1
	var lines: Array[String] = [Loc.t("Sức nặng %d · %d:%02d") % [_heat, seconds / 60, seconds % 60]]
	if now > before:
		marks[boss_id] = now
		best_times[boss_id] = seconds
		lines.append(Loc.t("+%d Dấu Khế Ước · tổng %d") % [now - before, total_marks()])
	elif now == before:
		best_times[boss_id] = mini(int(best_times.get(boss_id, seconds)), seconds)
	var share: float = 1.0 if now > before else float(config.get("repeat_share", 0.34))
	var gold: int = roundi((float(config.get("gold", 0)) + float(config.get("gold_per_heat", 0)) * _heat) * share)
	var gained_exp: int = roundi((float(config.get("exp", 0)) + float(config.get("exp_per_heat", 0)) * _heat) * share)
	stats.gold += gold
	stats.add_exp(gained_exp)
	lines.append("+%d %s · +%d EXP" % [gold, Loc.t("Vàng"), gained_exp])
	while claimed < milestones().size() and total_marks() >= int(milestones()[claimed]["marks"]):
		var gift: Dictionary = milestones()[claimed]
		claimed += 1
		stats.star_points += int(gift.get("stars", 0))
		var parts: Array[String] = ["+%d %s" % [int(gift.get("stars", 0)), Loc.t("Điểm Sao")]]
		parts.append_array(Arena.grant_bundle(game, gift.get("bundle", []), "", _rng))
		lines.append(Loc.t("Mốc %d Dấu") % int(gift["marks"]) + ": " + ", ".join(PackedStringArray(parts)))
	if boss_id == weekly_boss() and weekly_ready() and _heat >= int(config.get("weekly_heat", 5)):
		week_claimed = Week.current_week_id()
		lines.append(Loc.t("Quà tuần") + ": " + ", ".join(PackedStringArray(Arena.grant_bundle(game, config.get("weekly_bundle", []), "", _rng))))
	stats.changed.emit()
	pact_won.emit(boss_id, _heat, seconds)
	game._save_game()
	Sfx.stinger(&"victory")
	var done: ModalPopup = ModalPopup.open(game.popup_layer, Loc.t("Khế ước hoàn thành"), 860)
	popup = done
	done.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.text = "\n".join(PackedStringArray(lines))
	done.body.add_child(text)
	done.add_action("Quay về", leave, true)


func _clear_strikes() -> void:
	for strike: Dictionary in _strikes:
		if is_instance_valid(strike["ring"]):
			(strike["ring"] as Node).queue_free()
	_strikes.clear()


func leave() -> void:
	if not running:
		return
	running = false
	_clear_strikes()
	var player: PrototypePlayer = game.player
	if player.health_changed.is_connected(_on_player_health):
		player.health_changed.disconnect(_on_player_health)
	if is_instance_valid(popup) and not popup.is_queued_for_deletion():
		(popup as ModalPopup).close()
	popup = null
	boss = null
	Arena.leave(game, arena, _back)
	arena = null
	player.refresh_stats(false)
	player.health = player.max_health
	player.health_changed.emit(player.health, player.max_health)
	game._queue_save()


func on_player_defeated() -> void:
	if running:
		game._show_combat_text(Loc.t("Khế ước thất bại · quay về cổng"))
		leave.call_deferred()
