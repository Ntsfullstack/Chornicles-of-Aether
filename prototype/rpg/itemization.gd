extends RefCounted
## Đợt B (agent items) — logic thuần dùng chung, không class_name (tham chiếu bằng preload):
##   B3: Gợi ý Build (data/skills/build_presets.json) + Mốc Mở Khóa (Cấp 5/10/20/30/50/70).
##   B6: nội tại đổi cơ chế của vũ khí UR ("unique_passive" trong data/weapons/recipes.json),
##       Khóa 1 Dòng Affix khi tẩy lại (tốn 1 Đá Khóa Dòng), Codex Stat Bonus (Sổ Quái / Sổ Cá /
##       Tinh Thể Aether + Rương Bí Thuật từng vùng).
## Tham số "stats" để không định kiểu (CharacterStats) để tránh vòng preload với character_stats.gd.

const PRESETS_PATH := "res://data/skills/build_presets.json"
const CRYSTALS_PATH := "res://data/world/aether_crystals.json"
const CACHES_PATH := "res://data/world/mystic_caches.json"
const REGIONS_PATH := "res://data/world/regions.json"
const REALMS_PATH := "res://data/progression/realms.json"
const ADVANCEMENT_PATH := "res://data/progression/class_advancement.json"
## Rạn Nứt Aether (agent endgame): nếu file dữ liệu có "unlock_level" thì dùng, không thì Cấp 15 như kế hoạch.
const RIFT_PATH := "res://data/world/aether_rift.json"
const RIFT_UNLOCK_LEVEL := 15

const LOCK_STONE := "stone_affix_lock"
const MILESTONES: Array[int] = [5, 10, 20, 30, 50, 70]

## Codex: mỗi 10 loài đạt mốc săn đầu → +1% Tấn công; mỗi 5 loài cá → +2% HP tối đa;
## mỗi vùng xong 100% Tinh Thể + Rương Bí Thuật → +1% Sức mạnh kỹ năng và +1 điểm % Chí mạng.
const CODEX_BESTIARY_STEP := 10
const CODEX_BESTIARY_ATK := 1.0
const CODEX_FISH_STEP := 5
const CODEX_FISH_HP := 2.0
const CODEX_REGION_SKILL := 1.0
const CODEX_REGION_CRIT := 1.0
const Release := preload("res://prototype/rpg/release_gate.gd")
const CODEX_REGIONS: Array[String] = ["r1_forest", "r2_coast", "r3_swamp", "r4_peak", "r5_isles", "r6_temple", "r7_highland", "r8_mushroom", "r9_snowfield", "r10_glass", "r11_abyss"]

static var _presets: Dictionary = {}
static var _region_totals: Dictionary = {}
static var _passive_cache: Dictionary = {}


static func _json(path: String) -> Variant:
    if not FileAccess.file_exists(path):
        return null
    return JSON.parse_string(FileAccess.get_file_as_string(path))


# =====================================================================
# B3 — Gợi ý Build
# =====================================================================
static func presets(class_id: String) -> Array:
    if _presets.is_empty():
        var parsed: Variant = _json(PRESETS_PATH)
        _presets = parsed if parsed is Dictionary else {}
    return (_presets.get("classes", {}) as Dictionary).get(class_id, [])


static func preset(class_id: String, build_id: String) -> Dictionary:
    for value: Variant in presets(class_id):
        if value is Dictionary and str((value as Dictionary).get("id", "")) == build_id:
            return value
    return {}


static func preset_school_ids(build: Dictionary) -> Array[String]:
    var ids: Array[String] = []
    for value: Variant in build.get("schools", []):
        ids.append(str((value as Dictionary).get("school", "")))
    return ids


## Các ô Chiến Kỹ thuộc nhánh gợi ý của build trên một trường phái (rỗng nếu trường phái không thuộc build).
static func focus_nodes(build: Dictionary, school_id: String) -> Array[String]:
    var ids: Array[String] = []
    for value: Variant in build.get("schools", []):
        var entry: Dictionary = value
        if str(entry.get("school", "")) == school_id:
            for id: Variant in entry.get("focus", []):
                ids.append(str(id))
    return ids


## Lỗi dữ liệu preset (id trường phái / ô / Ấn Ký không tồn tại; thông báo cho dev, không dịch). Rỗng = hợp lệ.
static func validate_presets() -> Array[String]:
    var errors: Array[String] = []
    for class_id: String in ["rogue", "knight", "mage", "ranger", "barbarian"]:
        var list: Array = presets(class_id)
        if list.size() < 2 or list.size() > 3:
            errors.append("%s: needs 2-3 builds, has %d" % [class_id, list.size()])
        for value: Variant in list:
            var build: Dictionary = value
            var bid: String = str(build.get("id", ""))
            if str(build.get("name", "")).is_empty() or str(build.get("description", "")).is_empty():
                errors.append("%s: missing name/description" % bid)
            var schools: Array = build.get("schools", [])
            if schools.size() != 2:
                errors.append("%s: needs exactly 2 schools" % bid)
            for school_value: Variant in schools:
                var entry: Dictionary = school_value
                var sid: String = str(entry.get("school", ""))
                if MartialArtsDB.school(class_id, sid).is_empty():
                    errors.append("%s: unknown school %s" % [bid, sid])
                    continue
                var node_ids: Array[String] = []
                for node: Variant in MartialArtsDB.nodes(class_id, sid):
                    node_ids.append(str((node as Dictionary).get("id", "")))
                for focus: Variant in entry.get("focus", []):
                    if not str(focus) in node_ids:
                        errors.append("%s: node %s not in %s" % [bid, str(focus), sid])
            var arts: Array = build.get("inner_arts", [])
            if arts.size() != 4:
                errors.append("%s: needs 4 inner arts" % bid)
            for art: Variant in arts:
                if InnerArtsDB.get_book(str(art)).is_empty():
                    errors.append("%s: unknown inner art %s" % [bid, str(art)])
    return errors


# =====================================================================
# B3 — Mốc Mở Khóa
# =====================================================================
## Mốc kế tiếp sau cấp hiện tại: {"level": L, "items": [{"level": n, "text": "..."}]}; {} khi đã qua Cấp 70.
static func next_milestone(stats) -> Dictionary:
    var level: int = int(stats.level)
    var cap: int = Release.level_cap()  # bản đang phát hành: không hứa mốc vượt trần cấp
    if level >= cap:
        return {}
    var previous: int = 0
    for full_milestone: int in MILESTONES:
        var milestone: int = mini(full_milestone, cap)
        if milestone > level:
            return {"level": milestone, "items": unlocks_between(stats, maxi(previous, level), milestone)}
        previous = milestone
    return {}


## Những gì mở trong khoảng cấp (from_level, to_level], lấy từ dữ liệu thật, sắp theo cấp.
static func unlocks_between(stats, from_level: int, to_level: int) -> Array[Dictionary]:
    var out: Array[Dictionary] = []
    var class_id: String = str(stats.character_id)
    var inside := func(lv: int) -> bool: return lv > from_level and lv <= to_level
    # Kỹ năng lớp (tab Kỹ năng).
    for id: String in SkillDB.skill_ids(class_id):
        var def: Dictionary = SkillDB.get_for(id, class_id)
        var lv: int = int(def.get("unlock_level", 1))
        if inside.call(lv):
            out.append({"level": lv, "text": Loc.t("Kỹ năng: %s") % Loc.t(str(def.get("name", id)))})
    # Ô Chiến Kỹ cần Bậc (biến thể, tối thượng, nội tại cao cấp): gom theo Bậc.
    var realm_nodes: Dictionary = {}
    for school: Variant in MartialArtsDB.schools(class_id):
        for node: Variant in (school as Dictionary).get("nodes", []):
            for req: Variant in (node as Dictionary).get("requires", []):
                if req is Dictionary and (req as Dictionary).has("realm"):
                    var realm: int = int((req as Dictionary)["realm"])
                    realm_nodes[realm] = int(realm_nodes.get(realm, 0)) + 1
    for realm: int in realm_nodes:
        if inside.call(realm):
            out.append({"level": realm, "text": Loc.t("Chiến Kỹ Bậc %d: mở %d ô biến thể/tối thượng") % [realm, int(realm_nodes[realm])]})
    # Ấn Ký nhận được khi tới vùng nguồn.
    for book: Variant in InnerArtsDB.books():
        var book_id: String = str((book as Dictionary).get("id", ""))
        var lv: int = InnerArtsDB.unlock_level(book_id)
        if inside.call(lv) and InnerArtsDB.released(book_id):
            out.append({"level": lv, "text": Loc.t("Ấn Ký: %s") % Loc.t(str((book as Dictionary).get("name_vi", book_id)))})
    # Vùng mới (cấp đầu của level_range).
    var regions: Variant = _json(REGIONS_PATH)
    if regions is Dictionary:
        var region_list: Variant = (regions as Dictionary).get("regions", [])
        for region: Variant in (region_list.values() if region_list is Dictionary else region_list):
            var range_value: Variant = (region as Dictionary).get("level_range", [])
            if not Release.region(str((region as Dictionary).get("id", ""))):
                continue
            if range_value is Array and not (range_value as Array).is_empty():
                var lv: int = int((range_value as Array)[0])
                if inside.call(lv):
                    out.append({"level": lv, "text": Loc.t("Vùng mới: %s") % Loc.t(str((region as Dictionary).get("name", "")))})
    # Đột phá cảnh giới ở cấp trần.
    var realms: Variant = _json(REALMS_PATH)
    if realms is Dictionary:
        var list: Array = (realms as Dictionary).get("realms", [])
        for i: int in range(list.size() - 1):
            var cap: int = int((list[i] as Dictionary).get("cap", 0))
            if inside.call(cap):
                out.append({"level": cap, "text": Loc.t("Đột phá lên %s") % Loc.t(str((list[i + 1] as Dictionary).get("name_vi", "")))})
    # Chuyển Chức.
    var advancement: Variant = _json(ADVANCEMENT_PATH)
    if advancement is Dictionary:
        for milestone: Variant in (advancement as Dictionary).get("milestones", []):
            var lv: int = int((milestone as Dictionary).get("level", 0))
            if inside.call(lv):
                out.append({"level": lv, "text": Loc.t("Chuyển Chức: %s") % Loc.t(str((milestone as Dictionary).get("title_suffix", "")))})
    # Rạn Nứt Aether.
    var rift_level: int = rift_unlock_level()
    if inside.call(rift_level):
        out.append({"level": rift_level, "text": Loc.t("Rạn Nứt Aether")})
    out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["level"]) < int(b["level"]))
    return out


static func rift_unlock_level() -> int:
    var rift: Variant = _json(RIFT_PATH)
    if rift is Dictionary and (rift as Dictionary).has("unlock_level"):
        return int((rift as Dictionary)["unlock_level"])
    return RIFT_UNLOCK_LEVEL


# =====================================================================
# B6 — Nội tại đổi cơ chế của vũ khí UR
# =====================================================================
## Nội tại của món vũ khí (chỉ bậc UR và chỉ khi công thức có "unique_passive"); {} nếu không có.
static func unique_passive_for_item(item: ItemData) -> Dictionary:
    if item == null or item.slot != "weapon" or item.rarity != "UR" or item.recipe_id.is_empty():
        return {}
    # Gọi mỗi đòn trúng: nhớ theo công thức để khỏi dò cả danh sách recipes.
    if not _passive_cache.has(item.recipe_id):
        var data: Variant = WeaponForge.recipe(item.recipe_id).get("unique_passive", {})
        _passive_cache[item.recipe_id] = data if data is Dictionary else {}
    return _passive_cache[item.recipe_id]


static func unique_passive(entry: Dictionary) -> Dictionary:
    if entry.is_empty() or not (entry.get("item") is ItemData):
        return {}
    return unique_passive_for_item(entry.get("item") as ItemData)


static func unique_passive_text(item: ItemData) -> String:
    var passive: Dictionary = unique_passive_for_item(item)
    if passive.is_empty():
        return ""
    return "%s — %s" % [Loc.t(str(passive.get("name", ""))), Loc.t(str(passive.get("description", "")))]


# =====================================================================
# B6 — Khóa 1 Dòng Affix khi tẩy lại
# =====================================================================
## Giá = giá rèn lại thường (Đá Tái Rèn + vàng) + 1 Đá Khóa Dòng.
static func lock_reforge_cost(stats, entry: Dictionary) -> Dictionary:
    var cost: Dictionary = (stats.reforge_cost(entry) as Dictionary).duplicate()
    cost[LOCK_STONE] = 1
    return cost


static func can_lock_reforge(stats, entry: Dictionary, locked_id: String) -> bool:
    var affixes: Dictionary = entry.get("affixes", {})
    return stats.owns_entry(entry) and bool(entry.get("appraised", true)) and affixes.size() >= 2 \
        and affixes.has(locked_id) and stats.has_cost(lock_reforge_cost(stats, entry))


## Giữ nguyên dòng locked_id, tung lại mọi dòng còn lại (khác nhóm, vừa ngân sách độ hiếm),
## giữ thứ tự hiển thị. Trừ 1 Đá Khóa Dòng + giá rèn lại. Trả về bộ dòng mới ({} nếu không đủ điều kiện).
static func lock_reforge(stats, entry: Dictionary, locked_id: String) -> Dictionary:
    if not can_lock_reforge(stats, entry, locked_id):
        return {}
    var item: ItemData = entry["item"]
    var working: Dictionary = (entry.get("affixes", {}) as Dictionary).duplicate()
    for id: String in (entry.get("affixes", {}) as Dictionary).keys():
        if id == locked_id:
            continue
        stats._affix_sequence += 1
        var seed: int = hash("lockreforge:%s:%s:%s:%d" % [stats.character_id, item.id, id, stats._affix_sequence])
        var result: Dictionary = AffixDB.reroll_one(item.rarity, item.slot, working, id, seed)
        if result.is_empty():
            continue
        var rebuilt: Dictionary = {}
        for key: String in working:
            if key == id:
                rebuilt[str(result["id"])] = int(result["value"])
            else:
                rebuilt[key] = working[key]
        working = rebuilt
    stats._pay(lock_reforge_cost(stats, entry))
    entry["reforges"] = int(entry.get("reforges", 0)) + 1
    entry["affixes"] = working
    stats.changed.emit()
    return working


# =====================================================================
# B6 — Codex Stat Bonus
# =====================================================================
static func bestiary_species_hunted(stats) -> int:
    var count: int = 0
    for species: Variant in (stats.bestiary_kills as Dictionary).keys():
        if stats.bestiary_tier(str(species)) >= 1:
            count += 1
    return count


static func fish_species_caught(stats) -> int:
    var count: int = 0
    for id: Variant in (stats.fishing_catches as Dictionary).keys():
        if int((stats.fishing_catches as Dictionary)[id]) > 0:
            count += 1
    return count


## {"atk_percent", "hp_percent", "skill_power" (điểm %), "crit" (điểm %), + đếm nguồn để hiện trong Sổ Tay}.
static func codex_bonus_for(stats) -> Dictionary:
    if not Release.feature("codex_bonus"):
        return {"atk_percent": 0.0, "hp_percent": 0.0, "skill_power": 0.0, "crit": 0.0, "bestiary_species": 0,
            "fish_species": 0, "regions_complete": 0}
    var hunted: int = bestiary_species_hunted(stats)
    var fish: int = fish_species_caught(stats)
    var regions: int = int(stats.codex_regions_complete)
    return {
        "atk_percent": float(floori(float(hunted) / CODEX_BESTIARY_STEP)) * CODEX_BESTIARY_ATK,
        "hp_percent": float(floori(float(fish) / CODEX_FISH_STEP)) * CODEX_FISH_HP,
        "skill_power": float(regions) * CODEX_REGION_SKILL,
        "crit": float(regions) * CODEX_REGION_CRIT,
        "bestiary_species": hunted,
        "fish_species": fish,
        "regions_complete": regions,
    }


## Tổng số Tinh Thể / Rương Bí Thuật theo vùng (từ dữ liệu, không phụ thuộc vùng đã dựng chưa).
static func region_totals() -> Dictionary:
    if not _region_totals.is_empty():
        return _region_totals
    var crystals: Variant = _json(CRYSTALS_PATH)
    var caches: Variant = _json(CACHES_PATH)
    for region: String in CODEX_REGIONS:
        var crystal_ids: Array[String] = []
        if crystals is Dictionary:
            var positions: Array = (crystals as Dictionary).get(region, [])
            for i: int in positions.size():
                crystal_ids.append("%s_%02d" % [region.get_slice("_", 0), i + 1])
        var cache_ids: Array[String] = []
        if caches is Dictionary:
            for spec: Variant in (caches as Dictionary).get("caches", []):
                if str((spec as Dictionary).get("region", "")) == region:
                    cache_ids.append(str((spec as Dictionary).get("id", "")))
        _region_totals[region] = {"crystals": crystal_ids, "caches": cache_ids}
    return _region_totals


## Số vùng đã nhặt đủ mọi Tinh Thể Aether và mở đủ mọi Rương Bí Thuật của vùng.
static func regions_complete(crystals_found: Array, caches_claimed: Array) -> int:
    var done: int = 0
    var totals: Dictionary = region_totals()
    for region: String in totals:
        var spec: Dictionary = totals[region]
        var crystal_ids: Array = spec["crystals"]
        var cache_ids: Array = spec["caches"]
        if crystal_ids.is_empty() and cache_ids.is_empty():
            continue
        var complete: bool = true
        for id: Variant in crystal_ids:
            if not crystals_found.has(id):
                complete = false
                break
        if complete:
            for id: Variant in cache_ids:
                if not caches_claimed.has(id):
                    complete = false
                    break
        if complete:
            done += 1
    return done
