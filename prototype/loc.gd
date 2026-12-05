class_name Loc
extends RefCounted
## Đa ngôn ngữ. Câu gốc (msgid) là tiếng Việt đang có trong code/dữ liệu; bản dịch ở data/i18n/<mã>.json
## ({"câu tiếng Việt": "bản dịch"}). Control/Label3D tự dịch chữ khi hiển thị (auto translate), nên logic
## so tên NPC/nhiệm vụ vẫn chạy trên chuỗi tiếng Việt. Câu ghép được dịch theo mẫu (xem PatternTranslation).

const SETTINGS_PATH := "user://settings.json"
const DEFAULT := "en"
## [mã, tên hiển thị]. Thêm ngôn ngữ = thêm data/i18n/<mã>.json và một dòng ở đây.
const LANGUAGES: Array = [["en", "English"], ["es", "Español"], ["fr", "Français"], ["de", "Deutsch"],
	["pt_BR", "Português (Brasil)"], ["id", "Bahasa Indonesia"], ["vi", "Tiếng Việt"]]

static var _active: Translation = null


static func current() -> String:
	# Ép ngôn ngữ khi chạy công cụ/kiểm thử: --lang=de (sau "--").
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			return arg.trim_prefix("--lang=")
	var settings: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH)) if FileAccess.file_exists(SETTINGS_PATH) else null
	var code: String = str(settings.get("language", DEFAULT)) if settings is Dictionary else DEFAULT
	for entry: Array in LANGUAGES:
		if entry[0] == code:
			return code
	return DEFAULT


## Nạp và bật ngôn ngữ (gọi lúc khởi động và khi đổi trong Cài đặt).
static func apply(code: String = "") -> void:
	if code.is_empty():
		code = current()
	if _active != null:
		TranslationServer.remove_translation(_active)
		_active = null
	if code != "vi":
		var path: String = "res://data/i18n/%s.json" % code
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if parsed is Dictionary:
			var tr_obj := PatternTranslation.new()
			tr_obj.locale = code
			tr_obj.load_messages(parsed)
			TranslationServer.add_translation(tr_obj)
			_active = tr_obj
	TranslationServer.set_locale(code)


## Gỡ bản dịch khỏi TranslationServer trước khi thoát (bản dịch là đối tượng GDScript; để lại tới lúc
## engine dọn dẹp sẽ làm game sập khi thoát).
static func shutdown() -> void:
	if _active != null:
		TranslationServer.remove_translation(_active)
		_active = null


## Lưu lựa chọn vào user://settings.json (chung file với âm lượng/đồ hoạ).
static func save_choice(code: String) -> void:
	var settings: Dictionary = {}
	if FileAccess.file_exists(SETTINGS_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if parsed is Dictionary:
			settings = parsed
	settings["language"] = code
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(settings))


## Dịch thủ công cho chỗ không tự dịch (draw_string trên canvas, chuỗi ghép thủ công).
static func t(text: String) -> String:
	return String(TranslationServer.translate(text))
