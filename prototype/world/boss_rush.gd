extends Node
## Liên Trảm Thủ Lĩnh (bản 2.1): đánh liền mọi thủ lĩnh hầm trong đấu trường một phòng, tính tổng thời gian giao chiến.
## Thắng một bậc thì mở bậc kế (thủ lĩnh trâu và đau hơn). Thưởng: lần đầu qua mỗi bậc + một gói mỗi tuần.
## Gục giữa chừng: về cổng, giữ EXP/vàng đã nhận, bậc không tính. Lưu ở khóa save "endgame" → "boss_rush".

const Arena := preload("res://prototype/world/endgame_arena.gd")
const Week := preload("res://prototype/net/week.gd")
const DATA_PATH := "res://data/world/boss_rush.json"

signal tier_cleared(tier: int, seconds: int)

var game: Node
var config: Dictionary = {}
var origin := Vector3(2000, 0, 760)
## Bậc cao nhất đã thắng (0 = chưa), thời gian tốt nhất theo bậc {"3": giây}, tuần đã nhận gói tuần.
var highest_tier: int = 0
var best_times: Dictionary = {}
var week_claimed: String = ""
var running: bool = false
var tier: int = 1
var stage: int = 0
var fight_time: float = 0.0
var boss: PrototypeEnemy
var arena: Node3D
var popup: Control
var _slot: int = 0
var _back: Dictionary = {}
## Tăng mỗi lần vào/rời: hẹn giờ "thủ lĩnh kế tiếp" của lượt cũ tự bỏ qua.
var _run_id: int = 0
var _rng := RandomNumberGenerator.new()


func setup(host: Node) -> void:
	game = host
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		config = parsed
	var at: Array = config.get("origin", [2000, 0, 760])
	origin = Vector3(float(at[0]), float(at[1]), float(at[2]))
	_rng.randomize()


func max_tier() -> int:
	return int(config.get("max_tier", 20))


func unlock_level() -> int:
	return int(config.get("unlock_level", 90))


## Thứ tự hầm: từ dễ tới khó.
func order() -> Array:
	return config.get("order", [])


func weekly_ready() -> bool:
	return week_claimed != Week.current_week_id()


func to_save() -> Dictionary:
	return {"tier": highest_tier, "best": best_times.duplicate(), "week": week_claimed}


func restore(data: Variant) -> void:
	var d: Dictionary = data if data is Dictionary else {}
	highest_tier = clampi(int(d.get("tier", 0)), 0, max_tier())
	best_times = {}
	var saved: Variant = d.get("best", {})
	if saved is Dictionary:
		for key: Variant in saved:
			if int(str(key)) in range(1, max_tier() + 1) and int(saved[key]) > 0:
				best_times[str(key)] = int(saved[key])
	week_claimed = str(d.get("week", ""))


static func clock(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


# --- Cổng ------------------------------------------------------------------------------

func open_gate() -> void:
	if running or game.in_instance():
		return
	if game.char_stats.level < unlock_level():
		game._show_combat_text(Loc.t("Liên Trảm Thủ Lĩnh · Cần đạt cấp %d") % unlock_level())
		return
	var next: int = mini(highest_tier + 1, max_tier())
	var lines: Array[String] = [Loc.t("%d thủ lĩnh nối tiếp nhau, nghỉ vài giây giữa hai trận. Gục là phải làm lại từ đầu.") % order().size(),
		Loc.t("Bậc cao nhất đã thắng: %d/%d") % [highest_tier, max_tier()]]
	if best_times.has(str(highest_tier)):
		lines.append(Loc.t("Thời gian tốt nhất bậc %d: %s") % [highest_tier, clock(int(best_times[str(highest_tier)]))])
	lines.append(Loc.t("Quà tuần: chưa nhận") if weekly_ready() else Loc.t("Quà tuần: đã nhận"))
	var confirm := ModalPopup.confirm(game.popup_layer, "Liên Trảm Thủ Lĩnh", "\n".join(PackedStringArray(lines)),
		start.bind(next), Loc.t("Đấu bậc %d") % next)
	confirm.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())


# --- Lượt đấu --------------------------------------------------------------------------

func start(at_tier: int = -1) -> bool:
	if running or game.in_instance() or order().is_empty():
		return false
	tier = clampi(at_tier if at_tier > 0 else highest_tier + 1, 1, mini(highest_tier + 1, max_tier()))
	running = true
	stage = 0
	fight_time = 0.0
	_run_id += 1
	_build_arena()
	_back = Arena.enter(game, arena, self)
	_spawn()
	return true


func _build_arena() -> void:
	Arena.free_arena(game, arena)
	_slot = 1 - _slot
	arena = Arena.build_room(game, str(order()[stage]), "boss", origin + Vector3(40.0 * _slot, 0.0, 0.0), Loc.t("LIÊN TRẢM THỦ LĨNH"))
	Arena.add_exit(game, arena, "Bỏ cuộc", leave)


func _spawn() -> void:
	var theme: String = str(order()[stage])
	var info: Dictionary = Arena.boss_info(theme)
	var level: int = maxi(unlock_level(), game.char_stats.level)
	var ref: Dictionary = Arena.reference_stats(level)
	var step: float = float(tier - 1)
	var hp: float = float(ref["hp"]) * 18.0 * float(config.get("boss_hp", 0.45)) * (1.0 + float(config.get("hp_per_tier", 0.12)) * step)
	var attack: float = float(ref["attack"]) * 2.4 * float(config.get("boss_attack", 0.85)) * (1.0 + float(config.get("attack_per_tier", 0.05)) * step)
	var display: String = Loc.t(str(info.get("name", "Thủ Lĩnh")))
	boss = Arena.spawn_boss(game, str(info.get("archetype", "stone_sentinel")), Arena.boss_point(arena), level + 1, display, hp, attack, 1.5, "RushBoss")
	boss.phase_changed.connect(func(phase: int) -> void:
		if is_instance_valid(boss) and is_instance_valid(game.boss_name_label):
			game.boss_name_label.text = "%s  ·  %s" % [boss.enemy_name.to_upper(), Loc.t("PHA %d") % phase])
	game._show_combat_text("%d/%d · %s" % [stage + 1, order().size(), display.to_upper()])
	Sfx.stinger(&"boss_intro")


func update(delta: float) -> void:
	if running and is_instance_valid(boss) and not boss.dead:
		fight_time += delta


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
	if is_instance_valid(game.boss_frame):
		game.boss_frame.queue_free()
	for other: Variant in game.enemies.duplicate():
		if is_instance_valid(other) and (other as Node).has_meta("summoned_minion"):
			game._remove_enemy(other)
	if stage + 1 >= order().size():
		_on_cleared()
		return
	var player: PrototypePlayer = game.player
	player.health = minf(player.max_health, player.health + player.max_health * float(config.get("rest_heal", 0.35)))
	var id: int = _run_id
	get_tree().create_timer(float(config.get("rest_seconds", 3.0)), false).timeout.connect(func() -> void:
		if running and id == _run_id:
			_next_boss())


func _next_boss() -> void:
	if player_down():
		return
	stage += 1
	Arena.clear_enemies(game)
	_build_arena()
	Arena.place_player(game, arena)
	_spawn()


func player_down() -> bool:
	return game.player == null or game.player.health <= 0.0


func _on_cleared() -> void:
	var stats: CharacterStats = game.char_stats
	var seconds: int = maxi(1, roundi(fight_time))
	var first: bool = tier > highest_tier
	highest_tier = maxi(highest_tier, tier)
	var best: int = int(best_times.get(str(tier), 0))
	var record: bool = best <= 0 or seconds < best
	if record:
		best_times[str(tier)] = seconds
	var gold: int = int(config.get("gold", 6000)) + int(config.get("gold_per_tier", 600)) * tier
	if not first:
		gold /= 3
	stats.gold += gold
	var lines: Array[String] = [Loc.t("Tổng thời gian giao chiến: %s") % clock(seconds)]
	if record and best > 0:
		lines.append(Loc.t("Kỷ lục mới! Lần trước: %s") % clock(best))
	lines.append("+%d %s" % [gold, Loc.t("Vàng")])
	var gained_exp: int = int(config.get("exp", 0)) + int(config.get("exp_per_tier", 0)) * tier
	stats.add_exp(gained_exp)
	lines.append("+%d EXP" % gained_exp)
	if first:
		var stars: int = int(config.get("first_star_points", 2))
		stats.star_points += stars
		lines.append("+%d %s" % [stars, Loc.t("Điểm Sao")])
		lines.append_array(Arena.grant_bundle(game, config.get("first_bundle", []), "", _rng))
	if weekly_ready():
		week_claimed = Week.current_week_id()
		lines.append(Loc.t("Quà tuần") + ": " + ", ".join(PackedStringArray(Arena.grant_bundle(game, config.get("weekly_bundle", []), "", _rng))))
	stats.changed.emit()
	tier_cleared.emit(tier, seconds)
	game._save_game()
	Sfx.stinger(&"victory")
	popup = ModalPopup.open(game.popup_layer, Loc.t("Thắng bậc %d") % tier, 820)
	(popup as ModalPopup).panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	var text := Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.text = "\n".join(PackedStringArray(lines))
	(popup as ModalPopup).body.add_child(text)
	(popup as ModalPopup).add_action("Về làng", leave, true)


func leave() -> void:
	if not running:
		return
	running = false
	_run_id += 1
	if is_instance_valid(popup) and not popup.is_queued_for_deletion():
		(popup as ModalPopup).close()
	popup = null
	boss = null
	Arena.leave(game, arena, _back)
	arena = null
	game._queue_save()


func on_player_defeated() -> void:
	if running:
		game._show_combat_text(Loc.t("Gục ở thủ lĩnh %d/%d · quay về cổng") % [stage + 1, order().size()])
		leave.call_deferred()
