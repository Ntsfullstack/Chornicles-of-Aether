extends SceneTree
## Đợt D: Cửa Hàng Rạn Nứt / Đấu Trường (prototype/world/endgame_shop.gd + ui/endgame_shop_popup.gd).
## - Mua đủ / thiếu điểm; giới hạn tuần + làm mới khi sang tuần ISO mới.
## - Trang phục trao qua Cosmetics.grant, không mua lại được.
## - Mọi id vật phẩm có trong ItemDB, mọi id trang phục có trong cosmetics.json.
## - Save khứ hồi khoá "endgame_shop"; save cũ thiếu khoá → mặc định.
## - Nút "Cửa Hàng" có trong popup cổng Rạn Nứt và popup Đấu Bóng Ma.
## Không chạm save thật: SaveSystem.path tạm (chế độ đường dẫn tùy chỉnh → tài khoản chỉ trong bộ nhớ).

const GameScene := preload("res://prototype/prototype_main.tscn")
const Shop := preload("res://prototype/world/endgame_shop.gd")
const ShopPopup := preload("res://prototype/ui/endgame_shop_popup.gd")
const Cosmetics := preload("res://prototype/rpg/cosmetics.gd")
const Week := preload("res://prototype/net/week.gd")

var failed: bool = false


func _initialize() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("endgame-shop-test-%d.json" % OS.get_process_id())
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	if ok:
		print("PASS ", what)
	else:
		failed = true
		push_error("FAIL " + what)
		print("FAIL ", what)


func _give(stats: CharacterStats, id: String, n: int) -> void:
	stats.add_item(ItemDB.get_item(id), n)


func _close_popups(game: Node) -> void:
	for child: Node in game.popup_layer.get_children():
		game.popup_layer.remove_child(child)
		child.free()


func _run() -> void:
	# ------------------------------------------------------------------ dữ liệu
	var shop: RefCounted = Shop.new()
	_expect(shop.shop_ids().size() == 2 and shop.currency("rift") == "rift_point" and shop.currency("arena") == "arena_point",
		"two shops with rift_point / arena_point")
	_expect(ItemDB.get_item("rift_point") != null and ItemDB.get_item("arena_point") != null, "currencies exist in item_db")
	var wanted_cos: Array[String] = ["avatar_frame_rift", "aura_rift_violet", "title_rift_walker",
		"avatar_frame_arena", "aura_arena_ember", "title_arena_duelist"]
	var seen_cos: Array[String] = []
	for shop_id: String in shop.shop_ids():
		for e: Variant in shop.entries(shop_id):
			var key: String = Shop.entry_key(e)
			if Shop.is_cosmetic(e):
				seen_cos.append(key)
				_expect(Cosmetics.is_known(key), "%s: cosmetic %s exists in cosmetics.json" % [shop_id, key])
				_expect(int(e.get("weekly", 0)) == 0, "%s: cosmetic %s has no weekly limit (one-time)" % [shop_id, key])
			else:
				var item: ItemData = ItemDB.get_item(key)
				_expect(item != null, "%s: item %s exists in item_db" % [shop_id, key])
				_expect(int(e.get("weekly", 0)) > 0, "%s: material %s has a weekly limit" % [shop_id, key])
				_expect(item != null and item.slot == "", "%s: %s is economy-only (no equipment)" % [shop_id, key])
			_expect(int(e.get("price", 0)) > 0, "%s: %s has a price" % [shop_id, key])
	for id: String in wanted_cos:
		_expect(id in seen_cos, "cosmetic %s is on sale" % id)
	# Giá: 1 trang phục ≈ 8–12 lượt, 1 Đá Khóa Dòng ≈ 2–3 lượt.
	var rift_bundle: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/world/aether_rift.json")) as Dictionary)["rewards"]
	var per_run: int = 0
	for key: String in ["room", "elite", "clear"]:
		for pair: Variant in rift_bundle[key]:
			if str(pair[0]) == "rift_point":
				per_run += int(pair[1]) * (5 if key == "room" else 1)
	_expect(per_run == 22, "a full rift run gives 22 rift points (%d)" % per_run)
	var per_win: int = preload("res://prototype/net/ghost_arena.gd").WIN_POINTS
	for pair: Array in [["rift", per_run], ["arena", per_win]]:
		for e: Variant in shop.entries(pair[0]):
			var runs: float = float(e["price"]) / float(pair[1])
			if Shop.is_cosmetic(e):
				_expect(runs >= 8.0 and runs <= 12.0, "%s %s costs %.1f runs (8–12)" % [pair[0], Shop.entry_key(e), runs])
			elif Shop.entry_key(e) == "stone_affix_lock":
				_expect(runs >= 2.0 and runs <= 3.0, "%s stone_affix_lock costs %.1f runs (2–3)" % [pair[0], runs])

	# ------------------------------------------------------------------ game
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var stats: CharacterStats = game.char_stats
	stats.level = 30
	stats.invalidate_derived()
	_expect(game.endgame_shop != null, "game exposes endgame_shop")
	shop = game.endgame_shop
	shop.week_override = "2026-W52"
	var rp0: int = stats.count_of("rift_point")
	_expect(not shop.buy(stats, "rift", "stone_affix_lock") and shop.check(stats, "rift", "stone_affix_lock") == "Không đủ điểm",
		"cannot buy without enough points")
	_expect(stats.count_of("rift_point") == rp0 and stats.count_of("stone_affix_lock") == 0, "failed buy changes nothing")
	_give(stats, "rift_point", 200)
	var locks0: int = stats.count_of("stone_affix_lock")
	_expect(shop.buy(stats, "rift", "stone_affix_lock"), "buy stone_affix_lock with enough points")
	_expect(stats.count_of("rift_point") == rp0 + 200 - 55 and stats.count_of("stone_affix_lock") == locks0 + 1,
		"price charged and item granted")
	_expect(shop.bought_count("rift", "stone_affix_lock") == 1, "weekly counter 1/3")
	_expect(shop.buy(stats, "rift", "stone_affix_lock") and shop.buy(stats, "rift", "stone_affix_lock"), "buy up to the weekly limit")
	var rp_limit: int = stats.count_of("rift_point")
	_expect(not shop.buy(stats, "rift", "stone_affix_lock") and shop.check(stats, "rift", "stone_affix_lock") == "Hết lượt tuần này",
		"4th stone this week is refused")
	_expect(stats.count_of("rift_point") == rp_limit, "refused buy does not charge")
	_expect(shop.bought_count("arena", "stone_affix_lock") == 0, "limits are per shop")
	shop.week_override = "2026-W53"
	_expect(shop.bought_count("rift", "stone_affix_lock") == 0 and shop.week_id == "2026-W53", "new ISO week resets the counters")
	_give(stats, "rift_point", 100)
	_expect(shop.buy(stats, "rift", "stone_affix_lock"), "can buy again in the new week")
	_expect(Week.previous_week_id("2027-W01") == "2026-W53", "week helper agrees on the year boundary")

	# Trang phục
	var cos_id: String = "title_rift_walker"
	_expect(not Cosmetics.owns(cos_id), "title_rift_walker not owned at start")
	_give(stats, "rift_point", 400)
	var rp_c: int = stats.count_of("rift_point")
	_expect(shop.buy(stats, "rift", cos_id), "buy title_rift_walker")
	_expect(Cosmetics.owns(cos_id), "cosmetic granted through Cosmetics.grant (account level)")
	_expect(stats.count_of("rift_point") == rp_c - 180, "cosmetic price charged")
	_expect(not shop.buy(stats, "rift", cos_id) and shop.check(stats, "rift", cos_id) == "Đã sở hữu", "cosmetic cannot be bought twice")
	_expect(stats.count_of("rift_point") == rp_c - 180, "second cosmetic attempt does not charge")
	_give(stats, "arena_point", 60)
	var ap: int = stats.count_of("arena_point")
	_expect(shop.buy(stats, "arena", "avatar_frame_arena") and Cosmetics.owns("avatar_frame_arena")
		and stats.count_of("arena_point") == ap - 60, "arena frame bought with arena points")

	# ------------------------------------------------------------------ popup
	var popup: ModalPopup = game._endgame_shop_open("rift")
	await process_frame
	_expect(popup != null and popup.name == "EndgameShopPopup", "shop popup opens")
	var rows: Node = popup.find_child("Rows", true, false)
	_expect(rows != null and rows.get_child_count() == shop.entries("rift").size(), "one row per entry")
	var lock_row: Node = rows.find_child("Row_stone_affix_lock", false, false)
	_expect(lock_row != null and (lock_row.find_child("Limit", true, false) as Label).text == "1/3 tuần này", "row shows x/y this week")
	var owned_row: Node = rows.find_child("Row_" + cos_id, false, false)
	var owned_btn := owned_row.find_child("Buy", true, false) as Button
	_expect(owned_btn.disabled and owned_btn.text == "Đã sở hữu", "owned cosmetic row is disabled")
	var reforge_btn := rows.find_child("Row_reforge_stone", false, false).find_child("Buy", true, false) as Button
	_expect(not reforge_btn.disabled, "affordable row has an enabled Buy button")
	reforge_btn.pressed.emit()
	await process_frame
	var confirm: Node = game.popup_layer.find_child("EndgameShopConfirm", true, false)
	_expect(confirm != null, "Buy asks for confirmation")
	var rs: int = stats.count_of("reforge_stone")
	ShopPopup.buy(game, shop, "rift", "reforge_stone", popup)
	await process_frame
	_expect(stats.count_of("reforge_stone") == rs + 1, "popup buy grants the item")
	var bal := popup.find_child("Balance", true, false) as Label
	_expect(bal.text.ends_with(": %d" % stats.count_of("rift_point")), "balance refreshes after buying (%s)" % bal.text)
	_close_popups(game)

	# ------------------------------------------------------------------ nút vào
	game.aether_rift.open_gate()
	await process_frame
	var gate_btn := game.popup_layer.find_child("EndgameShopButton", true, false) as Button
	_expect(gate_btn != null, "rift gate popup has the Shop button")
	if gate_btn != null:
		gate_btn.pressed.emit()
		await process_frame
		var opened: Node = game.popup_layer.find_child("EndgameShopPopup", true, false)
		_expect(opened != null and str(opened.get_meta("shop_id", "")) == "rift", "gate button opens the rift shop")
	_close_popups(game)
	game._liveops_open_ghost_arena()
	await process_frame
	var ghost_btn := game.popup_layer.find_child("EndgameShopButton", true, false) as Button
	_expect(game.popup_layer.find_child("GhostArenaPopup", true, false) != null and ghost_btn != null, "ghost arena popup has the Shop button")
	if ghost_btn != null:
		ghost_btn.pressed.emit()
		await process_frame
		var opened2: Node = game.popup_layer.find_child("EndgameShopPopup", true, false)
		_expect(opened2 != null and str(opened2.get_meta("shop_id", "")) == "arena", "ghost button opens the arena shop")
	_close_popups(game)

	# ------------------------------------------------------------------ save
	shop.week_override = ""
	_give(stats, "arena_point", 10)
	_expect(shop.buy(stats, "arena", "reforge_stone") and shop.buy(stats, "arena", "reforge_stone"), "buy twice in the real week")
	var expected: Dictionary = shop.to_save()
	SaveSystem.enabled = true
	game._save_game()
	SaveSystem.enabled = false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.path))
	var saved: Dictionary = (parsed as Dictionary).get("data", parsed) if parsed is Dictionary else {}
	if not saved.has("endgame_shop") and saved.get("slot") is Dictionary:
		saved = saved["slot"]
	_expect(saved.get("endgame_shop") is Dictionary, "save has the endgame_shop key")
	game.queue_free()
	await process_frame
	SaveSystem.enabled = true
	var game2: Node = GameScene.instantiate()
	root.add_child(game2)
	await process_frame
	SaveSystem.enabled = false
	_expect(game2.endgame_shop.to_save() == expected, "save round-trip restores weekly counts (%s)" % [game2.endgame_shop.to_save()])
	_expect(game2.endgame_shop.bought_count("arena", "reforge_stone") == 2, "restored count 2/10")
	var old: Dictionary = (saved as Dictionary).duplicate(true)
	old.erase("endgame_shop")
	game2._load_game(old)
	_expect(game2.endgame_shop.to_save().get("bought", {}).is_empty(), "old save without the key loads defaults")
	_expect(game2.endgame_shop.bought_count("rift", "stone_affix_lock") == 0, "defaults: nothing bought")
	var restored := Shop.new()
	restored.restore("garbage")
	_expect(restored.bought.is_empty(), "malformed endgame_shop value falls back to defaults")
	game2.queue_free()
	await process_frame
	if FileAccess.file_exists(SaveSystem.path):
		DirAccess.remove_absolute(SaveSystem.path)
	print("endgame_shop_test: ", "FAILED" if failed else "ALL PASS")
	quit(1 if failed else 0)
