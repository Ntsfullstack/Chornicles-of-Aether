extends SceneTree
## Sự kiện theo lịch: đúng ngày bật, đúng ngày tắt, cộng thưởng đúng, bản 1.0 không có, HUD hiện dòng sự kiện.
##   Godot --headless --path . --script res://tools/events_test.gd

const Events := preload("res://prototype/net/events.gd")
const Release := preload("res://prototype/rpg/release_gate.gd")

var _failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	_failed += int(not ok)


func _on(day: String) -> String:
	Events.now_override = int(Time.get_unix_time_from_datetime_string(day + "T12:00:00"))
	return str(Events.current().get("id", ""))


func _run() -> void:
	_expect(not Events.enabled() and Events.boost("exp", 100) == 100 and Events.summary().is_empty(), "bản đủ (editor/test) mặc định tắt")
	Release.use("1.0")
	_expect(not Events.enabled(), "1.0 chưa có sự kiện")
	Release.use("1.1")
	_expect(Events.enabled(), "1.1 có sự kiện")
	Release.use(Release.FULL)
	var cases: Dictionary = {
		"2027-02-03": "", "2027-02-04": "lantern_spring", "2027-02-12": "lantern_spring", "2028-01-26": "lantern_spring",
		"2027-12-19": "beacon_weekend", "2027-12-20": "first_snow", "2027-12-31": "first_snow", "2028-01-02": "first_snow", "2028-01-03": "",
		"2027-10-25": "pumpkin_night", "2027-11-01": "pumpkin_night", "2027-11-02": "", "2027-07-14": "summer_sea", "2027-07-15": "",
		"2027-03-06": "beacon_weekend", "2027-03-07": "beacon_weekend", "2027-03-08": "",
	}
	for day: String in cases:
		var got: String = _on(day)
		_expect(got == cases[day], "%s → %s" % [day, got if not got.is_empty() else "không có"])
	for e: Dictionary in Events.defs():
		_expect(float(e["exp"]) >= 1.0 and float(e["exp"]) <= 1.5 and float(e["gold"]) >= 1.0 and float(e["gold"]) <= 1.5, "%s thưởng trong khoảng 0–50%%" % e["id"])
	_on("2027-02-04")
	_expect(Events.boost("exp", 100) == 125 and Events.boost("gold", 10) == 15, "nhân thưởng")
	await _test_game()
	print("EVENTS_%s failed=%d" % ["PASS" if _failed == 0 else "FAIL", _failed])
	quit(int(_failed > 0))


func _test_game() -> void:
	SaveSystem.enabled = false
	var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	for i: int in 400:
		await process_frame
		if game.get("_world_ready") == true:
			break
	game.quest_expanded = true
	game._update_side_quest_hud()
	_expect(game.event_label.visible and game.event_label.text.contains("50%"), "HUD: %s" % game.event_label.text)
	var gold: int = game.char_stats.gold
	game._collect_drop(game._spawn_coin_drop(game.player.global_position, 20))
	_expect(game.char_stats.gold == gold + 30, "nhặt 20 vàng → +%d" % (game.char_stats.gold - gold))
	_on("2027-02-03")
	game._update_side_quest_hud()
	_expect(not game.event_label.visible, "hết sự kiện thì ẩn dòng HUD")
	game.queue_free()
	await process_frame
