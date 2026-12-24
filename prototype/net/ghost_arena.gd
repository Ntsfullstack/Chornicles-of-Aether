extends Node
## Đấu Bóng Ma (Đợt C2): 1v1 với "bóng ma" dựng từ snapshot người chơi khác (server) hoặc chính mình ×0.9–1.1
## (offline). Tái dùng endgame_arena.gd: dựng 1 phòng boss hầm Blender, vào/ra như Rạn Nứt/Tháp, kẻ địch là boss
## mang tên bóng ma, máu/công theo tỉ lệ chỉ số snapshot so với người chơi. Thắng: +Điểm Đấu Trường.
## Node chế độ endgame: instance_dungeon gọi owns/update/on_enemy_defeated/on_player_defeated.

const Arena := preload("res://prototype/world/endgame_arena.gd")
const WIN_POINTS := 5
## Mỗi ngày (UTC) chỉ 5 trận thắng đầu có điểm, tính chung cả tài khoản (5 khay). Hết lượt vẫn đấu được.
const DAILY_REWARDED_WINS := 5
const ACCOUNT_KEY := "arena_daily"
const Week := preload("res://prototype/net/week.gd")
const HP_RATIO := 9.0
const ATTACK_RATIO := 2.0
## Lớp của bóng ma → phòng hầm (boss hầm đó làm thân bóng ma).
const CLASS_THEMES := {"rogue": "coast_grotto", "knight": "peak_vault", "mage": "temple_catacomb",
	"ranger": "isles_fortress", "barbarian": "highland_lair"}

signal fight_finished(won: bool)

var game: Node
var origin: Vector3 = Vector3(2400, 0, 600)
var arena: Node3D
var running: bool = false
var ghost: Dictionary = {}
var boss: PrototypeEnemy
var last_result: String = ""
var _back: Dictionary = {}


func setup(host: Node) -> void:
	game = host


func owns(node: Node) -> bool:
	return is_instance_valid(arena) and arena.is_ancestor_of(node)


func update(_delta: float) -> void:
	pass


static func rewarded_left(today: String = "") -> int:
	var raw: Variant = SaveSystem.account_get(ACCOUNT_KEY, {})
	var d: Dictionary = raw if raw is Dictionary else {}
	# Chỉnh lùi đồng hồ không mở lại lượt: ngày đã lưu mới hơn thì vẫn dùng ngày đó.
	if (today if not today.is_empty() else Week.day_key()) > str(d.get("day", "")):
		return DAILY_REWARDED_WINS
	return maxi(0, DAILY_REWARDED_WINS - int(d.get("wins", 0)))


## Dùng một lượt có thưởng. false = hôm nay đã hết.
static func take_rewarded_win(today: String = "") -> bool:
	var day: String = today if not today.is_empty() else Week.day_key()
	var left: int = rewarded_left(day)
	if left <= 0:
		return false
	var raw: Variant = SaveSystem.account_get(ACCOUNT_KEY, {})
	var stored: String = str((raw as Dictionary).get("day", "")) if raw is Dictionary else ""
	SaveSystem.account_set(ACCOUNT_KEY, {"day": day if day > stored else stored, "wins": DAILY_REWARDED_WINS - left + 1})
	return true


## Máu/công của bóng ma: chuẩn boss Rạn Nứt ở cấp bóng ma × tỉ lệ chỉ số snapshot / chỉ số người chơi.
func fight_stats(g: Dictionary) -> Dictionary:
	var snap: Dictionary = g.get("snapshot", {}) if g.get("snapshot") is Dictionary else {}
	var stats: Dictionary = snap.get("stats", {}) if snap.get("stats") is Dictionary else {}
	var mine: Dictionary = game.char_stats.derived()
	var level: int = clampi(int(g.get("level", stats.get("level", game.char_stats.level))), 1, 200)
	var ref: Dictionary = Arena.reference_stats(level)
	var hp_ratio: float = clampf(float(stats.get("hp", mine.hp)) / maxf(1.0, float(mine.hp)), 0.5, 2.0)
	var atk_ratio: float = clampf(float(stats.get("atk", mine.atk)) / maxf(1.0, float(mine.atk)), 0.5, 2.0)
	return {"level": level, "hp": float(ref["hp"]) * HP_RATIO * hp_ratio, "attack": float(ref["attack"]) * ATTACK_RATIO * atk_ratio}


func start(g: Dictionary) -> bool:
	if running or game.in_instance() or g.is_empty():
		return false
	ghost = g.duplicate(true)
	running = true
	last_result = ""
	var class_id: String = str(g.get("class_id", "rogue"))
	var theme: String = str(CLASS_THEMES.get(class_id, "peak_vault"))
	arena = Arena.build_room(game, theme, "boss", origin, Loc.t("ĐẤU BÓNG MA"))
	Arena.add_exit(game, arena, "Rời Đấu Trường", leave.bind(false))
	_back = Arena.enter(game, arena, self)
	var fs: Dictionary = fight_stats(g)
	var info: Dictionary = Arena.boss_info(theme)
	var ghost_name: String = str(g.get("name", "Bóng Ma Aether"))
	var display: String = Loc.t(ghost_name) if bool(g.get("local", false)) else "%s · %s" % [ghost_name, Loc.t("Bóng Ma")]
	boss = Arena.spawn_boss(game, str(info.get("archetype", "stone_sentinel")), Arena.boss_point(arena), int(fs["level"]),
		display, float(fs["hp"]), float(fs["attack"]), 1.25, "GhostArenaBoss")
	if boss != null:
		boss.set_meta("ghost_enemy", true)
	game._show_combat_text(Loc.t("Đấu Bóng Ma · %s") % str(g.get("name", "")))
	return true


func on_enemy_defeated(enemy: PrototypeEnemy) -> void:
	game.enemies.erase(enemy)
	if enemy == boss and running:
		boss = null
		_finish.call_deferred(true)


func on_player_defeated() -> void:
	if running:
		_finish.call_deferred(false)


## Rời giữa chừng = thua (không mất gì).
func leave(won: bool = false) -> void:
	_finish(won)


func _finish(won: bool) -> void:
	if not running:
		return
	running = false
	last_result = "win" if won else "lose"
	boss = null
	var rewarded: bool = won and take_rewarded_win()
	if rewarded:
		var item: ItemData = ItemDB.get_item("arena_point")
		if item != null:
			game.char_stats.add_item(item, WIN_POINTS)
	Arena.leave(game, arena, _back)
	arena = null
	if won:
		Sfx.stinger(&"victory")
		game._show_progress_banner(Loc.t("Thắng Bóng Ma · +%d Điểm Đấu Trường") % WIN_POINTS if rewarded
			else Loc.t("Thắng Bóng Ma · hôm nay đã nhận đủ điểm"))
	else:
		game._show_combat_text(Loc.t("Bóng Ma đã thắng · quay về làng"))
	fight_finished.emit(won)
	game._queue_save()
