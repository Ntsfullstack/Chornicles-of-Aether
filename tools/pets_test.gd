extends SceneTree
## Thú Đồng Hành (bản 2.3): dữ liệu, kết bạn, cho ăn, tài lẻ, theo chân, popup, lưu/tải, gộp hai máy.
##   godot --headless --path . --script res://tools/pets_test.gd

const Pets := preload("res://prototype/rpg/pets_db.gd")
const Release := preload("res://prototype/rpg/release_gate.gd")
const PetsPopup := preload("res://prototype/ui/pets_popup.gd")
var failures: int = 0
var game: Node


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void:
		print("[pets] FAIL · quá giờ")
		quit(1))
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("[pets] FAIL · " + what)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _run() -> void:
	SaveSystem.enabled = false
	SaveSystem.path = OS.get_temp_dir().path_join("pets-%d.json" % OS.get_process_id())
	SaveSystem.account_set("pets", {})
	_check_data()
	_check_rules()
	_check_merge()
	SaveSystem.account_set("pets", {})
	game = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	for i: int in 6:
		await process_frame
	game.ensure_all_regions_built()
	game.quest_manager.states[QuestManager.OPENING_QUEST] = QuestManager.ACTIVE
	await _wait(0.7)
	_expect(not game.pets.wild["shiba"].visible, "Màn mở đầu chưa có thú hoang")
	game.quest_manager.states[QuestManager.OPENING_QUEST] = QuestManager.REWARDED
	_expect(game.pets != null and game.pets.wild.size() == 11, "11 thú hoang có trong thế giới")
	await _check_befriend()
	await _check_perks()
	await _check_popup()
	await _check_ground()
	Release.use("2.2")
	_expect(Pets.ids().is_empty() and Pets.active().is_empty(), "Bản 2.2 chưa có thú")
	Release.use(Release.FULL)
	print("[pets] %s" % ("PASS · dữ liệu, kết bạn, cho ăn, tài lẻ, popup, gộp máy" if failures == 0 else "FAIL · %d lỗi" % failures))
	quit(1 if failures > 0 else 0)


func _check_data() -> void:
	var sources: Dictionary = {}
	var raw: Dictionary = FoodTreasure.data()
	for shop: String in ["food_stock", "fisher_stock"]:
		sources.merge(raw[shop])
	for rows: Array in raw["fishing"].values():
		for row: Array in rows:
			sources[row[0]] = 1
	for point: Array in Foraging.POINTS:
		sources[point[4]] = 1
	var perks: Dictionary = {}
	for id: String in Pets.data()["pets"]:
		var pet: Dictionary = Pets.def_of(id)
		_expect(ItemDB.get_item(str(pet["food"])) != null and sources.has(pet["food"]), "%s: món thích phải kiếm được" % id)
		_expect(Pets.data()["perks"].has(pet["perk"]), "%s: tài lẻ có tả" % id)
		_expect(ResourceLoader.exists(Pets.PORTRAIT % id), "%s: có ảnh" % id)
		_expect(pet["pos"] != [0, 0, 0], "%s: có chỗ đứng" % id)
		_expect("%" not in Pets.perk_text(id, 1).replace("% ", " ").trim_suffix("%"), "%s: câu tả đã điền số: %s" % [id, Pets.perk_text(id, 1)])
		perks[pet["perk"]] = true
	_expect(perks.size() == 11, "Mỗi con một tài lẻ khác nhau")
	for item_id: String in preload("res://prototype/world/pets.gd").GIFT_FOOD + preload("res://prototype/world/pets.gd").GIFT_SHARD:
		_expect(ItemDB.get_item(item_id) != null, "Quà %s có thật" % item_id)


func _check_rules() -> void:
	var stats := CharacterStats.new()
	var love: ItemData = ItemDB.get_item("food_mushroom")
	_expect(Pets.offer("fox", stats) == "" and Pets.tamed("fox") == 0, "Không có món thì không tính")
	stats.add_item(love, 20)
	stats.add_item(ItemDB.get_item("food_apple"), 4)
	stats.add_item(ItemDB.get_item("gem_wood"), 1)
	_expect(Pets.offer("fox", stats) == "fed" and Pets.offer("fox", stats) == "fed" and not Pets.owns("fox"), "Cho ăn 2 lần: chưa đủ")
	_expect(Pets.offer("fox", stats) == "friend" and Pets.owns("fox") and Pets.active() == "fox", "Lần 3: thành bạn và đi theo")
	_expect(stats.count_of("food_mushroom") == 17 and Pets.offer("fox", stats) == "", "Mỗi lần tốn 1 món, không kết bạn hai lần")
	_expect(Pets.feed("fox", "gem_wood", stats, "2030-01-01") == 0 and stats.count_of("gem_wood") == 1, "Ngọc không phải đồ ăn")
	_expect(Pets.feed("husky", "food_apple", stats, "2030-01-01") == 0, "Chưa có thì không cho ăn được")
	_expect(Pets.feed("fox", "food_apple", stats, "2030-01-01") == 1 and Pets.feed("fox", "food_mushroom", stats, "2030-01-01") == 3, "Món thường +1, món thích +3")
	for i: int in 5:
		Pets.feed("fox", "food_mushroom", stats, "2030-01-01")
	_expect(Pets.feeds_left("fox", "2030-01-01") == 0 and Pets.points("fox") == 13 and stats.count_of("food_mushroom") == 13, "Tối đa 5 lượt một ngày, hết lượt không trừ đồ")
	_expect(Pets.level("fox") == 2 and Pets.progress("fox") == Vector2i(7, 9), "13 điểm = cấp 2, 7/9")
	_expect(Pets.feeds_left("fox", "2029-12-31") == 0 and Pets.feeds_left("fox", "2030-01-02") == 5, "Tua ngược không có thêm lượt, ngày mới thì có")
	_expect(is_equal_approx(Pets.bonus("treasure"), Pets.value_at("fox", 2)) and Pets.bonus("gold") == 0.0, "Chỉ con đi cùng mới giúp")
	var full: Dictionary = Pets.state()
	full["owned"]["alpaca"] = 162
	full["active"] = "alpaca"
	SaveSystem.account_set("pets", full)
	_expect(Pets.level("alpaca") == 10 and Pets.boosted("gold", 200) == 230 and Pets.boosted("exp", 200) == 200, "Cấp 10: vàng +15%")
	_expect(Pets.feed("alpaca", "food_mushroom", stats, "2030-01-03") == 0, "Tối đa thì thôi ăn")
	for i: int in 8:
		_expect(Pets.take_gift("2030-01-03"), "Quà %d trong ngày" % (i + 1))
	_expect(not Pets.take_gift("2030-01-03") and Pets.take_gift("2030-01-04"), "8 quà mỗi ngày")
	SaveSystem.account_set("pets", {"owned": {"fox": "x", "ma": 5}, "active": "ma", "fed": 3})
	_expect(Pets.state()["owned"].size() == 1 and Pets.active() == "", "Bản lưu hỏng vẫn đọc được")


func _check_merge() -> void:
	var a: Dictionary = {"owned": {"fox": 20}, "tamed": {"husky": 2}, "active": "fox", "day": "2030-01-02", "fed": {"fox": 2}, "gifts": 1}
	var b: Dictionary = {"owned": {"fox": 9, "husky": 4}, "active": "husky", "day": "2030-01-01", "fed": {"fox": 5}, "gifts": 8}
	var both: Dictionary = Pets.merge(a, b)
	_expect(both["owned"] == {"fox": 20, "husky": 4} and both["tamed"].is_empty() and both["active"] == "fox", "Gộp: không mất thú, độ thân lấy cao hơn")
	_expect(both["day"] == "2030-01-02" and both["fed"] == {"fox": 2} and both["gifts"] == 1, "Gộp: lượt tính theo ngày mới nhất")
	var synced: Dictionary = preload("res://prototype/net/account_sync.gd").merge({"pets": a}, {"pets": b})
	_expect(int(synced["pets"]["owned"]["fox"]) == 20 and int(synced["pets"]["owned"]["husky"]) == 4, "Đồng bộ đám mây có thú")


func _go(id: String) -> void:
	var at: Vector3 = game.pets.wild[id].global_position
	game.player.global_position = at + Vector3(1.6, 0.4, 0.6)
	game._load_forest_floor()
	await _wait(0.8)


func _check_befriend() -> void:
	await _go("shiba")
	_expect(game.pets.wild["shiba"].has_node("Body"), "Lại gần thì thú hoang hiện hình")
	_expect(str(game._current_npc.get("prompt", "")) == "Cho ăn", "Có nút tương tác cạnh thú: %s" % game._current_npc.get("prompt", ""))
	game.pets.offer("shiba")
	_expect(Pets.owns("shiba") and game.pets.companion != null and game.pets.companion.id == "shiba", "Đậu Vàng quen ngay, không cần đồ ăn")
	_expect(not game.pets.wild["shiba"].visible, "Kết bạn rồi thì không còn ngoài hoang")
	game.player.global_position += Vector3(7.0, 0.0, 0.0)
	await _wait(2.0)
	var gap: float = game.pets.companion.global_position.distance_to(game.player.global_position)
	_expect(gap < 4.0, "Thú chạy theo (cách %.1f m)" % gap)
	game.player.global_position += Vector3(0.0, 0.0, 60.0)
	await _wait(0.4)
	_expect(game.pets.companion.global_position.distance_to(game.player.global_position) < 5.0, "Xa quá thì về cạnh ngay")
	await _go("fox")
	game.pets.offer("fox")
	_expect(Pets.tamed("fox") == 0, "Không có nấm thì cáo không nhận")
	game.char_stats.add_item(ItemDB.get_item("food_mushroom"), 3)
	for i: int in 3:
		game.pets.offer("fox")
	_expect(Pets.owns("fox") and game.pets.companion.id == "fox", "Cáo Nấm thành bạn")
	_expect(game._achievement_metrics()["pets_owned"] == 2, "Thành tựu đếm số thú")


func _with(id: String, points: int = 162) -> void:
	var st: Dictionary = Pets.state()
	st["owned"][id] = points
	st["active"] = id
	SaveSystem.account_set("pets", st)
	game.pets.sync()


func _check_perks() -> void:
	_with("shiba")
	_expect(is_equal_approx(game.pets.pull_radius(), 9.6), "Tha Đồ cấp 10: hút đồ 9,6 m")
	for enemy: Node in game.enemies:
		enemy.awakened = false
	game.pets._calm = 99.0
	_with("sea_slime")
	game.player.health = game.player.max_health * 0.5
	game.pets._last_health = game.player.health
	game.pets._heal_clock = 2.0
	game.pets._recover(0.1)
	_expect(is_equal_approx(game.player.health, game.player.max_health * 0.52), "Chữa Lành 2% khi yên ổn")
	game.pets._calm = 0.0
	game.pets._heal_clock = 2.0
	game.pets._recover(0.1)
	_expect(is_equal_approx(game.player.health, game.player.max_health * 0.52), "Đang đánh nhau thì không hồi")
	game.pets._calm = 99.0
	_with("fox")
	var gem: Node3D = game.aether_crystals.nodes.values()[0]
	for node: Node3D in game.aether_crystals.nodes.values():
		if node.visible:
			gem = node
			break
	game.player.global_position = gem.global_position + Vector3(9.0, 0.5, 0.0)
	game._load_forest_floor()
	game.pets._calm = 99.0
	game.pets._find_treasure()
	_expect(game.pets._treasure != null and game.pets._tag.text.begins_with("✦"), "Đánh Hơi chỉ tới Tinh Thể gần đó")
	_with("sand_fox")
	var gold: int = game.char_stats.gold
	game.pets._idle_time = 0.0
	game.pets._gift_time = 9999.0
	game.pets._give_gifts(0.1)
	_expect(game.char_stats.gold > gold, "Tai Thính đem vàng về")
	_with("spore_slime")
	var foods: int = game.char_stats.inventory.size()
	game.pets._gift_time = 9999.0
	game.pets._idle_time = 30.0
	game.pets._give_gifts(0.1)
	_expect(game.char_stats.inventory.size() == foods and game.pets._gift_time > 1000.0, "Đứng yên thì không có quà")
	game.pets._idle_time = 0.0
	game.pets._give_gifts(0.1)
	_expect(game.pets._gift_time < 1.0, "Quà Bếp")
	_with("husky")
	game.pets._gift_time = 9999.0
	game.pets._give_gifts(0.1)
	_expect(Foraging != null and game.char_stats.inventory.any(func(e: Dictionary) -> bool: return e.item.id.begins_with("shard_")), "Đào Ngọc")
	_with("alpaca")
	var before: int = game.char_stats.gold
	var coin: Node3D = game._spawn_coin_drop(game.player.global_position, 100)
	game._collect_drop(coin)
	_expect(game.char_stats.gold - before == 115, "Gọi Vàng: 100 thành %d" % (game.char_stats.gold - before))


func _check_popup() -> void:
	_with("fox", 0)
	game.char_stats.add_item(ItemDB.get_item("food_mushroom"), 9)
	var popup: ModalPopup = PetsPopup.open(game, "fox")
	await process_frame
	_expect(popup.body.get_node("Row").find_children("Pet_*", "Button", true, false).size() == 11, "Lưới có 11 thú")
	var feed: Button = popup.body.find_child("Food_food_mushroom", true, false)
	_expect(feed != null, "Có nút cho ăn nấm")
	if feed != null:
		feed.pressed.emit()
		await process_frame
		_expect(Pets.points("fox") == 3, "Bấm cho ăn: +3")
	(popup.body.find_child("Walk", true, false) as Button).pressed.emit()
	await process_frame
	_expect(Pets.active() == "" and game.pets.companion == null, "Cho nghỉ")
	(popup.body.find_child("Walk", true, false) as Button).pressed.emit()
	await process_frame
	_expect(Pets.active() == "fox" and game.pets.companion != null, "Đi cùng lại")
	(popup.body.find_child("Pet_drakeling", true, false) as Button).pressed.emit()
	await process_frame
	_expect(popup.body.find_child("Walk", true, false) == null, "Thú chưa gặp: chỉ có gợi ý")
	popup.close()
	await _wait(0.4)
	paused = false


func _check_ground() -> void:
	SaveSystem.account_set("pets", {})
	game.pets.sync()
	for id: String in game.pets.wild:
		await _go(id)
		var at: Vector3 = game.pets.wild[id].global_position
		var ground: float = game.pets._ground(at + Vector3.UP * 0.5)
		_expect(absf(ground - at.y) < 0.35, "%s đứng đúng mặt đất (lệch %.2f)" % [id, ground - at.y])
		_expect(game.world_data.region_bounds(str(Pets.def_of(id)["region"])).has_point(Vector2(at.x, at.z)), "%s ở đúng vùng" % id)
