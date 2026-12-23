extends SceneTree
## Đợt C1: Nâng Cấp Làng + Bến Thuyền Thám Hiểm (prototype/rpg/village_meta.gd).
##   chi phí/cấp công trình, Đèn Hải Đăng 12 → 18 → 24 giờ, Vườn Dược Thảo offline (tua đồng hồ lùi/tiến),
##   thám hiểm 2 nhân vật phụ (EXP chờ ở account, cộng khi tải khay), không cử được khay đang chơi,
##   hiệu ứng Lò Rèn, save round-trip, save cũ thiếu "village", tích hợp prototype_main + 2 điểm ở làng.
## Mọi file nằm trong thư mục tạm (OS.get_temp_dir()), không đụng save thật.
## godot --headless --path . --script res://tools/village_meta_test.gd

const VillageMeta := preload("res://prototype/rpg/village_meta.gd")
const DailySystems := preload("res://prototype/rpg/daily_systems.gd")
const UpgradePopup := preload("res://prototype/ui/village_upgrade_popup.gd")
const ExpeditionPopup := preload("res://prototype/ui/expedition_popup.gd")
const GameScene := preload("res://prototype/prototype_main.tscn")
const T0 := 1_790_000_000

var _failed := false
var _base := ""


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	if ok:
		print("  ok  ", what)
	else:
		_failed = true
		push_error("[village_meta_test] FAIL: " + what)


func _run() -> void:
	SaveSystem.enabled = false
	_base = OS.get_temp_dir().path_join("aether-village-%d" % OS.get_process_id())
	_rmrf(_base)
	DirAccess.make_dir_recursive_absolute(_base)
	_test_data_and_costs()
	_test_lantern_cap()
	_test_garden_clock()
	_test_forge_effects()
	_test_expeditions()
	_test_save_roundtrip()
	await _test_game_integration()
	SaveSystem.enabled = false
	SaveSystem.configure_root("user://")
	VillageMeta.active = null
	_rmrf(_base)
	print("[village_meta_test] %s" % ("FAIL" if _failed else "PASS"))
	quit(1 if _failed else 0)


func _rich_stats(level: int = 40) -> CharacterStats:
	var stats := CharacterStats.new()
	stats.configure_character("rogue")
	stats.level = level
	stats.gold = 100000
	for id: String in ["ore_iron", "ore_copper", "ore_silver", "ore_gold", "aether_shard", "herb_silverleaf",
			"bottle_empty", "herb_marshcap", "herb_emberroot", "herb_frostbloom", "gem_wood", "realm_seed",
			"realm_crystal", "shard_water", "gem_water", "stone_affix_lock"]:
		stats.add_item(ItemDB.get_item(id), 50)
	return stats


# ---------- 1. Dữ liệu + chi phí ----------

func _test_data_and_costs() -> void:
	print("[dữ liệu + chi phí nâng cấp]")
	var all_ids_ok := true
	var levels_ok := true
	for id: String in VillageMeta.BUILDINGS:
		var def: Dictionary = VillageMeta.building_def(id)
		levels_ok = levels_ok and (def.get("levels", []) as Array).size() == 5
		for lv: int in range(1, 6):
			var entry: Dictionary = VillageMeta.level_def(id, lv)
			levels_ok = levels_ok and not entry.is_empty()
			for key: String in entry.get("cost", {}):
				if key != "gold" and ItemDB.get_item(key) == null:
					all_ids_ok = false
					push_error("thiếu vật phẩm chi phí: %s" % key)
			for pair: Variant in entry.get("effects", {}).get("pool", []):
				if ItemDB.get_item(str(pair[0])) == null:
					all_ids_ok = false
					push_error("thiếu vật phẩm Vườn: %s" % str(pair[0]))
		levels_ok = levels_ok and VillageMeta.level_def(id, 1).get("cost", {}).is_empty()
	_expect(levels_ok, "4 công trình × 5 cấp, cấp 1 miễn phí")
	_expect(all_ids_ok, "mọi id chi phí/sản phẩm có trong ItemDB")
	for id: String in VillageMeta.data().get("forge_ur_recipes", {}):
		_expect(ItemDB.get_item(id) != null and ItemDB.get_item(id).rarity == "UR", "công thức UR Lò Rèn tồn tại: " + id)
	var v: RefCounted = VillageMeta.new()
	var poor := CharacterStats.new()
	poor.configure_character("rogue")
	poor.level = 40
	_expect(not v.can_upgrade("forge", poor) and v.upgrade_block_reason("forge", poor) == Loc.t("Thiếu nguyên liệu"), "thiếu nguyên liệu → không nâng")
	var low := _rich_stats(5)
	_expect(not v.can_upgrade("forge", low), "dưới Cấp 8 → không nâng Lò Rèn lên 2")
	var stats := _rich_stats()
	var gold_before: int = stats.gold
	var iron_before: int = stats.count_of("ore_iron")
	var cost: Dictionary = v.next_cost("forge")
	_expect(v.upgrade("forge", stats) and v.level_of("forge") == 2, "nâng Lò Rèn 1 → 2")
	_expect(stats.gold == gold_before - int(cost["gold"]) and stats.count_of("ore_iron") == iron_before - int(cost["ore_iron"]), "trừ đúng vàng + quặng")
	for i: int in 5:
		v.upgrade("forge", stats)
	_expect(v.level_of("forge") == 5 and v.is_max("forge") and v.next_cost("forge").is_empty(), "dừng ở Cấp 5")
	_expect(not v.upgrade("forge", stats), "Cấp 5 không nâng thêm")
	_expect(v.effect_lines("forge").size() == 3 and v.effect_lines("dock", 3).size() == 3, "mô tả hiệu ứng")


# ---------- 2. Đèn Hải Đăng 12 → 18 → 24 ----------

func _test_lantern_cap() -> void:
	print("[Ngọn Đèn Hải Đăng: trần tích lũy]")
	var v: RefCounted = VillageMeta.new()
	var d: RefCounted = DailySystems.new()
	v.apply_to_daily(d)
	_expect(d.lantern_cap_hours() == 12, "Cấp 1: 12 giờ")
	v.levels["lighthouse"] = 3
	v.apply_to_daily(d)
	_expect(d.lantern_cap_hours() == 18, "Cấp 3: 18 giờ")
	v.levels["lighthouse"] = 5
	v.apply_to_daily(d)
	_expect(d.lantern_cap_hours() == 24, "Cấp 5: 24 giờ")
	d.lantern_last_claim_unix = T0
	_expect(d.lantern_elapsed(T0 + 30 * 3600) == 24 * 3600, "tích tối đa 24 giờ")
	var low: RefCounted = VillageMeta.new()
	low.apply_to_daily(d)
	_expect(d.lantern_cap_hours() == 24, "nhân vật đèn thấp hơn không làm tụt trần tài khoản")
	var saved: Dictionary = d.to_dict()
	var d2: RefCounted = DailySystems.new()
	d2.from_dict(JSON.parse_string(JSON.stringify(saved)))
	_expect(d2.lantern_cap_hours() == 24, "trần được lưu (lantern_cap_bonus_hours)")
	# Tỉ lệ Trang Sách Cổ: cùng hạt giống, ngưỡng cao hơn → không ít trang hơn; +20% qua 24 giờ (8 khối).
	var base := DailySystems.new()
	base.lantern_cap_bonus_hours = 12
	var plus := DailySystems.new()
	plus.lantern_cap_bonus_hours = 12
	v.apply_to_daily(plus)
	_expect(is_equal_approx(plus.lantern_page_bonus, 0.2), "Cấp 5: +20% Trang Sách Cổ")
	var more := true
	var gained := 0
	for k: int in 40:
		base.lantern_last_claim_unix = T0 + k * 977
		plus.lantern_last_claim_unix = T0 + k * 977
		var a: int = int(base.lantern_yield(24 * 3600, 20, 3)["items"].get("martial_tome_fragment", 0))
		var b: int = int(plus.lantern_yield(24 * 3600, 20, 3)["items"].get("martial_tome_fragment", 0))
		more = more and b >= a
		gained += b - a
	_expect(more and gained > 0, "Đèn cấp cao rơi nhiều Trang Sách Cổ hơn (+%d trang / 40 lần)" % gained)


# ---------- 3. Vườn Dược Thảo offline ----------

func _test_garden_clock() -> void:
	print("[Vườn Dược Thảo: sản lượng offline + tua đồng hồ]")
	var v: RefCounted = VillageMeta.new()
	var stats := _rich_stats()
	_expect(v.claim_garden(stats, T0).is_empty() and v.garden_last_unix == T0, "lần đầu: đặt mốc, chưa có gì")
	_expect(v.garden_units(T0 + 3600) == 0, "Cấp 1 (0,5/giờ): sau 1 giờ chưa đủ 1 món")
	_expect(v.garden_units(T0 + 3 * 3600) == 1, "sau 3 giờ: 1 món")
	var preview: Dictionary = v.garden_preview(T0 + 3 * 3600)
	var before: int = _bag_total(stats)
	var got: Dictionary = v.claim_garden(stats, T0 + 3 * 3600)
	_expect(_same(got.get("items"), preview.get("items")) and _bag_total(stats) == before + 1, "xem trước = nhận thật, vào túi")
	_expect(v.garden_last_unix == T0 + 2 * 3600, "giữ phần lẻ 1 giờ chưa đủ món")
	# Tua ngược.
	_expect(v.claim_garden(stats, T0 - 5000).is_empty() and v.garden_last_unix == T0 - 5000, "đồng hồ tua ngược → không thưởng, mốc kẹp về hiện tại")
	_expect(v.garden_elapsed(T0 - 9000) == 0, "thời gian âm → 0")
	# Tua tiến xa: kẹp trần.
	var far: int = T0 - 5000 + 100 * 3600
	_expect(v.garden_units(far) == 4, "tiến 100 giờ: kẹp trần 8 giờ → 4 món")
	v.levels["garden"] = 5
	_expect(v.garden_units(far) == 24, "Cấp 5 (1,5/giờ, 16 giờ): 24 món")
	got = v.claim_garden(stats, far)
	_expect(int(got.get("units", 0)) == 24 and v.garden_last_unix == far, "chạm trần → mốc về bây giờ")
	var rare := false
	for id: String in got.get("items", {}):
		rare = rare or id.begins_with("potion_")
	_expect(rare, "Cấp 5 sinh bình thuốc")
	_expect(v.claim_garden(stats, far + 60).is_empty(), "vừa nhận xong → trống")


func _bag_total(stats: CharacterStats) -> int:
	var n: int = 0
	for e: Dictionary in stats.inventory:
		n += int(e.get("count", 1))
	return n


# ---------- 4. Lò Rèn ----------

func _test_forge_effects() -> void:
	print("[Lò Rèn Hagan: tỉ lệ, hoàn vàng, công thức UR]")
	var v: RefCounted = VillageMeta.new()
	VillageMeta.active = v
	var stats := _rich_stats()
	var base_stock: Dictionary = {"greatsword_ssr": {"gold": 1}}
	_expect(VillageMeta.craft_stock(base_stock).size() == 1, "Cấp 1: chưa có công thức UR thêm")
	var entry: Dictionary = {"item": ItemDB.get_item("sword_mistblue"), "plus": 12, "refine_fails": 0}
	_expect(not VillageMeta.refine_rescue(stats, entry, 0.5, 0.0), "Cấp 1: không cộng tỉ lệ")
	v.levels["forge"] = 5
	_expect(VillageMeta.craft_stock(base_stock).size() == 5, "Cấp 5: thêm 4 công thức UR")
	_expect(not VillageMeta.refine_rescue(stats, entry, 0.5, 0.99), "lần tung thứ 2 trượt → giữ thất bại")
	_expect(VillageMeta.refine_rescue(stats, entry, 0.5, 0.1) and int(entry["plus"]) == 13 and int(entry["refine_fails"]) == 0, "+10% (p = 0,1/0,5 = 0,2): tung 0,1 → thành công +13")
	_expect(not VillageMeta.refine_rescue(stats, entry, 1.0, 0.0), "tỉ lệ đã 100% → không can thiệp")
	var gold: int = stats.gold
	_expect(VillageMeta.reforge_refund(stats, 300) == 60 and stats.gold == gold + 60, "tẩy dòng: hoàn 20% vàng")
	VillageMeta.active = null
	_expect(VillageMeta.active_refine_bonus() == 0.0 and VillageMeta.reforge_refund(stats, 300) == 0, "không có làng → không hiệu ứng")


# ---------- 5. Thám hiểm ----------

func _fixture(cls: String, level: int, player_name: String) -> Dictionary:
	var stats := CharacterStats.new()
	stats.configure_character(cls)
	stats.level = level
	stats.player_name = player_name
	stats.gold = 500
	return {"world_position": [2.0, 0.5, 8.0], "stats": stats.to_dict(), "quest_manager": {"states": {}, "progress": {}}, "map_exploration": {}}


func _test_expeditions() -> void:
	print("[Bến Thuyền Thám Hiểm: 2 nhân vật phụ, EXP chờ, khay đang chơi]")
	var dir: String = _base.path_join("expedition")
	DirAccess.make_dir_recursive_absolute(dir)
	SaveSystem.configure_root(dir)
	SaveSystem.enabled = true
	SaveSystem.boot()
	SaveSystem.select_slot(1)
	SaveSystem.save(_fixture("mage", 12, "Lam"))
	SaveSystem.select_slot(2)
	SaveSystem.save(_fixture("knight", 20, "Bram"))
	SaveSystem.select_slot(0)
	SaveSystem.save(_fixture("rogue", 30, "Aren"))
	var slot1_text: String = FileAccess.get_file_as_string(SaveSystem.slot_path(1))
	var slot2_text: String = FileAccess.get_file_as_string(SaveSystem.slot_path(2))
	var v: RefCounted = VillageMeta.new()
	var alts: Array[Dictionary] = VillageMeta.alt_slots()
	var alt_ids: Array[int] = []
	for s: Dictionary in alts:
		alt_ids.append(int(s["index"]))
	_expect(alt_ids == [1, 2], "nhân vật phụ = khay 1, 2 (không gồm khay đang chơi)")
	_expect(not v.start_block_reason([0], 4).is_empty() and v.start_expedition([0], 4, T0) == Loc.t("Không thể cử nhân vật đang chơi"), "không cử được khay đang chơi")
	_expect(not v.start_expedition([1], 8, T0).is_empty(), "Bến Cấp 1: chưa có chuyến 8 giờ")
	_expect(not v.start_expedition([1, 2], 4, T0).is_empty(), "Bến Cấp 1: chỉ 1 nhân vật cùng lúc")
	_expect(not v.start_expedition([3], 4, T0).is_empty(), "khay trống → không cử")
	v.levels["dock"] = 3
	_expect(v.start_expedition([1, 2], 8, T0) == "", "Bến Cấp 3: cử 2 nhân vật đi 8 giờ")
	_expect(VillageMeta.slot_on_expedition(1) and VillageMeta.slot_on_expedition(2) and not VillageMeta.slot_on_expedition(0), "thẻ khay 1, 2 đang thám hiểm")
	_expect(not v.start_expedition([1], 4, T0).is_empty(), "đang đi → không cử lại")
	var on_disk: Dictionary = _account_on_disk()
	_expect((on_disk.get(VillageMeta.ACCOUNT_KEY, {}).get("trips", []) as Array).size() == 2, "chuyến đi ghi ở account_save.json")
	var stats := CharacterStats.new()
	stats.from_dict(SaveSystem.load_data().get("stats", {}))
	_expect(v.claim_expeditions(stats, T0 + 3600).is_empty(), "chưa về → không nhận")
	_expect(VillageMeta.trip_remaining(VillageMeta.trips()[0], T0 + 3600) == 7 * 3600, "còn 7 giờ")
	# Tua đồng hồ lùi trước lúc khởi hành: mốc kẹp về hiện tại, không về sớm.
	_expect(VillageMeta.ready_trips(T0 - 600).is_empty(), "tua lùi → vẫn chưa về")
	var gold0: int = stats.gold
	var pages0: int = stats.count_of("martial_tome_fragment")
	var got: Dictionary = v.claim_expeditions(stats, T0 + 9 * 3600)
	_expect(int(got.get("count", 0)) == 2 and VillageMeta.trips().is_empty(), "về bến: nhận 2 chuyến")
	_expect(stats.gold > gold0 and stats.count_of("martial_tome_fragment") >= pages0 + 4, "vàng + Trang Sách Cổ vào túi nhân vật đang chơi")
	var exp1: int = VillageMeta.pending_exp_for(1)
	var exp2: int = VillageMeta.pending_exp_for(2)
	_expect(exp1 > 0 and exp2 > 0, "EXP chờ cho khay 1 (%d) và 2 (%d)" % [exp1, exp2])
	_expect(FileAccess.get_file_as_string(SaveSystem.slot_path(1)) == slot1_text and FileAccess.get_file_as_string(SaveSystem.slot_path(2)) == slot2_text, "không ghi vào file khay khác")
	var pending_disk: Dictionary = _account_on_disk().get(VillageMeta.ACCOUNT_KEY, {}).get("pending_exp", {})
	_expect(pending_disk.has("1") and pending_disk.has("2"), "EXP chờ đã ghi account")
	# Tải khay 1: cộng EXP.
	SaveSystem.select_slot(1)
	var mage := CharacterStats.new()
	mage.from_dict(SaveSystem.load_data().get("stats", {}))
	var total0: int = mage.total_exp_earned
	_expect(VillageMeta.apply_pending_exp(mage, 1) == exp1 and mage.total_exp_earned == total0 + exp1, "tải khay 1 → cộng %d EXP" % exp1)
	_expect(VillageMeta.apply_pending_exp(mage, 1) == 0 and VillageMeta.pending_exp_for(1) == 0, "chỉ cộng một lần")
	# Khay 2 bị xoá rồi tạo nhân vật khác: không nhận EXP của người cũ.
	SaveSystem.select_slot(2)
	var stranger := CharacterStats.new()
	stranger.configure_character("ranger")
	stranger.player_name = "Khác"
	_expect(VillageMeta.apply_pending_exp(stranger, 2) == 0 and VillageMeta.pending_exp_for(2) == 0, "nhân vật khác trong khay 2 → bỏ EXP chờ")
	# Chế độ đường dẫn tùy chỉnh (1 khay): không có nhân vật phụ.
	SaveSystem.enabled = false
	SaveSystem.path = _base.path_join("custom.json")
	_expect(VillageMeta.alt_slots().is_empty() and not v.start_block_reason([1], 4).is_empty(), "1 khay → không thám hiểm")
	SaveSystem.configure_root(dir)


# ---------- 6. Lưu / tải ----------

func _test_save_roundtrip() -> void:
	print("[save round-trip + save cũ]")
	var v: RefCounted = VillageMeta.new()
	v.levels = {"forge": 5, "garden": 3, "lighthouse": 2, "dock": 4}
	v.garden_last_unix = T0 + 77
	var back: RefCounted = VillageMeta.new()
	back.restore(JSON.parse_string(JSON.stringify(v.to_save())))
	_expect(back.level_of("forge") == 5 and back.level_of("garden") == 3 and back.level_of("lighthouse") == 2 and back.level_of("dock") == 4 and back.garden_last_unix == T0 + 77, "round-trip qua JSON")
	var old: RefCounted = VillageMeta.new()
	old.restore(({} as Dictionary).get("village", null))
	var all_one := true
	for id: String in VillageMeta.BUILDINGS:
		all_one = all_one and old.level_of(id) == 1
	_expect(all_one and old.garden_last_unix == 0, "save cũ thiếu \"village\" → cấp 1, mặc định an toàn")
	var junk: RefCounted = VillageMeta.new()
	junk.restore({"levels": {"forge": 99, "garden": -3, "dock": "x"}, "garden_last_unix": -5})
	_expect(junk.level_of("forge") == 5 and junk.level_of("garden") == 1 and junk.level_of("dock") == 1 and junk.garden_last_unix == 0, "dữ liệu hỏng bị kẹp")
	junk.restore("rác")
	_expect(junk.level_of("forge") == 1, "khối không phải Dictionary → mặc định")


# ---------- 7. Tích hợp prototype_main ----------

func _test_game_integration() -> void:
	print("[prototype_main: tải khay cộng EXP thám hiểm, lưu khóa village, 2 điểm ở làng]")
	var dir: String = _base.path_join("game")
	DirAccess.make_dir_recursive_absolute(dir)
	SaveSystem.configure_root(dir)
	SaveSystem.enabled = true
	SaveSystem.boot()
	SaveSystem.select_slot(0)
	SaveSystem.save(_fixture("rogue", 9, "Aren"))
	SaveSystem.select_slot(1)
	var old_save: Dictionary = _fixture("mage", 10, "Lam")
	old_save["village"] = {"levels": {"lighthouse": 5, "dock": 3}}
	SaveSystem.save(old_save)
	SaveSystem.account_set(VillageMeta.ACCOUNT_KEY, {"trips": [], "pending_exp": {"1": {"exp": 250, "class": "mage", "name": "Lam"}}})
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	for i: int in 3:
		await process_frame
	_expect(game.char_stats.character_id == "mage", "tải khay 1 (Pháp Sư)")
	_expect(game.char_stats.total_exp_earned >= 250 and VillageMeta.pending_exp_for(1) == 0, "EXP thám hiểm chờ được cộng khi tải khay")
	_expect(game.village_meta != null and game.village_meta.level_of("lighthouse") == 5 and VillageMeta.active == game.village_meta, "khôi phục cấp làng")
	_expect(game.daily.lantern_cap_hours() == 24, "Đèn Hải Đăng cấp 5 → trần 24 giờ trong game")
	var on_disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.slot_path(1)))
	_expect(on_disk.get("village", {}).get("levels", {}).get("lighthouse", 0) == 5.0, "_save_game ghi khóa village")
	var board: Node3D = game.village_root.village_board
	var dock: Node3D = game.village_root.village_dock
	var actions: Dictionary = {}
	for entry: Dictionary in game.npcs:
		if entry.get("node") == board or entry.get("node") == dock:
			actions[entry["node"]] = entry.get("action")
	_expect(board != null and dock != null and actions.size() == 2, "làng có bảng Nâng Cấp Làng + Bến Thuyền")
	for spot: Vector3 in [Vector3(-9, 0, 1.2), Vector3(-11.2, 0, 2.6), Vector3(-17.5, 0, -19.5), Vector3(5.0, 0, -23.5)]:
		_expect(board.global_position.distance_to(spot) > 4.0 and dock.global_position.distance_to(spot) > 4.0, "không chồng điểm cũ %s" % str(spot))
	if actions.has(board):
		(actions[board] as Callable).call()
		await process_frame
		var popup: Node = game.popup_layer.find_child("VillageUpgradePopup", true, false)
		_expect(popup != null and popup.find_child("Building_dock", true, false) != null, "bảng mở popup Nâng Cấp Làng (4 thẻ)")
		if popup != null:
			popup.queue_free()
	if actions.has(dock):
		(actions[dock] as Callable).call()
		await process_frame
		var popup2: Node = game.popup_layer.find_child("ExpeditionPopup", true, false)
		_expect(popup2 != null and popup2.find_child("Alt0", true, false) != null and popup2.find_child("Alt1", true, false) == null, "Bến Thuyền: chọn được khay 0, không có khay đang chơi")
		if popup2 != null:
			var alt: Button = popup2.find_child("Alt0", true, false)
			alt.button_pressed = true
			var start: Button = popup2.find_child("Start", true, false)
			_expect(start != null and not start.disabled, "chọn 1 nhân vật phụ → bật Khởi hành")
			start.pressed.emit()
			await process_frame
			_expect(VillageMeta.slot_on_expedition(0), "bấm Khởi hành → khay 0 đi thám hiểm")
			popup2.queue_free()
	await process_frame
	game.free()
	await process_frame
	SaveSystem.enabled = false


# ---------- tiện ích ----------

func _account_on_disk() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.account_file()))
	return parsed if parsed is Dictionary else {}


func _same(a: Variant, b: Variant) -> bool:
	return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)


func _rmrf(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub: String in d.get_directories():
		_rmrf(dir.path_join(sub))
	for file: String in d.get_files():
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
