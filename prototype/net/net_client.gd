extends Node
## Client HTTP DUY NHẤT của LiveOps (Đợt C2). Offline-first:
## - Test/công cụ (--script), headless, --perf, --ui-shots: live_allowed() = false → base_url rỗng, KHÔNG BAO GIỜ chạm server thật.
## - base_url rỗng và không có transport giả → mọi lời gọi trả {ok:false, offline:true} ở khung
##   hình SAU (deferred, không đệ quy đồng bộ), không tạo request nào.
## - Có base URL: HTTPRequest bất đồng bộ, timeout ≤ 6 s, không bao giờ chặn khung hình.
## - Đăng nhập thiết bị ẩn danh: device_id + session_token lưu ở tài khoản (SaveSystem.account_get/set,
##   khoá "liveops_net"). 401 → đăng nhập lại 1 lần rồi gửi lại.
## - Lệnh ghi thất bại vì mạng/5xx vào hàng chờ (tối đa 50, lưu ở tài khoản), gửi bù sau lần gọi thành công kế tiếp.
## - Trạng thái offline là bình thường: không push_error, chỉ print_verbose.
## Không class_name: preload("res://prototype/net/net_client.gd"). Thêm làm node con của prototype_main.
##
## Server thật: hằng BASE_URL. Đổi server (staging) mà không sửa code: project.godot [liveops] base_url="https://..."
##
## Test: gán `transport` = Callable(method: String, url: String, headers: PackedStringArray, body: String)
##   → Dictionary {code: int, body: Variant} (có thể là coroutine). Khi có transport, client coi như online.

const BASE_URL := "https://aether-liveops.sondevgemini.workers.dev"
const SETTING_KEY := "liveops/base_url"
const TIMEOUT := 6.0
const QUEUE_MAX := 50
const ACCOUNT_KEY := "liveops_net"

signal queue_item_done(key: String, result: Dictionary)
signal auth_changed

var base_url: String = ""
## Transport giả (test). Callable rỗng = dùng HTTPRequest thật.
var transport: Callable = Callable()
## Số request đã thực sự gửi đi (test kiểm offline = 0).
var sent_count: int = 0
var _auth_busy: bool = false
var _flushing: bool = false
var _platform: String = "pc"

signal _auth_finished


func _init() -> void:
	if live_allowed():
		base_url = str(ProjectSettings.get_setting(SETTING_KEY, BASE_URL)).strip_edges().trim_suffix("/")
	match OS.get_name():
		"Android":
			_platform = "android"
		"iOS":
			_platform = "ios"
		_:
			_platform = "pc"


## Chỉ game thật được nối server. Chạy bằng `--script` thì SceneTree có gắn script → là test/công cụ.
static func live_allowed() -> bool:
	var loop: MainLoop = Engine.get_main_loop()
	if loop == null or loop.get_script() != null or DisplayServer.get_name() == "headless":
		return false
	var args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	for flag: String in ["--perf", "perf", "--ui-shots", "ui-shots"]:
		if args.has(flag):
			return false
	return true


func online() -> bool:
	return (not base_url.is_empty() or transport.is_valid()) and not opted_out()


## Người chơi đã xoá tài khoản: ngừng mọi kết nối, nếu không lần mở sau sẽ tự lập tài khoản và tải save lên lại.
func opted_out() -> bool:
	return bool(_state().get("opted_out", false))


func set_opted_out(on: bool) -> void:
	var d: Dictionary = _state()
	d["opted_out"] = on
	_store(d)


# ---------- Lưu trạng thái ở tài khoản ----------

func _state() -> Dictionary:
	var value: Variant = SaveSystem.account_get(ACCOUNT_KEY, {})
	var d: Dictionary = (value as Dictionary).duplicate(true) if value is Dictionary else {}
	if not (d.get("queue") is Array):
		d["queue"] = []
	return d


func _store(d: Dictionary) -> void:
	SaveSystem.account_set(ACCOUNT_KEY, d)


func device_id() -> String:
	var d: Dictionary = _state()
	var id: String = str(d.get("device_id", ""))
	if id.length() < 16:
		var crypto := Crypto.new()
		id = crypto.generate_random_bytes(16).hex_encode()
		d["device_id"] = id
		_store(d)
	return id


func session_token() -> String:
	return str(_state().get("session_token", ""))


func recovery_code() -> String:
	return str(_state().get("recovery_code", ""))


func account_id() -> String:
	return str(_state().get("account_id", ""))


func _save_session(token: String, account: String, recovery: String = "") -> void:
	var d: Dictionary = _state()
	if str(d.get("account_id", "")) != account and not str(d.get("account_id", "")).is_empty():
		d["sync"] = {}  # đổi tài khoản: mốc đồng bộ và lệnh chờ của tài khoản cũ không còn đúng
		d["queue"] = []
	d["session_token"] = token
	d["account_id"] = account
	if not recovery.is_empty():
		d["recovery_code"] = recovery
	_store(d)
	auth_changed.emit()


## Quên phiên (sau khi xoá tài khoản). Giữ device_id để lần sau đăng nhập lại thành tài khoản mới.
func forget_session(clear_queue: bool = true) -> void:
	var d: Dictionary = _state()
	d.erase("session_token")
	d.erase("account_id")
	d.erase("recovery_code")
	d.erase("sync")
	if clear_queue:
		d["queue"] = []
	_store(d)
	auth_changed.emit()


# ---------- Mốc đồng bộ cloud save (theo tài khoản + khay) ----------
## known = updated_at mới nhất trên server mà máy này đã thấy; pushed = các mốc máy này đã gửi (kể cả khi chưa nhận
## được trả lời, vd. lúc thoát game). Server có mốc nằm ngoài hai thứ này = bản lưu của máy khác → phải hỏi.
const PUSHED_KEEP := 8


func _sync_of(d: Dictionary, slot: int) -> Dictionary:
	var all: Dictionary = d.get("sync", {}) if d.get("sync") is Dictionary else {}
	var one: Variant = all.get(str(slot), {})
	return one if one is Dictionary else {}


func known_at(slot: int) -> int:
	return int(_sync_of(_state(), slot).get("known", 0))


func was_pushed(slot: int, at: int) -> bool:
	for value: Variant in _sync_of(_state(), slot).get("pushed", []):
		if int(value) == at:
			return true
	return false


## Vân tay nội dung lần đồng bộ gần nhất (phần tài khoản): biết máy này có đổi gì từ đó không.
func sync_hash(slot: int) -> String:
	return str(_sync_of(_state(), slot).get("hash", ""))


func set_sync_hash(slot: int, value: String) -> void:
	var d: Dictionary = _state()
	var all: Dictionary = d.get("sync", {}) if d.get("sync") is Dictionary else {}
	var one: Dictionary = _sync_of(d, slot)
	one["hash"] = value
	all[str(slot)] = one
	d["sync"] = all
	_store(d)


func set_known(slot: int, at: int) -> void:
	_store_sync(slot, at, -1)


func note_pushed(slot: int, at: int) -> void:
	_store_sync(slot, -1, at)


func _store_sync(slot: int, known: int, pushed: int) -> void:
	var d: Dictionary = _state()
	var all: Dictionary = d.get("sync", {}) if d.get("sync") is Dictionary else {}
	var one: Dictionary = _sync_of(d, slot)
	if known >= 0:
		one["known"] = known
	if pushed >= 0:
		var list: Array = one.get("pushed", [])
		list.append(pushed)
		one["pushed"] = list.slice(-PUSHED_KEEP)
	all[str(slot)] = one
	d["sync"] = all
	_store(d)


# ---------- Hàng chờ gửi lại ----------

func queue() -> Array:
	return _state()["queue"]


## Thêm vào hàng chờ; cùng `key` thì thay bản cũ (vd. "save:0" chỉ giữ bản mới nhất). Tối đa QUEUE_MAX.
func enqueue(method: String, path: String, body: Variant, key: String = "") -> void:
	var d: Dictionary = _state()
	var q: Array = d["queue"]
	if not key.is_empty():
		for index in range(q.size() - 1, -1, -1):
			if str((q[index] as Dictionary).get("key", "")) == key:
				q.remove_at(index)
	q.append({"method": method, "path": path, "body": body, "key": key})
	while q.size() > QUEUE_MAX:
		q.pop_front()
	d["queue"] = q
	_store(d)


func _queue_remove_first() -> void:
	var d: Dictionary = _state()
	var q: Array = d["queue"]
	if not q.is_empty():
		q.pop_front()
	d["queue"] = q
	_store(d)


## Gửi bù hàng chờ theo thứ tự; dừng ở lỗi mạng đầu tiên. Lỗi 4xx bỏ mục đó (không gửi lại mãi).
func flush_queue() -> void:
	if _flushing or not online():
		return
	_flushing = true
	var guard: int = 0
	while guard < QUEUE_MAX + 1:
		guard += 1
		var q: Array = queue()
		if q.is_empty():
			break
		var item: Dictionary = q[0]
		var res: Dictionary = await _authed(str(item["method"]), str(item["path"]), item.get("body"))
		if _is_retryable(res):
			break
		_queue_remove_first()
		queue_item_done.emit(str(item.get("key", "")), res)
	_flushing = false


static func _is_retryable(res: Dictionary) -> bool:
	if bool(res.get("offline", false)):
		return true
	var code: int = int(res.get("code", 0))
	return code == 0 or code == 429 or code >= 500  # 429 rate_limited (Đợt D): giữ lại, gửi sau


# ---------- API ----------

## Gọi API (coroutine): `var res: Dictionary = await net.api("GET", "/api/mail")`.
## Trả {ok, code, ...thân JSON} ; offline → {ok:false, offline:true}; lỗi mạng → {ok:false, code:0, error:"network"}.
func api(method: String, path: String, body: Variant = null, auth: bool = true) -> Dictionary:
	if not online():
		await _next_frame()
		return {"ok": false, "offline": true}
	var res: Dictionary
	if auth:
		res = await _authed(method, path, body)
	else:
		res = await _send(method, path, body, false)
	if bool(res.get("ok", false)) and not queue().is_empty():
		flush_queue.call_deferred()
	return res


## Lệnh ghi: thất bại vì mạng/5xx thì vào hàng chờ (key trùng thì thay).
func api_write(method: String, path: String, body: Variant, key: String = "") -> Dictionary:
	var res: Dictionary = await api(method, path, body, true)
	if online() and _is_retryable(res):
		enqueue(method, path, body, key)
	return res


func _authed(method: String, path: String, body: Variant) -> Dictionary:
	var ok_auth: bool = await ensure_session()
	if not ok_auth:
		return {"ok": false, "code": 0, "error": "network"}
	var res: Dictionary = await _send(method, path, body, true)
	if int(res.get("code", 0)) == 401:
		var d: Dictionary = _state()
		d.erase("session_token")
		_store(d)
		if await ensure_session():
			res = await _send(method, path, body, true)
	return res


## Có phiên chưa? Chưa thì POST /api/auth/device. Nhiều lời gọi cùng lúc chỉ đăng nhập một lần.
func ensure_session() -> bool:
	if not online():
		return false
	if not session_token().is_empty():
		return true
	if _auth_busy:
		await _auth_finished
		return not session_token().is_empty()
	_auth_busy = true
	var res: Dictionary = await _send("POST", "/api/auth/device", {"device_id": device_id(), "platform": _platform}, false)
	if bool(res.get("ok", false)) and not str(res.get("session_token", "")).is_empty():
		_save_session(str(res["session_token"]), str(res.get("account_id", "")), str(res.get("recovery_code", "")))
	_auth_busy = false
	_auth_finished.emit()
	return not session_token().is_empty()


## Khôi phục tài khoản bằng mã 8 ký tự (chấp nhận chữ thường/dấu cách/gạch nối như server).
func recover(code: String) -> Dictionary:
	var clean: String = code.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if not online():
		return await api("POST", "/api/auth/recover", null, false)
	var res: Dictionary = await api("POST", "/api/auth/recover", {"recovery_code": clean, "device_id": device_id()}, false)
	if bool(res.get("ok", false)) and not str(res.get("session_token", "")).is_empty():
		_save_session(str(res["session_token"]), str(res.get("account_id", "")), clean)
	return res


func _next_frame() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		await tree.process_frame


func _send(method: String, path: String, body: Variant, with_auth: bool) -> Dictionary:
	var url: String = (base_url if not base_url.is_empty() else "fake://liveops") + path
	var headers := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	if with_auth and not session_token().is_empty():
		headers.append("Authorization: Bearer " + session_token())
	var text: String = "" if body == null else JSON.stringify(body)
	sent_count += 1
	var raw: Dictionary = {}
	if transport.is_valid():
		var out: Variant = await transport.call(method, url, headers, text)
		raw = out if out is Dictionary else {"code": 0}
	else:
		raw = await _http(method, url, headers, text)
	return _normalize(raw)


static func _normalize(raw: Dictionary) -> Dictionary:
	var code: int = int(raw.get("code", 0))
	var parsed: Variant = raw.get("body")
	if parsed is String:
		parsed = JSON.parse_string(parsed) if not (parsed as String).is_empty() else null
	var out: Dictionary = (parsed as Dictionary).duplicate(true) if parsed is Dictionary else {}
	out["code"] = code
	if code == 0:
		out["ok"] = false
		out["error"] = "network"
	elif code < 200 or code >= 300:
		out["ok"] = false
		if not out.has("error"):
			out["error"] = "http_%d" % code
	else:
		out["ok"] = bool(out.get("ok", true))
	return out


func _http(method: String, url: String, headers: PackedStringArray, text: String) -> Dictionary:
	if not is_inside_tree():
		await _next_frame()
		return {"code": 0}
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	http.accept_gzip = true
	add_child(http)
	var verb: int = HTTPClient.METHOD_GET
	match method:
		"POST":
			verb = HTTPClient.METHOD_POST
		"DELETE":
			verb = HTTPClient.METHOD_DELETE
		"PUT":
			verb = HTTPClient.METHOD_PUT
	var err: int = http.request(url, headers, verb, text)
	if err != OK:
		http.queue_free()
		print_verbose("[net] request không gửi được (%d)" % err)
		await _next_frame()
		return {"code": 0}
	var result: Array = await http.request_completed
	http.queue_free()
	if int(result[0]) != HTTPRequest.RESULT_SUCCESS:
		print_verbose("[net] %s %s lỗi mạng (%d)" % [method, url, int(result[0])])
		return {"code": 0}
	var bytes: PackedByteArray = result[3]
	return {"code": int(result[1]), "body": bytes.get_string_from_utf8()}


# ---------- Analytics (Đợt D) ----------
## track(name, props): sự kiện vào bộ đệm ở TÀI KHOẢN (khoá "analytics_buffer", tối đa 200, bỏ cũ nhất),
## gửi lô POST /api/analytics/batch (≤ 50) tối đa 1 lần / 60 s và khi thoát. BASE_URL rỗng → chỉ đệm,
## không request nào. Cờ tài khoản "analytics_enabled" MẶC ĐỊNH TẮT; hỏi một lần ở menu chính, đổi trong Tài Khoản. Đổi cờ → xoá bộ đệm.
## Không dùng hàng chờ ghi chung: bộ đệm chính là hàng chờ gửi lại của analytics.
const ANALYTICS_BUFFER_KEY := "analytics_buffer"
const ANALYTICS_ENABLED_KEY := "analytics_enabled"
const ANALYTICS_ASKED_KEY := "analytics_asked"
const ANALYTICS_MAX := 200
const ANALYTICS_BATCH := 50
const ANALYTICS_INTERVAL := 60.0
var _analytics_last_ms: int = -1000000
var _analytics_busy: bool = false
var _analytics_scheduled: bool = false


static func analytics_enabled() -> bool:
	return bool(SaveSystem.account_get(ANALYTICS_ENABLED_KEY, false))


static func set_analytics_enabled(on: bool) -> void:
	SaveSystem.account_set(ANALYTICS_ENABLED_KEY, on)
	SaveSystem.account_set(ANALYTICS_ASKED_KEY, true)
	SaveSystem.account_set(ANALYTICS_BUFFER_KEY, [])  # không gửi gì ghi từ trước khi đồng ý


static func analytics_buffer() -> Array:
	var value: Variant = SaveSystem.account_get(ANALYTICS_BUFFER_KEY, [])
	return (value as Array).duplicate(true) if value is Array else []


## Chỉ ghi vào bộ đệm tài khoản (dùng được cả khi chưa có node NetClient). Trả false nếu đang tắt.
static func buffer_event(event_name: String, props: Dictionary = {}) -> bool:
	if event_name.is_empty() or not analytics_enabled():
		return false
	var buf: Array = analytics_buffer()
	buf.append({"name": event_name, "t": int(Time.get_unix_time_from_system()), "props": props.duplicate(true)})
	while buf.size() > ANALYTICS_MAX:
		buf.pop_front()
	SaveSystem.account_set(ANALYTICS_BUFFER_KEY, buf)
	return true


func track(event_name: String, props: Dictionary = {}) -> void:
	if buffer_event(event_name, props):
		maybe_flush_analytics()


## Gửi nếu đã qua 60 s từ lần trước; chưa thì hẹn giờ một lần. Offline/tắt/bộ đệm rỗng → không làm gì.
func maybe_flush_analytics() -> void:
	if not online() or not analytics_enabled() or analytics_buffer().is_empty():
		return
	var wait: float = ANALYTICS_INTERVAL - float(Time.get_ticks_msec() - _analytics_last_ms) / 1000.0
	if wait <= 0.0:
		flush_analytics()
	elif not _analytics_scheduled and is_inside_tree():
		_analytics_scheduled = true
		get_tree().create_timer(wait, true).timeout.connect(func() -> void:
			_analytics_scheduled = false
			maybe_flush_analytics())


## Gửi một lô (≤ 50) ngay. force=true (thoát game) bỏ qua giãn cách 60 s.
## Thành công hoặc lỗi 4xx vĩnh viễn → bỏ các sự kiện đã gửi; mạng/5xx/429 → giữ lại lần sau.
func flush_analytics(force: bool = false) -> Dictionary:
	if not online() or not analytics_enabled() or _analytics_busy:
		return {"ok": false, "offline": not online()}
	if not force and float(Time.get_ticks_msec() - _analytics_last_ms) / 1000.0 < ANALYTICS_INTERVAL:
		return {"ok": false, "throttled": true}
	var buf: Array = analytics_buffer()
	if buf.is_empty():
		return {"ok": true, "accepted": 0}
	var batch: Array = buf.slice(0, ANALYTICS_BATCH)
	_analytics_busy = true
	_analytics_last_ms = Time.get_ticks_msec()
	var res: Dictionary = await _authed("POST", "/api/analytics/batch", {"events": batch})
	_analytics_busy = false
	if not _is_retryable(res):
		var now_buf: Array = analytics_buffer()
		for i in mini(batch.size(), now_buf.size()):
			now_buf.pop_front()
		SaveSystem.account_set(ANALYTICS_BUFFER_KEY, now_buf)
	return res
