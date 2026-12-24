extends Node
## LiveOps (Đợt C2, client): Đột Biến Tuần, cloud save, bảng xếp hạng, hộp thư, tải bóng ma.
## Mọi việc mạng đi qua net_client.gd và chạy nền (await), không bao giờ chặn khung hình hay màn tải.
## Không mạng (hoặc test, xem NetClient.live_allowed): luật tuần dùng công thức cục bộ, kỷ lục lưu cục bộ, không popup nào.
## Không class_name: preload("res://prototype/net/liveops.gd").
##
## Khoá save "liveops" (theo khay) — thiếu khoá = mặc định:
##   {best: {rift_week: {week_id, score, duration_s}, spire: {week_id, floor, best_ever}},
##    ghost_day, cosmetics: [], mut_cache: {week_id, seed, rules}, cloud: {base, saved_unix}, arena: {wins, losses}}
## Thiết bị/phiên ở mức tài khoản (net_client.gd, khoá tài khoản "liveops_net").

const Week := preload("res://prototype/net/week.gd")
const NetClient := preload("res://prototype/net/net_client.gd")
const AccountSync := preload("res://prototype/net/account_sync.gd")
const POOL_PATH := "res://data/liveops/mutators.json"
const PUSH_INTERVAL := 60.0
const BOARDS: Array[String] = ["rift_week", "spire"]
const BOARD_NAMES := {"rift_week": "Rạn Nứt Tuần", "spire": "Tháp Aether"}
const COSMETIC_PREFIXES: Array[String] = ["avatar_frame_", "aura_", "outfit_", "title_"]

static var _pool: Array = []
## Luật tuần lấy từ server (đã kiểm hợp lệ) — {week_id, seed, rules, ends_at}.
static var _server: Dictionary = {}

signal cloud_conflict(info: Dictionary)
signal mail_received(mail: Array)
signal slots_restored(count: int)

var game: Node
var net: Node
var state: Dictionary = {}
var _last_push_ms: int = -1000000
var _push_scheduled: bool = false
var _pushing: bool = false
var _account_busy: bool = false
var _conflict_open: bool = false
## Gọi khi có xung đột (test thay bằng hàm ghi nhận). Mặc định mở popup.
var conflict_handler: Callable = Callable()


# ======================================================================================
# Đột Biến Tuần (static: dùng được cả khi chưa có node)
# ======================================================================================

static func pool() -> Array:
	if _pool.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(POOL_PATH))
		if parsed is Array:
			_pool = parsed
	return _pool


## Công thức contract: A = (y*53 + w) % N; B = (y*53 + w + 7) % N, trùng A thì (B+1) % N.
static func pick_indices(iso_year: int, iso_week: int, n: int) -> Array[int]:
	if n <= 0:
		return []
	var base: int = iso_year * 53 + iso_week
	var a: int = base % n
	var b: int = (base + 7) % n
	if b == a:
		b = (b + 1) % n
	return [a, b]


static func mutators_for_week(iso_year: int, iso_week: int) -> Dictionary:
	var list: Array = pool()
	var rules: Array = []
	for index: int in pick_indices(iso_year, iso_week, list.size()):
		rules.append(list[index])
	return {"week_id": Week.format_week_id(iso_year, iso_week), "seed": Week.seed_of(iso_year, iso_week),
		"rules": rules, "ends_at": Week.week_ends_at(iso_year, iso_week), "source": "local"}


static func fallback_mutators(unix: int = -1) -> Dictionary:
	var w: Dictionary = Week.iso_week_of(unix if unix >= 0 else Week.now_unix())
	return mutators_for_week(int(w["iso_year"]), int(w["iso_week"]))


## Nhận phản hồi GET /api/mutator/current (hoặc bản cache). Trả false nếu dữ liệu không hợp lệ.
static func set_server_mutators(res: Dictionary) -> bool:
	var week_id: String = str(res.get("week_id", ""))
	var rules: Variant = res.get("rules")
	if Week.parse_week_id(week_id).is_empty() or not (rules is Array) or (rules as Array).size() != 2:
		return false
	for rule: Variant in rules:
		if not (rule is Dictionary) or str((rule as Dictionary).get("id", "")).is_empty() \
				or not ((rule as Dictionary).get("effects", {}) is Dictionary):
			return false
	_server = {"week_id": week_id, "seed": int(res.get("seed", 0)), "rules": (rules as Array).duplicate(true),
		"ends_at": int(res.get("ends_at", 0)), "source": "server"}
	return true


static func clear_server_cache() -> void:
	_server = {}


## Luật tuần hiện tại: bản server nếu đã tải (và đúng tuần này), không thì công thức cục bộ.
static func current_mutators(unix: int = -1) -> Dictionary:
	var t: int = unix if unix >= 0 else Week.now_unix()
	var week_id: String = Week.week_id_of(t)
	if not _server.is_empty() and str(_server.get("week_id", "")) == week_id:
		return _server.duplicate(true)
	return fallback_mutators(t)


static func rule_names(rules: Array) -> String:
	var names: Array[String] = []
	for rule: Variant in rules:
		if rule is Dictionary:
			names.append(Loc.t(str((rule as Dictionary).get("name", (rule as Dictionary).get("id", "")))))
	return " · ".join(PackedStringArray(names))


## "Đột Biến Tuần: Hỏa Bạo x2.5 · Quái Tự Nổ"
static func mutators_line(info: Dictionary = {}) -> String:
	var data: Dictionary = info if not info.is_empty() else current_mutators()
	return Loc.t("Đột Biến Tuần: %s") % rule_names(data.get("rules", []))


# ======================================================================================
# Node
# ======================================================================================

func setup(host: Node, client: Node = null) -> void:
	game = host
	if client != null:
		net = client
	else:
		net = NetClient.new()
		net.name = "NetClient"
		add_child(net)
	net.queue_item_done.connect(_on_queue_item_done)
	if state.is_empty():
		restore({})


static func default_state() -> Dictionary:
	return {"best": {"rift_week": {"week_id": "", "score": 0, "duration_s": 0}, "spire": {"week_id": "", "floor": 0, "best_ever": 0}},
		"ghost_day": "", "cosmetics": [], "mut_cache": {}, "cloud": {"base": 0, "saved_unix": 0},
		"arena": {"wins": 0, "losses": 0}}


func restore(data: Variant) -> void:
	state = default_state()
	var d: Dictionary = data if data is Dictionary else {}
	for key: String in state:
		var value: Variant = d.get(key)
		if value == null or typeof(value) != typeof(state[key]):
			continue
		if value is Dictionary and state[key] is Dictionary:
			(state[key] as Dictionary).merge((value as Dictionary).duplicate(true), true)
		else:
			state[key] = value.duplicate(true) if value is Array else value
	# Bản cache luật tuần của khay: dùng lại nếu vẫn đúng tuần (server từng trả).
	var cache: Dictionary = state["mut_cache"]
	if not cache.is_empty() and str(cache.get("week_id", "")) == Week.current_week_id():
		set_server_mutators(cache)


## Gọi trong _save_game: đánh dấu thời điểm lưu (updated_at của cloud save).
func to_save() -> Dictionary:
	(state["cloud"] as Dictionary)["saved_unix"] = Week.now_unix()
	return state.duplicate(true)


func online() -> bool:
	return net != null and net.online()


# ---------- Khởi động: đồng bộ nền ----------

## Chạy nền sau khi boot (không chặn). Offline: thoát ngay, không popup, không ghi gì.
func boot_sync() -> void:
	if not online():
		return
	if Release.feature("rift_weekly"):
		await refresh_mutators()
	await cloud_check()
	await fetch_mail()
	await maybe_upload_ghost()


func refresh_mutators() -> void:
	var res: Dictionary = await net.api("GET", "/api/mutator/current", null, false)
	if bool(res.get("ok", false)) and set_server_mutators(res):
		state["mut_cache"] = {"week_id": _server["week_id"], "seed": _server["seed"], "rules": _server["rules"],
			"ends_at": _server["ends_at"]}


# ---------- Cloud save ----------

func _slot() -> int:
	return maxi(0, SaveSystem.slot_index_of(SaveSystem.path))


## Quyết định khi so bản máy với bản đám mây (thuần, test được).
##   local_unix: lúc lưu bản máy; base: updated_at server lần đồng bộ gần nhất; server: updated_at trên server.
## Server có bản máy này chưa từng thấy → LUÔN hỏi, kể cả khi bản máy mới hơn: máy mới vừa khôi phục tài khoản rồi
## tạo nhân vật mới sẽ có giờ lưu mới hơn, tự tải lên là mất bản cũ.
## → {action: "upload" | "none" | "ask", newer: "local" | "cloud"}
static func decide(local_unix: int, base: int, server_updated_at: int, server_has_data: bool) -> Dictionary:
	if not server_has_data or server_updated_at <= 0:
		return {"action": "upload", "newer": "local"}
	if server_updated_at <= base:
		return {"action": "upload" if local_unix > base else "none", "newer": "local"}
	if local_unix == server_updated_at:
		return {"action": "none", "newer": "local"}
	return {"action": "ask", "newer": "local" if local_unix > server_updated_at else "cloud"}


## Save ~375 KB (nhân vật cấp 100) vượt giới hạn 256 KB của server → gửi bản nén gzip (~23 KB).
static func pack_save(data: Dictionary) -> Dictionary:
	return {"gz": Marshalls.raw_to_base64(JSON.stringify(data).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))}


const Release := preload("res://prototype/rpg/release_gate.gd")
const NEWER_SAVE_TEXT := "Bản lưu trên đám mây thuộc phiên bản game mới hơn. Hãy cập nhật game trên cửa hàng để chơi tiếp; bản lưu đó vẫn an toàn."
## Khay có bản lưu mây mới hơn app đang chạy (không đẩy đè lên).
var _newer_slots: Dictionary = {}
const UNPACK_MAX := 16 * 1024 * 1024


## Bản nén hoặc bản thường → Dictionary save; hỏng → {}.
static func unpack_save(value: Variant) -> Dictionary:
	if not (value is Dictionary):
		return {}
	var d: Dictionary = value
	if not d.has("gz"):
		return d
	var raw: PackedByteArray = Marshalls.base64_to_raw(str(d["gz"]))
	if raw.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw.decompress_dynamic(UNPACK_MAX, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	return parsed if parsed is Dictionary else {}


func cloud_check() -> void:
	if not online() or not SaveSystem.enabled:
		return
	var slot: int = _slot()
	var res: Dictionary = await net.api("GET", "/api/save?slot=%d" % slot)
	if not bool(res.get("ok", false)):
		return
	var server_at: int = int(res.get("updated_at", 0))
	var cloud: Dictionary = state["cloud"]
	if net.was_pushed(slot, server_at):
		net.set_known(slot, server_at)  # chính máy này gửi, chưa kịp nhận trả lời (vd. lúc thoát game)
	var decision: Dictionary = decide(int(cloud.get("saved_unix", 0)), net.known_at(slot), server_at, res.get("data") is Dictionary)
	match str(decision["action"]):
		"upload":
			await push_save(server_at)
		"none":
			net.set_known(slot, server_at)
		"ask":
			_raise_conflict(res.get("data"), server_at)


## Gọi sau mỗi lần lưu khay: đẩy lên đám mây tối đa 1 lần / 60 s (dồn lần sau vào hẹn giờ).
func note_saved() -> void:
	if not online() or not SaveSystem.enabled:
		return
	var wait: float = PUSH_INTERVAL - float(Time.get_ticks_msec() - _last_push_ms) / 1000.0
	if wait <= 0.0:
		push_save()
	elif not _push_scheduled and is_inside_tree():
		_push_scheduled = true
		get_tree().create_timer(wait, true).timeout.connect(func() -> void:
			_push_scheduled = false
			push_save())


## Thoát game: đẩy ngay (không đợi kết quả).
func on_quit() -> void:
	if online() and SaveSystem.enabled:
		push_account()
		push_save()
	if net != null and net.has_method("flush_analytics"):
		net.flush_analytics(true)  # Analytics (Đợt D)


func push_save(force_base: int = -1) -> Dictionary:
	if not online() or _pushing or _conflict_open or _newer_slots.has(_slot()):
		return {"ok": false}
	var data: Dictionary = SaveSystem.load_data()
	if data.is_empty():
		return {"ok": false}
	_pushing = true
	_last_push_ms = Time.get_ticks_msec()
	var updated_at: int = int(((data.get("liveops", {}) as Dictionary).get("cloud", {}) as Dictionary).get("saved_unix", 0)) \
		if data.get("liveops") is Dictionary else 0
	if updated_at <= 0:
		updated_at = Week.now_unix()
	var slot: int = _slot()
	var base: int = force_base if force_base >= 0 else net.known_at(slot)
	net.note_pushed(slot, updated_at)
	var res: Dictionary = await net.api_write("POST", "/api/save",
		{"slot": slot, "updated_at": updated_at, "base_updated_at": base, "data": pack_save(data)}, "save:%d" % slot)
	_pushing = false
	_handle_save_result(res, slot)
	push_account()
	return res


func _handle_save_result(res: Dictionary, slot: int = -1) -> void:
	if slot < 0:
		slot = _slot()
	if bool(res.get("ok", false)):
		net.set_known(slot, int(res.get("updated_at", 0)))
	elif int(res.get("code", 0)) == 409 and str(res.get("error", "")) == "conflict":
		var server_at: int = int(res.get("server_updated_at", 0))
		if net.was_pushed(slot, server_at):
			var retry: bool = server_at > net.known_at(slot)
			net.set_known(slot, server_at)
			if retry and slot == _slot():
				push_save()
			return
		if slot == _slot():
			_raise_conflict(res.get("server_data"), server_at)


func _on_queue_item_done(key: String, res: Dictionary) -> void:
	if key.begins_with("save:"):
		_handle_save_result(res, int(key.trim_prefix("save:")))


# ---------- Phần tài khoản (Rương Chung, trang phục, quyền Mùa, 7 Ngày...) ----------

## Chỉ gọi ở menu chính (chưa vào game): trong game, 7 Ngày/Mùa đang nằm trong bộ nhớ và sẽ ghi đè bản vừa gộp.
func account_sync() -> void:
	if not online() or _account_busy or not SaveSystem.account_persistent() or game != null and game.get("char_stats") != null:
		return
	_account_busy = true
	var slot: int = AccountSync.CLOUD_SLOT
	var res: Dictionary = await net.api("GET", "/api/save?slot=%d" % slot)
	if bool(res.get("ok", false)):
		var server_at: int = int(res.get("updated_at", 0))
		if net.was_pushed(slot, server_at):
			net.set_known(slot, server_at)
		var cloud: Dictionary = unpack_save(res.get("data"))
		if Release.newer_save(cloud):
			_newer_slots[slot] = true
			_account_busy = false
			return
		if not cloud.is_empty() and server_at > net.known_at(slot):
			var local: Dictionary = AccountSync.snapshot()
			var unchanged: bool = AccountSync.digest(local) == net.sync_hash(slot)
			if AccountSync.apply(cloud if unchanged else AccountSync.merge(local, cloud)):
				net.set_known(slot, server_at)
				net.set_sync_hash(slot, AccountSync.digest(cloud))
	_account_busy = false
	await push_account()


## Đẩy phần tài khoản nếu có thay đổi. Server có bản lạ → 409: bỏ qua, lần vào menu sau sẽ gộp.
func push_account() -> void:
	if not online() or _account_busy or _newer_slots.has(AccountSync.CLOUD_SLOT) or not SaveSystem.account_persistent():
		return
	var slot: int = AccountSync.CLOUD_SLOT
	var data: Dictionary = AccountSync.snapshot()
	var digest: String = AccountSync.digest(data)
	if data.is_empty() or digest == net.sync_hash(slot):
		return
	_account_busy = true
	var at: int = maxi(Week.now_unix(), net.known_at(slot) + 1)
	net.note_pushed(slot, at)
	var res: Dictionary = await net.api("POST", "/api/save",
		{"slot": slot, "updated_at": at, "base_updated_at": net.known_at(slot), "data": pack_save(data.merged({"release": Release.version()}))})
	_account_busy = false
	if bool(res.get("ok", false)):
		net.set_known(slot, int(res.get("updated_at", 0)))
		net.set_sync_hash(slot, digest)
	elif int(res.get("code", 0)) == 409 and net.was_pushed(slot, int(res.get("server_updated_at", 0))) \
			and int(res.get("server_updated_at", 0)) > net.known_at(slot):
		net.set_known(slot, int(res["server_updated_at"]))
		await push_account()


func _raise_conflict(server_data: Variant, server_at: int) -> void:
	var cloud_data: Dictionary = unpack_save(server_data)
	if Release.newer_save(cloud_data):
		_block_newer_save(_slot())
		return
	var info: Dictionary = {"local": SaveSystem.load_data(), "cloud": cloud_data, "server_updated_at": server_at,
		"local_unix": int((state["cloud"] as Dictionary).get("saved_unix", 0))}
	cloud_conflict.emit(info)
	if conflict_handler.is_valid():
		conflict_handler.call(info)
		return
	if game == null or game.get("popup_layer") == null or cloud_data.is_empty():
		return
	_conflict_open = true
	var popup: ModalPopup = preload("res://prototype/ui/cloud_save_conflict_popup.gd").open(game.popup_layer, info,
		func() -> void:
			_conflict_open = false
			keep_local(server_at),
		func() -> void:
			_conflict_open = false
			use_cloud(cloud_data, server_at))
	popup.closed.connect(func() -> void: _conflict_open = false)


## "Giữ bản máy": ghi đè đám mây bằng bản máy.
## Bản trên mây do phiên bản game mới hơn ghi: không tải về, không ghi đè; nhắc cập nhật một lần.
func _block_newer_save(slot: int) -> void:
	if _newer_slots.has(slot):
		return
	_newer_slots[slot] = true
	if game == null or game.get("popup_layer") == null:
		return
	var popup := ModalPopup.open(game.popup_layer, "Cần cập nhật game", 760)
	popup.name = "NewerSavePopup"
	var text := Label.new()
	text.text = NEWER_SAVE_TEXT
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.body.add_child(text)
	popup.add_action("Đóng", Callable(), true)


func keep_local(server_at: int) -> void:
	push_save(server_at)


## "Dùng bản đám mây": ghi bản đám mây vào khay rồi nạp lại màn chơi.
func use_cloud(cloud_data: Dictionary, server_at: int) -> void:
	var data: Dictionary = cloud_data.duplicate(true)
	var lo: Dictionary = data.get("liveops", {}) if data.get("liveops") is Dictionary else {}
	lo["cloud"] = {"base": server_at, "saved_unix": server_at}
	net.set_known(_slot(), server_at)
	data["liveops"] = lo
	SaveSystem.save(data)
	if game != null and game.is_inside_tree():
		game.set("_save_pending", true)  # chặn lần lưu đang chờ ghi đè bản vừa nạp
		game.get_tree().paused = false
		game.get_tree().reload_current_scene()


# ---------- Bảng xếp hạng ----------

static func power_of(stats: CharacterStats) -> int:
	if stats == null:
		return 0
	var d: Dictionary = stats.derived()
	return roundi(float(d.hp) * 0.25 + float(d.atk) * 4.0 + float(d.armor) * 1.5 + float(d.crit) * 12.0
		+ float(d.get("dodge", 0.0)) * 8.0 + stats.level * 30.0)


func _class_id() -> String:
	return str(game.char_stats.character_id) if game != null and game.get("char_stats") != null else "rogue"


func _player_name() -> String:
	var n: String = str(game.char_stats.player_name) if game != null and game.get("char_stats") != null else ""
	return n if not n.strip_edges().is_empty() else Loc.t("Lữ Khách")


## Điểm Rạn Nứt Tuần: 1000/phòng + thưởng tốc độ (tối đa 1800). Nằm dưới trần server (5000 + cấp×1000).
static func rift_score(rooms_cleared: int, duration_s: int) -> int:
	return maxi(0, rooms_cleared) * 1000 + maxi(0, 1800 - maxi(0, duration_s))


func local_best(board: String) -> Dictionary:
	var best: Dictionary = (state["best"] as Dictionary).get(board, {})
	return best.duplicate(true)


## Kết thúc ván Rạn Nứt Tuần (completed) → ghi kỷ lục tuần + nộp điểm.
func on_rift_finished(completed: bool, rooms_cleared: int, duration_s: int) -> Dictionary:
	if not completed:
		return {}
	var score: int = rift_score(rooms_cleared, duration_s)
	var week: String = Week.current_week_id()
	var best: Dictionary = (state["best"] as Dictionary)["rift_week"]
	if str(best.get("week_id", "")) != week or score > int(best.get("score", 0)):
		(state["best"] as Dictionary)["rift_week"] = {"week_id": week, "score": score, "duration_s": duration_s}
	return await submit("rift_week", score, duration_s)


## Qua tầng Tháp → kỷ lục tuần (tầng cao nhất tuần này) + nộp điểm khi phá kỷ lục tuần.
func on_spire_floor(floor_number: int, duration_s: int) -> Dictionary:
	var week: String = Week.current_week_id()
	var best: Dictionary = (state["best"] as Dictionary)["spire"]
	best["best_ever"] = maxi(int(best.get("best_ever", 0)), floor_number)
	if str(best.get("week_id", "")) == week and floor_number <= int(best.get("floor", 0)):
		return {}
	best["week_id"] = week
	best["floor"] = floor_number
	return await submit("spire", floor_number, duration_s)


func submit(board: String, score: int, duration_s: int) -> Dictionary:
	if not online() or not Release.feature("leaderboard"):
		return {"ok": false, "offline": true}
	var stats: CharacterStats = game.char_stats if game != null else null
	var body := {"board": board, "class_id": _class_id(), "score": score, "duration_s": duration_s,
		"level": clampi(stats.level if stats != null else 1, 1, 200), "power": power_of(stats), "name": _player_name()}
	return await net.api_write("POST", "/api/leaderboard/submit", body, "lb:%s:%s" % [board, _class_id()])


func fetch_leaderboard(board: String, class_id: String) -> Dictionary:
	return await net.api("GET", "/api/leaderboard/%s/%s?week=%s" % [board, class_id, Week.current_week_id()], null, true)


# ---------- Hộp thư ----------

func fetch_mail() -> Array:
	var res: Dictionary = await net.api("GET", "/api/mail")
	if not bool(res.get("ok", false)) or not (res.get("mail") is Array):
		return []
	var mail: Array = res["mail"]
	if not mail.is_empty():
		mail_received.emit(mail)
		if game != null and game.get("popup_layer") != null:
			_open_mail(mail)
	return mail


func claim_mail(id: String) -> Array[String]:
	var res: Dictionary = await net.api("POST", "/api/mail/claim", {"id": id})
	if not bool(res.get("ok", false)) or not (res.get("rewards") is Array):
		return []
	return grant_rewards(res["rewards"])


## Phần thưởng thư → túi đồ; id chưa có trong game (khung avatar/hào quang…) → danh sách cosmetics của khay.
func grant_rewards(rewards: Array) -> Array[String]:
	var lines: Array[String] = []
	var stats: CharacterStats = game.char_stats if game != null else null
	for value: Variant in rewards:
		if not (value is Dictionary):
			continue
		var id: String = str((value as Dictionary).get("id", ""))
		var qty: int = maxi(1, int((value as Dictionary).get("qty", 1)))
		if id.is_empty():
			continue
		var item: ItemData = ItemDB.get_item(id)
		if item != null and stats != null:
			stats.add_item(item, qty)
			lines.append("%s x%d" % [Loc.t(item.item_name), qty])
			continue
		var cosmetics: Array = state["cosmetics"]
		if id not in cosmetics:
			cosmetics.append(id)
		lines.append(cosmetic_name(id))
	if game != null and game.has_method("_queue_save"):
		game._queue_save()
	return lines


static func cosmetic_name(id: String) -> String:
	# Tên đầy đủ từ data/progression/cosmetics.json; id lạ (server mới hơn client) dùng tên ghép bên dưới.
	var named: Script = load("res://prototype/rpg/cosmetics.gd")
	if named.all_defs().has(id):
		return Loc.t(named.display_name(id))
	if id.begins_with("avatar_frame_"):
		return Loc.t("Khung Avatar %s") % id.trim_prefix("avatar_frame_").to_upper()
	if id.begins_with("aura_"):
		return Loc.t("Hào Quang %s") % id.trim_prefix("aura_").to_upper()
	return id


static func mail_title(mail: Dictionary) -> String:
	var meta: Dictionary = mail.get("meta", {}) if mail.get("meta") is Dictionary else {}
	if str(meta.get("kind", "")) == "leaderboard":
		return Loc.t("Quà Bảng Xếp Hạng Tuần %s") % str(meta.get("week_id", ""))
	return str(mail.get("title", ""))


static func mail_body(mail: Dictionary) -> String:
	var meta: Dictionary = mail.get("meta", {}) if mail.get("meta") is Dictionary else {}
	if str(meta.get("kind", "")) == "leaderboard":
		var tier: String = str(meta.get("tier", "")).trim_prefix("top")
		return Loc.t("Hạng %d/%d (Top %s%%) · %s · %s") % [int(meta.get("rank", 0)), int(meta.get("total", 0)), tier,
			Loc.t(str(BOARD_NAMES.get(str(meta.get("board", "")), str(meta.get("board", ""))))),
			Loc.t(CharacterDB.display_name(str(meta.get("class_id", ""))))]
	return str(mail.get("body", ""))


func _open_mail(mail: Array) -> void:
	var popup := ModalPopup.open(game.popup_layer, "Hộp Thư", 900)
	popup.name = "LiveOpsMailPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	CozyTheme.label_style(popup.title_label, 40, CozyTheme.INK)
	for value: Variant in mail:
		if not (value is Dictionary):
			continue
		var entry: Dictionary = value
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var text := Label.new()
		text.text = "%s\n%s" % [mail_title(entry), mail_body(entry)]
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		CozyTheme.label_style(text, 22, CozyTheme.INK, false, 0)
		row.add_child(text)
		var claim := Button.new()
		claim.text = "Nhận"
		claim.custom_minimum_size = Vector2(160, 64)
		claim.theme_type_variation = &"PrimaryButton"
		var id: String = str(entry.get("id", ""))
		claim.pressed.connect(func() -> void:
			claim.disabled = true
			var lines: Array[String] = await claim_mail(id)
			if is_instance_valid(claim):
				claim.text = "Đã nhận" if not lines.is_empty() else "Lỗi"
			# Đợt D: hiện quà ngay trong thư — dòng chữ HUD nằm dưới lớp tối của popup và tràn qua minimap.
			if not lines.is_empty() and is_instance_valid(text):
				text.text += "\n+ " + ", ".join(PackedStringArray(lines)))
		row.add_child(claim)
		popup.body.add_child(row)
	popup.add_action("Đóng", Callable(), true)


# ---------- Bóng ma ----------

func snapshot() -> Dictionary:
	var stats: CharacterStats = game.char_stats
	var d: Dictionary = stats.derived()
	var equipment: Dictionary = {}
	for slot: String in stats.equipped:
		var entry: Variant = stats.equipped[slot]
		if entry is Dictionary and (entry as Dictionary).get("item") is ItemData:
			equipment[slot] = ((entry as Dictionary)["item"] as ItemData).id
	var schools: Array = []
	for school: String in stats.equipped_martial_arts:
		schools.append(school)
	return {"stats": {"hp": float(d.hp), "atk": float(d.atk), "armor": float(d.armor), "crit": float(d.crit),
			"dodge": float(d.get("dodge", 0.0)), "level": stats.level},
		"equipment": equipment, "schools": schools.slice(0, 2), "name": _player_name()}


## Tải snapshot lên tối đa 1 lần / ngày.
func maybe_upload_ghost() -> Dictionary:
	if not online() or not Release.feature("ghost_arena") or game == null or game.get("char_stats") == null:
		return {}
	var today: String = Week.day_key()
	if str(state.get("ghost_day", "")) == today:
		return {}
	var stats: CharacterStats = game.char_stats
	var res: Dictionary = await net.api_write("POST", "/api/ghost/upload", {"class_id": _class_id(),
		"level": clampi(stats.level, 1, 200), "power": power_of(stats), "snapshot": snapshot()}, "ghost")
	if bool(res.get("ok", false)):
		state["ghost_day"] = today
	return res


## Bóng ma cục bộ khi offline (hoặc server không có ai): chính mình ×0.9–1.1.
func local_ghost(rng: RandomNumberGenerator = null) -> Dictionary:
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var snap: Dictionary = snapshot()
	var stats: Dictionary = snap["stats"]
	for key: String in ["hp", "atk", "armor", "crit", "dodge"]:
		stats[key] = float(stats[key]) * r.randf_range(0.9, 1.1)
	snap["name"] = "Bóng Ma Aether"
	return {"account_hash": "local", "name": "Bóng Ma Aether", "class_id": _class_id(),
		"level": int(game.char_stats.level), "power": roundi(power_of(game.char_stats) * r.randf_range(0.9, 1.1)),
		"snapshot": snap, "local": true}


## Ghép đối thủ: server (±15% lực chiến) → không có / offline thì bóng ma cục bộ.
func match_ghost() -> Dictionary:
	if online():
		var res: Dictionary = await net.api("GET", "/api/ghost/match?power=%d&class_id=%s" % [power_of(game.char_stats), _class_id()])
		if bool(res.get("ok", false)) and res.get("ghost") is Dictionary and ((res["ghost"] as Dictionary).get("snapshot") is Dictionary):
			return res["ghost"]
	elif is_inside_tree():
		await get_tree().process_frame
	return local_ghost()


# ---------- Tài khoản (Cài đặt) ----------

func delete_account() -> Dictionary:
	var res: Dictionary = await net.api("DELETE", "/api/account")
	if bool(res.get("ok", false)):
		net.forget_session(true)
		net.set_opted_out(true)
	return res


func recover_account(code: String) -> Dictionary:
	var res: Dictionary = await net.recover(code)
	if bool(res.get("ok", false)):
		var restored: int = await restore_empty_slots()
		res["restored"] = restored
		res["newer"] = _newer_slots.size()
		if restored > 0:
			slots_restored.emit(restored)
		await account_sync()
		cloud_check()
	return res


## Sau khi khôi phục tài khoản: tải nhân vật trên đám mây về các khay TRỐNG. Khay đang có nhân vật không bị đụng
## tới (vào game khay đó sẽ được hỏi chọn bản). Trả số nhân vật đã tải.
func restore_empty_slots() -> int:
	if not online() or not SaveSystem.enabled or SaveSystem.custom_path_mode():
		return 0
	var count: int = 0
	for slot: int in SaveSystem.SLOT_COUNT:
		if SaveSystem.slot_used(slot):
			continue
		var res: Dictionary = await net.api("GET", "/api/save?slot=%d" % slot)
		var data: Dictionary = unpack_save(res.get("data"))
		if Release.newer_save(data):
			_newer_slots[slot] = true
			continue
		if bool(res.get("ok", false)) and not data.is_empty() and SaveSystem.import_slot(slot, data):
			net.set_known(slot, int(res.get("updated_at", 0)))
			count += 1
	return count


# ---------- Analytics (Đợt D) ----------
## Một cửa ghi sự kiện: liveops.track("rift_run_end", {"rooms": 5, "duration_s": 312, "weekly": true}).
## Danh sách tên/prop hợp lệ: backend/src/analytics.js (EVENT_SCHEMA); tên lạ server bỏ qua.
## Offline: chỉ đệm ≤ 200 sự kiện ở tài khoản, 0 request. Tắt: NetClient.set_analytics_enabled(false).
func track(event_name: String, props: Dictionary = {}) -> void:
	if net != null and net.has_method("track"):
		net.track(event_name, props)
