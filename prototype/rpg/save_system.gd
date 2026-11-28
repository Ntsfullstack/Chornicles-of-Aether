class_name SaveSystem
## Lưu tiến trình prototype vào user://prototype_save.json.
## (macOS: ~/Library/Application Support/Godot/app_userdata/Chronicles of Aether/)

const PATH := "user://prototype_save.json"
const VERSION := 1

## Tool test đặt false để luôn chạy từ trạng thái mới và không ghi đè save của người chơi.
static var enabled := true
## Cho phép các test lưu thật vào file tạm biệt lập.
static var path: String = PATH


static func exists() -> bool:
	return enabled and FileAccess.file_exists(path)


static func save(data: Dictionary) -> void:
	if not enabled:
		return
	data["version"] = VERSION
	data["saved_at"] = Time.get_datetime_string_from_system()
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Không ghi được save: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	# Ghi file tạm rồi đổi tên: tắt app giữa chừng không làm hỏng save cũ.
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))


static func load_data() -> Dictionary:
	if not exists():
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func wipe() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
