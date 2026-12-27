extends RefCounted
## Sự kiện theo lịch (data/liveops/events.json): cuối tuần, lễ hội… nhân thêm EXP/vàng. Offline hoàn toàn, theo ngày trên máy.
## Không class_name: preload("res://prototype/net/events.gd").
## Mở khi bản đang chạy có tính năng "events". Bản đủ nội dung (editor/test) mặc định TẮT để test không đổi kết quả theo thứ
## trong tuần; muốn xem thử thì đặt `now_override` hoặc chạy với `-- --release=1.1`.

const Release := preload("res://prototype/rpg/release_gate.gd")
const PATH := "res://data/liveops/events.json"

## Unix giả lập (giờ địa phương) cho test/chụp ảnh; -1 = giờ máy.
static var now_override: int = -1
static var _defs: Array = []
static var _cached_day: String = ""
static var _cached: Dictionary = {}


static func enabled() -> bool:
	return now_override >= 0 or (not Release.is_full() and Release.feature("events"))


static func defs() -> Array:
	if _defs.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_defs = (parsed as Dictionary).get("events", [])
	return _defs


## Sự kiện đang diễn ra ({} = không có).
static func current() -> Dictionary:
	if not enabled():
		return {}
	var d: Dictionary = Time.get_datetime_dict_from_system() if now_override < 0 else Time.get_datetime_dict_from_unix_time(now_override)
	var day: String = "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]
	if day != _cached_day:
		_cached_day = day
		_cached = {}
		for e: Dictionary in defs():
			if _active(e, day, int(d["weekday"])):
				_cached = e
				break
	return _cached


static func _active(e: Dictionary, day: String, weekday: int) -> bool:
	for span: Array in e.get("dates", []):
		if day >= str(span[0]) and day <= str(span[1]):
			return true
	var yearly: Array = e.get("yearly", [])
	if yearly.size() == 2:
		var md: String = day.substr(5)
		var from: String = str(yearly[0])
		var to: String = str(yearly[1])
		if (md >= from and md <= to) if from <= to else (md >= from or md <= to):
			return true
	return (e.get("weekdays", []) as Array).any(func(w: Variant) -> bool: return int(w) == weekday)


## Nhân phần thưởng: kind = "exp" | "gold".
static func boost(kind: String, amount: int) -> int:
	return roundi(amount * maxf(1.0, float(current().get(kind, 1.0))))


## Dòng hiện ở bảng nhiệm vụ, "" khi không có sự kiện.
static func summary() -> String:
	var e: Dictionary = current()
	if e.is_empty():
		return ""
	var parts: PackedStringArray = [Loc.t(str(e["name"]))]
	for pair: Array in [["exp", "EXP +%d%%"], ["gold", "Vàng +%d%%"]]:
		var bonus: int = roundi((float(e.get(pair[0], 1.0)) - 1.0) * 100.0)
		if bonus > 0:
			parts.append(Loc.t(pair[1]) % bonus)
	return " · ".join(parts)
