extends RefCounted
## Cổng phiên bản: nội dung nào đã phát hành trong bản đang chạy (data/release.json, mỗi bản chỉ ghi phần thêm mới).
## Không class_name: preload("res://prototype/rpg/release_gate.gd").
## - Bản xuất ra máy (OS "template"): dùng "active" trong data/release.json.
## - Chạy từ editor / test --script: mở đủ nội dung. Xem thử bản cắt: thêm tham số `-- --release=1.0`.
## Tiến độ thuộc nội dung chưa ra KHÔNG bị xóa khỏi bản lưu, chỉ không hiển thị.

const PATH := "res://data/release.json"
const FULL := "full"

static var _version: String = ""
static var _open: Dictionary = {}


static func version() -> String:
	if _version.is_empty():
		use(_default_version())
	return _version


static func is_full() -> bool:
	return version() == FULL


## Đổi phiên bản (test, chụp ảnh). Tên lạ → mở đủ nội dung.
static func use(id: String) -> void:
	_version = FULL
	_open = {}
	if id == FULL:
		return
	var open := {"level_cap": 1, "chapter": 0, "regions": {}, "dungeons": {}, "classes": {}, "features": {}}
	for entry: Variant in config().get("versions", []):
		var v: Dictionary = entry
		open["level_cap"] = maxi(int(open["level_cap"]), int(v.get("level_cap", 1)))
		open["chapter"] = maxi(int(open["chapter"]), int(v.get("chapter", 0)))
		open["ending"] = v.get("ending", open.get("ending", []))
		for key: String in ["regions", "dungeons", "classes", "features"]:
			for item: Variant in v.get(key, []):
				(open[key] as Dictionary)[str(item)] = true
		if str(v.get("id", "")) == id:
			_version = id
			_open = open
			return
	push_error("release_gate: không có phiên bản '%s' trong %s" % [id, PATH])


static func config() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return parsed if parsed is Dictionary else {}


static func _default_version() -> String:
	if OS.has_feature("template"):
		return str(config().get("active", FULL))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--release="):
			return arg.trim_prefix("--release=")
	return FULL


static func _has(kind: String, id: String) -> bool:
	return is_full() or (_open[kind] as Dictionary).has(id)


## Vùng ngoài trời. Id không phải vùng rN_ (rỗng, hầm ngục...) luôn được coi là mở.
static func region(id: String) -> bool:
	var number: String = id.get_slice("_", 0).trim_prefix("r")
	return not (id.begins_with("r") and id.contains("_") and number.is_valid_int()) or _has("regions", id)


static func dungeon(id: String) -> bool:
	return _has("dungeons", id)


static func character(id: String) -> bool:
	return _has("classes", id)


static func feature(id: String) -> bool:
	return _has("features", id)


## Mục dữ liệu có khóa "release": "x.y" (thành tựu, nhiệm vụ mùa...) → đã tới bản đó chưa.
static func since(entry: Dictionary) -> bool:
	return is_full() or compare(str(entry.get("release", "")), version()) <= 0


static func chapter(n: int) -> bool:
	return is_full() or n <= int(_open["chapter"])


## Câu kết khi chơi hết cốt truyện của bản đang chạy ("ending" của bản gần nhất có ghi).
static func ending_lines() -> Array[String]:
	var out: Array[String] = []
	if is_full():
		for v: Dictionary in config().get("versions", []):
			out.assign(v.get("ending", out))
		return out
	out.assign(_open.get("ending", []))
	return out


static func last_chapter() -> int:
	if is_full():
		return (config().get("versions", []) as Array).reduce(func(top: int, v: Dictionary) -> int: return maxi(top, int(v.get("chapter", 0))), 0)
	return int(_open["chapter"])


static func level_cap(full_cap: int = 100) -> int:
	return full_cap if is_full() else mini(full_cap, int(_open["level_cap"]))


## Thứ tự phát hành: âm nếu a cũ hơn b. "" (bản lưu trước khi có cổng) = không rõ, coi như không mới hơn.
static func compare(a: String, b: String) -> int:
	return _rank(a) - _rank(b)


static func _rank(id: String) -> int:
	if id.is_empty():
		return -1
	if id == FULL:
		return 1000000
	var parts: PackedStringArray = id.split(".")
	return int(parts[0]) * 1000 + (int(parts[1]) if parts.size() > 1 else 0)


## Bản lưu do app mới hơn ghi? (app cũ không được mở/ghi đè để khỏi mất tiến độ)
## "full" chỉ có ở máy phát triển (chạy từ editor) nên không chặn.
static func newer_save(data: Dictionary) -> bool:
	var saved: String = str(data.get("release", ""))
	return saved != FULL and compare(saved, version()) > 0
