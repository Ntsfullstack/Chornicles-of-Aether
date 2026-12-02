class_name ConstellationDB
extends RefCounted

const IDS: Array[String] = ["lion", "bear", "turtle", "owl", "eagle", "fox", "dragon", "deer"]
const STAR_COUNT: int = 21
const MINOR_COUNT: int = STAR_COUNT - 1
const STAT_LABELS: Dictionary = {
    "atk": "Công", "crit": "Tỉ lệ chí mạng", "hp": "Máu tối đa", "armor": "Giáp",
    "mana": "Mana", "skill_power": "Sát thương kỹ năng", "move_speed": "Tốc độ di chuyển",
    "elemental_damage": "Sát thương nguyên tố", "healing_power": "Hồi máu",
}
const MINOR_VALUES: Dictionary = {
    "atk": 1.0, "crit": 0.3, "hp": 5.0, "armor": 1.0, "mana": 2.0,
    "skill_power": 0.5, "move_speed": 0.5, "elemental_damage": 0.5, "healing_power": 0.5,
}
const DATA: Dictionary = {
    "lion": {"name_vi": "Chòm Sư Tử", "main": "atk", "secondary": "crit", "major_name": "Nanh Sư Tử", "major_effect": "+12% công", "major_stat": "atk_percent", "major_value": 12.0},
    "bear": {"name_vi": "Chòm Gấu", "main": "hp", "secondary": "armor", "major_name": "Tim Gấu", "major_effect": "+12% máu tối đa", "major_stat": "hp_percent", "major_value": 12.0},
    "turtle": {"name_vi": "Chòm Rùa", "main": "armor", "secondary": "hp", "major_name": "Mai Rùa", "major_effect": "Giảm 8% sát thương nhận vào", "major_stat": "damage_taken_percent", "major_value": 8.0},
    "owl": {"name_vi": "Chòm Cú", "main": "mana", "secondary": "skill_power", "major_name": "Mắt Cú", "major_effect": "+25% hồi mana", "major_stat": "mana_regen_percent", "major_value": 25.0},
    "eagle": {"name_vi": "Chòm Đại Bàng", "main": "crit", "secondary": "atk", "major_name": "Vuốt Đại Bàng", "major_effect": "+30% sát thương chí mạng", "major_stat": "crit_dmg_percent", "major_value": 30.0},
    "fox": {"name_vi": "Chòm Cáo", "main": "move_speed", "secondary": "mana", "major_name": "Bước Cáo", "major_effect": "−15% thời gian hồi kỹ năng", "major_stat": "cooldown_rate", "major_value": 15.0},
    "dragon": {"name_vi": "Chòm Rồng", "main": "elemental_damage", "secondary": "atk", "major_name": "Hơi Thở Rồng", "major_effect": "+20% sát thương phản ứng nguyên tố", "major_stat": "reaction_power", "major_value": 20.0},
    "deer": {"name_vi": "Chòm Hươu", "main": "healing_power", "secondary": "hp", "major_name": "Gạc Hươu", "major_effect": "+20% hồi máu", "major_stat": "healing_percent", "major_value": 20.0},
}

## Hình vẽ tay của từng chòm (toạ độ 0..1 trên khung trời ~2:1); sao rải đều theo độ dài nét,
## sao lớn nằm ở điểm cuối.
const SHAPES: Dictionary = {
    # sư tử nằm: đuôi → lưng → bờm → đầu
    "lion": [Vector2(0.10, 0.58), Vector2(0.20, 0.70), Vector2(0.34, 0.66), Vector2(0.50, 0.62), Vector2(0.62, 0.66),
        Vector2(0.70, 0.80), Vector2(0.66, 0.48), Vector2(0.72, 0.30), Vector2(0.84, 0.24), Vector2(0.90, 0.38), Vector2(0.80, 0.46)],
    # gấu: thân tròn, đầu vươn lên phải
    "bear": [Vector2(0.14, 0.78), Vector2(0.20, 0.52), Vector2(0.34, 0.40), Vector2(0.52, 0.38), Vector2(0.66, 0.46),
        Vector2(0.70, 0.66), Vector2(0.56, 0.80), Vector2(0.40, 0.78), Vector2(0.62, 0.30), Vector2(0.76, 0.18), Vector2(0.86, 0.24)],
    # rùa: mai bầu dục khép kín → đầu
    "turtle": [Vector2(0.30, 0.50), Vector2(0.36, 0.28), Vector2(0.50, 0.20), Vector2(0.64, 0.28), Vector2(0.70, 0.50),
        Vector2(0.64, 0.72), Vector2(0.50, 0.80), Vector2(0.36, 0.72), Vector2(0.31, 0.54), Vector2(0.50, 0.50), Vector2(0.70, 0.50), Vector2(0.84, 0.44)],
    # cú: hai mắt tròn nối nhau
    "owl": [Vector2(0.50, 0.86), Vector2(0.36, 0.70), Vector2(0.24, 0.48), Vector2(0.32, 0.26), Vector2(0.44, 0.30),
        Vector2(0.50, 0.48), Vector2(0.56, 0.30), Vector2(0.68, 0.26), Vector2(0.76, 0.48), Vector2(0.64, 0.70), Vector2(0.50, 0.62), Vector2(0.50, 0.14)],
    # đại bàng: sải cánh chữ W, mỏ ở giữa trên
    "eagle": [Vector2(0.06, 0.30), Vector2(0.20, 0.52), Vector2(0.34, 0.40), Vector2(0.44, 0.62), Vector2(0.50, 0.84),
        Vector2(0.56, 0.62), Vector2(0.66, 0.40), Vector2(0.80, 0.52), Vector2(0.94, 0.30), Vector2(0.62, 0.30), Vector2(0.50, 0.14)],
    # cáo: đuôi xù cong → thân → tai nhọn
    "fox": [Vector2(0.08, 0.40), Vector2(0.14, 0.66), Vector2(0.28, 0.76), Vector2(0.42, 0.66), Vector2(0.56, 0.70),
        Vector2(0.68, 0.58), Vector2(0.74, 0.38), Vector2(0.78, 0.18), Vector2(0.84, 0.34), Vector2(0.92, 0.20), Vector2(0.90, 0.46)],
    # rồng: thân rắn uốn chữ S → đầu
    "dragon": [Vector2(0.06, 0.80), Vector2(0.18, 0.62), Vector2(0.30, 0.74), Vector2(0.42, 0.56), Vector2(0.36, 0.36),
        Vector2(0.50, 0.24), Vector2(0.62, 0.40), Vector2(0.74, 0.56), Vector2(0.84, 0.40), Vector2(0.80, 0.20), Vector2(0.92, 0.14)],
    # hươu: thân → cổ → gạc toả
    "deer": [Vector2(0.20, 0.82), Vector2(0.26, 0.60), Vector2(0.42, 0.62), Vector2(0.56, 0.60), Vector2(0.62, 0.42),
        Vector2(0.56, 0.24), Vector2(0.48, 0.12), Vector2(0.60, 0.20), Vector2(0.70, 0.10), Vector2(0.72, 0.30), Vector2(0.86, 0.22)],
}


static func _resample(anchors: Array, count: int) -> Array[Vector2]:
    var lengths: Array[float] = [0.0]
    for i in range(1, anchors.size()):
        var a: Vector2 = anchors[i - 1]
        var b: Vector2 = anchors[i]
        lengths.append(lengths[i - 1] + a.distance_to(b))
    var total: float = lengths[lengths.size() - 1]
    var out: Array[Vector2] = []
    var seg: int = 1
    for k in count:
        var d: float = total * float(k) / float(count - 1)
        while seg < anchors.size() - 1 and lengths[seg] < d:
            seg += 1
        var span: float = maxf(0.0001, lengths[seg] - lengths[seg - 1])
        var a2: Vector2 = anchors[seg - 1]
        var b2: Vector2 = anchors[seg]
        out.append(a2.lerp(b2, clampf((d - lengths[seg - 1]) / span, 0.0, 1.0)))
    return out


static func definition(id: String) -> Dictionary:
    return DATA.get(id, {})

static func stars(id: String) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var def: Dictionary = definition(id)
    if def.is_empty():
        return result
    var points: Array[Vector2] = _resample(SHAPES.get(id, SHAPES["lion"]), STAR_COUNT)
    var rng := RandomNumberGenerator.new()
    rng.seed = hash(id)
    for index: int in STAR_COUNT:
        var major: bool = index == MINOR_COUNT
        var jitter := Vector2.ZERO if major or index == 0 else Vector2(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.02, 0.02))
        var x: float = points[index].x + jitter.x
        var y: float = points[index].y + jitter.y
        var stat: String = def.major_stat if major else def.main if index % 2 == 0 else def.secondary
        result.append({
            "name_vi": def.major_name if major else "Sao %d" % (index + 1),
            "stat": stat,
            "value": def.major_value if major else MINOR_VALUES[stat],
            "effect": def.major_effect if major else minor_effect(stat, MINOR_VALUES[stat]),
            "position": Vector2(x, y),
            "major": major,
        })
    return result


static func minor_effect(stat: String, value: float) -> String:
    var unit: String = "%" if stat in ["crit", "skill_power", "move_speed", "elemental_damage", "healing_power"] else ""
    var amount: String = "%d" % int(value) if is_equal_approx(value, roundf(value)) else "%.1f" % value
    return "+%s%s %s" % [amount, unit, STAT_LABELS[stat]]


static func totals(id: String, count: int) -> Dictionary:
    var def: Dictionary = definition(id)
    var minor: int = mini(count, MINOR_COUNT)
    var result: Dictionary = {}
    if minor > 0:
        result[def.main] = ceilf(minor * 0.5) * float(MINOR_VALUES[def.main])
    if minor > 1:
        result[def.secondary] = floorf(minor * 0.5) * float(MINOR_VALUES[def.secondary])
    if count == STAR_COUNT:
        result[def.major_stat] = def.major_value
    return result


static func next_cost(count: int) -> int:
    return 5 if count == MINOR_COUNT else 1
