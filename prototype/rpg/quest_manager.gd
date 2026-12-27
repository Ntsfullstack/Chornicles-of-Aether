class_name QuestManager
extends RefCounted
## Chuỗi nhiệm vụ và tiến độ objective. Dữ liệu nằm trong data/quests.json.

signal quest_started(quest_id: String)
signal quest_updated(quest_id: String)
signal quest_completed(quest_id: String)
signal chapter_started(chapter: int)

const DATA_PATH := "res://data/quests.json"
const Release := preload("res://prototype/rpg/release_gate.gd")
const LOCKED := "locked"
const AVAILABLE := "available"
const ACTIVE := "active"
const COMPLETED := "completed"
const REWARDED := "rewarded"
const OPENING_QUEST := "ch0_awakening"

var _world_data: WorldData
var definitions: Dictionary = {}
var states: Dictionary = {}
var progress: Dictionary = {}
var tracked_id := ""
var current_chapter: int = 1
var _chapter_titles: Dictionary = {}
var player_level: int = 1
## Tiến độ của nhiệm vụ chưa có trong bản này: giữ nguyên để ghi lại vào bản lưu.
var _held: Dictionary = {}

func _init(world_data: WorldData = null) -> void:
    _world_data = world_data if world_data != null else WorldData.new()
    _load_definitions()
    reset()

func _load_definitions() -> void:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    if not (parsed is Dictionary):
        return
    _chapter_titles = parsed.get("chapters", {})
    for raw in parsed.get("quests", []):
        if raw is Dictionary and raw.has("id"):
            if raw.get("chapter") != null and not Release.chapter(int(raw["chapter"])):
                continue
            var quest: Dictionary = raw.duplicate(true)
            definitions[str(quest["id"])] = quest

func reset() -> void:
    _held.clear()
    states.clear()
    progress.clear()
    tracked_id = ""
    current_chapter = 1
    for id in definitions:
        states[id] = LOCKED
        progress[id] = []
    # Màn mở đầu Hố Sao Băng chỉ bật khi Chơi mới (begin_opening); mặc định — và với save cũ thiếu
    # trạng thái của nó — coi như đã xong để ch1_intro mở ngay như trước.
    if definitions.has(OPENING_QUEST):
        states[OPENING_QUEST] = REWARDED
    _refresh_availability()

## Chơi mới: đưa chuỗi về trước ch1_intro và nhận nhiệm vụ mở màn ch0_awakening.
## Chỉ chạy khi ch1_intro vừa tự mở và chưa có tiến độ (không đụng save đang chơi).
func begin_opening() -> bool:
    if not definitions.has(OPENING_QUEST) or get_status("ch1_intro") != ACTIVE or objective_progress("ch1_intro", 0) > 0:
        return false
    states["ch1_intro"] = LOCKED
    progress["ch1_intro"] = []
    states[OPENING_QUEST] = AVAILABLE
    progress[OPENING_QUEST] = []
    tracked_id = ""
    var started: bool = start(OPENING_QUEST)
    _refresh_availability()
    return started

func set_player_level(value: int) -> void:
    player_level = maxi(1, value)
    _refresh_availability()

func get_quest(id: String) -> Dictionary:
    return definitions.get(id, {})

func get_status(id: String) -> String:
    return str(states.get(id, LOCKED))

func active_quests() -> Array[String]:
    var ids: Array[String] = []
    for id in definitions:
        if get_status(id) == ACTIVE:
            ids.append(id)
    return ids

func tracked_quest() -> Dictionary:
    if get_status(tracked_id) in [ACTIVE, COMPLETED]:
        return definitions[tracked_id]
    var active := active_quests()
    return definitions.get(active[0], {}) if not active.is_empty() else {}

func start(id: String) -> bool:
    if not definitions.has(id) or get_status(id) not in [AVAILABLE, LOCKED]:
        return false
    var quest := get_quest(id)
    for prerequisite in quest.get("prerequisites", []):
        if get_status(str(prerequisite)) != REWARDED:
            return false
    if player_level < int(quest.get("min_level", 1)):
        return false
    states[id] = ACTIVE
    progress[id] = []
    if quest.get("type") == "main" or not get_status(tracked_id) in [ACTIVE, COMPLETED]:
        tracked_id = id
    if quest.get("type") == "main":
        var chapter := int(quest.get("chapter", current_chapter))
        if chapter != current_chapter:
            current_chapter = chapter
            chapter_started.emit(chapter)
    quest_started.emit(id)
    quest_updated.emit(id)
    return true

func record_event(kind: String, target: String, amount: int = 1) -> void:
    for id in definitions:
        if get_status(id) != ACTIVE:
            continue
        var quest := get_quest(id)
        var objectives: Array = quest.get("objectives", [])
        var requires_reach := kind == "talk" and int(quest.get("chapter", 1)) >= 3
        var requires_kill: bool = kind == "talk" and quest.get("type") == "awakening"
        for index in objectives.size():
            var objective: Dictionary = objectives[index]
            var required: bool = (requires_reach and objective.get("type") == "reach") or (requires_kill and objective.get("type") == "kill")
            if required and objective_progress(id, index) < _objective_need(objective):
                break
            if _matches(objective, kind, target):
                _add_progress(id, index, amount)
        _check_complete(id)

func record_reach(area_id: String) -> void:
    record_event("reach", area_id, 1)

func record_kill(archetype: String, tags: Array[String], amount: int = 1) -> void:
    record_event("kill_archetype", archetype, amount)
    for tag in tags:
        record_event("kill_tag", tag, amount)

func record_collect(item_id: String, amount: int = 1) -> void:
    record_event("collect", item_id, amount)

func record_dungeon_clear(room_id: String) -> void:
    record_event("clear_dungeon", room_id, 1)

func record_boss_defeat(boss_id: String) -> void:
    record_event("defeat_boss", boss_id, 1)

func reward(id: String) -> Dictionary:
    if get_status(id) != COMPLETED:
        return {}
    states[id] = REWARDED
    _refresh_availability()
    var next_ids: Array = get_quest(id).get("next", [])
    for next_id in next_ids:
        var next_text := str(next_id)
        if get_status(next_text) == AVAILABLE and bool(get_quest(next_text).get("type", "main") == "main"):
            start(next_text)
    quest_updated.emit(id)
    return get_quest(id).get("rewards", {})

func _matches(objective: Dictionary, kind: String, target: String) -> bool:
    var type := str(objective.get("type", ""))
    if type != kind and not (type == "kill" and kind in ["kill_tag", "kill_archetype"]):
        return false
    if type == "talk":
        return talk_target(objective) == target
    if type == "reach":
        return reach_target(objective) == target
    if type == "kill":
        var archetype := str(objective.get("archetype", ""))
        var tag := str(objective.get("tag", ""))
        return (kind == "kill_archetype" and archetype == target) or (kind == "kill_tag" and tag == target)
    if type == "collect":
        return str(objective.get("item_id", "")) == target
    if type == "solve":
        return str(objective.get("target", "")) == target
    if type == "clear_dungeon" or type == "defeat_boss":
        return str(objective.get("target", objective.get("id", ""))) == target
    return false

func reach_target(objective: Dictionary) -> String:
    return str(objective.get("target", objective.get("area_id", "")))

func talk_target(objective: Dictionary) -> String:
    var poi := _world_data.poi(str(objective.get("target", "")))
    return str(poi.get("name", objective.get("npc", "")))

func objective_position(objective: Dictionary) -> Vector3:
    var at := _world_data.poi_position(str(objective.get("poi", objective.get("target", ""))))
    if at.is_finite():
        return at
    var coords: Array = objective.get("pos", [])
    if coords.size() >= 3:
        return Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
    return Vector3.INF

func _objective_need(objective: Dictionary) -> int:
    return maxi(1, int(objective.get("count", 1)))

func _add_progress(id: String, index: int, amount: int) -> void:
    var values: Array = progress.get(id, [])
    while values.size() <= index:
        values.append(0)
    var objective: Dictionary = get_quest(id).get("objectives", [])[index]
    var next := clampi(int(values[index]) + amount, 0, _objective_need(objective))
    if next != int(values[index]):
        values[index] = next
        progress[id] = values
        quest_updated.emit(id)

func _check_complete(id: String) -> bool:
    if get_status(id) != ACTIVE:
        return get_status(id) in [COMPLETED, REWARDED]
    var values: Array = progress.get(id, [])
    var objectives: Array = get_quest(id).get("objectives", [])
    for index in objectives.size():
        if int(values[index] if index < values.size() else 0) < _objective_need(objectives[index]):
            return false
    states[id] = COMPLETED
    quest_updated.emit(id)
    quest_completed.emit(id)
    return true

func _refresh_availability() -> void:
    for id in definitions:
        if get_status(id) not in [LOCKED, AVAILABLE]:
            continue
        var quest := get_quest(id)
        var allowed := true
        for prerequisite in quest.get("prerequisites", []):
            if get_status(str(prerequisite)) != REWARDED:
                allowed = false
                break
        if allowed and player_level < int(quest.get("min_level", 1)):
            allowed = false
        states[id] = AVAILABLE if allowed else LOCKED
    if tracked_id == "" and definitions.has("ch1_intro"):
        start("ch1_intro")

func objective_progress(id: String, index: int) -> int:
    var values: Array = progress.get(id, [])
    return int(values[index]) if index < values.size() else 0

func to_dict() -> Dictionary:
    var chapter := current_chapter
    var title := str(tracked_quest().get("title", ""))
    var all_states: Dictionary = states.duplicate(true)
    all_states.merge(_held)
    return {"states": all_states, "progress": progress.duplicate(true), "tracked_id": tracked_id, "current_chapter": chapter, "tracked_title": title}

## Nhiệm vụ chính cuối chuỗi trong các nhiệm vụ đang có.
func last_main_quest() -> String:
    for id: String in definitions:
        var quest: Dictionary = definitions[id]
        if quest.get("type") == "main" and not (quest.get("next", []) as Array).any(func(n: Variant) -> bool: return definitions.has(str(n))):
            return id
    return ""

func chapter_title(chapter: int) -> String:
    return str(_chapter_titles.get(str(chapter), "Chương %d" % chapter))

func from_dict(data: Dictionary) -> void:
    reset()
    if data.has("states"):
        for id in data.states:
            if definitions.has(str(id)):
                states[str(id)] = str(data.states[id])
            elif not Release.is_full():
                _held[str(id)] = str(data.states[id])
        progress = data.get("progress", {}).duplicate(true)
        tracked_id = str(data.get("tracked_id", ""))
        current_chapter = int(data.get("current_chapter", 1))
    else:
        _from_legacy(data)
    _refresh_availability()
    # Các bản lưu cũ có thể đã dừng ở một chương chưa có nhiệm vụ kế tiếp.
    for id: String in ["ch3_swamp_opening", "ch3_swamp_boss", "chm_opening", "chs_opening", "ch5_opening", "ch6_opening", "ch7_opening", "ch10_opening", "ch11_opening"]:
        if get_status(id) == AVAILABLE:
            # Chương chèn thêm (Rừng Nấm, Đồng Tuyết) không giành theo dõi khỏi nhiệm vụ chính đang làm.
            if id in ["chm_opening", "chs_opening", "ch10_opening", "ch11_opening"] and get_status(tracked_id) == ACTIVE:
                continue
            start(id)
    if tracked_id == "":
        var active := active_quests()
        if not active.is_empty():
            tracked_id = active[0]

func _from_legacy(data: Dictionary) -> void:
    var count := int(data.get("count", data.get("quest_count", 0)))
    var accepted := bool(data.get("accepted", data.get("quest_accepted", false)))
    var rewarded := bool(data.get("rewarded", data.get("quest_rewarded", false)))
    var dungeon := bool(data.get("dungeon_cleared", false))
    if accepted or count > 0:
        states["ch1_intro"] = REWARDED
        states["ch1_graveyard"] = ACTIVE
        progress["ch1_graveyard"] = [1 if count > 0 else 0, clampi(count, 0, 3), 1 if count >= 3 else 0]
        _check_complete("ch1_graveyard")
        tracked_id = "ch1_graveyard"
    if rewarded or dungeon:
        states["ch1_intro"] = REWARDED
        states["ch1_graveyard"] = REWARDED
        states["ch1_return"] = REWARDED
        states["ch1_gate"] = ACTIVE
        tracked_id = "ch1_gate"
    if dungeon:
        states["ch1_gate"] = REWARDED
        states["ch1_room_1"] = REWARDED
        states["ch1_room_2"] = REWARDED
        states["ch1_boss"] = REWARDED
        states["ch1_after_boss"] = ACTIVE
        tracked_id = "ch1_after_boss"
