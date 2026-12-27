extends RefCounted
## Hệ thống ngày (Đợt A4–A6): Hành Trình 7 Ngày Sao Rơi, Đèn Hải Đăng tích lũy offline,
## Ủy Thác Ngày 3/3 và thưởng x2 lượt hầm ngục đầu ngày.
## Logic thuần, không phụ thuộc cây cảnh: nguồn thời gian tiêm được (`now_unix_override` hoặc tham số `now`)
## để test tua ngày/giờ. Ngày tính theo giờ địa phương dạng YYYY-MM-DD.
## Lưu trong save chính dưới khóa "daily" (to_dict/from_dict); save cũ thiếu khóa → mặc định an toàn.
## Đợt B2 (Save v2): 7 Ngày, Đèn Hải Đăng và reset ngày (Ủy Thác 3/3, Hầm x2) dùng CHUNG tài khoản — mỗi lần
## lưu khay, SaveSystem chép khối "daily" (trừ SaveSystem.DAILY_SLOT_KEYS = gifted_inner_arts, quà đã cộng vào
## riêng nhân vật đó) lên account_save.json; khi tải dùng SaveSystem.daily_for_slot(). Save khay cũ có "daily"
## mà account chưa có → lần đầu lấy của khay (migrate một lần, không mất ngày/quà đã nhận).
## Không class_name: nơi dùng preload("res://prototype/rpg/daily_systems.gd").

const REWARDS_PATH := "res://data/progression/seven_day_rewards.json"
const SEVEN_DAYS := 7
## Lịch Quà 30 Ngày: nối tiếp sau khi nhận đủ 7 ngày, hết vòng thì lặp lại.
const MONTH_PATH := "res://data/progression/month_rewards.json"
const MONTH_DAYS := 30
## Đèn Hải Đăng: quay lại sau ≥30 phút mới có thưởng; ≥1 giờ thì đèn ở làng phát sáng + icon HUD.
const LANTERN_MIN_SECONDS := 30 * 60
const LANTERN_GLOW_SECONDS := 60 * 60
## Trần tích lũy gốc. Đợt C (nâng cấp Ngọn Đèn Hải Đăng) cộng thêm qua `lantern_cap_bonus_hours`.
const LANTERN_BASE_CAP_HOURS := 12
const DAILY_CONTRACT_GOAL := 3
const DAILY_CONTRACT_STARS := 1
const DUNGEON_BONUS_TOMES := 1
## Quặng theo bậc cảnh giới (realm_index 0–9), khớp bậc nguyên liệu cường hóa ở lò rèn.
const LANTERN_ORES: Array[String] = ["ore_iron", "ore_iron", "ore_copper", "ore_copper", "ore_silver",
    "ore_silver", "ore_silver", "ore_gold", "ore_gold", "ore_gold"]
const NO_OVERRIDE := -2147483648

## Đặt >= 0 để cố định "bây giờ" (test). Mặc định dùng đồng hồ hệ thống.
var now_unix_override: int = -1
## Độ lệch múi giờ (phút) — chỉ cho test; mặc định lấy của hệ thống.
var tz_bias_override: int = NO_OVERRIDE

# --- 7 Ngày ---
var first_play_date: String = ""
var login_days_count: int = 0
var last_login_date: String = ""
var seven_day_claimed: Array[int] = []
## Tổng số ô Lịch 30 Ngày đã nhận, cộng dồn qua các vòng (nhận lần lượt nên chỉ cần một số đếm).
var month_claimed: int = 0
## Ấn Ký mở sớm bằng quà Ngày 5 (áp lại vào CharacterStats.gifted_inner_arts khi tải).
var gifted_inner_arts: Array[String] = []
# --- Đèn Hải Đăng ---
var lantern_last_claim_unix: int = 0
var lantern_cap_bonus_hours: int = 0
## Đợt C1 (Ngọn Đèn Hải Đăng): tỉ lệ Trang Sách Cổ cộng thêm mỗi khối 3 giờ. Chỉ trong bộ nhớ, village_meta đặt khi tải.
var lantern_page_bonus: float = 0.0
# --- Reset ngày: Ủy Thác & Hầm ---
var last_daily_reset_date: String = ""
var daily_contracts_done: int = 0
var daily_contract_rep: Dictionary = {}
var daily_contract_bonus_claimed: bool = false
var daily_dungeon_bonus_used: bool = false

static var _rewards_cache: Array = []
static var _month_cache: Array = []


# ---------- Thời gian ----------

func now_unix(now: int = -1) -> int:
    if now >= 0:
        return now
    if now_unix_override >= 0:
        return now_unix_override
    return int(Time.get_unix_time_from_system())


func _bias_minutes() -> int:
    if tz_bias_override != NO_OVERRIDE:
        return tz_bias_override
    return int(Time.get_time_zone_from_system().get("bias", 0))


func date_of(unix: int) -> String:
    var d: Dictionary = Time.get_date_dict_from_unix_time(unix + _bias_minutes() * 60)
    return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func today(now: int = -1) -> String:
    return date_of(now_unix(now))


## Sang ngày mới (giờ địa phương) → reset Ủy Thác Ngày và lượt hầm x2. Đồng hồ tua ngược về ngày cũ
## thì giữ nguyên trạng thái của ngày đang có (không mở lại thưởng đã dùng).
func roll_day(now: int = -1) -> bool:
    var day: String = today(now)
    if day == last_daily_reset_date:
        return false
    if not last_daily_reset_date.is_empty() and day < last_daily_reset_date:
        return false
    last_daily_reset_date = day
    daily_contracts_done = 0
    daily_contract_rep = {}
    daily_contract_bonus_claimed = false
    daily_dungeon_bonus_used = false
    return true


## Gọi khi vào game và định kỳ (qua nửa đêm khi đang chơi). Trả true nếu vừa tính thêm 1 ngày đăng nhập.
func register_login(now: int = -1) -> bool:
    var at: int = now_unix(now)
    roll_day(at)
    var day: String = date_of(at)
    if first_play_date.is_empty():
        first_play_date = day
    if lantern_last_claim_unix <= 0:
        lantern_last_claim_unix = at
    if day == last_login_date:
        return false
    if not last_login_date.is_empty() and day < last_login_date:
        return false
    last_login_date = day
    login_days_count += 1
    return true


# ---------- A4: Hành Trình 7 Ngày Sao Rơi ----------

static func reward_defs() -> Array:
    if _rewards_cache.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REWARDS_PATH)) if FileAccess.file_exists(REWARDS_PATH) else null
        if parsed is Dictionary:
            _rewards_cache = (parsed as Dictionary).get("days", [])
    return _rewards_cache


static func reward_def(day: int) -> Dictionary:
    for value: Variant in reward_defs():
        if value is Dictionary and int((value as Dictionary).get("day", 0)) == day:
            return value
    return {}


func seven_day_claimable(day: int) -> bool:
    return day >= 1 and day <= SEVEN_DAYS and day <= login_days_count and day not in seven_day_claimed


func seven_day_pending_count() -> int:
    var count: int = 0
    for day: int in range(1, SEVEN_DAYS + 1):
        if seven_day_claimable(day):
            count += 1
    return count


func seven_day_finished() -> bool:
    for day: int in range(1, SEVEN_DAYS + 1):
        if day not in seven_day_claimed:
            return false
    return true


## Quà đã giải theo lớp: {"day","title","gold","items":[[id,n]],"star_points","inner_art","choose","choices"}.
func seven_day_reward(day: int, class_id: String, stats: CharacterStats = null) -> Dictionary:
    var def: Dictionary = reward_def(day)
    if def.is_empty():
        return {}
    var out: Dictionary = {"day": day, "title": str(def.get("title", "")), "gold": int(def.get("gold", 0)),
        "items": [], "star_points": int(def.get("star_points", 0)), "inner_art": "", "choose": int(def.get("choose", 0)), "choices": []}
    for pair: Variant in def.get("items", []):
        out["items"].append([str(pair[0]), int(pair[1])])
    var class_items: Dictionary = def.get("class_items", {})
    if not class_items.is_empty():
        out["items"].append([str(class_items.get(class_id, class_items.values()[0])), 1])
    var arts: Dictionary = def.get("inner_art", {})
    if not arts.is_empty():
        var candidates: Array[String] = [str(arts.get(class_id, arts.values()[0]))]
        for extra: Variant in def.get("inner_art_fallback", []):
            if str(extra) not in candidates:
                candidates.append(str(extra))
        for book: String in candidates:
            if not _owns_inner_art(stats, book):
                out["inner_art"] = book
                break
        if str(out["inner_art"]).is_empty():
            # Đã có sẵn mọi Ấn Ký bậc 2 → bù vàng + Trang Sách Cổ.
            out["gold"] = int(out["gold"]) + int(def.get("fallback_gold", 0))
            for pair: Variant in def.get("fallback_items", []):
                out["items"].append([str(pair[0]), int(pair[1])])
    if int(out["choose"]) > 0:
        var choices: Array = []
        var per_class: Dictionary = def.get("class_choices", {})
        for id: Variant in per_class.get(class_id, per_class.get("rogue", [])):
            choices.append(str(id))
        for id: Variant in def.get("common_choices", []):
            choices.append(str(id))
        out["choices"] = choices
    return out


func _owns_inner_art(stats: CharacterStats, book: String) -> bool:
    if book in gifted_inner_arts:
        return true
    return stats != null and stats.owns_inner_art(book)


## Nhận quà ngày `day`. Ngày 7 cần `picks` gồm đúng `choose` món khác nhau trong `choices`.
## Trả về quà đã cộng ({} nếu không hợp lệ / đã nhận / chưa tới ngày).
func claim_seven_day(day: int, stats: CharacterStats, picks: Array = []) -> Dictionary:
    if stats == null or not seven_day_claimable(day):
        return {}
    var reward: Dictionary = seven_day_reward(day, stats.character_id, stats)
    if reward.is_empty():
        return {}
    var granted_items: Variant = _resolve_items(reward, picks)
    if granted_items == null:
        return {}
    seven_day_claimed.append(day)
    seven_day_claimed.sort()
    _grant(reward, granted_items, stats)
    var art: String = str(reward["inner_art"])
    if not art.is_empty() and art not in gifted_inner_arts:
        gifted_inner_arts.append(art)
        apply_to_stats(stats)
    reward["granted_items"] = granted_items
    stats.changed.emit()
    return reward


## Danh sách món thật sự được cộng (kèm món đã chọn); null nếu chọn sai số lượng hoặc dữ liệu thiếu vật phẩm.
func _resolve_items(reward: Dictionary, picks: Array) -> Variant:
    var granted_items: Array = (reward["items"] as Array).duplicate(true)
    var need: int = int(reward["choose"])
    if need > 0:
        var unique: Array[String] = []
        for pick: Variant in picks:
            var id: String = str(pick)
            if id in reward["choices"] and id not in unique:
                unique.append(id)
        if unique.size() != need:
            return null
        for id: String in unique:
            granted_items.append([id, 1])
    for pair: Variant in granted_items:
        if ItemDB.get_item(str(pair[0])) == null:
            push_warning("[daily] Quà đăng nhập thiếu vật phẩm: %s" % str(pair[0]))
            return null
    return granted_items


func _grant(reward: Dictionary, granted_items: Array, stats: CharacterStats) -> void:
    stats.gold += int(reward["gold"])
    stats.star_points += int(reward["star_points"])
    for pair: Variant in granted_items:
        stats.add_item(ItemDB.get_item(str(pair[0])), int(pair[1]))


# ---------- Lịch Quà 30 Ngày (sau 7 ngày đầu) ----------

static func month_defs() -> Array:
    if _month_cache.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MONTH_PATH)) if FileAccess.file_exists(MONTH_PATH) else null
        if parsed is Dictionary:
            _month_cache = (parsed as Dictionary).get("days", [])
    return _month_cache


## Số ô đang chờ nhận: mỗi ngày đăng nhập sau ngày thứ 7 mở một ô; chỉ tính khi đã nhận đủ 7 ngày đầu.
func month_pending_count() -> int:
    return maxi(0, login_days_count - SEVEN_DAYS - month_claimed) if seven_day_finished() else 0


## Vòng đang hiện (từ 0). Vừa nhận ô 30 mà chưa sang ngày mới thì vẫn hiện vòng cũ đã đủ.
func month_round() -> int:
    if month_claimed > 0 and month_claimed % MONTH_DAYS == 0 and month_pending_count() == 0:
        return month_claimed / MONTH_DAYS - 1
    return month_claimed / MONTH_DAYS


## Số ô đã nhận trong vòng đang hiện (0–30).
func month_done() -> int:
    return month_claimed - month_round() * MONTH_DAYS


## Quà ô `day` (1–30), cùng dạng với seven_day_reward().
func month_reward(day: int, stats: CharacterStats) -> Dictionary:
    if day < 1 or day > month_defs().size() or stats == null:
        return {}
    var def: Dictionary = month_defs()[day - 1]
    var realm: int = clampi(stats.realm_index, 0, LANTERN_ORES.size() - 1)
    var out: Dictionary = {"day": day, "title": "", "gold": int(def.get("gold_hours", 0)) * _gold_per_hour(stats.level, realm),
        "items": [], "star_points": 0, "inner_art": "", "choose": int(def.get("choose", 0)), "choices": []}
    if int(def.get("ore", 0)) > 0:
        out["items"].append([LANTERN_ORES[realm], int(def["ore"])])
    for pair: Variant in def.get("items", []):
        out["items"].append([str(pair[0]), int(pair[1])])
    if int(out["choose"]) > 0:
        out["choices"] = seven_day_reward(SEVEN_DAYS, stats.character_id, stats)["choices"]
    return out


## Nhận ô kế tiếp. Trả về quà đã cộng ({} nếu chưa tới ngày hoặc chưa chọn đủ món).
func claim_month(stats: CharacterStats, picks: Array = []) -> Dictionary:
    if stats == null or month_pending_count() <= 0:
        return {}
    var reward: Dictionary = month_reward(month_claimed % MONTH_DAYS + 1, stats)
    if reward.is_empty():
        return {}
    var granted_items: Variant = _resolve_items(reward, picks)
    if granted_items == null:
        return {}
    month_claimed += 1
    _grant(reward, granted_items, stats)
    reward["granted_items"] = granted_items
    stats.changed.emit()
    return reward


## Quà đăng nhập đang chờ (7 ngày đầu hoặc lịch 30 ngày), dùng cho chấm đỏ trên HUD.
func login_gift_pending() -> int:
    return seven_day_pending_count() + month_pending_count()


## Đẩy phần thưởng "mở khóa" (Ấn Ký Ngày 5) sang CharacterStats.
func apply_to_stats(stats: CharacterStats) -> void:
    if stats == null or not ("gifted_inner_arts" in stats):
        return
    var list: Array[String] = []
    for id: String in gifted_inner_arts:
        list.append(id)
    stats.gifted_inner_arts = list


# ---------- A5: Đèn Hải Đăng tích lũy offline ----------

func lantern_cap_hours() -> int:
    return LANTERN_BASE_CAP_HOURS + maxi(0, lantern_cap_bonus_hours)


## Đồng hồ bị tua ngược (now < last): đặt last = now, không âm, không thưởng. Trả true nếu đã sửa.
func lantern_guard_clock(now: int = -1) -> bool:
    var at: int = now_unix(now)
    if lantern_last_claim_unix <= 0 or at < lantern_last_claim_unix:
        lantern_last_claim_unix = at
        return true
    return false


func lantern_elapsed(now: int = -1) -> int:
    var at: int = now_unix(now)
    if lantern_last_claim_unix <= 0 or at < lantern_last_claim_unix:
        return 0
    return clampi(at - lantern_last_claim_unix, 0, lantern_cap_hours() * 3600)


func lantern_ready(now: int = -1) -> bool:
    return lantern_elapsed(now) >= LANTERN_MIN_SECONDS


func lantern_glowing(now: int = -1) -> bool:
    return lantern_elapsed(now) >= LANTERN_GLOW_SECONDS


## Sản lượng cho `seconds` giây tích lũy (đã kẹp trần). Mảnh Sách Cổ: mỗi khối 3 giờ có 30% ra 1 trang,
## tung bằng hạt giống cố định theo mốc nhận trước → xem trước và nhận thật luôn khớp.
func lantern_yield(seconds: int, level: int, realm_index: int) -> Dictionary:
    var capped: int = clampi(seconds, 0, lantern_cap_hours() * 3600)
    var hours: float = float(capped) / 3600.0
    var realm: int = clampi(realm_index, 0, LANTERN_ORES.size() - 1)
    var lv: int = maxi(1, level)
    var gold: int = int(floor(hours * float(_gold_per_hour(lv, realm))))
    var items: Dictionary = {}
    var ore_count: int = int(floor(hours / 2.0)) + (1 if hours >= 1.0 else 0)
    if ore_count > 0:
        items[LANTERN_ORES[realm]] = ore_count
    var blocks: int = int(floor(hours / 3.0))
    if blocks > 0:
        var rng := RandomNumberGenerator.new()
        rng.seed = hash("lantern:%d" % lantern_last_claim_unix)
        var pages: int = 0
        for i: int in blocks:
            if rng.randf() < 0.30 + clampf(lantern_page_bonus, 0.0, 0.7):
                pages += 1
        if pages > 0:
            items["martial_tome_fragment"] = pages
    return {"seconds": capped, "gold": gold, "items": items}


func _gold_per_hour(level: int, realm: int) -> int:
    return 20 + maxi(1, level) * 6 + realm * 25


func lantern_preview(level: int, realm_index: int, now: int = -1) -> Dictionary:
    return lantern_yield(lantern_elapsed(now), level, realm_index)


## Nhận thưởng Đèn (cộng vào stats nếu có). {} nếu chưa đủ 30 phút hoặc đồng hồ bị tua ngược.
func claim_lantern(stats: CharacterStats, now: int = -1) -> Dictionary:
    var at: int = now_unix(now)
    if lantern_guard_clock(at):
        return {}
    if not lantern_ready(at):
        return {}
    var level: int = stats.level if stats != null else 1
    var realm: int = stats.realm_index if stats != null else 0
    var reward: Dictionary = lantern_preview(level, realm, at)
    lantern_last_claim_unix = at
    if stats != null:
        stats.gold += int(reward["gold"])
        for id: String in reward["items"]:
            var item: ItemData = ItemDB.get_item(id)
            if item != null:
                stats.add_item(item, int(reward["items"][id]))
        stats.changed.emit()
    return reward


# ---------- A6: Ủy Thác Ngày 3/3 & Hầm x2 lượt đầu ngày ----------

## Gọi mỗi lần nộp một ủy thác. Khi đủ 3/3 trong ngày (một lần/ngày) trả về thưởng thêm:
## {"bonus_rep": {region: rep}, "stars": 1} — danh vọng thêm = đúng phần danh vọng của 3 ủy thác hôm nay (x2).
func register_contract(region: String, rep: int, now: int = -1) -> Dictionary:
    roll_day(now)
    daily_contracts_done += 1
    if daily_contracts_done <= DAILY_CONTRACT_GOAL:
        daily_contract_rep[region] = int(daily_contract_rep.get(region, 0)) + maxi(0, rep)
    if daily_contract_bonus_claimed or daily_contracts_done < DAILY_CONTRACT_GOAL:
        return {}
    daily_contract_bonus_claimed = true
    return {"bonus_rep": daily_contract_rep.duplicate(), "stars": DAILY_CONTRACT_STARS}


func daily_contract_progress(now: int = -1) -> int:
    roll_day(now)
    return mini(daily_contracts_done, DAILY_CONTRACT_GOAL)


func dungeon_bonus_available(now: int = -1) -> bool:
    roll_day(now)
    return not daily_dungeon_bonus_used


## Lượt thắng hầm đầu tiên trong ngày: dùng lượt x2 và trả true (lượt sau trong ngày trả false).
func consume_dungeon_bonus(now: int = -1) -> bool:
    roll_day(now)
    if daily_dungeon_bonus_used:
        return false
    daily_dungeon_bonus_used = true
    return true


# ---------- Lưu / tải ----------

func to_dict() -> Dictionary:
    return {
        "first_play_date": first_play_date, "login_days_count": login_days_count,
        "last_login_date": last_login_date, "seven_day_claimed": seven_day_claimed.duplicate(),
        "month_claimed": month_claimed,
        "gifted_inner_arts": gifted_inner_arts.duplicate(),
        "lantern_last_claim_unix": lantern_last_claim_unix, "lantern_cap_bonus_hours": lantern_cap_bonus_hours,
        "last_daily_reset_date": last_daily_reset_date, "daily_contracts_done": daily_contracts_done,
        "daily_contract_rep": daily_contract_rep.duplicate(), "daily_contract_bonus_claimed": daily_contract_bonus_claimed,
        "daily_dungeon_bonus_used": daily_dungeon_bonus_used,
    }


func from_dict(data: Variant) -> void:
    var d: Dictionary = data if data is Dictionary else {}
    first_play_date = str(d.get("first_play_date", ""))
    login_days_count = maxi(0, int(d.get("login_days_count", 0)))
    last_login_date = str(d.get("last_login_date", ""))
    month_claimed = maxi(0, int(d.get("month_claimed", 0)))
    seven_day_claimed.clear()
    var claimed: Variant = d.get("seven_day_claimed", [])
    if claimed is Array:
        for value: Variant in claimed:
            var day: int = int(value)
            if day >= 1 and day <= SEVEN_DAYS and day not in seven_day_claimed:
                seven_day_claimed.append(day)
    seven_day_claimed.sort()
    gifted_inner_arts.clear()
    var arts: Variant = d.get("gifted_inner_arts", [])
    if arts is Array:
        for value: Variant in arts:
            if value is String and not InnerArtsDB.get_book(value).is_empty() and value not in gifted_inner_arts:
                gifted_inner_arts.append(value)
    lantern_last_claim_unix = maxi(0, int(d.get("lantern_last_claim_unix", 0)))
    lantern_cap_bonus_hours = maxi(0, int(d.get("lantern_cap_bonus_hours", 0)))
    last_daily_reset_date = str(d.get("last_daily_reset_date", ""))
    daily_contracts_done = maxi(0, int(d.get("daily_contracts_done", 0)))
    var reps: Variant = d.get("daily_contract_rep", {})
    daily_contract_rep = {}
    if reps is Dictionary:
        for key: Variant in reps:
            daily_contract_rep[str(key)] = int(reps[key])
    daily_contract_bonus_claimed = bool(d.get("daily_contract_bonus_claimed", false))
    daily_dungeon_bonus_used = bool(d.get("daily_dungeon_bonus_used", false))
