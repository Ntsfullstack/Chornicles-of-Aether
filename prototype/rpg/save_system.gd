class_name SaveSystem
## Save v2 (Đợt B2): 5 khay nhân vật + 1 tài khoản dùng chung.
##   user://slot_<0..4>.json   — save của từng nhân vật (định dạng giống hệt save v1 cũ)
##   user://account_save.json  — dữ liệu tài khoản: active_slot, roster_summary, shared_stash (40 ô),
##                               account_resonance, daily (7 Ngày + Đèn Hải Đăng + reset ngày)
## (macOS: ~/Library/Application Support/Godot/app_userdata/Chronicles of Aether/)
##
## `path` luôn là file save của NHÂN VẬT ĐANG CHƠI. Test cũ đặt `path` sang file tạm → "chế độ đường dẫn
## tùy chỉnh": chỉ 1 khay (chính file đó), tài khoản chỉ nằm trong bộ nhớ, không migrate, không ghi file nào khác.
## Test Save v2 dùng configure_root(<thư mục tạm>) để có đủ 5 khay + account trong thư mục tạm.
##
## Migrate v1 → v2 (migrate_v1, tự chạy ở boot): prototype_save.json → slot_0.json (chép nguyên văn từng byte,
## đọc lại kiểm tra), tạo/cập nhật account (roster_summary, daily, resonance, dấu migrate), rồi mới đổi tên
## prototype_save.json → prototype_save.v1.bak.json. Mọi bước ghi đều ghi file .tmp rồi đổi tên; hỏng giữa chừng
## thì lần chạy sau làm tiếp (idempotent), không bao giờ xoá dữ liệu khi chưa có bản sao.

## Save v1 cũ (chỉ còn dùng để migrate). Giữ tên hằng cho tương thích.
const PATH := "user://prototype_save.json"
const LEGACY_FILE := "prototype_save.json"
const BACKUP_FILE := "prototype_save.v1.bak.json"
const ACCOUNT_FILE := "account_save.json"
const ACCOUNT_PATH := "user://account_save.json"
const VERSION := 1
const ACCOUNT_VERSION := 2
const SLOT_COUNT := 5
const STASH_SIZE := 40
## Khóa trong "daily" thuộc riêng từng nhân vật (quà đã cộng vào nhân vật đó); phần còn lại dùng chung tài khoản.
const DAILY_SLOT_KEYS: Array[String] = ["gifted_inner_arts"]
## Cộng Hưởng Toàn Tài Khoản: mỗi LỚP đạt mốc cấp (lấy cấp cao nhất của lớp đó trong tài khoản) cộng vĩnh viễn
## cho mọi nhân vật. [cấp, khóa, giá trị] — 5 lớp tối đa +15% ATK, +15% HP, +10% Chí mạng.
const RESONANCE_MILESTONES: Array = [[30, "atk_percent", 3.0], [60, "hp_percent", 3.0], [100, "crit", 2.0]]

## Tool test đặt false để luôn chạy từ trạng thái mới và không ghi đè save của người chơi.
static var enabled := true
## Thư mục chứa slot_<i>.json + account_save.json + bản v1 cũ. Test đổi bằng configure_root().
static var root_dir: String = "user://"
## File save của nhân vật đang chơi. Test cũ đặt sang file tạm biệt lập.
static var path: String = "user://slot_0.json"
## File tài khoản. Để mặc định thì tự suy: <root_dir>/account_save.json khi `path` là một khay chuẩn,
## còn khi `path` là file tùy chỉnh (test cũ) thì tài khoản chỉ ở trong bộ nhớ. Đặt giá trị khác để ép file riêng.
static var account_path: String = ACCOUNT_PATH
## Khay đang chơi (0..4).
static var active_slot: int = 0

static var _booted := false
static var _account: Dictionary = {}
static var _account_source := "<unloaded>"
## File account có nhưng không đọc được (khoá/IO lỗi) → không ghi đè lên nó trong phiên này.
static var _account_unreadable := false
static var _world_data: RefCounted


# ---------- Đường dẫn ----------

static func slot_path(i: int) -> String:
	return root_dir.path_join("slot_%d.json" % clampi(i, 0, SLOT_COUNT - 1))


static func legacy_path() -> String:
	return root_dir.path_join(LEGACY_FILE)


static func backup_path() -> String:
	return root_dir.path_join(BACKUP_FILE)


static func deleted_backup_path(i: int) -> String:
	return root_dir.path_join("slot_%d.deleted.bak.json" % i)


## Chỉ số khay nếu `p` là một file khay chuẩn trong root_dir, ngược lại -1.
static func slot_index_of(p: String) -> int:
	for i: int in SLOT_COUNT:
		if p == slot_path(i):
			return i
	return -1


static func custom_path_mode() -> bool:
	return slot_index_of(path) < 0


## File tài khoản đang dùng; "" = chỉ trong bộ nhớ (chế độ đường dẫn tùy chỉnh của test cũ).
static func account_file() -> String:
	if account_path != ACCOUNT_PATH:
		return account_path
	if custom_path_mode():
		return ""
	return root_dir.path_join(ACCOUNT_FILE)


## Tài khoản có được ghi ra file không (bật lưu + có file tài khoản).
static func account_persistent() -> bool:
	return enabled and not account_file().is_empty()


## Test: chuyển toàn bộ Save v2 sang thư mục `dir` (tạm) và quên trạng thái cũ trong bộ nhớ.
static func configure_root(dir: String) -> void:
	root_dir = dir
	account_path = ACCOUNT_PATH
	active_slot = 0
	path = slot_path(0)
	_booted = false
	_account = {}
	_account_source = "<unloaded>"
	_account_unreadable = false


# ---------- Khởi động + migrate ----------

## Gọi một lần khi mở game (prototype_entry). An toàn khi gọi lại. Không làm gì khi đang tắt lưu hoặc khi
## test đã đặt `path` tùy chỉnh.
static func boot() -> void:
	if not enabled or _booted:
		return
	_booted = true
	if custom_path_mode():
		return
	migrate_v1()
	var acc: Dictionary = account()
	var slot: int = clampi(int(acc.get("active_slot", 0)), 0, SLOT_COUNT - 1)
	if not FileAccess.file_exists(slot_path(slot)):
		for i: int in SLOT_COUNT:
			if FileAccess.file_exists(slot_path(i)):
				slot = i
				break
	active_slot = slot
	path = slot_path(slot)


static func _ensure_boot() -> void:
	if not _booted and enabled and not custom_path_mode():
		boot()


## v1 → v2. Trả {"migrated": bool, "slot": i, "reason": "..."}; gọi lại khi đã migrate xong là no-op.
static func migrate_v1() -> Dictionary:
	var legacy: String = legacy_path()
	if not FileAccess.file_exists(legacy):
		return {"migrated": false, "reason": "no_v1"}
	var text: String = FileAccess.get_file_as_string(legacy)
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	if not (parsed is Dictionary) or (parsed as Dictionary).is_empty():
		# Save v1 hỏng/rỗng: giữ nguyên file, không đụng gì (người chơi/hỗ trợ có thể cứu tay).
		push_warning("[save] Save v1 không đọc được, giữ nguyên %s" % legacy)
		return {"migrated": false, "reason": "v1_unreadable"}
	var data: Dictionary = parsed
	var digest: String = text.sha256_text()
	var acc: Dictionary = account()
	var marker: Dictionary = acc.get("migration", {}) if acc.get("migration", {}) is Dictionary else {}
	var target: int = -1
	if str(marker.get("v1_sha256", "")) == digest and FileAccess.file_exists(slot_path(int(marker.get("slot", 0)))):
		# Lần trước đã chép + ghi account nhưng chưa kịp đổi tên file v1 → chỉ làm nốt bước cuối.
		target = int(marker.get("slot", 0))
	else:
		for i: int in SLOT_COUNT:
			var p: String = slot_path(i)
			if not FileAccess.file_exists(p):
				target = i
				break
			if FileAccess.get_file_as_string(p) == text:
				target = i  # đã chép ở lần chạy bị ngắt trước
				break
		if target < 0:
			push_warning("[save] Đủ 5 khay, chưa migrate được save v1 (giữ nguyên %s)" % legacy)
			return {"migrated": false, "reason": "no_free_slot"}
		if FileAccess.get_file_as_string(slot_path(target)) != text:
			if not _write_atomic(slot_path(target), text):
				return {"migrated": false, "reason": "write_slot_failed"}
		var check: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(target)))
		if not (check is Dictionary) or check != data:
			push_warning("[save] Bản chép khay %d không khớp save v1 — giữ nguyên v1" % target)
			return {"migrated": false, "reason": "verify_failed"}
		var roster: Dictionary = acc["roster_summary"]
		roster[str(target)] = summarize(data)
		_bump_resonance(acc, data)
		var slot_daily: Variant = data.get("daily", {})
		if not acc.has("daily") and slot_daily is Dictionary and not (slot_daily as Dictionary).is_empty():
			acc["daily"] = _daily_account_part(slot_daily)
		if not FileAccess.file_exists(slot_path(int(acc.get("active_slot", 0)))) or roster.size() == 1:
			acc["active_slot"] = target
		acc["migration"] = {"v1_sha256": digest, "slot": target, "at": Time.get_datetime_string_from_system()}
		if not save_account():
			return {"migrated": false, "reason": "write_account_failed"}
	# Bước cuối: đổi tên v1 → .v1.bak.json (dữ liệu vẫn còn nguyên trong bản sao lưu).
	var bak: String = backup_path()
	if FileAccess.file_exists(bak) and FileAccess.get_file_as_string(bak) != text:
		bak = root_dir.path_join("prototype_save.v1.bak.%d.json" % int(Time.get_unix_time_from_system()))
	var err: int = DirAccess.rename_absolute(ProjectSettings.globalize_path(legacy), ProjectSettings.globalize_path(bak))
	if err != OK:
		push_warning("[save] Chưa đổi tên được save v1 (%d) — lần sau làm tiếp" % err)
	print("[save] migrate v1 → khay %d (sao lưu: %s)" % [target, bak.get_file()])
	return {"migrated": true, "slot": target, "backup": bak}


# ---------- Save của nhân vật đang chơi (API cũ, giữ nguyên hành vi) ----------

static func exists() -> bool:
	_ensure_boot()
	return enabled and FileAccess.file_exists(path)


static func save(data: Dictionary) -> void:
	if not enabled:
		return
	_ensure_boot()
	data["version"] = VERSION
	data["saved_at"] = Time.get_datetime_string_from_system()
	# Ghi file tạm rồi đổi tên: tắt app giữa chừng không làm hỏng save cũ.
	if not _write_atomic(path, JSON.stringify(data, "\t")):
		return
	_after_slot_saved(data)


static func load_data() -> Dictionary:
	if not exists():
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	_quarantine(path, text)
	return {}


## Xoá save của nhân vật đang chơi ("Chơi lại từ đầu" / test dọn file tạm). Khay chuẩn: giữ bản sao
## slot_<i>.deleted.bak.json và gỡ khỏi roster.
static func wipe() -> void:
	if not FileAccess.file_exists(path):
		return
	var i: int = slot_index_of(path)
	if i >= 0 and enabled:
		delete_slot(i, true)  # chơi lại ngay trong khay này
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# ---------- Khay ----------

## Số khay dùng được: 5 (Save v2) hoặc 1 (đường dẫn tùy chỉnh của test cũ).
static func slot_capacity() -> int:
	return 1 if custom_path_mode() else SLOT_COUNT


## Chọn khay để chơi/tạo mới: `path` trỏ sang slot_<i>.json. active_slot chỉ được ghi vào account khi khay đã
## có file (khay mới ghi ở lần save đầu tiên) → thoát giữa màn tạo nhân vật không làm mất khay đang chơi.
static func select_slot(i: int) -> void:
	_ensure_boot()
	if custom_path_mode():
		return
	active_slot = clampi(i, 0, SLOT_COUNT - 1)
	path = slot_path(active_slot)
	if account_persistent() and FileAccess.file_exists(path):
		var acc: Dictionary = account()
		if int(acc.get("active_slot", -1)) != active_slot:
			acc["active_slot"] = active_slot
			save_account()


static func slot_used(i: int) -> bool:
	if custom_path_mode():
		return i == 0 and enabled and FileAccess.file_exists(path)
	return i >= 0 and i < SLOT_COUNT and FileAccess.file_exists(slot_path(i))


## [{index, used, active, class, name, level, realm_index, region, weapon, saved_at}] cho từng khay.
static func list_slots() -> Array[Dictionary]:
	_ensure_boot()
	var out: Array[Dictionary] = []
	var roster: Dictionary = account().get("roster_summary", {})
	for i: int in slot_capacity():
		var entry: Dictionary = {"index": i, "used": slot_used(i), "active": i == active_slot or custom_path_mode()}
		if entry["used"]:
			var summary: Variant = roster.get(str(i), null)
			if not (summary is Dictionary) or (summary as Dictionary).is_empty():
				var file: String = path if custom_path_mode() else slot_path(i)
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
				summary = summarize(parsed) if parsed is Dictionary else {"class": "rogue", "level": 1}
			entry.merge(summary as Dictionary)
		out.append(entry)
	return out


static func used_slot_count() -> int:
	var n: int = 0
	for i: int in slot_capacity():
		n += int(slot_used(i))
	return n


## Khay trống đầu tiên, -1 nếu đã đủ.
static func first_empty_slot() -> int:
	_ensure_boot()
	for i: int in slot_capacity():
		if not slot_used(i):
			return i
	return -1


## Xoá ĐÚNG khay `i` (UI phải hỏi xác nhận trước). File được đổi tên thành slot_<i>.deleted.bak.json để còn
## cứu được; roster bỏ khay đó; Cộng Hưởng đã đạt vẫn giữ (vĩnh viễn). Trả true nếu đã xoá.
static func delete_slot(i: int, keep_active: bool = false) -> bool:
	if not enabled or i < 0 or i >= SLOT_COUNT:
		return false
	if custom_path_mode():
		if i != 0 or not FileAccess.file_exists(path):
			return false
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return true
	var p: String = slot_path(i)
	if not FileAccess.file_exists(p):
		return false
	var bak: String = ProjectSettings.globalize_path(deleted_backup_path(i))
	if FileAccess.file_exists(deleted_backup_path(i)):
		DirAccess.remove_absolute(bak)
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(p), bak) != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var acc: Dictionary = account()
	(acc["roster_summary"] as Dictionary).erase(str(i))
	if active_slot == i and not keep_active:
		for k: int in SLOT_COUNT:
			if FileAccess.file_exists(slot_path(k)):
				active_slot = k
				break
		path = slot_path(active_slot)
	acc["active_slot"] = active_slot
	save_account()
	return true


## Ghi một save tải từ đám mây vào khay TRỐNG. Không bao giờ ghi đè khay đang có nhân vật.
static func import_slot(i: int, data: Dictionary) -> bool:
	if not enabled or custom_path_mode() or i < 0 or i >= SLOT_COUNT or slot_used(i) or data.is_empty():
		return false
	if not _write_atomic(slot_path(i), JSON.stringify(data, "\t")):
		return false
	var acc: Dictionary = account()
	(acc["roster_summary"] as Dictionary)[str(i)] = summarize(data)
	_bump_resonance(acc, data)
	if not slot_used(active_slot):
		active_slot = i
		path = slot_path(i)
		acc["active_slot"] = i
	save_account()
	return true


## Thẻ tóm tắt một save (hiển thị ở màn Khay Nhân Vật).
static func summarize(data: Dictionary) -> Dictionary:
	var stats: Dictionary = data.get("stats", {}) if data.get("stats", {}) is Dictionary else {}
	var weapon_id: String = ""
	var equipped: Variant = stats.get("equipped", {})
	if equipped is Dictionary and (equipped as Dictionary).get("weapon") is Dictionary:
		weapon_id = str(equipped["weapon"].get("id", ""))
	return {
		"class": str(stats.get("character_id", "rogue")), "name": str(stats.get("player_name", "")),
		"level": int(stats.get("level", 1)), "realm_index": int(stats.get("realm_index", 0)),
		"region": region_of(data.get("world_position", [])), "weapon": weapon_id,
		"saved_at": str(data.get("saved_at", "")),
	}


## Id vùng chứa vị trí đã lưu ("r0_village" nếu không xác định).
static func region_of(coords: Variant) -> String:
	if not (coords is Array) or (coords as Array).size() != 3:
		return "r0_village"
	if _world_data == null:
		_world_data = WorldData.new()
	var ground := Vector2(float(coords[0]), float(coords[2]))
	var fallback: String = "r0_village"
	for id: String in _world_data.region_ids():
		if _world_data.region_bounds(id).has_point(ground):
			if id != "r0_village":
				return id
			fallback = id
	return fallback


static func region_display_name(id: String) -> String:
	if _world_data == null:
		_world_data = WorldData.new()
	return _world_data.region_name(id)


# ---------- Tài khoản ----------

static func _default_account() -> Dictionary:
	return {"version": ACCOUNT_VERSION, "active_slot": 0, "roster_summary": {}, "shared_stash": [],
		"account_resonance": {"levels": {}}}


## Dữ liệu tài khoản (đọc file một lần, sau đó giữ trong bộ nhớ). Luôn có đủ khóa mặc định.
static func account() -> Dictionary:
	var source: String = account_file() if enabled else ""
	if source != _account_source:
		_account_source = source
		_account = _default_account()
		_account_unreadable = false
		if not source.is_empty() and FileAccess.file_exists(source):
			var text: String = FileAccess.get_file_as_string(source)
			var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
			if text.is_empty() and FileAccess.get_open_error() != OK:
				push_warning("[save] Không đọc được %s — tạm không ghi đè" % source)
				_account_unreadable = true
			elif parsed is Dictionary:
				_account.merge(parsed, true)
			else:
				_quarantine(source, text)
		_normalize_account(_account)
	return _account


static func _normalize_account(acc: Dictionary) -> void:
	if not (acc.get("roster_summary") is Dictionary):
		acc["roster_summary"] = {}
	if not (acc.get("shared_stash") is Array):
		acc["shared_stash"] = []
	var res: Variant = acc.get("account_resonance")
	if not (res is Dictionary) or not ((res as Dictionary).get("levels") is Dictionary):
		acc["account_resonance"] = {"levels": {}}
	acc["active_slot"] = clampi(int(acc.get("active_slot", 0)), 0, SLOT_COUNT - 1)


static func account_get(key: String, default: Variant = null) -> Variant:
	return account().get(key, default)


## Đặt một khóa tài khoản và ghi ngay (agent khác dùng cho codex_bonuses / achievements_account...).
static func account_set(key: String, value: Variant) -> bool:
	account()[key] = value
	return save_account()


## Ghi account ra file (tmp + đổi tên). Chế độ trong bộ nhớ: luôn true.
static func save_account() -> bool:
	var file: String = account_file()
	if not enabled or file.is_empty():
		return true
	if _account_unreadable:
		return false
	var acc: Dictionary = account()
	acc["version"] = ACCOUNT_VERSION
	acc["saved_at"] = Time.get_datetime_string_from_system()
	return _write_atomic(file, JSON.stringify(acc, "\t"))


static func _after_slot_saved(data: Dictionary) -> void:
	if not account_persistent():
		return
	var i: int = slot_index_of(path)
	var acc: Dictionary = account()
	(acc["roster_summary"] as Dictionary)[str(i)] = summarize(data)
	acc["active_slot"] = i
	_bump_resonance(acc, data)
	var slot_daily: Variant = data.get("daily", null)
	if slot_daily is Dictionary and not (slot_daily as Dictionary).is_empty():
		acc["daily"] = _daily_account_part(slot_daily)
	save_account()


# ---------- Dữ liệu 7 ngày dùng chung tài khoản ----------

static func _daily_account_part(slot_daily: Dictionary) -> Dictionary:
	var part: Dictionary = slot_daily.duplicate(true)
	for key: String in DAILY_SLOT_KEYS:
		part.erase(key)
	return part


## Khối "daily" để nạp cho nhân vật đang chơi: phần chung lấy từ account (nếu có), phần riêng
## (DAILY_SLOT_KEYS) lấy từ save khay. Save khay cũ có "daily" mà account chưa có → dùng của khay
## (lần lưu kế tiếp tự đẩy lên account, không mất ngày/quà đã nhận). Chế độ đường dẫn tùy chỉnh: y như cũ.
static func daily_for_slot(slot_daily: Variant) -> Dictionary:
	var own: Dictionary = slot_daily if slot_daily is Dictionary else {}
	if not account_persistent():
		return own
	var shared: Variant = account().get("daily", null)
	if not (shared is Dictionary) or (shared as Dictionary).is_empty():
		return own
	var merged: Dictionary = (shared as Dictionary).duplicate(true)
	for key: String in DAILY_SLOT_KEYS:
		if own.has(key):
			merged[key] = own[key]
		else:
			merged.erase(key)
	return merged


# ---------- Cộng Hưởng Toàn Tài Khoản ----------

static func _bump_resonance(acc: Dictionary, data: Dictionary) -> void:
	var stats: Dictionary = data.get("stats", {}) if data.get("stats", {}) is Dictionary else {}
	var cls: String = str(stats.get("character_id", ""))
	if cls.is_empty():
		return
	var levels: Dictionary = acc["account_resonance"]["levels"]
	levels[cls] = maxi(int(levels.get(cls, 0)), int(stats.get("level", 1)))


## {lớp: cấp cao nhất từng đạt} của tài khoản ({} khi tài khoản chỉ trong bộ nhớ/tắt lưu).
static func resonance_levels() -> Dictionary:
	if not account_persistent():
		return {}
	return (account()["account_resonance"]["levels"] as Dictionary)


## Tổng cộng hưởng từ bảng {lớp: cấp}: {"atk_percent", "hp_percent", "crit", "classes"}. Chỉ tính lớp hợp lệ.
static func resonance_totals(levels: Dictionary) -> Dictionary:
	var out: Dictionary = {"atk_percent": 0.0, "hp_percent": 0.0, "crit": 0.0, "classes": 0}
	for cls: Variant in levels:
		if not CharacterDB.exists(str(cls)):
			continue
		var lv: int = int(levels[cls])
		var counted := false
		for milestone: Array in RESONANCE_MILESTONES:
			if lv >= int(milestone[0]):
				out[milestone[1]] = float(out[milestone[1]]) + float(milestone[2])
				counted = true
		out["classes"] = int(out["classes"]) + int(counted)
	return out


# ---------- Ghi file an toàn ----------

static func _write_atomic(target: String, text: String) -> bool:
	var tmp: String = target + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Không ghi được save: %s" % FileAccess.get_open_error())
		return false
	f.store_string(text)
	f.close()
	var err: int = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(target))
	if err != OK:
		push_warning("Không đổi tên được %s (%d)" % [tmp, err])
		return false
	return true


## File hỏng: giữ một bản sao <file>.corrupt.bak trước khi game có thể ghi đè.
static func _quarantine(file: String, text: String) -> void:
	if text.strip_edges().is_empty():
		return
	var copy: String = file + ".corrupt.bak"
	if FileAccess.file_exists(copy) and FileAccess.get_file_as_string(copy) == text:
		return
	var f := FileAccess.open(copy, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
	push_warning("[save] %s hỏng — đã sao lưu sang %s" % [file, copy.get_file()])
