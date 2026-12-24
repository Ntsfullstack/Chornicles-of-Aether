extends SceneTree
## Cloud save giữa 2 máy với server giả có trạng thái (cùng luật 409 như backend/src/save.js):
## phần tài khoản (Rương Chung, trang phục, quà), lọc tên, giới hạn Đấu Bóng Ma, nén save, thoát game mất trả lời, khôi phục tài khoản trên máy mới, đổi tài khoản, xoá tài khoản, hỏi analytics.
##   Godot --headless --path . --script res://tools/cloud_save_test.gd

const NetClient := preload("res://prototype/net/net_client.gd")
const LiveOps := preload("res://prototype/net/liveops.gd")
const Entry := preload("res://prototype/prototype_entry.gd")
const AccountSync := preload("res://prototype/net/account_sync.gd")
const NameFilter := preload("res://prototype/net/name_filter.gd")
const GhostArena := preload("res://prototype/net/ghost_arena.gd")
const BODY_LIMIT := 256 * 1024

var failed: bool = false
var saves: Dictionary = {}  # "acc:slot" → {updated_at, data}
var devices: Dictionary = {}  # device_id → account
var drop_reply: bool = false
var max_body: int = 0
var asked: Array = []
var _base: String = ""


func _initialize() -> void:
	_base = OS.get_temp_dir().path_join("cloud-save-%d" % OS.get_process_id())
	_run.call_deferred()


func _server(method: String, url: String, headers: PackedStringArray, body: String) -> Dictionary:
	var path: String = url.trim_prefix("fake://liveops")
	max_body = maxi(max_body, body.length())
	if body.length() > BODY_LIMIT:
		return {"code": 413, "body": {"ok": false, "error": "too_large"}}
	var req: Dictionary = JSON.parse_string(body) if not body.is_empty() else {}
	if path == "/api/auth/device":
		if not devices.has(req["device_id"]):
			devices[req["device_id"]] = "acc%d" % (devices.size() + 1)
		return _login(devices[req["device_id"]])
	if path == "/api/auth/recover":
		devices[req["device_id"]] = str(req["recovery_code"]).trim_prefix("CODE").to_lower()
		return _login(devices[req["device_id"]])
	var account: String = ""
	for h: String in headers:
		if h.begins_with("Authorization: Bearer tok-"):
			account = h.trim_prefix("Authorization: Bearer tok-")
	if account.is_empty():
		return {"code": 401, "body": {"ok": false}}
	if path == "/api/account" and method == "DELETE":
		for key: String in saves.keys():
			if key.begins_with(account + ":"):
				saves.erase(key)
		return {"code": 200, "body": {"ok": true}}
	if path.begins_with("/api/save?slot="):
		var row: Dictionary = saves.get("%s:%s" % [account, path.get_slice("=", 1)], {})
		return {"code": 200, "body": {"ok": true, "updated_at": row.get("updated_at", 0), "data": row.get("data")}}
	if path == "/api/save":
		var id: String = "%s:%d" % [account, int(req["slot"])]
		if saves.has(id) and int(saves[id]["updated_at"]) > int(req["base_updated_at"]):
			return {"code": 409, "body": {"ok": false, "error": "conflict", "server_updated_at": saves[id]["updated_at"], "server_data": saves[id]["data"]}}
		var at: int = int(req["updated_at"])
		if saves.has(id):
			at = maxi(at, int(saves[id]["updated_at"]) + 1)
		saves[id] = {"updated_at": at, "data": req["data"]}
		return {"code": 0} if drop_reply else {"code": 200, "body": {"ok": true, "updated_at": at}}
	return {"code": 200, "body": {"ok": true}}


func _login(account: String) -> Dictionary:
	return {"code": 200, "body": {"ok": true, "account_id": account, "session_token": "tok-" + account, "recovery_code": "CODE" + account.to_upper()}}


## "Máy" = một thư mục save riêng. Mở lại cùng tên = mở lại game trên máy đó.
func _device(name: String) -> Node:
	for child: Node in root.get_children():
		if child.has_meta("device"):
			root.remove_child(child)
			child.free()
	SaveSystem.enabled = true
	SaveSystem.configure_root(_base.path_join(name))
	var lo: Node = LiveOps.new()
	lo.set_meta("device", true)
	root.add_child(lo)
	lo.setup(null)
	lo.net.transport = _server
	lo.conflict_handler = func(info: Dictionary) -> void: asked.append(info)
	var saved: Variant = SaveSystem.load_data().get("liveops", {})
	lo.restore(saved)
	asked.clear()
	return lo


func _play(lo: Node, level: int, at: int, filler: int = 0) -> void:
	lo.state["cloud"]["saved_unix"] = at
	var items: Array = []
	for i in filler:
		items.append({"id": "item_%d" % i, "affixes": ["atk", "crit", i], "rarity": "SR", "name": "Kiếm Sương Lam"})
	SaveSystem.save({"stats": {"level": level, "character_id": "mage"}, "items": items, "liveops": lo.state.duplicate(true)})


func _cloud_level(id: String) -> int:
	return int((LiveOps.unpack_save(saves[id]["data"]).get("stats", {}) as Dictionary).get("level", 0)) if saves.has(id) else -1


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_base.path_join("A"))
	DirAccess.make_dir_recursive_absolute(_base.path_join("B"))
	_expect(not NetClient.live_allowed(), "a --script run is never allowed online")
	# Save lớn hơn giới hạn body vẫn lưu được nhờ nén.
	var lo: Node = _device("A")
	_play(lo, 100, 1000, 4000)
	_expect(JSON.stringify(SaveSystem.load_data()).length() > BODY_LIMIT, "test save is over the server body limit")
	await lo.cloud_check()
	_expect(_cloud_level("acc1:0") == 100 and max_body < BODY_LIMIT, "large save uploaded compressed (%d bytes)" % max_body)
	_expect(LiveOps.unpack_save({"gz": "hỏng"}).is_empty() and LiveOps.unpack_save({"stats": {}}).has("stats"), "bad blob → empty, plain save still read")
	# Thoát game: server nhận nhưng trả lời bị mất; mở lại và chơi tiếp không được hỏi oan.
	_play(lo, 101, 2000)
	drop_reply = true
	await lo.push_save()
	drop_reply = false
	lo = _device("A")
	_play(lo, 102, 3000)
	await lo.cloud_check()
	_expect(asked.is_empty() and _cloud_level("acc1:0") == 102, "lost reply on quit → no false conflict (cloud lv %d)" % _cloud_level("acc1:0"))
	# Lệnh chờ cũ gửi bù sau khi đã có bản mới: không đè bản mới, không hỏi.
	await lo.net.flush_queue()
	await create_timer(0.1).timeout
	_expect(asked.is_empty() and _cloud_level("acc1:0") == 102, "stale queued save cannot overwrite the newer one")
	# Máy B: đã có nhân vật mới (giờ lưu mới hơn) rồi mới khôi phục tài khoản A → phải hỏi, không được ghi đè.
	lo = _device("B")
	_play(lo, 1, 9000)
	await lo.cloud_check()
	_expect(_cloud_level("acc2:0") == 1, "device B starts with its own account")
	await lo.recover_account("CODEACC1")
	await create_timer(0.1).timeout
	_expect(lo.net.account_id() == "acc1" and _cloud_level("acc1:0") == 102, "recovery does not overwrite the cloud character")
	_expect(asked.size() >= 1 and int(asked[0]["cloud"]["stats"]["level"]) == 102, "player is asked which save to keep")
	await lo.push_save()
	_expect(_cloud_level("acc1:0") == 102, "a push before choosing is refused too")
	lo.use_cloud(asked[0]["cloud"], int(asked[0]["server_updated_at"]))
	_expect(int(SaveSystem.load_data()["stats"]["level"]) == 102, "choosing the cloud copy loads it")
	# Máy C trống: khôi phục tải nhân vật về khay trống.
	DirAccess.make_dir_recursive_absolute(_base.path_join("C"))
	lo = _device("C")
	var res: Dictionary = await lo.recover_account("CODEACC1")
	_expect(int(res.get("restored", 0)) == 1 and SaveSystem.slot_used(0) and SaveSystem.used_slot_count() == 1, "empty device: character downloaded to its slot")
	_expect(not SaveSystem.import_slot(0, {"stats": {"level": 1}}), "import never overwrites a used slot")
	lo = _device("C")
	await lo.cloud_check()
	_expect(asked.is_empty(), "restored slot is in sync, no question")
	# Xoá tài khoản: ngừng hẳn kết nối, mở lại cũng không tự tải save lên.
	await lo.delete_account()
	lo = _device("C")
	var before: int = lo.net.sent_count
	await lo.boot_sync()
	_expect(not lo.online() and lo.net.sent_count == before and not saves.has("acc1:0"), "deleted account stays offline after restart")
	lo.net.set_opted_out(false)
	_expect(lo.online(), "player can turn online back on")
	await _account_checks()
	_name_checks()
	_arena_checks()
	# Hỏi analytics đúng một lần, mặc định tắt.
	var host := Control.new()
	root.add_child(host)
	var popup: ModalPopup = Entry.ask_analytics_once(host)
	_expect(popup != null and not NetClient.analytics_enabled(), "consent asked, still off")
	popup.close()
	await create_timer(0.4).timeout
	_expect(Entry.ask_analytics_once(host) == null and not NetClient.analytics_enabled(), "dismissed → off and never asked again")
	SaveSystem.account_set(NetClient.ANALYTICS_ASKED_KEY, false)
	popup = Entry.ask_analytics_once(host)
	for button: Node in popup.find_children("*", "Button", true, false):
		if (button as Button).text == "Đồng ý":
			(button as Button).pressed.emit()
	await create_timer(0.4).timeout
	_expect(NetClient.analytics_enabled() and NetClient.analytics_buffer().is_empty(), "agree → on, nothing recorded earlier is sent")
	SaveSystem.enabled = false
	print("cloud_save_test: %s" % ("FAIL" if failed else "PASS"))
	quit(1 if failed else 0)


func _acc(key: String) -> Variant:
	return SaveSystem.account().get(key)


func _stash_count(id: String) -> int:
	var n: int = 0
	for entry: Dictionary in _acc("shared_stash"):
		if str(entry["id"]) == id:
			n += int(entry.get("count", 1))
	return n


func _account_checks() -> void:
	var gear: String = ""
	for id: String in ["sword_ancient", "axe_terracotta", "dagger_traveler"]:
		var item: ItemData = ItemDB.get_item(id)
		if item != null and not item.stackable():
			gear = id
	_expect(not gear.is_empty() and ItemDB.get_item("stone_affix_lock").stackable(), "test items exist (%s)" % gear)
	for d: String in ["D", "E"]:
		DirAccess.make_dir_recursive_absolute(_base.path_join(d))
	var lo: Node = _device("D")
	var acc: Dictionary = SaveSystem.account()
	acc["shared_stash"] = [{"id": gear, "count": 1, "level": 7}, {"id": "stone_affix_lock", "count": 4}]
	acc["cosmetics"] = {"owned": ["aura_top1"], "equipped": {"aura": "aura_top1"}}
	acc["season_premium"] = {"S11": true}
	acc["daily"] = {"login_days_count": 5, "seven_day_claimed": [1, 2, 3], "last_daily_reset_date": "2026-12-20", "first_play_date": "2026-12-01"}
	SaveSystem.save_account()
	await lo.account_sync()
	var account: String = lo.net.account_id()
	var blob: String = JSON.stringify(LiveOps.unpack_save(saves[account + ":15"]["data"]))
	_expect(saves.has(account + ":15") and not blob.contains("session_token") and not blob.contains("CODE") and not blob.contains("device_id"), "account part uploaded without any login data")
	var sent: int = lo.net.sent_count
	await lo.push_account()
	_expect(lo.net.sent_count == sent, "nothing changed → nothing sent")
	# Máy mới: khôi phục lấy lại tất cả, giữ cả đồ đang có trên máy mới.
	lo = _device("E")
	SaveSystem.account()["shared_stash"] = [{"id": gear, "count": 1, "level": 2}, {"id": "stone_affix_lock", "count": 1}]
	SaveSystem.account()["daily"] = {"login_days_count": 1, "seven_day_claimed": [1], "last_daily_reset_date": "2026-12-24", "first_play_date": "2026-12-24"}
	SaveSystem.save_account()
	await lo.recover_account("CODE" + account.to_upper())
	_expect(_stash_count(gear) == 2 and _stash_count("stone_affix_lock") == 4, "stash merged: no gear lost, stacks not doubled")
	_expect("aura_top1" in _acc("cosmetics")["owned"] and bool(_acc("season_premium")["S11"]), "cosmetics and season premium restored")
	_expect(int(_acc("daily")["login_days_count"]) == 5 and (_acc("daily")["seven_day_claimed"] as Array).size() == 3
		and str(_acc("daily")["first_play_date"]) == "2026-12-01", "claimed gifts stay claimed")
	await lo.push_account()
	# Máy D không đổi gì → nhận nguyên bản mới; đồ đã lấy ra ở E không sống lại ở D.
	SaveSystem.account()["shared_stash"] = [{"id": "stone_affix_lock", "count": 1}]
	SaveSystem.save_account()
	await lo.push_account()
	lo = _device("D")
	await lo.account_sync()
	_expect(_stash_count(gear) == 0 and _stash_count("stone_affix_lock") == 1, "unchanged device follows the cloud, no duplicated items")
	lo = _device("D")
	_expect(_stash_count("stone_affix_lock") == 1 and lo.net.session_token() != "", "account data persisted to disk")
	# Cả hai cùng đổi trong lúc mất trả lời.
	SaveSystem.account()["shared_stash"] = [{"id": "stone_affix_lock", "count": 9}]
	SaveSystem.save_account()
	drop_reply = true
	await lo.push_account()
	drop_reply = false
	SaveSystem.account()["shared_stash"] = [{"id": "stone_affix_lock", "count": 2}]
	SaveSystem.save_account()
	await lo.push_account()
	_expect(int((LiveOps.unpack_save(saves[account + ":15"]["data"])["shared_stash"] as Array)[0]["count"]) == 2 and _stash_count("stone_affix_lock") == 2,
		"lost reply: own older upload is not merged back")


func _name_checks() -> void:
	var missed: Array = ["Fuck", "f.u.c.k", "FUUUUCK", "sh1t", "xXb1tchXx", "Lồn", "thằng cặc", "dcm", "Hijo de Puta", "Cabrón", "Admin"].filter(NameFilter.allowed)
	_expect(missed.is_empty(), "bad names blocked %s" % [missed])
	var good: Array = ["Lớn", "Các Bạn", "Dịu Dàng", "Phúc", "Bích", "Scunthorpe", "Niger", "Lữ Khách 1234", "Đức", "Computa", "太郎"]
	for first: String in NameEntry.FIRST:
		for epithet: String in NameEntry.EPITHET:
			good.append("%s %s" % [first, epithet])
	var wrong: Array = good.filter(func(n: String) -> bool: return not NameFilter.allowed(n))
	_expect(wrong.is_empty(), "normal and random names allowed %s" % [wrong])
	var entry := NameEntry.open(root, "Pháp Sư", "Sh1t")
	_expect(entry._confirm.disabled and not entry._hint.text.is_empty(), "name screen refuses a bad name with a hint")
	entry._input.text = "Elara"
	_expect(entry._validate() and not entry._confirm.disabled, "name screen accepts a good name")
	entry.queue_free()


func _arena_checks() -> void:
	SaveSystem.account_set(GhostArena.ACCOUNT_KEY, {})
	var paid: int = 0
	for i in 8:
		paid += int(GhostArena.take_rewarded_win("2026-12-24"))
	_expect(paid == GhostArena.DAILY_REWARDED_WINS and GhostArena.rewarded_left("2026-12-24") == 0, "only 5 rewarded wins per day (%d)" % paid)
	_expect(GhostArena.rewarded_left("2026-12-23") == 0, "turning the clock back gives nothing")
	_expect(GhostArena.rewarded_left("2026-12-25") == 5 and GhostArena.take_rewarded_win("2026-12-25") and GhostArena.rewarded_left("2026-12-25") == 4, "next day resets")


func _expect(ok: bool, message: String) -> void:
	if ok:
		print("ok: ", message)
	else:
		failed = true
		push_error("FAIL: " + message)
		print("FAIL: ", message)
