class_name EnemyDB
## Dữ liệu archetype và rank. Archetype được tách khỏi code để dễ nhân bản quái.

const DATA_PATH := "res://data/enemies/archetypes.json"
const RANKS := {
	"normal": {"hp": 1.0, "attack": 1.0, "exp": 1.0, "color": Color("#B8C0C8")},
	"veteran": {"hp": 1.8, "attack": 1.35, "exp": 1.8, "color": Color("#A9C3D8")},
	"elite": {"hp": 3.2, "attack": 1.8, "exp": 3.5, "color": Color("#F3D58A")},
	"champion": {"hp": 5.0, "attack": 2.4, "exp": 6.0, "color": Color("#B07CFF")},
	"boss": {"hp": 12.0, "attack": 3.2, "exp": 12.0, "color": Color("#FF8A5B")}
}
static var _defs: Dictionary = {}
static var DEFS: Dictionary:
	get:
		_ensure_data()
		return _defs

static func _ensure_data() -> void:
	if not _defs.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		_defs = parsed.get("archetypes", {})

static func ids() -> Array[String]:
	_ensure_data()
	var result: Array[String] = []
	result.assign(_defs.keys())
	return result

static func get_def(id: String) -> Dictionary:
	_ensure_data()
	return _defs.get(id, _defs.get("bone_grunt", {}))

static func level_for(id: String, fallback: int = 1) -> int:
	return maxi(1, int(get_def(id).get("level", fallback)))

static func scaled_stats(id: String, level: int, rank: String = "normal") -> Dictionary:
	var definition := get_def(id)
	var base_level: int = level_for(id, 1)
	var delta: float = maxf(0.0, float(level - base_level))
	var rank_data := get_rank(rank)
	var hp_growth: float = float(definition.get("hp_per_level", 0.045))
	var attack_growth: float = float(definition.get("attack_per_level", 0.018))
	var hp_by_level: Dictionary = definition.get("hp_scale_by_level", {})
	var hp_scale: float = float(hp_by_level.get(str(level), 1.0))
	return {
		"hp": float(definition.get("base_hp", 1.0)) * (1.0 + delta * hp_growth) * float(rank_data.get("hp", 1.0)) * hp_scale,
		"attack": float(definition.get("base_attack", 1.0)) * (1.0 + delta * attack_growth) * float(rank_data.get("attack", 1.0)),
		"exp": float(definition.get("base_exp", 1.0)) * float(rank_data.get("exp", 1.0))
	}

static func element_for(id: String) -> String:
	return str(get_def(id).get("element", "none"))

static func get_rank(rank: String) -> Dictionary:
	return RANKS.get(rank, RANKS["normal"])

static func exp_penalty(player_level: int, enemy_level: int) -> float:
	var delta := player_level - enemy_level
	if delta <= 0:
		return 1.0
	if delta == 1:
		return 0.9
	if delta == 2:
		return 0.75
	if delta == 3:
		return 0.55
	if delta == 4:
		return 0.35
	if delta == 5:
		return 0.2
	return 0.1

static func exp_for(player_level: int, enemy_level: int, base_exp: int, rank: String) -> int:
	var value := float(base_exp) * float(get_rank(rank).get("exp", 1.0))
	return maxi(1, roundi(value * exp_penalty(player_level, enemy_level)))
