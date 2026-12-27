extends RefCounted
## Hành Trình Mùa (Đợt C2 · Season Pass 30 ngày, cấp 1 → 50). Logic thuần, không phụ thuộc cây cảnh.
## Không class_name: preload("res://prototype/net/season_pass.gd").
##
## - Mùa offline: "S" + floor((unix - EPOCH) / 30 ngày), EPOCH = 2026-01-01 UTC (khớp backend/src/season.js).
##   Online (GET /api/season/current) có thể ghi đè qua apply_server_season().
## - Nhiệm vụ ngày: 3 nhiệm vụ / ngày địa phương (cùng khóa ngày YYYY-MM-DD như daily_systems.gd).
##   Nhiệm vụ tuần: 5 nhiệm vụ / tuần ISO-8601 ("2026-W52", tuần bắt đầu thứ Hai 00:00 UTC).
##   Chọn tất định: seed = FNV-1a của khóa ngày / mã tuần, lọc theo cấp nhân vật lúc sinh danh sách.
## - Nhiệm vụ hoàn thành tự cộng XP mùa (không cần bấm nhận); phần thưởng cấp phải bấm nhận theo nhánh.
## - Hết mùa (rollover): mọi phần thưởng ĐÃ ĐẠT mà chưa nhận được TỰ NHẬN (nhánh miễn phí, và nhánh cao cấp nếu
##   đã sở hữu) → đẩy vào pending_grants để game cộng vào nhân vật; sau đó XP/cấp/nhận/cao cấp về 0.
##   Trang trí (cosmetics) đã nhận được giữ vĩnh viễn qua các mùa.
## - Chống tua đồng hồ: thời điểm hiệu lực = max(bây giờ, last_seen_unix) → tua ngược không mở lại ngày/mùa cũ.
## - Cao cấp: CHỈ cờ premium_owned + purchase_premium() giả (trả false, "Chưa hỗ trợ trên bản này") trừ khi bật
##   debug_allow_premium. KHÔNG có mã thanh toán thật.
## Lưu trong save chính dưới khóa "season" (to_save/restore); save cũ thiếu khóa → mặc định an toàn.
## - Đợt D: cờ Cao Cấp ở cấp TÀI KHOẢN — SaveSystem.account_get("season_premium") = {season_id: true}, một lần mua
##   dùng cho cả 5 khay trong mùa đó; mùa mới (season_id khác) tự về chưa sở hữu. Save khay cũ có
##   "premium_owned": true được chuyển lên tài khoản khi restore (khóa cũ vẫn ghi để không vỡ save).

const DATA_PATH := "res://data/liveops/season_pass.json"
const EPOCH := 1767225600
const SEASON_SECONDS := 30 * 86400
const PURCHASE_UNSUPPORTED := "Chưa hỗ trợ trên bản này"
const TRACK_FREE := "free"
const TRACK_PREMIUM := "premium"
const MAX_PENDING := 200
const NO_OVERRIDE := -2147483648
const ACCOUNT_PREMIUM_KEY := "season_premium"

## Bật cho bản debug/test để purchase_premium() thành công (không bao giờ bật ở bản phát hành).
static var debug_allow_premium: bool = false
static var _data_cache: Dictionary = {}

## Đặt >= 0 để cố định "bây giờ" (test). Mặc định dùng đồng hồ hệ thống.
var now_unix_override: int = -1
var tz_bias_override: int = NO_OVERRIDE
## Mùa do máy chủ trả về: {"season_id", "starts_at", "ends_at"} (rỗng = tính offline).
var server_season: Dictionary = {}

var season_id: String = ""
var season_starts_at: int = 0
var season_ends_at: int = 0
var xp: int = 0
var claimed_free: Array[int] = []
var claimed_premium: Array[int] = []
## Cao Cấp của MÙA HIỆN TẠI, đọc/ghi ở tài khoản (Đợt D). season_id rỗng → giữ tạm trong bộ nhớ.
var premium_owned: bool:
    get:
        if season_id.is_empty():
            return _premium_unsynced
        var owned: Variant = SaveSystem.account_get(ACCOUNT_PREMIUM_KEY, {})
        return owned is Dictionary and bool((owned as Dictionary).get(season_id, false))
    set(value):
        if season_id.is_empty():
            _premium_unsynced = value
            return
        _set_account_premium(season_id, value)
var _premium_unsynced: bool = false
var cosmetics: Array[String] = []
var last_seen_unix: int = 0
var daily_key: String = ""
var daily_ids: Array[String] = []
var daily_progress: Dictionary = {}
var week_id: String = ""
var weekly_ids: Array[String] = []
var weekly_progress: Dictionary = {}
## Phần thưởng tự nhận khi qua mùa, chờ game cộng vào nhân vật: [{"season_id", "level", "track", "reward"}].
var pending_grants: Array = []
## {season_id: cấp cuối mùa} cho thống kê.
var history: Dictionary = {}
var last_message: String = ""


# ---------- Dữ liệu ----------

static func data() -> Dictionary:
    if _data_cache.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
        _data_cache = parsed if parsed is Dictionary else {"levels": [], "daily_pool": [], "weekly_pool": []}
    return _data_cache


static func max_level() -> int:
    return int(data().get("max_level", 50))


static func level_def(level: int) -> Dictionary:
    var levels: Array = data().get("levels", [])
    if level < 1 or level > levels.size():
        return {}
    return levels[level - 1]


static func reward_for(level: int, track: String) -> Dictionary:
    return level_def(level).get(track, {})


static func mission_def(id: String) -> Dictionary:
    for pool: String in ["daily_pool", "weekly_pool"]:
        for m: Variant in data().get(pool, []):
            if m is Dictionary and str(m.get("id", "")) == id:
                return m
    return {}


static func cosmetic_name(id: String) -> String:
    var def: Variant = (data().get("cosmetics", {}) as Dictionary).get(id, {})
    return str((def as Dictionary).get("name", id)) if def is Dictionary else id


# ---------- Thời gian ----------

func now_unix(now: int = -1) -> int:
    if now >= 0:
        return now
    if now_unix_override >= 0:
        return now_unix_override
    return int(Time.get_unix_time_from_system())


## Chống tua ngược đồng hồ: không bao giờ lùi về trước thời điểm đã thấy.
func effective_now(now: int = -1) -> int:
    return maxi(now_unix(now), last_seen_unix)


func _bias_minutes() -> int:
    if tz_bias_override != NO_OVERRIDE:
        return tz_bias_override
    return int(Time.get_time_zone_from_system().get("bias", 0))


## Khóa ngày địa phương YYYY-MM-DD (giống daily_systems.gd).
func day_key_of(unix: int) -> String:
    var d: Dictionary = Time.get_date_dict_from_unix_time(unix + _bias_minutes() * 60)
    return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


## Tuần ISO-8601 theo UTC, ví dụ "2026-W52" (thứ Hai 00:00 UTC mở tuần mới).
static func iso_week_id(unix: int) -> String:
    var days: int = floori(unix / 86400.0)
    var weekday: int = posmod(days + 3, 7)  # 1970-01-01 là thứ Năm → thứ Hai = 0
    var thursday: int = days - weekday + 3
    var year: int = int(Time.get_date_dict_from_unix_time(thursday * 86400)["year"])
    var jan1: int = floori(Time.get_unix_time_from_datetime_dict({"year": year, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0}) / 86400.0)
    return "%04d-W%02d" % [year, floori((thursday - jan1) / 7.0) + 1]


## Mùa offline: {"season_id", "starts_at", "ends_at", "index"}.
static func computed_season(unix: int) -> Dictionary:
    var idx: int = floori(float(unix - EPOCH) / float(SEASON_SECONDS))
    var start: int = EPOCH + idx * SEASON_SECONDS
    return {"season_id": "S" + str(idx), "starts_at": start, "ends_at": start + SEASON_SECONDS, "index": idx}


## Số mùa cho người chơi xem: "season_one" trong data/release.json là mùa đầu tiên mở bán ("S14" → "1"). 0 = chưa đặt.
static func season_label(id: String) -> String:
    var first: int = int(preload("res://prototype/rpg/release_gate.gd").config().get("season_one", 0))
    var number: String = id.trim_prefix("S")
    if first <= 0 or not number.is_valid_int() or int(number) < first:
        return id
    return str(int(number) - first + 1)


func season_at(unix: int) -> Dictionary:
    var s: Dictionary = server_season
    if not s.is_empty() and unix >= int(s.get("starts_at", 0)) and unix < int(s.get("ends_at", 0)):
        return {"season_id": str(s["season_id"]), "starts_at": int(s["starts_at"]), "ends_at": int(s["ends_at"])}
    return computed_season(unix)


## Kết quả GET /api/season/current (net_client). Dữ liệu hỏng → bỏ qua, dùng mùa offline.
func apply_server_season(response: Dictionary) -> bool:
    if not bool(response.get("ok", false)) or str(response.get("season_id", "")).is_empty():
        return false
    if int(response.get("ends_at", 0)) <= int(response.get("starts_at", 0)):
        return false
    server_season = {"season_id": str(response["season_id"]), "starts_at": int(response["starts_at"]), "ends_at": int(response["ends_at"])}
    return true


func seconds_left(now: int = -1) -> int:
    return maxi(0, season_ends_at - effective_now(now))


# ---------- Đồng bộ ngày / tuần / mùa ----------

## Gọi khi vào game và định kỳ. Trả {"rolled": bool (vừa qua mùa), "new_day": bool, "new_week": bool}.
func sync(player_level: int = 1, now: int = -1) -> Dictionary:
    var at: int = effective_now(now)
    last_seen_unix = at
    var result: Dictionary = {"rolled": false, "new_day": false, "new_week": false}
    var s: Dictionary = season_at(at)
    if season_id.is_empty():
        season_id = str(s["season_id"])
        if _premium_unsynced:  # cờ Cao Cấp đặt trước khi biết mùa → ghi lên tài khoản
            _premium_unsynced = false
            _set_account_premium(season_id, true)
    elif str(s["season_id"]) != season_id:
        _rollover(str(s["season_id"]))
        result["rolled"] = true
    season_starts_at = int(s["starts_at"])
    season_ends_at = int(s["ends_at"])
    var day: String = day_key_of(at)
    if day != daily_key and (daily_key.is_empty() or day > daily_key):
        daily_key = day
        daily_ids = pick_missions("daily_pool", int(data().get("daily_count", 3)), "daily:" + day, player_level)
        daily_progress = {}
        result["new_day"] = true
    var week: String = iso_week_id(at)
    if week != week_id and (week_id.is_empty() or week > week_id):
        week_id = week
        weekly_ids = pick_missions("weekly_pool", int(data().get("weekly_count", 5)), "weekly:" + week, player_level)
        weekly_progress = {}
        result["new_week"] = true
    return result


## Qua mùa: tự nhận mọi phần thưởng đã đạt mà chưa nhận vào pending_grants, rồi reset tiến độ mùa.
func _rollover(new_id: String) -> void:
    var reached: int = level()
    history[season_id] = reached
    for lv: int in range(1, reached + 1):
        if lv not in claimed_free:
            _queue_grant(lv, TRACK_FREE)
        if premium_owned and lv not in claimed_premium:
            _queue_grant(lv, TRACK_PREMIUM)
    season_id = new_id
    xp = 0
    claimed_free.clear()
    claimed_premium.clear()
    # Cao Cấp theo mùa ở tài khoản: mùa mới chưa có cờ → tự "chưa sở hữu" (không xoá cờ khay khác vừa mua).


func _queue_grant(lv: int, track: String) -> void:
    var reward: Dictionary = reward_for(lv, track)
    if reward.is_empty() or pending_grants.size() >= MAX_PENDING:
        return
    pending_grants.append({"season_id": season_id, "level": lv, "track": track, "reward": reward.duplicate(true)})
    # Trang trí thuộc về tài khoản ngay, không cần nhân vật.
    for c: Variant in reward.get("cosmetics", []):
        if str(c) not in cosmetics:
            cosmetics.append(str(c))


## FNV-1a 32-bit: seed ổn định qua mọi phiên bản Godot.
static func seed_of(text: String) -> int:
    var h: int = 2166136261
    for b: int in text.to_utf8_buffer():
        h = ((h ^ b) * 16777619) & 0xFFFFFFFF
    return h


## Chọn `count` nhiệm vụ tất định từ pool (lọc min_level), không trùng.
static func pick_missions(pool_key: String, count: int, seed_text: String, player_level: int = 99) -> Array[String]:
    var eligible: Array[String] = []
    for m: Variant in data().get(pool_key, []):
        if m is Dictionary and int(m.get("min_level", 1)) <= player_level and preload("res://prototype/rpg/release_gate.gd").since(m):
            eligible.append(str(m["id"]))
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_of(seed_text)
    var out: Array[String] = []
    while out.size() < count and not eligible.is_empty():
        out.append(eligible.pop_at(rng.randi_range(0, eligible.size() - 1)))
    return out


# ---------- Nhiệm vụ ----------

## Ghi nhận một hoạt động (rift_run, boss_kill, forge, fish, bounty, dungeon_clear, spire_floor, kill, login…).
## Trả về danh sách nhiệm vụ vừa hoàn thành [{"id", "name", "xp", "weekly"}].
func record(event: String, amount: int = 1) -> Array[Dictionary]:
    var done: Array[Dictionary] = []
    if amount <= 0:
        return done
    for id: String in daily_ids:
        var finished: Dictionary = _advance(id, daily_progress, event, amount, false)
        if not finished.is_empty():
            done.append(finished)
    var daily_finished: int = done.size()
    for id: String in weekly_ids:
        var finished: Dictionary = _advance(id, weekly_progress, event, amount, true)
        if not finished.is_empty():
            done.append(finished)
    if daily_finished > 0 and event != "daily_mission":
        done.append_array(record("daily_mission", daily_finished))
    return done


func _advance(id: String, progress: Dictionary, event: String, amount: int, weekly: bool) -> Dictionary:
    var def: Dictionary = mission_def(id)
    if def.is_empty() or str(def.get("event", "")) != event:
        return {}
    var target: int = maxi(1, int(def.get("target", 1)))
    var before: int = int(progress.get(id, 0))
    if before >= target:
        return {}
    var after: int = mini(target, before + amount)
    progress[id] = after
    if after < target:
        return {}
    add_xp(int(def.get("xp", 0)))
    return {"id": id, "name": str(def.get("name", id)), "xp": int(def.get("xp", 0)), "weekly": weekly}


func mission_progress(id: String) -> int:
    return int(daily_progress.get(id, weekly_progress.get(id, 0)))


func mission_done(id: String) -> bool:
    var def: Dictionary = mission_def(id)
    return not def.is_empty() and mission_progress(id) >= int(def.get("target", 1))


# ---------- XP / cấp ----------

## XP cần để lên `lv` từ cấp trước (cấp 1 = 0).
static func xp_for_level(lv: int) -> int:
    return int(level_def(lv).get("xp", 0))


## Tổng XP để đạt cấp `lv`.
static func total_xp_for(lv: int) -> int:
    var total: int = 0
    for i: int in range(2, mini(lv, max_level()) + 1):
        total += xp_for_level(i)
    return total


func level() -> int:
    var lv: int = 1
    var remaining: int = xp
    while lv < max_level():
        var need: int = xp_for_level(lv + 1)
        if remaining < need:
            break
        remaining -= need
        lv += 1
    return lv


## {"level", "into" (XP trong cấp hiện tại), "need" (XP của cấp kế, 0 khi tối đa)}.
func level_progress() -> Dictionary:
    var lv: int = level()
    var into: int = xp - total_xp_for(lv)
    var need: int = xp_for_level(lv + 1) if lv < max_level() else 0
    return {"level": lv, "into": into if need > 0 else 0, "need": need}


## Cộng XP mùa; trả số cấp vừa lên. XP dừng ở mức tối đa của cấp 50.
func add_xp(amount: int) -> int:
    if amount <= 0:
        return 0
    var before: int = level()
    xp = mini(xp + amount, total_xp_for(max_level()))
    return level() - before


# ---------- Nhận thưởng ----------

func can_claim(lv: int, track: String) -> bool:
    if lv < 1 or lv > level() or reward_for(lv, track).is_empty():
        return false
    if track == TRACK_PREMIUM:
        return premium_owned and lv not in claimed_premium
    return track == TRACK_FREE and lv not in claimed_free


func claimable_count() -> int:
    var n: int = 0
    for lv: int in range(1, level() + 1):
        if can_claim(lv, TRACK_FREE):
            n += 1
        if can_claim(lv, TRACK_PREMIUM):
            n += 1
    return n


func has_claimable() -> bool:
    return claimable_count() > 0 or not pending_grants.is_empty()


## Nhận một ô. Trả phần thưởng đã cộng, hoặc {} (last_message giải thích lý do).
func claim(lv: int, track: String, stats: CharacterStats) -> Dictionary:
    if track == TRACK_PREMIUM and not premium_owned:
        last_message = "Cần mở khóa Hành Trình Cao Cấp"
        return {}
    if not can_claim(lv, track):
        last_message = "Chưa nhận được phần thưởng này"
        return {}
    var reward: Dictionary = reward_for(lv, track)
    if not grant(stats, reward, cosmetics):
        last_message = "Chưa nhận được phần thưởng này"
        return {}
    if track == TRACK_PREMIUM:
        claimed_premium.append(lv)
        claimed_premium.sort()
    else:
        claimed_free.append(lv)
        claimed_free.sort()
    return reward


## "Nhận tất cả": mọi ô đã đạt (miễn phí + cao cấp nếu sở hữu). Trả số ô đã nhận.
func claim_all(stats: CharacterStats) -> int:
    var n: int = 0
    for lv: int in range(1, level() + 1):
        for track: String in [TRACK_FREE, TRACK_PREMIUM]:
            if can_claim(lv, track) and not claim(lv, track, stats).is_empty():
                n += 1
    return n


## Cộng phần thưởng tự nhận khi qua mùa vào nhân vật. Trả số ô đã cộng.
func apply_pending(stats: CharacterStats) -> int:
    if stats == null or pending_grants.is_empty():
        return 0
    var n: int = 0
    for entry: Variant in pending_grants:
        if entry is Dictionary and grant(stats, (entry as Dictionary).get("reward", {}), cosmetics):
            n += 1
    pending_grants.clear()
    return n


## Cộng vàng/vật phẩm vào nhân vật và trang trí vào danh sách. Id lạ → bỏ qua cả ô (không cộng nửa vời).
static func grant(stats: CharacterStats, reward: Dictionary, owned_cosmetics: Array[String]) -> bool:
    if stats == null:
        return false
    for pair: Variant in reward.get("items", []):
        if not (pair is Array) or ItemDB.get_item(str(pair[0])) == null:
            push_warning("[season] Phần thưởng thiếu vật phẩm: %s" % str(pair))
            return false
    stats.gold += int(reward.get("gold", 0))
    for pair: Variant in reward.get("items", []):
        stats.add_item(ItemDB.get_item(str(pair[0])), int(pair[1]))
    for c: Variant in reward.get("cosmetics", []):
        if str(c) not in owned_cosmetics:
            owned_cosmetics.append(str(c))
    stats.changed.emit()
    return true


## Các dòng mô tả một ô thưởng (popup + test).
static func describe(reward: Dictionary) -> Array[String]:
    var out: Array[String] = []
    if int(reward.get("gold", 0)) > 0:
        out.append(Loc.t("%d vàng") % int(reward["gold"]))
    for pair: Variant in reward.get("items", []):
        var item: ItemData = ItemDB.get_item(str(pair[0]))
        if item != null:
            out.append(Loc.t("%s ×%d") % [Loc.t(item.item_name), int(pair[1])])
    for c: Variant in reward.get("cosmetics", []):
        out.append(Loc.t(cosmetic_name(str(c))))
    return out


# ---------- Cao cấp (KHÔNG có thanh toán thật) ----------

## Stub mua Hành Trình Cao Cấp: luôn false + "Chưa hỗ trợ trên bản này", trừ khi debug_allow_premium.
func purchase_premium() -> bool:
    if premium_owned:
        last_message = "Đã sở hữu Hành Trình Cao Cấp"
        return true
    if not debug_allow_premium:
        last_message = PURCHASE_UNSUPPORTED
        return false
    premium_owned = true
    last_message = "Đã mở khóa Hành Trình Cao Cấp (debug)"
    return true


## Ghi cờ Cao Cấp của một mùa ở tài khoản (chỉ giữ mùa có cờ true).
static func _set_account_premium(id: String, value: bool) -> void:
    var raw: Variant = SaveSystem.account_get(ACCOUNT_PREMIUM_KEY, {})
    var owned: Dictionary = (raw as Dictionary).duplicate() if raw is Dictionary else {}
    if bool(owned.get(id, false)) == value:
        return
    if value:
        owned[id] = true
    else:
        owned.erase(id)
    SaveSystem.account_set(ACCOUNT_PREMIUM_KEY, owned)


# ---------- Lưu ----------

func to_save() -> Dictionary:
    return {
        "season_id": season_id, "season_starts_at": season_starts_at, "season_ends_at": season_ends_at,
        "xp": xp, "claimed_free": claimed_free.duplicate(), "claimed_premium": claimed_premium.duplicate(),
        "premium_owned": premium_owned, "cosmetics": cosmetics.duplicate(), "last_seen_unix": last_seen_unix,
        "daily_key": daily_key, "daily_ids": daily_ids.duplicate(), "daily_progress": daily_progress.duplicate(),
        "week_id": week_id, "weekly_ids": weekly_ids.duplicate(), "weekly_progress": weekly_progress.duplicate(),
        "pending_grants": pending_grants.duplicate(true), "history": history.duplicate(),
    }


func restore(saved: Variant) -> void:
    var d: Dictionary = saved if saved is Dictionary else {}
    season_id = str(d.get("season_id", ""))
    season_starts_at = int(d.get("season_starts_at", 0))
    season_ends_at = int(d.get("season_ends_at", 0))
    xp = maxi(0, int(d.get("xp", 0)))
    claimed_free = _int_array(d.get("claimed_free", []))
    claimed_premium = _int_array(d.get("claimed_premium", []))
    _premium_unsynced = false
    # Migrate: cờ cũ theo khay → tài khoản (cho đúng mùa đã lưu); không bao giờ hạ cờ tài khoản.
    if bool(d.get("premium_owned", false)):
        if season_id.is_empty():
            _premium_unsynced = true
        else:
            _set_account_premium(season_id, true)
    cosmetics = _str_array(d.get("cosmetics", []))
    last_seen_unix = maxi(0, int(d.get("last_seen_unix", 0)))
    daily_key = str(d.get("daily_key", ""))
    daily_ids = _str_array(d.get("daily_ids", []))
    daily_progress = _int_dict(d.get("daily_progress", {}))
    week_id = str(d.get("week_id", ""))
    weekly_ids = _str_array(d.get("weekly_ids", []))
    weekly_progress = _int_dict(d.get("weekly_progress", {}))
    var pending: Variant = d.get("pending_grants", [])
    pending_grants = (pending as Array).duplicate(true) if pending is Array else []
    var hist: Variant = d.get("history", {})
    history = (hist as Dictionary).duplicate() if hist is Dictionary else {}


static func _int_array(v: Variant) -> Array[int]:
    var out: Array[int] = []
    if v is Array:
        for x: Variant in v:
            if int(x) not in out:
                out.append(int(x))
    out.sort()
    return out


static func _str_array(v: Variant) -> Array[String]:
    var out: Array[String] = []
    if v is Array:
        for x: Variant in v:
            out.append(str(x))
    return out


static func _int_dict(v: Variant) -> Dictionary:
    var out: Dictionary = {}
    if v is Dictionary:
        for k: Variant in v:
            out[str(k)] = int(v[k])
    return out
