class_name Achievements
extends RefCounted
## Thành Tựu (data/progression/achievements.json). Main tính bảng chỉ số (metrics) định kỳ;
## thành tựu đạt mục tiêu được ghi vào CharacterStats.achievements_done và trao thưởng ngay.

const DATA_PATH := "res://data/progression/achievements.json"

const Release := preload("res://prototype/rpg/release_gate.gd")
static var _defs: Array = []
static var _defs_release: String = ""
## Bảng chỉ số mới nhất (cho tab Thành Tựu đọc).
static var last_metrics: Dictionary = {}


static func defs() -> Array:
    if _defs.is_empty() or _defs_release != Release.version():
        _defs_release = Release.version()
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
        if parsed is Dictionary:
            _defs = (parsed as Dictionary).get("achievements", []).filter(func(a: Dictionary) -> bool: return Release.since(a))
    return _defs


static func progress(definition: Dictionary, metrics: Dictionary) -> int:
    return int(metrics.get(str(definition["metric"]), 0))


## Trả về danh sách thành tựu vừa đạt (đã ghi vào stats, chưa trao thưởng).
static func evaluate(stats: CharacterStats, metrics: Dictionary) -> Array[Dictionary]:
    last_metrics = metrics
    var fresh: Array[Dictionary] = []
    for value: Variant in defs():
        var definition: Dictionary = value
        var id: String = str(definition["id"])
        if id in stats.achievements_done:
            continue
        if progress(definition, metrics) >= int(definition["target"]):
            stats.achievements_done.append(id)
            fresh.append(definition)
    return fresh


static func titles(stats: CharacterStats) -> Array[String]:
    var list: Array[String] = []
    for value: Variant in defs():
        var definition: Dictionary = value
        if str(definition["id"]) in stats.achievements_done and not str(definition.get("title", "")).is_empty():
            list.append(str(definition["title"]))
    return list
