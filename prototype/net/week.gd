extends RefCounted
## Tuần ISO-8601 dùng chung với backend (`backend/src/week.js`): "2026-W52", tuần bắt đầu Thứ Hai 00:00 UTC.
## Mọi hàm nhận/trả unix GIÂY (UTC). Không class_name: preload("res://prototype/net/week.gd").

const DAY := 86400


## Số ngày kể từ 1970-01-01 (UTC) của một unix giây (làm tròn xuống, đúng cả với số âm).
static func _day_index(unix: int) -> int:
	return floori(float(unix) / DAY)


## Ngày (theo chỉ số ngày) → unix giây 00:00 UTC.
static func _days_of(year: int, month: int, day: int) -> int:
	return _day_index(Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": day,
		"hour": 0, "minute": 0, "second": 0}))


## unix giây → {iso_year, iso_week}. Giống isoWeekOf: Thứ Năm của tuần quyết định năm ISO.
static func iso_week_of(unix: int) -> Dictionary:
	var days: int = _day_index(unix)
	var dow: int = posmod(days + 3, 7) + 1  # 1970-01-01 là Thứ Năm → 4; 1 = Thứ Hai … 7 = Chủ Nhật
	var thursday: int = days + 4 - dow
	var date: Dictionary = Time.get_datetime_dict_from_unix_time(thursday * DAY)
	var iso_year: int = int(date["year"])
	var jan1: int = _days_of(iso_year, 1, 1)
	var iso_week: int = ceili((float(thursday - jan1) + 1.0) / 7.0)
	return {"iso_year": iso_year, "iso_week": iso_week}


static func format_week_id(iso_year: int, iso_week: int) -> String:
	return "%d-W%02d" % [iso_year, iso_week]


static func week_id_of(unix: int) -> String:
	var w: Dictionary = iso_week_of(unix)
	return format_week_id(int(w["iso_year"]), int(w["iso_week"]))


static func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


static func current_week_id() -> String:
	return week_id_of(now_unix())


## Số tuần ISO trong năm (52 hoặc 53).
static func weeks_in_iso_year(iso_year: int) -> int:
	return int(iso_week_of(_days_of(iso_year, 12, 28) * DAY)["iso_week"])


## "2026-W52" → {iso_year, iso_week}, hoặc {} nếu sai định dạng / tuần không tồn tại.
static func parse_week_id(id: String) -> Dictionary:
	var re := RegEx.create_from_string("^(\\d{4})-W(\\d{2})$")
	var m := re.search(id)
	if m == null:
		return {}
	var iso_year: int = int(m.get_string(1))
	var iso_week: int = int(m.get_string(2))
	if iso_week < 1 or iso_week > weeks_in_iso_year(iso_year):
		return {}
	return {"iso_year": iso_year, "iso_week": iso_week}


## Thứ Hai 00:00 UTC của tuần (unix giây).
static func week_start(iso_year: int, iso_week: int) -> int:
	var jan4: int = _days_of(iso_year, 1, 4)
	var dow: int = posmod(jan4 + 3, 7) + 1
	return (jan4 - (dow - 1) + (iso_week - 1) * 7) * DAY


## Unix giây lúc tuần kết thúc (= Thứ Hai 00:00 UTC tuần sau).
static func week_ends_at(iso_year: int, iso_week: int) -> int:
	return week_start(iso_year, iso_week) + 7 * DAY


static func previous_week_id(id: String) -> String:
	var p: Dictionary = parse_week_id(id)
	if p.is_empty():
		return ""
	return week_id_of(week_start(int(p["iso_year"]), int(p["iso_week"])) - DAY)


## seed = iso_year * 100 + iso_week (contract).
static func seed_of(iso_year: int, iso_week: int) -> int:
	return iso_year * 100 + iso_week


## Khoá ngày cục bộ "YYYY-MM-DD" (giới hạn tải bóng ma 1 lần/ngày).
static func day_key(unix: int = -1) -> String:
	var t: int = unix if unix >= 0 else now_unix()
	return Time.get_date_string_from_unix_time(t)
