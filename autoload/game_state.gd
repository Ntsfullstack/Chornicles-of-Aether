extends Node
## Dữ liệu người chơi + lưu/tải (user://save.json).

signal currency_changed(kind: String, value: int)
signal settings_changed

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

var data: Dictionary = {}


func _ready() -> void:
	Loc.apply()
	TouchScroll.install(get_tree())
	load_game()


func _exit_tree() -> void:
	Loc.shutdown()


func _notification(what: int) -> void:
	# Mobile: lưu khi app bị đẩy xuống nền hoặc đóng.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"player": {"name": "Lữ Khách", "level": 1, "exp": 0},
		"currency": {"stamina": 120, "gold": 5000, "crystal": 300},
		"story": {"unlocked": ["ch01"], "cleared": [], "flags": {}},
		"settings": {"music": 0.8, "sfx": 0.8, "voice": 0.8, "text_speed": 1.0, "auto_delay": 1.5},
	}


# ---------- Player ----------
func exp_to_next(level: int) -> int:
	return 100 + (level - 1) * 50


func add_exp(amount: int) -> void:
	var p: Dictionary = data.player
	p.exp += amount
	while p.exp >= exp_to_next(p.level):
		p.exp -= exp_to_next(p.level)
		p.level += 1
	save_game()


# ---------- Currency ----------
func get_currency(kind: String) -> int:
	return int(data.currency.get(kind, 0))


func add_currency(kind: String, amount: int) -> void:
	data.currency[kind] = get_currency(kind) + amount
	currency_changed.emit(kind, data.currency[kind])
	save_game()


func spend_currency(kind: String, amount: int) -> bool:
	if get_currency(kind) < amount:
		return false
	add_currency(kind, -amount)
	return true


# ---------- Story ----------
func is_chapter_unlocked(id: String) -> bool:
	return id in data.story.unlocked


func is_chapter_cleared(id: String) -> bool:
	return id in data.story.cleared


func clear_chapter(id: String, unlock_next: String = "") -> void:
	if id not in data.story.cleared:
		data.story.cleared.append(id)
	if unlock_next != "" and unlock_next not in data.story.unlocked:
		data.story.unlocked.append(unlock_next)
	save_game()


func get_flag(key: String, default_value: Variant = 0) -> Variant:
	return data.story.flags.get(key, default_value)


func set_flag(key: String, value: Variant) -> void:
	data.story.flags[key] = value


# ---------- Settings ----------
func get_setting(key: String) -> Variant:
	return data.settings.get(key, default_data().settings.get(key))


func set_setting(key: String, value: Variant) -> void:
	data.settings[key] = value
	settings_changed.emit()


# ---------- Save / Load ----------
func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Không thể ghi save: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data, "\t"))


func load_game() -> void:
	data = default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary:
		_merge(data, parsed)


func reset_game() -> void:
	data = default_data()
	save_game()


## Merge save cũ vào cấu trúc mặc định, để thêm field mới không làm hỏng save.
func _merge(base: Dictionary, incoming: Dictionary) -> void:
	for k in incoming:
		if base.has(k) and base[k] is Dictionary and incoming[k] is Dictionary:
			_merge(base[k], incoming[k])
		elif base.has(k) and typeof(base[k]) in [TYPE_INT, TYPE_FLOAT] and typeof(incoming[k]) in [TYPE_INT, TYPE_FLOAT]:
			# JSON trả về float; giữ kiểu int nếu mặc định là int.
			base[k] = int(incoming[k]) if base[k] is int else float(incoming[k])
		else:
			base[k] = incoming[k]
