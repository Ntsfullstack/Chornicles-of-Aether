extends SceneTree
## Cổng phiên bản: bản 1.0 chỉ còn Chương 1–3, 3 lớp, cấp 35 và đúng tính năng; bản lưu đủ nội dung đi qua bản 1.0
## không mất gì; lên 1.2 chơi tiếp được; app cũ không đè bản lưu của app mới.
##   Godot --headless --path . --script res://tools/release_gate_test.gd

const Release := preload("res://prototype/rpg/release_gate.gd")
const LiveOps := preload("res://prototype/net/liveops.gd")
const SeasonPass := preload("res://prototype/net/season_pass.gd")
const VillageMeta := preload("res://prototype/rpg/village_meta.gd")
const Mystic := preload("res://prototype/world/mystic_caches.gd")

var _failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	_failed += int(not ok)


func _run() -> void:
	SaveSystem.configure_root(OS.get_temp_dir().path_join("release-gate-%d" % OS.get_process_id()))
	DirAccess.make_dir_recursive_absolute(SaveSystem.root_dir)
	_test_store_package()
	_test_rules()
	_test_data_ids()
	_test_level_cap()
	_test_quests()
	_test_lists()
	await _test_game()
	for file: String in DirAccess.get_files_at(SaveSystem.root_dir):
		DirAccess.remove_absolute(SaveSystem.root_dir.path_join(file))
	DirAccess.remove_absolute(SaveSystem.root_dir)
	print("RELEASE_GATE_%s failed=%d" % ["PASS" if _failed == 0 else "FAIL", _failed])
	quit(int(_failed > 0))


func _test_rules() -> void:
	print("[luật]")
	_expect(Release.is_full(), "test/editor mặc định mở đủ nội dung")
	_expect(Release.region("r7_highland") and Release.feature("spire") and Release.level_cap() == 100, "bản đủ mở hết")
	Release.use("1.0")
	_expect(Release.region("r3_swamp") and not Release.region("r8_mushroom") and Release.region("") and Release.region("village"), "vùng 1.0")
	_expect(Release.character("rogue") and not Release.character("ranger"), "lớp 1.0")
	_expect(Release.chapter(3) and not Release.chapter(4) and Release.level_cap() == 35, "chương 3, cấp 35")
	Release.use("2.1")
	_expect(Release.chapter(9) and not Release.chapter(10) and Release.region("r7_highland") and not Release.region("r10_glass"), "2.1 chưa có Sa Mạc (id vùng hai chữ số)")
	_expect(not Release.feature("pets"), "2.1 chưa có thú đồng hành")
	Release.use("2.3")
	_expect(Release.chapter(10) and not Release.chapter(11) and not Release.region("r11_abyss"), "2.3 chưa có Vực Thẳm")
	Release.use("1.4")
	_expect(Release.region("r8_mushroom") and Release.feature("season") and Release.feature("expedition") and not Release.feature("nightmare")
		and Release.level_cap() == 70, "1.4 cộng dồn các bản trước")
	Release.use("1.2")
	_expect(not Release.newer_save({"release": "1.0"}) and not Release.newer_save({}) and not Release.newer_save({"release": "1.2"})
		and Release.newer_save({"release": "1.10"}) and not Release.newer_save({"release": "full"}), "so phiên bản bản lưu")


## Mọi id trong release.json phải có thật, và bản cuối cùng phải mở hết mọi thứ.
func _test_data_ids() -> void:
	print("[dữ liệu]")
	var last: String = ""
	var world := WorldData.new()
	var dungeons: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/dungeons.json"))
	for v: Dictionary in Release.config()["versions"]:
		last = v["id"]
		for id: String in v.get("regions", []):
			_expect(world.region_bounds(id).has_area(), "vùng %s có thật" % id)
		for id: String in v.get("dungeons", []):
			_expect(dungeons.has(id), "hầm %s có thật" % id)
		for id: String in v.get("classes", []):
			_expect(CharacterDB.exists(id), "lớp %s có thật" % id)
	Release.use(last)
	var missing: Array = CharacterDB.ORDER.filter(func(id: String) -> bool: return not Release.character(id))
	missing.append_array(dungeons.keys().filter(func(id: String) -> bool: return not Release.dungeon(id)))
	for feature: String in ["season", "cosmetics", "rift_weekly", "leaderboard", "rift_shop", "arena_shop", "spire", "elite",
			"nightmare", "ghost_arena", "expedition", "ur_craft", "codex_bonus", "star_level", "boss_rush", "pets", "abyss_pact"]:
		if not Release.feature(feature):
			missing.append(feature)
	_expect(missing.is_empty() and Release.level_cap() == 100 and Release.chapter(11), "bản cuối mở hết: thiếu %s" % [missing])
	_expect(Release.config()["versions"].any(func(v: Dictionary) -> bool: return v["id"] == Release.config()["active"]), "active hợp lệ")
	# Mỗi bản có thêm chương mà chưa hết truyện phải có câu kết của riêng nó.
	var chapter: int = 0
	for v: Dictionary in Release.config()["versions"]:
		if int(v["chapter"]) > chapter and int(v["chapter"]) != 9:  # Chương 9 có màn kết riêng (_finish_story)
			_expect(v.get("ending", []).size() >= 2, "bản %s có câu kết Chương %d" % [v["id"], v["chapter"]])
		chapter = int(v["chapter"])
	var first: int = int(Release.config().get("season_one", 0))
	_expect(SeasonPass.season_label("S%d" % first) == ("1" if first > 0 else "S0") and SeasonPass.season_label("Tết") == "Tết", "số mùa bắt đầu từ season_one")
	# Gói cài: vùng chưa ra phải bị loại khỏi gói, vùng đã ra phải còn (đổi "active" thì sửa cả export_presets.cfg).
	Release.use(str(Release.config()["active"]))
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for section: String in presets.get_sections():
		if not presets.has_section_key(section, "exclude_filter"):
			continue
		var filter: String = presets.get_value(section, "exclude_filter")
		var wrong: Array = ["r1_forest", "r2_coast", "r3_swamp", "r4_peak", "r5_isles", "r6_temple", "r7_highland", "r8_mushroom",
			"r9_snowfield", "r10_glass", "r11_abyss"].filter(func(id: String) -> bool: return filter.contains("world/regions/%s/*" % id) == Release.region(id))
		_expect(wrong.is_empty(), "gói %s khớp bản %s: sai %s" % [presets.get_value(section, "name", ""), Release.version(), wrong])


func _test_level_cap() -> void:
	print("[cấp]")
	Release.use("1.0")
	var stats := CharacterStats.new()
	stats.level = 34
	stats.realm_index = 3
	stats.add_exp(100000000)
	_expect(stats.level == 35 and stats.xp == CharacterStats.exp_to_next(35), "dừng ở 35, thanh EXP đầy (cấp %d)" % stats.level)
	var total: int = stats.total_exp_earned
	stats.add_exp(5000)
	_expect(stats.level == 35 and stats.total_exp_earned == total, "ở trần không tích thêm EXP")
	_expect(stats.shown_cap() == 35 and not stats.breakthrough_ready, "hiện Trần 35")
	Release.use("1.2")
	stats.add_exp(1)
	_expect(stats.level == 36, "lên 1.2: chỉ lên ngay 1 cấp (cấp %d)" % stats.level)
	Release.use("1.0")
	stats.level = 62
	stats.xp = 50
	stats.add_exp(1000)
	_expect(stats.level == 62 and stats.xp >= 50, "nhân vật vượt trần giữ nguyên cấp")


func _finish_chapters(quests: QuestManager, up_to: String) -> void:
	for id: String in quests.definitions:
		if quests.definitions[id].get("type") == "main":
			quests.states[id] = QuestManager.REWARDED
			if id == up_to:
				return


func _test_quests() -> void:
	print("[nhiệm vụ]")
	Release.use(Release.FULL)
	var full := QuestManager.new()
	_finish_chapters(full, "ch5_opening")
	full.states["side_peak_wisps"] = QuestManager.ACTIVE
	var saved: Dictionary = JSON.parse_string(JSON.stringify(full.to_dict()))
	Release.use("1.0")
	var cut := QuestManager.new()
	_expect(cut.definitions.values().all(func(q: Dictionary) -> bool: return q.get("chapter") == null or int(q["chapter"]) <= 3), "1.0 chỉ có Chương 1–3")
	_expect(cut.last_main_quest() == "ch3_after_boss", "nhiệm vụ cuối 1.0: %s" % cut.last_main_quest())
	cut.from_dict(saved)
	var back: Dictionary = JSON.parse_string(JSON.stringify(cut.to_dict()))
	_expect(back["states"].get("ch5_opening") == QuestManager.REWARDED and back["states"].get("side_peak_wisps") == QuestManager.ACTIVE,
		"tiến độ chương sau vẫn nằm trong bản lưu")
	Release.use("1.0")
	cut = QuestManager.new()
	_finish_chapters(cut, "ch3_after_boss")
	saved = JSON.parse_string(JSON.stringify(cut.to_dict()))
	Release.use("1.2")
	var next := QuestManager.new()
	next.from_dict(saved)
	_expect(next.get_status("chm_opening") == QuestManager.ACTIVE, "1.0 → 1.2: Chương 4 tự mở (%s)" % next.get_status("chm_opening"))
	_expect(next.last_main_quest() == "ch4_epilogue", "nhiệm vụ cuối 1.2: %s" % next.last_main_quest())


func _test_lists() -> void:
	print("[danh sách]")
	Release.use(Release.FULL)
	var full_count: int = Achievements.defs().size()
	Release.use("1.0")
	var ids: Array = Achievements.defs().map(func(a: Dictionary) -> String: return a["id"])
	_expect(ids.size() < full_count and "story_ch3" in ids and not "story_ch4" in ids and not "spire_10" in ids and not "level_50" in ids,
		"thành tựu 1.0: %d/%d" % [ids.size(), full_count])
	_expect(not "d_spire_2" in SeasonPass.pick_missions("daily_pool", 99, "x"), "nhiệm vụ mùa không đòi Tháp")
	var late: Array = []
	var species: Dictionary = JournalTabs._all_species()
	for region: String in species:
		for id: String in species[region]:
			for prefix: String in ["peak_", "isles_", "temple_", "highland_", "mushroom_", "snow_"]:
				if id.begins_with(prefix):
					late.append(id)
	_expect(late.is_empty(), "Sổ Tay không lộ quái vùng sau: %s" % [late])
	var stock: Dictionary = VillageMeta.craft_stock(ShopMenu.CRAFT_STOCK)
	_expect(stock.size() == 4 and stock.has("greatsword_ssr"), "lò rèn không có công thức UR")
	var stats := CharacterStats.new()
	stats.level = 56
	_expect(stats.owns_inner_art("inner_art_03") and not stats.owns_inner_art("inner_art_04"), "Ấn Ký vùng chưa ra vẫn khóa")
	var select := CharacterSelect.open(root, "rogue")
	var locked: Array = select.cards.get_children().filter(func(card: Node) -> bool: return card.find_child("Lock", true, false) != null).map(func(card: Node) -> String: return str(card.name))
	_expect(select.cards.get_child_count() == 5 and locked == ["ranger", "barbarian"], "chọn nhân vật: 5 thẻ, khoá Cung Thủ và Cuồng Chiến (%s)" % [locked])
	for id: String in CharacterDB.ORDER:
		select._select(id)
		_expect(select.confirm_button.disabled == (id in locked), "nút bắt đầu của %s" % id)
	select.free()
	select = CharacterSelect.open(root, "ranger")
	_expect(select.selected_id == "rogue", "không mở sẵn lớp đang khoá")
	select.free()


func _boot(router_free: bool = true) -> Node:
	var game: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(game)
	for i: int in 400:
		await process_frame
		if game.get("_world_ready") == true:
			break
	for i: int in 5:
		await process_frame
	return game


func _test_game() -> void:
	print("[game thật ở 1.0]")
	# Bản lưu "đủ nội dung": đứng ở Rừng Nấm, đã có tiến độ các vùng sau.
	Release.use("1.0")
	SaveSystem.enabled = true
	var stats := CharacterStats.new()
	stats.level = 48
	Release.use(Release.FULL)
	var quests := QuestManager.new()
	_finish_chapters(quests, "chm_opening")
	Release.use("1.0")
	SaveSystem.save({"stats": stats.to_dict(), "quest_manager": quests.to_dict(), "world_position": [-150.0, 2.0, -230.0],
		"crystals_found": ["r1_01", "r8_03"], "mystic_caches": ["r5_cache_x"], "season": {"marker": 7},
		"instance_dungeons": {"peak_vault": 2}, "coast_shrine": "", "endgame": {"spire_highest_floor": 12}})
	var game: Node = await _boot()
	var at: Vector3 = game.player.global_position
	_expect(game.village_map.bounds.has_point(Vector2(at.x, at.z)), "đang ở vùng chưa ra → về làng (%s)" % at)
	game.ensure_all_regions_built()
	_expect(game._r3_root != null and game._r8_root == null and game._r4_root == null, "chỉ dựng được R2, R3")
	_expect(not game._can_enter_region(Vector3(-150, 0, -230), true), "không bước sang Rừng Nấm được")
	_expect(game.village_root.rift_gate != null and game.village_root.spire_gate == null and game.village_root.village_dock == null, "làng: có Rạn Nứt, không Tháp/Bến")
	_expect(game.season_button == null, "không có nút Mùa")
	var prompts: Array = game.npcs.map(func(e: Dictionary) -> String: return str(e.get("prompt", "")))
	_expect(not "Đấu Bóng Ma" in prompts and not "Vào Kho Sao Cổ" in prompts and "Vào Hang Triều Đen" in prompts, "điểm tương tác đúng bản")
	var outside: Array = game.spawn_zones.filter(func(z: Dictionary) -> bool: return not Release.region(str(z.get("region", ""))))
	_expect(outside.is_empty(), "không bãi quái ở vùng chưa ra")
	_expect(game.route_seals.get_node_or_null("SealSwampNorth") != null, "có rào bắc Đầm Lầy")
	# Mẫu hội thoại hết chương.
	_finish_chapters(game.quest_manager, "ch3_after_boss")
	for id: String in game.quest_manager.definitions:
		game.quest_manager.states[id] = QuestManager.REWARDED
	_expect(str(game._quest_text()).contains("Chương 3"), "HUD báo còn tiếp: %s" % str(game._quest_text()).replace("\n", " / "))
	game.quest_manager.states["ch3_after_boss"] = QuestManager.COMPLETED
	game._grant_quest_reward("ch3_after_boss")
	_expect(game.hud_layer.find_child("StoryEndingOverlay", true, false) != null and not game.story_complete, "hết Chương 3 có màn kết, chưa tính xong cốt truyện")
	# Rạn Nứt chỉ dùng hầm đã ra; hầm chỉ có độ khó thường.
	game.aether_rift.start_run(5)
	var themes: Array = game.aether_rift.rooms.map(func(r: Dictionary) -> String: return r["theme"])
	_expect(themes.size() == 5 and themes.all(func(t: String) -> bool: return Release.dungeon(t)), "Rạn Nứt: %s" % [themes])
	game.aether_rift.leave(false)
	game.instance_dungeon.clears["coast_grotto"] = 3
	_expect(not game.instance_dungeon.difficulty_unlocked("coast_grotto", "elite"), "chưa có Tinh Anh")
	# Lưu lại rồi đọc: phần chưa ra còn nguyên.
	game._save_game()
	var saved: Dictionary = SaveSystem.load_data()
	_expect(str(saved.get("release")) == "1.0", "bản lưu ghi phiên bản")
	_expect("r8_03" in saved["crystals_found"] and "r1_01" in saved["crystals_found"] and "r5_cache_x" in saved["mystic_caches"], "tinh thể/rương vùng sau còn")
	_expect(saved["quest_manager"]["states"].get("chm_opening") == QuestManager.REWARDED, "nhiệm vụ Chương 4 còn")
	_expect(int(saved["season"].get("marker", 0)) == 7 and int(saved["instance_dungeons"].get("peak_vault", 0)) == 2, "mùa/hầm vùng sau còn")
	_expect(int(saved["endgame"].get("spire_highest_floor", 0)) == 12, "tầng Tháp còn: %s" % [saved["endgame"]])
	_expect(int(saved["stats"]["level"]) == 48, "cấp không bị hạ")
	await _test_cloud(game)
	game.queue_free()
	await process_frame
	paused = false


## Những thứ App Store chặn lúc tải lên: biểu tượng có kênh trong suốt, thiếu câu giải thích quyền, logo Godot lúc mở.
func _test_store_package() -> void:
	print("[gói App Store]")
	var preset := ConfigFile.new()
	_expect(preset.load("res://export_presets.cfg") == OK, "đọc export_presets.cfg")
	var at := "preset.0.options"
	var icon: PackedByteArray = FileAccess.get_file_as_bytes(str(preset.get_value(at, "icons/icon_1024x1024", "")))
	# PNG: byte 16-23 là kích thước, byte 25 là kiểu màu (2 = RGB, không có kênh trong suốt).
	_expect(icon.size() > 26 and icon[18] == 4 and icon[22] == 4 and icon[25] == 2, "biểu tượng 1024 không có kênh trong suốt")
	for key: String in ["storyboard/custom_image@2x", "storyboard/custom_image@3x"]:
		_expect(FileAccess.file_exists(str(preset.get_value(at, key, ""))), key)
	for key: String in ["camera", "microphone", "photolibrary"]:
		_expect(not str(preset.get_value(at, "privacy/%s_usage_description" % key, "")).is_empty(), "câu giải thích quyền " + key)
	for key: String in ["user_id", "gameplay_content", "product_interaction"]:
		_expect(bool(preset.get_value(at, "privacy/collected_data/%s/collected" % key, false)), "khai báo dữ liệu " + key)


func _test_cloud(game: Node) -> void:
	print("[bản lưu của app mới hơn]")
	var lo: Node = game.liveops
	var newer: Dictionary = LiveOps.pack_save({"release": "1.2", "stats": {"level": 50}})
	var before: String = FileAccess.get_file_as_string(SaveSystem.path)
	var posts: Array = []
	lo.net.base_url = "fake://x"
	lo.net.transport = func(method: String, url: String, _h: PackedStringArray, _b: String) -> Dictionary:
		if url.contains("/api/auth/device"):
			return {"code": 200, "body": JSON.stringify({"ok": true, "account_id": "a", "session_token": "t", "recovery_code": "K7QX2MPA"})}
		if url.contains("/api/save"):
			if method == "POST":
				posts.append(url)
				return {"code": 200, "body": JSON.stringify({"ok": true, "updated_at": 5})}
			return {"code": 200, "body": JSON.stringify({"ok": true, "updated_at": 4000000000, "data": newer})}
		return {"code": 200, "body": JSON.stringify({"ok": true})}
	await lo.cloud_check()
	_expect(game.popup_layer.get_node_or_null("NewerSavePopup") != null, "nhắc cập nhật game")
	var res: Dictionary = await lo.push_save()
	_expect(not bool(res.get("ok", true)) and posts.is_empty(), "không đẩy đè lên bản mới hơn")
	_expect(await lo.restore_empty_slots() == 0, "khôi phục tài khoản không tải bản mới hơn về")
	_expect(FileAccess.get_file_as_string(SaveSystem.path) == before, "bản lưu trên máy không đổi")
