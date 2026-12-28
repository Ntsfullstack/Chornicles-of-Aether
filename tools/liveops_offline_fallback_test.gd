extends SceneTree
## LiveOps C2 (client): offline-first. Không bao giờ chạm internet — server giả lập bằng transport Callable.
## - BASE_URL rỗng: mọi lời gọi trả {ok:false, offline:true} ở khung sau, 0 request, không lỗi.
## - Tuần ISO + Đột Biến Tuần cục bộ khớp backend (2026-W52, 2027-W01), mutators.json == backend pool.
## - Đột biến chỉ áp trong Rạn Nứt Tuần và gỡ sạch khi rời; hàng chờ gửi lại có giới hạn và được lưu.
## - Quyết định xung đột cloud save; bóng ma offline + trận đấu; bảng xếp hạng offline hiện kỷ lục cục bộ;
##   save cũ không có "liveops" vẫn nạp được.

const GameScene = preload("res://prototype/prototype_main.tscn")
const NetClient := preload("res://prototype/net/net_client.gd")
const LiveOps := preload("res://prototype/net/liveops.gd")
const Week := preload("res://prototype/net/week.gd")
const RiftMutators := preload("res://prototype/net/rift_mutators.gd")
const ConflictPopup := preload("res://prototype/ui/cloud_save_conflict_popup.gd")

var failed: bool = false
var fake_log: Array[String] = []
var fake_mode: String = "ok"
var analytics_bodies: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _unix(y: int, m: int, d: int, h: int = 12) -> int:
	return int(Time.get_unix_time_from_datetime_dict({"year": y, "month": m, "day": d, "hour": h, "minute": 0, "second": 0}))


func _ids(info: Dictionary) -> Array:
	return (info.get("rules", []) as Array).map(func(r: Dictionary) -> String: return str(r["id"]))


## Server giả: định tuyến theo path, đếm request. fake_mode "down" = lỗi mạng cho mọi thứ trừ đăng nhập.
func _fake(method: String, url: String, headers: PackedStringArray, body: String) -> Dictionary:
	var path: String = url.trim_prefix("fake://liveops")
	fake_log.append("%s %s" % [method, path])
	if path == "/api/auth/device":
		return {"code": 200, "body": JSON.stringify({"ok": true, "account_id": "acc1", "session_token": "tok1", "recovery_code": "ABCD2345"})}
	if fake_mode == "down":
		return {"code": 0}
	if path == "/api/analytics/batch":
		analytics_bodies.append(JSON.parse_string(body))
		return {"code": 200, "body": JSON.stringify({"ok": true, "accepted": 50, "dropped": 0})}
	if path.begins_with("/api/leaderboard/"):
		var entries: Array = []
		for i in 12:
			entries.append({"rank": i + 1, "name": "Lữ Khách %02d" % (i + 1), "score": 6800 - i * 137, "level": 40 - i})
		return {"code": 200, "body": JSON.stringify({"ok": true, "week_id": Week.current_week_id(), "entries": entries,
			"me": {"rank": 7, "percentile": 1.82}})}
	if path.begins_with("/api/ghost/match"):
		return {"code": 200, "body": JSON.stringify({"ok": true, "ghost": null})}
	return {"code": 200, "body": JSON.stringify({"ok": true})}


func _run() -> void:
	# ------------------------------------------------------------------ Tuần ISO
	_expect(Week.week_id_of(_unix(2026, 12, 23)) == "2026-W52", "2026-12-23 is 2026-W52 (%s)" % Week.week_id_of(_unix(2026, 12, 23)))
	_expect(Week.week_id_of(_unix(2026, 12, 28)) == "2026-W53", "2026-12-28 is 2026-W53")
	_expect(Week.week_id_of(_unix(2027, 1, 4)) == "2027-W01", "2027-01-04 is 2027-W01")
	_expect(Week.week_id_of(_unix(2021, 1, 3)) == "2020-W53", "2021-01-03 is 2020-W53")
	_expect(Week.week_id_of(_unix(2026, 1, 1)) == "2026-W01", "2026-01-01 is 2026-W01")
	_expect(Week.weeks_in_iso_year(2026) == 53 and Week.weeks_in_iso_year(2027) == 52, "weeks in ISO year")
	_expect(Week.week_start(2026, 52) == _unix(2026, 12, 21, 0), "week start = Monday 00:00 UTC")
	_expect(Week.week_ends_at(2026, 52) == _unix(2026, 12, 28, 0), "week ends next Monday 00:00 UTC")
	_expect(Week.week_id_of(_unix(2026, 12, 21, 0)) == "2026-W52" and Week.week_id_of(_unix(2026, 12, 21, 0) - 1) == "2026-W51",
		"week boundary at Monday 00:00 UTC")
	_expect(Week.parse_week_id("2026-W54").is_empty() and not Week.parse_week_id("2026-W53").is_empty(), "parse week id validates")
	_expect(Week.previous_week_id("2027-W01") == "2026-W53", "previous week id")
	# ------------------------------------------------------------------ Đột Biến Tuần cục bộ
	LiveOps.clear_server_cache()
	var w52: Dictionary = LiveOps.mutators_for_week(2026, 52)
	_expect(_ids(w52) == ["fire_x25", "blessing_plus"] and int(w52["seed"]) == 202652, "2026-W52 = fire_x25 + blessing_plus, seed 202652 %s" % [_ids(w52)])
	var w01: Dictionary = LiveOps.mutators_for_week(2027, 1)
	_expect(_ids(w01) == ["vampiric_only", "elemental_storm"] and int(w01["seed"]) == 202701, "2027-W01 = vampiric_only + elemental_storm, seed 202701 %s" % [_ids(w01)])
	_expect(_ids(LiveOps.mutators_for_week(2026, 53)) == ["enemy_explode", "glass_cannon"], "2026-W53 = enemy_explode + glass_cannon")
	_expect(_ids(LiveOps.current_mutators(_unix(2026, 12, 23))) == ["fire_x25", "blessing_plus"], "current_mutators falls back to the local formula")
	var client_pool: PackedByteArray = FileAccess.get_file_as_bytes("res://data/liveops/mutators.json")
	var backend_pool: PackedByteArray = FileAccess.get_file_as_bytes("res://backend/mutators.pool.json")
	_expect(not client_pool.is_empty() and client_pool == backend_pool, "data/liveops/mutators.json == backend/mutators.pool.json (bytes)")
	_expect(LiveOps.pool().size() == 10, "pool has 10 mutators")
	# Server ghi đè trong tuần, bản sai bị bỏ qua, tuần khác dùng lại công thức.
	_expect(not LiveOps.set_server_mutators({"week_id": "bad", "rules": []}), "invalid server mutators rejected")
	_expect(LiveOps.set_server_mutators({"week_id": "2026-W52", "seed": 202652, "rules": [LiveOps.pool()[5], LiveOps.pool()[6]]}), "server mutators accepted")
	_expect(_ids(LiveOps.current_mutators(_unix(2026, 12, 23))) == ["enemy_frenzy", "enemy_tanky"], "server rules used for their week")
	_expect(_ids(LiveOps.current_mutators(_unix(2027, 1, 5))) == ["vampiric_only", "elemental_storm"], "other week falls back to the formula")
	LiveOps.clear_server_cache()
	var merged: Dictionary = RiftMutators.merged_effects([{"effects": {"fire_damage_mult": 2.5, "weird_key": 9}}, {"effects": {"fire_damage_mult": 1.5, "no_regular_heal": true, "blessing_offers": 4}}])
	_expect(is_equal_approx(float(merged["fire_damage_mult"]), 3.75) and bool(merged["no_regular_heal"]) and int(merged["blessing_offers"]) == 4 and not merged.has("weird_key"),
		"effects merge (mult × mult, bool OR, unknown keys ignored) %s" % [merged])
	# ------------------------------------------------------------------ Offline: không request, deferred
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("liveops-test-%d.json" % OS.get_process_id())
	var net: Node = NetClient.new()
	root.add_child(net)
	_expect(not NetClient.live_allowed() and net.base_url.is_empty() and not net.online(), "tests never reach the live server")
	var done: Array = []
	(func() -> void:
		var r: Dictionary = await net.api("GET", "/api/mutator/current", null, false)
		done.append(r)).call()
	_expect(done.is_empty(), "offline call resolves deferred (not synchronously)")
	var started: int = Time.get_ticks_msec()
	await process_frame
	await process_frame
	_expect(done.size() == 1 and bool(done[0].get("offline", false)) and not bool(done[0].get("ok", true)), "offline call → {ok:false, offline:true}")
	for call: Array in [["GET", "/api/save?slot=0"], ["POST", "/api/save"], ["GET", "/api/mail"], ["DELETE", "/api/account"],
			["POST", "/api/leaderboard/submit"], ["POST", "/api/ghost/upload"]]:
		var r2: Dictionary = await net.api_write(str(call[0]), str(call[1]), {"x": 1}, "k")
		_expect(bool(r2.get("offline", false)), "offline %s %s" % call)
	var rec: Dictionary = await net.recover("abcd-2345")
	_expect(bool(rec.get("offline", false)), "offline recover")
	_expect(not await net.ensure_session(), "offline ensure_session = false")
	_expect(Time.get_ticks_msec() - started < 2000, "offline calls never block")
	_expect(net.sent_count == 0, "zero requests sent offline (%d)" % net.sent_count)
	_expect(net.queue().is_empty(), "offline writes are not queued (nothing to send to)")
	net.queue_free()
	# ------------------------------------------------------------------ Hàng chờ: giới hạn + lưu
	var tmp: String = OS.get_temp_dir().path_join("liveops-queue-%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp)
	SaveSystem.enabled = true
	SaveSystem.configure_root(tmp)
	var qnet: Node = NetClient.new()
	root.add_child(qnet)
	qnet.transport = _fake
	fake_mode = "down"
	for i in 60:
		await qnet.api_write("POST", "/api/leaderboard/submit", {"i": i}, "")
	await qnet.api_write("POST", "/api/save", {"slot": 0, "v": 1}, "save:0")
	await qnet.api_write("POST", "/api/save", {"slot": 0, "v": 2}, "save:0")
	var q: Array = qnet.queue()
	_expect(q.size() == NetClient.QUEUE_MAX, "retry queue bounded to 50 (%d)" % q.size())
	_expect(q.filter(func(it: Dictionary) -> bool: return str(it["key"]) == "save:0").size() == 1, "same key keeps only the newest save")
	_expect(int((q[q.size() - 1] as Dictionary)["body"]["v"]) == 2, "newest save kept at the back")
	_expect(qnet.session_token() == "tok1" and qnet.recovery_code() == "ABCD2345", "device auth stored session + recovery code")
	qnet.queue_free()
	SaveSystem.configure_root(tmp)  # quên bộ nhớ → đọc lại account_save.json
	var qnet2: Node = NetClient.new()
	root.add_child(qnet2)
	_expect(qnet2.queue().size() == NetClient.QUEUE_MAX, "retry queue persisted in the account file")
	_expect(qnet2.session_token() == "tok1" and qnet2.device_id().length() >= 16, "device id + session persisted at account level")
	qnet2.transport = _fake
	fake_mode = "ok"
	fake_log.clear()
	var ok_res: Dictionary = await qnet2.api("GET", "/api/mail")
	_expect(bool(ok_res.get("ok", false)), "fake server success")
	for frame in 8:
		await process_frame
	_expect(qnet2.queue().is_empty(), "queue flushed after a later success (left %d)" % qnet2.queue().size())
	_expect(fake_log.size() >= 1 + NetClient.QUEUE_MAX, "flush re-sent queued writes (%d)" % fake_log.size())
	qnet2.queue_free()
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("liveops-test-%d.json" % OS.get_process_id())
	await _analytics_checks()
	# ------------------------------------------------------------------ Quyết định xung đột
	var d1: Dictionary = LiveOps.decide(2000, 1000, 1500, true)
	_expect(d1["action"] == "ask" and d1["newer"] == "local", "unseen cloud copy → always ask, even if local is newer %s" % [d1])
	var d2: Dictionary = LiveOps.decide(1200, 1000, 1500, true)
	_expect(d2["action"] == "ask" and d2["newer"] == "cloud", "cloud newer → ask with conflict popup %s" % [d2])
	_expect(LiveOps.decide(1200, 1000, 0, false)["action"] == "upload", "no cloud copy → upload")
	_expect(LiveOps.decide(1000, 1000, 1000, true)["action"] == "none", "already in sync → nothing")
	_expect(LiveOps.decide(1300, 1000, 900, true)["action"] == "upload", "local changed since last sync → upload")
	# ------------------------------------------------------------------ Game
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var lo: Node = game.liveops
	var stats: CharacterStats = game.char_stats
	var player: PrototypePlayer = game.player
	var rift: Node = game.aether_rift
	_expect(lo != null and game.ghost_arena != null, "liveops + ghost arena nodes created")
	_expect(not lo.online(), "game is offline by default")
	# Save cũ không có "liveops".
	game._liveops_load({"stats": {}})
	_expect(lo.state.has("best") and lo.state["cosmetics"] is Array and int(lo.state["cloud"]["base"]) == 0, "old save without liveops loads defaults")
	lo.restore({"best": "garbage", "cosmetics": 5, "cloud": {"base": 77}})
	_expect(lo.state["best"] is Dictionary and lo.state["cosmetics"] is Array and int(lo.state["cloud"]["base"]) == 77, "bad liveops fields fall back to defaults")
	var saved: Dictionary = game._liveops_to_save()
	_expect(saved.has("best") and saved.has("ghost_day") and saved.has("mut_cache") and int(saved["cloud"]["saved_unix"]) > 0, "liveops save key written")
	# Cột Đấu Bóng Ma ở làng.
	var post: Node3D = game.village_root.get_node_or_null("GhostArenaPost")
	_expect(post != null, "ghost arena post in the village")
	if post != null:
		var gate: Vector3 = Vector3(-17.5, 0, -19.5)
		_expect(Vector2(post.global_position.x - gate.x, post.global_position.z - gate.z).length() >= 5.9, "post keeps clear of the rift gate")
		_expect(game.npcs.any(func(n: Dictionary) -> bool: return str(n.get("prompt", "")) == "Đấu Bóng Ma"), "post interaction registered")
		for entry: Dictionary in game.npcs:
			var node: Variant = entry.get("node")
			if node is Node3D and is_instance_valid(node) and node != post and str(entry.get("prompt", "")) != "Đấu Bóng Ma":
				var dist: float = Vector2((node as Node3D).global_position.x - post.global_position.x, (node as Node3D).global_position.z - post.global_position.z).length()
				_expect(dist >= 3.0, "post ≥3 m from %s (%.1f)" % [entry.get("prompt", ""), dist])
	# --- Rạn Nứt Tuần: đột biến chỉ trong ván ---
	stats.level = 30
	stats.invalidate_derived()
	player.refresh_stats(true)
	var week_now: String = Week.current_week_id()
	LiveOps.set_server_mutators({"week_id": week_now, "seed": 42, "rules": [LiveOps.pool()[6], LiveOps.pool()[1]]})
	_expect(rift.start_run(42), "normal run starts")
	await physics_frame
	_expect(not rift.liveops_mutators.active, "normal rift run has no weekly mutators")
	var normal_hp: float = _first_foe(game).maximum_health if _first_foe(game) != null else 0.0
	rift.leave(false)
	await physics_frame
	_expect(rift.start_weekly_run(), "weekly run starts")
	await physics_frame
	var mut: RefCounted = rift.liveops_mutators
	_expect(rift.weekly and mut.active and _ids(mut.info) == ["enemy_tanky", "enemy_explode"], "weekly run applies this week's rules %s" % [_ids(mut.info)])
	var foe: PrototypeEnemy = _first_foe(game)
	_expect(foe != null and absf(foe.maximum_health / maxf(1.0, normal_hp) - 1.6) < 0.02, "enemy_hp_mult x1.6 inside the rift (%.0f vs %.0f)" % [foe.maximum_health if foe else 0.0, normal_hp])
	player.invulnerable_time = 0.0
	var hp_before: float = player.health
	foe.global_position = player.global_position + Vector3(0.8, 0, 0)
	foe.take_damage(foe.maximum_health * 10.0, player.global_position)
	for frame in 3:
		await process_frame
	_expect(mut.explosions >= 1, "enemy explodes on death")
	# Người chơi có tỉ lệ né ngẫu nhiên: né được thì cho nổ lại (tối đa 20 lần) để test tất định.
	for attempt in 20:
		if player.health < hp_before:
			break
		player.invulnerable_time = 0.0
		mut._explode(player.global_position)
	_expect(player.health < hp_before, "enemy explodes on death and hurts the player (%.0f → %.0f)" % [hp_before, player.health])
	rift.leave(false)
	await physics_frame
	_expect(not mut.active and not rift.weekly and mut.effects.is_empty(), "mutators removed on leave")
	_expect(absf(player.max_health - float(stats.derived().hp)) < 1.0, "max HP restored after leaving")
	# W52 thật (công thức cục bộ): Hỏa Bạo x2.5 + 4 lựa chọn Chúc Phúc.
	LiveOps.set_server_mutators({"week_id": week_now, "seed": 43, "rules": [LiveOps.pool()[0], LiveOps.pool()[7]]})
	_expect(rift.start_weekly_run(), "weekly run 2 starts")
	await physics_frame
	_expect(is_equal_approx(mut.damage_mult("fire"), 2.5) and is_equal_approx(mut.damage_mult("wood"), 1.0), "fire x2.5 only for fire")
	foe = _first_foe(game)
	var emitted: Array = []
	foe.element_hit_number.connect(func(a: int, _p: Vector3, _c: bool, _h: Dictionary) -> void: emitted.append(a), CONNECT_ONE_SHOT)
	var before_fire: float = foe.health
	foe.take_damage(40.0, player.global_position, false, "fire", player)
	var lost: float = before_fire - foe.health
	_expect(not emitted.is_empty() and absf(lost - float(emitted[0]) * 2.5) <= 2.0, "fire hit deals x2.5 (%.1f vs %s)" % [lost, emitted])
	for other: PrototypeEnemy in _foes(game):
		other.take_damage(other.maximum_health * 10.0, player.global_position)
	for frame in 4:
		await physics_frame
	_expect(rift.room_cleared and rift.offers.size() == 4, "blessing_offers → 4 choices (%d)" % rift.offers.size())
	rift.leave(false)
	await physics_frame
	_expect(not mut.active and is_equal_approx(mut.damage_mult("fire"), 1.0), "fire bonus gone after leaving")
	# Cấm hồi máu thường + hút máu.
	LiveOps.set_server_mutators({"week_id": week_now, "seed": 44, "rules": [LiveOps.pool()[2], LiveOps.pool()[3]]})
	_expect(rift.start_weekly_run(), "weekly run 3 starts")
	await physics_frame
	player.health = player.max_health * 0.5
	player.health_changed.emit(player.health, player.max_health)
	var half: float = player.health
	player.heal(80.0)
	_expect(absf(player.health - half) < 0.5, "no_regular_heal blocks normal healing")
	foe = _first_foe(game)
	foe.take_damage(60.0, player.global_position, false, "", player)
	_expect(player.health > half + 0.1, "vampiric lifesteal still heals (%.1f → %.1f)" % [half, player.health])
	rift.leave(false)
	await physics_frame
	player.health = player.max_health * 0.5
	player.heal(40.0)
	_expect(player.health > player.max_health * 0.5 + 1.0, "healing works again outside the rift")
	LiveOps.clear_server_cache()
	# --- Gate popup hiện 2 luật ---
	rift.open_gate()
	await process_frame
	var gate_popup: Node = game.popup_layer.get_child(game.popup_layer.get_child_count() - 1)
	var line: Label = gate_popup.find_child("WeeklyMutators", true, false) as Label
	# Luật đổi mỗi thứ Hai: so với tuần đang chạy, không ghi cứng tên.
	var rules_now: Array = LiveOps.current_mutators()["rules"]
	_expect(rules_now.size() == 2 and str(rules_now[0]["name"]) != str(rules_now[1]["name"]), "this week has 2 different rules")
	_expect(line != null and rules_now.all(func(rule: Dictionary) -> bool: return line.text.contains(Loc.t(str(rule["name"])))), "gate popup lists the week's 2 rules (%s)" % [line.text if line else ""])
	_expect(gate_popup.find_child("WeeklyRunButton", true, false) != null and gate_popup.find_child("LeaderboardButton", true, false) != null, "gate popup has weekly run + leaderboard buttons")
	(gate_popup as ModalPopup).close()
	await create_timer(0.3).timeout
	# --- Kỷ lục cục bộ + bảng xếp hạng offline ---
	await lo.on_rift_finished(true, 5, 300)
	_expect(int(lo.local_best("rift_week")["score"]) == 6500, "local weekly rift best recorded offline (%s)" % [lo.local_best("rift_week")])
	await lo.on_spire_floor(12, 95)
	_expect(int(lo.local_best("spire")["floor"]) == 12, "local spire best recorded offline")
	game._liveops_open_leaderboard("rift_week")
	for frame in 3:
		await process_frame
	var board: Node = game.popup_layer.find_child("LeaderboardPopup", true, false)
	_expect(board != null and board.find_child("OfflineMessage", true, false) != null, "leaderboard offline shows the friendly message")
	var me: Label = board.find_child("MeLabel", true, false) as Label if board else null
	_expect(me != null and me.text.contains("6500"), "leaderboard offline shows the local best (%s)" % [me.text if me else ""])
	(board as ModalPopup).close()
	await create_timer(0.3).timeout
	# Bảng xếp hạng với server giả.
	lo.net.transport = _fake
	fake_mode = "ok"
	game._liveops_open_leaderboard("rift_week")
	for frame in 8:
		await process_frame
	board = game.popup_layer.find_child("LeaderboardPopup", true, false)
	var entries: Node = board.find_child("Entries", true, false) if board else null
	_expect(entries != null and entries.get_child_count() == 12, "fake leaderboard shows entries (%d)" % [entries.get_child_count() if entries else -1])
	me = board.find_child("MeLabel", true, false) as Label if board else null
	_expect(me != null and me.text.contains("1.82"), "fake leaderboard shows Top X%% (%s)" % [me.text if me else ""])
	(board as ModalPopup).close()
	await create_timer(0.3).timeout
	lo.net.transport = Callable()
	lo.net.forget_session(true)  # phiên giả từ server giả
	# --- Thư: thưởng vào túi, cosmetic lạ lưu danh sách ---
	var locks: int = stats.count_of("stone_affix_lock")
	var lines: Array[String] = lo.grant_rewards([{"id": "stone_affix_lock", "qty": 2}, {"id": "avatar_frame_top1", "qty": 1}, {"id": "aura_top1", "qty": 1}])
	_expect(stats.count_of("stone_affix_lock") - locks == 2, "mail reward item goes to the inventory")
	_expect("avatar_frame_top1" in lo.state["cosmetics"] and "aura_top1" in lo.state["cosmetics"] and lines.size() == 3, "unknown cosmetics stored, not crashing")
	# --- Xung đột: 409 → popup ---
	lo._handle_save_result({"ok": false, "code": 409, "error": "conflict", "server_updated_at": Week.now_unix() + 500,
		"server_data": {"stats": {"level": 41, "character_id": "mage", "player_name": "Cloud"}, "world_position": [0, 0, 0]}})
	await process_frame
	var conflict: Node = game.popup_layer.find_child("CloudSaveConflictPopup", true, false)
	_expect(conflict != null, "409 conflict opens the cloud save popup")
	if conflict != null:
		var cloud_col: Node = conflict.find_child("CloudColumn", true, false)
		_expect(cloud_col != null and cloud_col.find_child("NewerTag", true, false) != null, "conflict popup marks the cloud copy as newer")
		(conflict as ModalPopup).close()
		lo._conflict_open = false
		await create_timer(0.3).timeout
	var summary: Array[String] = ConflictPopup.summary_lines({"stats": {"level": 9}}, 1798416000)
	_expect(summary.any(func(s: String) -> bool: return s.contains("9")), "conflict summary shows level")
	# --- Bóng ma offline + trận ---
	var ghost: Dictionary = await lo.match_ghost()
	var mine: Dictionary = stats.derived()
	var ratio: float = float(ghost["snapshot"]["stats"]["hp"]) / float(mine.hp)
	_expect(bool(ghost.get("local", false)) and str(ghost["name"]) == "Bóng Ma Aether" and ratio >= 0.89 and ratio <= 1.11, "offline ghost = own stats x0.9–1.1 (%.2f)" % ratio)
	var arena: Node = game.ghost_arena
	var points: int = stats.count_of("arena_point")
	_expect(arena.start(ghost), "ghost fight starts")
	await physics_frame
	_expect(game.in_instance() and is_instance_valid(arena.boss) and arena.boss.enemy_name.contains(Loc.t("Bóng Ma Aether")), "ghost boss spawned with its name")
	arena.boss.take_damage(arena.boss.maximum_health * 10.0, player.global_position)
	for frame in 4:
		await physics_frame
	_expect(not arena.running and arena.last_result == "win" and not game.in_instance(), "ghost fight ends with a win")
	_expect(stats.count_of("arena_point") - points == 5, "win grants 5 arena points")
	_expect(arena.start(lo.local_ghost()), "second ghost fight starts")
	await physics_frame
	player.defeated.emit()
	for frame in 4:
		await physics_frame
	_expect(not arena.running and arena.last_result == "lose" and not game.in_instance(), "defeat ends the ghost fight")
	await create_timer(0.3).timeout
	# Popup Đấu Bóng Ma (offline).
	game._liveops_open_ghost_arena()
	await process_frame
	var gpop: Node = game.popup_layer.find_child("GhostArenaPopup", true, false)
	_expect(gpop != null and gpop.find_child("OfflineNote", true, false) != null, "ghost popup opens offline with a note")
	if gpop != null:
		(gpop.find_child("FindButton", true, false) as Button).pressed.emit()
		for frame in 4:
			await process_frame
		_expect(not (gpop.find_child("FightButton", true, false) as Button).disabled, "found an opponent offline")
		(gpop as ModalPopup).close()
		await create_timer(0.3).timeout
	# Tài khoản (offline).
	var panel: ModalPopup = preload("res://prototype/net/account_panel.gd").open(game, lo)
	await process_frame
	var code: Label = panel.find_child("RecoveryCode", true, false) as Label
	_expect(code != null and code.text == "Cần kết nối mạng", "recovery code offline shows 'Cần kết nối mạng'")
	_expect(panel.find_child("PrivacyButton", true, false) != null
		and preload("res://prototype/net/account_panel.gd").privacy_url().begins_with("https://"), "account panel links to the privacy policy")
	var atoggle: CheckButton = panel.find_child("AnalyticsToggle", true, false) as CheckButton
	_expect(atoggle != null and atoggle.button_pressed == NetClient.analytics_enabled(), "account panel shows the analytics toggle")
	if atoggle != null:
		atoggle.button_pressed = false
		_expect(not NetClient.analytics_enabled(), "analytics toggle off → analytics_enabled false")
		atoggle.button_pressed = true
		_expect(NetClient.analytics_enabled(), "analytics toggle on → analytics_enabled true")
	(panel.find_child("DeleteAccountButton", true, false) as Button).pressed.emit()
	await process_frame
	var status: Label = panel.find_child("Status", true, false) as Label
	_expect(status != null and not status.text.is_empty(), "delete account offline shows a notice")
	panel.close()
	await create_timer(0.3).timeout
	print("[liveops_offline_fallback] %s" % ("FAIL" if failed else "PASS"))
	quit(1 if failed else 0)


## Analytics (Đợt D): bộ đệm ≤ 200 ở tài khoản, 0 request khi BASE_URL rỗng, gửi lô qua transport giả, tôn trọng opt-out.
func _analytics_checks() -> void:
	_expect(not NetClient.analytics_enabled() and not NetClient.buffer_event("session_start"), "analytics off until the player agrees")
	NetClient.set_analytics_enabled(true)
	SaveSystem.account_set(NetClient.ANALYTICS_BUFFER_KEY, [])
	var anet: Node = NetClient.new()
	root.add_child(anet)
	for i in 250:
		anet.track("spire_floor", {"floor": i})
	var buf: Array = NetClient.analytics_buffer()
	_expect(buf.size() == NetClient.ANALYTICS_MAX, "offline analytics buffer bounded at 200 (%d)" % buf.size())
	_expect(int(((buf[0] as Dictionary)["props"] as Dictionary)["floor"]) == 50 and int(((buf[buf.size() - 1] as Dictionary)["props"] as Dictionary)["floor"]) == 249,
		"oldest analytics events dropped first")
	_expect(str((buf[0] as Dictionary)["name"]) == "spire_floor" and int((buf[0] as Dictionary)["t"]) > 1700000000, "event has name + unix t")
	var off: Dictionary = await anet.flush_analytics(true)
	anet.maybe_flush_analytics()
	await process_frame
	_expect(bool(off.get("offline", false)) and anet.sent_count == 0, "empty BASE_URL: analytics makes zero requests (%d)" % anet.sent_count)
	# Opt-out: xoá bộ đệm, không ghi thêm.
	NetClient.set_analytics_enabled(false)
	anet.track("session_start")
	_expect(NetClient.analytics_buffer().is_empty() and not NetClient.analytics_enabled(), "opt-out clears the buffer and stops tracking")
	_expect(not NetClient.buffer_event("session_start"), "opt-out: static buffer_event refuses too")
	NetClient.set_analytics_enabled(true)
	# Gửi qua transport giả: ≤ 50 sự kiện / lô, giãn cách 60 s, lỗi mạng giữ lại.
	for i in 120:
		NetClient.buffer_event("rift_run_end", {"rooms": 5, "duration_s": 300 + i, "weekly": true})
	anet.transport = _fake
	fake_mode = "ok"
	fake_log.clear()
	analytics_bodies.clear()
	var r1: Dictionary = await anet.flush_analytics(true)
	_expect(bool(r1.get("ok", false)) and analytics_bodies.size() == 1, "analytics batch sent via fake transport")
	var sent_events: Array = (analytics_bodies[0] as Dictionary).get("events", []) if not analytics_bodies.is_empty() else []
	_expect(sent_events.size() == NetClient.ANALYTICS_BATCH and str((sent_events[0] as Dictionary)["name"]) == "rift_run_end", "batch holds 50 events (%d)" % sent_events.size())
	_expect(NetClient.analytics_buffer().size() == 70, "sent events removed from the buffer (%d left)" % NetClient.analytics_buffer().size())
	var r2: Dictionary = await anet.flush_analytics()
	_expect(bool(r2.get("throttled", false)) and analytics_bodies.size() == 1, "flush at most once every 60 s")
	fake_mode = "down"
	await anet.flush_analytics(true)
	_expect(NetClient.analytics_buffer().size() == 70, "network failure keeps analytics buffered")
	fake_mode = "ok"
	NetClient.set_analytics_enabled(false)
	var before: int = analytics_bodies.size()
	var r3: Dictionary = await anet.flush_analytics(true)
	_expect(analytics_bodies.size() == before and not bool(r3.get("ok", false)), "opt-out: no analytics request even online")
	NetClient.set_analytics_enabled(true)
	anet.transport = Callable()
	anet.forget_session(true)
	anet.queue_free()
	SaveSystem.account_set(NetClient.ANALYTICS_BUFFER_KEY, [])
	fake_log.clear()


func _foes(game: Node) -> Array:
	return game.enemies.filter(func(e: Variant) -> bool:
		return is_instance_valid(e) and not (e as PrototypeEnemy).dead and (e as Node).has_meta("endgame_enemy"))


func _first_foe(game: Node) -> PrototypeEnemy:
	var list: Array = _foes(game).filter(func(e: PrototypeEnemy) -> bool: return e.rank == "normal")
	return list[0] if not list.is_empty() else null


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error("[liveops_offline_fallback] " + message)
