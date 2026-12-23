extends RefCounted
## Đột Biến Tuần áp cho ván Rạn Nứt Tuần (Đợt C2). Chỉ sống trong ván: begin() khi vào, end() khi rời.
## Không sửa chỉ số kỹ năng/công thức gốc — mọi hiệu ứng là lớp phủ bám tín hiệu có sẵn:
## - *_damage_mult / player_damage_mult: sau mỗi đòn trúng (element_hit_number) cộng thêm phần chênh bằng
##   receive_element_damage (không phát lại tín hiệu → không đệ quy). Băng = hệ Nước, Lôi = hệ Ánh Sáng + Thép.
## - enemy_hp_mult / enemy_speed_mult: nhân máu tối đa / tốc chạy + tốc đánh lúc quái vào phòng.
## - enemy_explode_on_death: quái gục nổ (bán kính 3,2 m): người chơi mất 8% máu tối đa, quái quanh đó ăn đòn phụ.
## - no_regular_heal: mọi lần hồi máu thường (bình, chúc phúc, hồi theo giây…) bị trả lại; hút máu do luật tự cấp.
## - lifesteal_mult: hút máu = (hút máu dòng phụ + 1% nền) × hệ số, tính trên sát thương gây ra.
## - blessing_offers: số lựa chọn Chúc Phúc sau mỗi phòng.
## Khoá lạ trong effects bị bỏ qua.

const LiveOps := preload("res://prototype/net/liveops.gd")
const Arena := preload("res://prototype/world/endgame_arena.gd")
const MULT_KEYS: Array[String] = ["fire_damage_mult", "ice_damage_mult", "lightning_damage_mult", "lifesteal_mult",
	"enemy_speed_mult", "enemy_hp_mult", "player_damage_mult"]
const BOOL_KEYS: Array[String] = ["enemy_explode_on_death", "no_regular_heal"]
const ELEMENTS_OF := {"fire_damage_mult": ["fire"], "ice_damage_mult": ["water"], "lightning_damage_mult": ["light", "metal"]}
const EXPLODE_RADIUS := 3.2
const EXPLODE_PLAYER_FRACTION := 0.08
const EXPLODE_POWER := 0.6
const BASE_LIFESTEAL := 1.0

var rift: Node
var active: bool = false
## Luật tuần lúc vào ván {week_id, seed, rules, source}.
var info: Dictionary = {}
var effects: Dictionary = {}
var started_ms: int = 0
var last_duration_s: int = 0
var explosions: int = 0
var _player: Node
var _last_hp: float = -1.0
var _granting: bool = false
var _tracked: Array = []


## Gộp hiệu ứng của các luật: hệ số nhân với nhau, cờ bool OR, blessing_offers lấy lớn nhất.
static func merged_effects(rules: Array) -> Dictionary:
	var out: Dictionary = {}
	for rule: Variant in rules:
		if not (rule is Dictionary):
			continue
		var fx: Variant = (rule as Dictionary).get("effects", {})
		if not (fx is Dictionary):
			continue
		for key: String in fx:
			var value: Variant = fx[key]
			if key in MULT_KEYS:
				out[key] = float(out.get(key, 1.0)) * float(value)
			elif key in BOOL_KEYS:
				out[key] = bool(out.get(key, false)) or bool(value)
			elif key == "blessing_offers":
				out[key] = maxi(int(out.get(key, 0)), int(value))
	return out


func begin(host: Node, weekly: bool, unix: int = -1) -> void:
	end()
	rift = host
	if not weekly:
		return
	info = LiveOps.current_mutators(unix)
	effects = merged_effects(info.get("rules", []))
	active = true
	started_ms = Time.get_ticks_msec()
	explosions = 0
	_player = rift.game.player
	_last_hp = float(_player.health)
	if bool(effects.get("no_regular_heal", false)) and not _player.health_changed.is_connected(_on_player_health):
		_player.health_changed.connect(_on_player_health)


func end() -> void:
	if active:
		last_duration_s = elapsed_s()
	if is_instance_valid(_player) and _player.health_changed.is_connected(_on_player_health):
		_player.health_changed.disconnect(_on_player_health)
	for value: Variant in _tracked:
		if is_instance_valid(value) and (value as Node).has_meta("liveops_hit_cb"):
			var cb: Callable = (value as Node).get_meta("liveops_hit_cb")
			if (value as PrototypeEnemy).element_hit_number.is_connected(cb):
				(value as PrototypeEnemy).element_hit_number.disconnect(cb)
	_tracked.clear()
	active = false
	effects = {}
	_player = null


func elapsed_s() -> int:
	return roundi(float(Time.get_ticks_msec() - started_ms) / 1000.0) if active else last_duration_s


func offer_count(base: int) -> int:
	if active and effects.has("blessing_offers"):
		return maxi(base, int(effects["blessing_offers"]))
	return base


func damage_mult(element: String) -> float:
	var mult: float = float(effects.get("player_damage_mult", 1.0))
	for key: String in ELEMENTS_OF:
		if element in (ELEMENTS_OF[key] as Array) and effects.has(key):
			mult *= float(effects[key])
	return mult


func track(enemy: PrototypeEnemy) -> void:
	if not active or enemy == null or not is_instance_valid(enemy):
		return
	var hp_mult: float = float(effects.get("enemy_hp_mult", 1.0))
	if not is_equal_approx(hp_mult, 1.0):
		Arena.set_stats(rift.game, enemy, enemy.maximum_health * hp_mult, enemy.attack_damage)
	var speed: float = float(effects.get("enemy_speed_mult", 1.0))
	if not is_equal_approx(speed, 1.0):
		enemy.move_speed *= speed
		enemy.attack_speed *= speed
	var cb: Callable = _on_hit.bind(enemy)
	enemy.set_meta("liveops_hit_cb", cb)
	enemy.element_hit_number.connect(cb)
	_tracked.append(enemy)


func _on_hit(amount: int, _at: Vector3, _crit: bool, hit: Dictionary, enemy: PrototypeEnemy) -> void:
	if not active or amount <= 0 or not is_instance_valid(enemy):
		return
	var mult: float = damage_mult(str(hit.get("element", "")))
	var dealt: float = float(amount)
	if mult > 1.0001 and not enemy.dead:
		var extra: float = float(amount) * (mult - 1.0)
		dealt += extra
		enemy.receive_element_damage(extra)
	if effects.has("lifesteal_mult") and is_instance_valid(_player) and float(_player.health) > 0.0:
		var affix: float = float(rift.game.char_stats.affix_bonus("lifesteal"))
		var blocked: bool = bool(effects.get("no_regular_heal", false))
		var pct: float = (affix + BASE_LIFESTEAL) * float(effects["lifesteal_mult"]) if blocked \
			else affix * (float(effects["lifesteal_mult"]) - 1.0)
		if pct > 0.0:
			grant_heal(dealt * pct * 0.01)


## Hồi máu do luật cấp (đi vòng qua chặn hồi máu thường).
func grant_heal(amount: float) -> void:
	if not is_instance_valid(_player) or amount <= 0.0:
		return
	_granting = true
	_player.health = minf(_player.max_health, _player.health + amount)
	_last_hp = _player.health
	_player.health_changed.emit(_player.health, _player.max_health)
	_granting = false


func _on_player_health(health: float, _max_health: float) -> void:
	if _granting or not active or not is_instance_valid(_player):
		_last_hp = health
		return
	# Hồi từ 0 (hồi sinh) luôn cho qua để không kẹt nhân vật ở 0 máu.
	if health > _last_hp + 0.01 and _last_hp > 0.0:
		_granting = true
		_player.health = minf(_last_hp, _player.max_health)
		_player.health_changed.emit(_player.health, _player.max_health)
		_granting = false
		return
	_last_hp = health


func on_kill(enemy: PrototypeEnemy) -> void:
	if not active or not bool(effects.get("enemy_explode_on_death", false)) or not is_instance_valid(enemy):
		return
	_explode.call_deferred(enemy.global_position)


func _explode(at: Vector3) -> void:
	if not active or rift == null or not bool(rift.get("running")):
		return
	explosions += 1
	var game: Node = rift.game
	if DisplayServer.get_name() != "headless":
		SkillVFX.shockwave(game, at, Color("#FF8A3C"), EXPLODE_RADIUS, 0.45)
	var player: PrototypePlayer = game.player
	var flat := Vector2(player.global_position.x - at.x, player.global_position.z - at.z)
	if flat.length() <= EXPLODE_RADIUS and player.health > 0.0:
		player.take_damage(player.max_health * EXPLODE_PLAYER_FRACTION, at, "fire", null)
	for other: PrototypeEnemy in rift._enemies_near(at, EXPLODE_RADIUS):
		rift._hit(other, EXPLODE_POWER)


## Dòng mô tả luật cho popup cổng.
func describe() -> String:
	return LiveOps.mutators_line(LiveOps.current_mutators())
