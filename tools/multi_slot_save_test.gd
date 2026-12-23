extends SceneTree
## Đợt B2: Save v2 — 5 khay nhân vật + tài khoản dùng chung.
## Mọi file nằm trong thư mục tạm (OS.get_temp_dir()), không đụng save thật trong user://.
##   migrate v1 → v2 (không mất dữ liệu, idempotent, có .bak, ngắt giữa chừng), 5 khay độc lập,
##   Rương Chung chuyển đồ giữa 2 lớp, Cộng Hưởng theo mốc, 7 ngày dùng chung, xoá đúng một khay,
##   chế độ đường dẫn tùy chỉnh của test cũ, tích hợp prototype_main + rương ở làng + màn 5 Khay ở menu.
## godot --headless --path . --script res://tools/multi_slot_save_test.gd

const DailySystems := preload("res://prototype/rpg/daily_systems.gd")
const SharedStash := preload("res://prototype/rpg/shared_stash.gd")
const GameScene := preload("res://prototype/prototype_main.tscn")

var _failed := false
var _base := ""


func _initialize() -> void:
    _run.call_deferred()


func _expect(ok: bool, what: String) -> void:
    if ok:
        print("  ok  ", what)
    else:
        _failed = true
        push_error("[multi_slot_save_test] FAIL: " + what)


func _dir(name: String) -> String:
    var dir: String = _base.path_join(name)
    DirAccess.make_dir_recursive_absolute(dir)
    return dir


func _run() -> void:
    SaveSystem.enabled = false
    _base = OS.get_temp_dir().path_join("aether-slots-%d" % OS.get_process_id())
    _rmrf(_base)
    DirAccess.make_dir_recursive_absolute(_base)
    _test_migration()
    _test_interrupted_migration()
    _test_independent_slots()
    _test_shared_stash()
    _test_resonance()
    _test_shared_daily()
    _test_delete_slot()
    _test_custom_path_mode()
    await _test_game_integration()
    await _test_menu_slots_flow()
    # Trả SaveSystem về mặc định (tắt lưu trước để không chạm user://).
    SaveSystem.enabled = false
    SaveSystem.configure_root("user://")
    _rmrf(_base)
    print("[multi_slot_save_test] %s" % ("FAIL" if _failed else "PASS"))
    quit(1 if _failed else 0)


# ---------- dữ liệu mẫu ----------

func _fixture(cls: String, level: int, player_name: String, daily: Dictionary = {}) -> Dictionary:
    var stats := CharacterStats.new()
    stats.configure_character(cls)
    stats.level = level
    stats.player_name = player_name
    stats.gold = 1234
    stats.add_item(ItemDB.get_item("martial_tome_fragment"), 4)
    stats.equip_new(ItemDB.get_item(str(CharacterDB.get_def(cls).get("starter_item", "dagger_traveler"))))
    var data: Dictionary = {
        "world_position": [2.0, 0.5, 8.0], "stats": stats.to_dict(),
        "quest_manager": {"states": {"ch1_intro": "rewarded"}, "progress": {}},
        "story_complete": false, "coast_claims": {"chest_a": true}, "map_exploration": {},
    }
    if not daily.is_empty():
        data["daily"] = daily
    return data


## So sánh sau khi chuẩn hoá qua JSON (JSON đọc số nguyên thành float).
func _same(a: Variant, b: Variant) -> bool:
    return _canon(a) == _canon(b)


func _canon(v: Variant) -> String:
    return JSON.stringify(JSON.parse_string(JSON.stringify(v)), "", true)


func _write(p: String, text: String) -> void:
    var f := FileAccess.open(p, FileAccess.WRITE)
    f.store_string(text)
    f.close()


func _read_json(p: String) -> Variant:
    return JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null


func _account_on_disk() -> Dictionary:
    var parsed: Variant = _read_json(SaveSystem.account_file())
    return parsed if parsed is Dictionary else {}


func _today_daily(login: int, claimed: Array, gifted: Array = []) -> Dictionary:
    var d: RefCounted = DailySystems.new()
    var today: String = d.today()
    return {"first_play_date": today, "login_days_count": login, "last_login_date": today,
        "seven_day_claimed": claimed, "gifted_inner_arts": gifted, "lantern_last_claim_unix": int(Time.get_unix_time_from_system()) - 600,
        "lantern_cap_bonus_hours": 0, "last_daily_reset_date": today, "daily_contracts_done": 1,
        "daily_contract_rep": {"r1_forest": 5}, "daily_contract_bonus_claimed": false, "daily_dungeon_bonus_used": true}


# ---------- 1. migrate v1 → v2 ----------

func _test_migration() -> void:
    print("[migrate v1 → v2]")
    SaveSystem.configure_root(_dir("migrate"))
    SaveSystem.enabled = true
    var original: Dictionary = _fixture("mage", 23, "Lam", _today_daily(3, [1, 2], ["inner_art_02"]))
    original["version"] = 1
    original["saved_at"] = "2026-12-01T10:00:00"
    var text: String = JSON.stringify(original, "\t")
    _write(SaveSystem.legacy_path(), text)
    SaveSystem.boot()
    var slot0: Variant = _read_json(SaveSystem.slot_path(0))
    _expect(slot0 is Dictionary and slot0 == JSON.parse_string(text) and _same(slot0, original), "slot_0.json == save v1 (so sánh toàn bộ dict)")
    _expect(FileAccess.get_file_as_string(SaveSystem.slot_path(0)) == text, "slot_0.json chép nguyên văn từng byte")
    _expect(FileAccess.file_exists(SaveSystem.backup_path()) and FileAccess.get_file_as_string(SaveSystem.backup_path()) == text, "có prototype_save.v1.bak.json đúng nội dung")
    _expect(not FileAccess.file_exists(SaveSystem.legacy_path()), "file v1 đã đổi tên thành .bak (không còn bản v1 trôi nổi)")
    var acc: Dictionary = _account_on_disk()
    var roster: Dictionary = acc.get("roster_summary", {})
    _expect(roster.has("0") and str(roster["0"].get("class")) == "mage" and int(roster["0"].get("level")) == 23 and str(roster["0"].get("name")) == "Lam", "account có roster_summary khay 0")
    _expect(int(acc.get("account_resonance", {}).get("levels", {}).get("mage", 0)) == 23, "account_resonance ghi cấp lớp")
    var acc_daily: Dictionary = acc.get("daily", {})
    _expect(_same(acc_daily.get("seven_day_claimed"), [1, 2]) and int(acc_daily.get("login_days_count")) == 3 and not acc_daily.has("gifted_inner_arts"), "daily của v1 lên account (trừ quà riêng nhân vật)")
    _expect(SaveSystem.path == SaveSystem.slot_path(0) and SaveSystem.active_slot == 0, "path trỏ khay 0 sau boot")
    _expect(_same(SaveSystem.load_data(), original), "load_data() đọc lại đúng save cũ")
    # Idempotent: chạy lại không đổi gì.
    var acc_text: String = FileAccess.get_file_as_string(SaveSystem.account_file())
    var again: Dictionary = SaveSystem.migrate_v1()
    _expect(not bool(again.get("migrated", true)), "migrate lần 2 là no-op")
    SaveSystem.configure_root(_dir("migrate"))
    SaveSystem.boot()
    _expect(FileAccess.get_file_as_string(SaveSystem.slot_path(0)) == text and not FileAccess.file_exists(SaveSystem.slot_path(1)), "boot lại không nhân đôi nhân vật")
    _expect(FileAccess.get_file_as_string(SaveSystem.account_file()) == acc_text, "boot lại không ghi đè account")
    SaveSystem.enabled = false


func _test_interrupted_migration() -> void:
    print("[migrate bị ngắt giữa chừng]")
    var original: Dictionary = _fixture("knight", 9, "Bram")
    var text: String = JSON.stringify(original, "\t")
    # (a) Đã chép slot_0 nhưng chưa có account.
    SaveSystem.configure_root(_dir("interrupt_a"))
    SaveSystem.enabled = true
    _write(SaveSystem.legacy_path(), text)
    _write(SaveSystem.slot_path(0), text)
    SaveSystem.boot()
    _expect(_same(_read_json(SaveSystem.slot_path(0)), original) and not FileAccess.file_exists(SaveSystem.slot_path(1)), "(a) dùng lại slot_0 đã chép, không tạo bản trùng")
    _expect(FileAccess.file_exists(SaveSystem.account_file()) and FileAccess.file_exists(SaveSystem.backup_path()), "(a) hoàn tất account + .bak")
    # (b) Account đã ghi dấu migrate nhưng chưa đổi tên v1; người chơi đã chơi tiếp ở slot_0.
    SaveSystem.configure_root(_dir("interrupt_b"))
    SaveSystem.enabled = true
    _write(SaveSystem.legacy_path(), text)
    var played: Dictionary = original.duplicate(true)
    played["stats"]["level"] = 12
    _write(SaveSystem.slot_path(0), JSON.stringify(played))
    _write(SaveSystem.account_file(), JSON.stringify({"version": 2, "active_slot": 0, "roster_summary": {"0": {"class": "knight", "level": 12}},
        "shared_stash": [], "account_resonance": {"levels": {"knight": 12}}, "migration": {"v1_sha256": text.sha256_text(), "slot": 0}}))
    SaveSystem.boot()
    _expect(int(_read_json(SaveSystem.slot_path(0))["stats"]["level"]) == 12, "(b) giữ tiến trình mới ở slot_0")
    _expect(not FileAccess.file_exists(SaveSystem.slot_path(1)) and not FileAccess.file_exists(SaveSystem.legacy_path()) and FileAccess.file_exists(SaveSystem.backup_path()), "(b) chỉ làm nốt bước đổi tên .bak")
    # (c) Save v1 hỏng: giữ nguyên, không tạo gì.
    SaveSystem.configure_root(_dir("interrupt_c"))
    SaveSystem.enabled = true
    _write(SaveSystem.legacy_path(), "{ hỏng")
    var result: Dictionary = SaveSystem.migrate_v1()
    _expect(not bool(result.get("migrated", true)) and FileAccess.get_file_as_string(SaveSystem.legacy_path()) == "{ hỏng" and not FileAccess.file_exists(SaveSystem.slot_path(0)), "(c) v1 hỏng được giữ nguyên")
    SaveSystem.enabled = false


# ---------- 2. 5 khay độc lập ----------

func _test_independent_slots() -> void:
    print("[5 khay độc lập]")
    SaveSystem.configure_root(_dir("slots"))
    SaveSystem.enabled = true
    SaveSystem.boot()
    _expect(SaveSystem.slot_capacity() == 5 and SaveSystem.first_empty_slot() == 0 and SaveSystem.used_slot_count() == 0, "tài khoản mới: 5 khay trống")
    SaveSystem.save(_fixture("rogue", 4, "Aren"))
    var slot0_text: String = FileAccess.get_file_as_string(SaveSystem.slot_path(0))
    var target: int = SaveSystem.first_empty_slot()
    _expect(target == 1, "khay trống kế tiếp là 1")
    SaveSystem.select_slot(target)
    _expect(SaveSystem.path == SaveSystem.slot_path(1) and not SaveSystem.exists(), "chọn khay 1 (trống) → path đổi, chưa có save")
    _expect(int(_account_on_disk().get("active_slot", -1)) == 0, "khay chưa lưu lần nào không đổi active_slot trên đĩa")
    SaveSystem.save(_fixture("knight", 7, "Bram"))
    _expect(FileAccess.get_file_as_string(SaveSystem.slot_path(0)) == slot0_text, "lưu khay 1 không đụng khay 0")
    _expect(int(_account_on_disk().get("active_slot", -1)) == 1, "active_slot = 1 sau khi lưu")
    for i: int in range(2, 5):
        SaveSystem.select_slot(i)
        SaveSystem.save(_fixture(CharacterDB.ORDER[i], 2 + i, "H%d" % i))
    var slots: Array[Dictionary] = SaveSystem.list_slots()
    _expect(slots.size() == 5 and slots.all(func(s: Dictionary) -> bool: return bool(s["used"])), "đủ 5 khay có nhân vật")
    _expect(str(slots[1]["class"]) == "knight" and int(slots[1]["level"]) == 7 and str(slots[0]["class"]) == "rogue", "roster đúng lớp/cấp từng khay")
    _expect(str(slots[0]["region"]) == "r0_village", "roster ghi vùng từ vị trí lưu")
    _expect(SaveSystem.first_empty_slot() == -1, "đủ 5 khay → không còn khay trống")
    SaveSystem.select_slot(0)
    _expect(str(SaveSystem.load_data()["stats"]["player_name"]) == "Aren", "chọn lại khay 0 đọc đúng nhân vật")
    # Khởi động lại: nhớ khay đang chơi.
    SaveSystem.select_slot(3)
    SaveSystem.configure_root(_dir("slots"))
    SaveSystem.boot()
    _expect(SaveSystem.active_slot == 3 and SaveSystem.path == SaveSystem.slot_path(3), "mở lại game vào khay chơi gần nhất")
    SaveSystem.enabled = false


# ---------- 3. Rương Chung ----------

func _test_shared_stash() -> void:
    print("[Rương Chung]")
    SaveSystem.configure_root(_dir("stash"))
    SaveSystem.enabled = true
    SaveSystem.boot()
    var mage := CharacterStats.new()
    mage.configure_character("mage")
    mage.add_item(ItemDB.get_item("class_bow"))
    var bow: Dictionary = mage.inventory.back()
    bow["plus"] = 3
    bow["affixes"] = {"atk_percent": 4.0, "crit": 2.0}
    bow["appraised"] = true
    var bow_saved: Dictionary = CharacterStats._save_entry(bow)
    mage.add_item(ItemDB.get_item("martial_tome_fragment"), 6)
    mage.add_item(ItemDB.get_item("reforge_stone"), 2)
    mage.add_item(ItemDB.get_item("stone_heal"), 3)
    var tome: Dictionary = {}
    var stone: Dictionary = {}
    var potion: Dictionary = {}
    for entry: Dictionary in mage.inventory:
        match entry.item.id:
            "martial_tome_fragment": tome = entry
            "reforge_stone": stone = entry
            "stone_heal": potion = entry
    var saves: Array[int] = [0]
    var save_cb := func() -> void: saves[0] += 1
    _expect(not SharedStash.can_deposit(mage, potion), "đồ tiêu hao không gửi được")
    _expect(SharedStash.deposit(mage, bow, -1, save_cb) and SharedStash.deposit(mage, tome, -1, save_cb) and SharedStash.deposit(mage, stone, -1, save_cb), "cất cung +3, 6 Trang Sách Cổ, 2 Đá Tái Rèn")
    _expect(saves[0] == 3, "mỗi lần cất lưu khay nhân vật")
    _expect(mage.count_of("martial_tome_fragment") == 0 and mage.count_of("reforge_stone") == 0 and mage.inventory_index(bow) < 0, "đã rời túi của Pháp Sư")
    var disk: Array = _account_on_disk().get("shared_stash", [])
    _expect(disk.size() == 3, "account_save.json có 3 ô Rương Chung")
    # Gộp chồng: cất thêm Trang Sách Cổ không tốn ô mới.
    mage.add_item(ItemDB.get_item("martial_tome_fragment"), 1)
    for entry: Dictionary in mage.inventory:
        if entry.item.id == "martial_tome_fragment":
            SharedStash.deposit(mage, entry)
    _expect(SharedStash.used_slots() == 3 and int(SharedStash.entries()[1]["count"]) == 7, "món xếp chồng gộp vào ô cũ")
    # "Khởi động lại" rồi đổi sang Hiệp Sĩ ở khay khác: rút đồ ra.
    SaveSystem.configure_root(_dir("stash"))
    SaveSystem.enabled = true
    SaveSystem.boot()
    var knight := CharacterStats.new()
    knight.configure_character("knight")
    var view: Array[Dictionary] = SharedStash.view()
    _expect(view.size() == 3, "Rương Chung còn nguyên sau khi mở lại")
    var bow_index: int = -1
    for cell: Dictionary in view:
        if cell["item"] != null and (cell["item"] as ItemData).id == "class_bow":
            bow_index = int(cell["index"])
    _expect(SharedStash.withdraw(knight, bow_index), "Hiệp Sĩ rút cung")
    var got: Dictionary = {}
    for entry: Dictionary in knight.inventory:
        if entry.item.id == "class_bow":
            got = entry
    _expect(not got.is_empty() and CharacterStats._save_entry(got) == bow_saved, "cung giữ nguyên +3, phụ tố, giám định")
    var tome_index: int = -1
    for cell: Dictionary in SharedStash.view():
        if cell["item"] != null and (cell["item"] as ItemData).id == "martial_tome_fragment":
            tome_index = int(cell["index"])
    _expect(SharedStash.withdraw(knight, tome_index, 3) and knight.count_of("martial_tome_fragment") == 3, "rút một phần chồng (3/7)")
    _expect(SharedStash.used_slots() == 2 and _account_on_disk().get("shared_stash", []).size() == 2, "rương còn 2 ô (4 trang + 2 đá) và đã ghi đĩa")
    # Đầy 40 ô.
    var list: Array = SharedStash.entries()
    while list.size() < SharedStash.capacity():
        list.append(CharacterStats._save_entry(knight._new_item_entry(ItemDB.get_item("cloak_moss"))))
    SaveSystem.save_account()
    knight.add_item(ItemDB.get_item("cloak_moss"))
    var cloak: Dictionary = knight.inventory.back()
    _expect(not SharedStash.deposit(knight, cloak) and knight.inventory_index(cloak) >= 0, "đủ 40 ô → không cất được, đồ vẫn trong túi")
    knight.add_item(ItemDB.get_item("reforge_stone"), 1)
    for entry: Dictionary in knight.inventory:
        if entry.item.id == "reforge_stone":
            _expect(SharedStash.deposit(knight, entry), "đủ 40 ô vẫn gộp được vào chồng có sẵn")
    SaveSystem.enabled = false


# ---------- 4. Cộng Hưởng Toàn Tài Khoản ----------

func _test_resonance() -> void:
    print("[Cộng Hưởng]")
    var totals: Dictionary = SaveSystem.resonance_totals({"mage": 60, "knight": 30, "ranger": 100, "rogue": 29, "bogus": 100})
    _expect(is_equal_approx(float(totals["atk_percent"]), 9.0) and is_equal_approx(float(totals["hp_percent"]), 6.0) and is_equal_approx(float(totals["crit"]), 2.0) and int(totals["classes"]) == 3, "mốc 30/60/100: +9% ATK, +6% HP, +2% Chí mạng")
    var maxed: Dictionary = SaveSystem.resonance_totals({"rogue": 100, "knight": 100, "mage": 100, "ranger": 100, "barbarian": 100})
    _expect(is_equal_approx(float(maxed["atk_percent"]), 15.0) and is_equal_approx(float(maxed["hp_percent"]), 15.0) and is_equal_approx(float(maxed["crit"]), 10.0), "tối đa 5 lớp: +15% / +15% / +10%")
    # Áp vào chỉ số của nhân vật: so với khi tài khoản trống.
    SaveSystem.configure_root(_dir("resonance"))
    SaveSystem.enabled = false
    var hero := CharacterStats.new()
    hero.configure_character("barbarian")
    hero.level = 10
    hero.invalidate_derived()
    var base: Dictionary = hero._compute_derived()
    SaveSystem.enabled = true
    SaveSystem.boot()
    var levels: Dictionary = SaveSystem.account()["account_resonance"]["levels"]
    levels["mage"] = 60
    levels["knight"] = 30
    levels["ranger"] = 100
    var boosted: Dictionary = hero._compute_derived()
    var bonus: Dictionary = hero.resonance_bonus()
    _expect(is_equal_approx(float(bonus["atk_percent"]), 9.0) and is_equal_approx(float(bonus["hp_percent"]), 6.0) and is_equal_approx(float(bonus["crit"]), 2.0), "resonance_bonus() đọc từ tài khoản")
    _expect(absf(float(boosted["atk"]) - roundf(float(base["atk"]) * 1.09)) <= 1.0 and float(boosted["atk"]) > float(base["atk"]), "ATK +9%% (%d → %d)" % [int(base["atk"]), int(boosted["atk"])])
    _expect(absf(float(boosted["hp"]) - roundf(float(base["hp"]) * 1.06)) <= 1.0 and float(boosted["hp"]) > float(base["hp"]), "HP +6%% (%d → %d)" % [int(base["hp"]), int(boosted["hp"])])
    _expect(is_equal_approx(float(boosted["crit"]), minf(float(base["crit"]) + 2.0, CharacterStats.CRIT_CAP)), "Chí mạng +2")
    # Chính nhân vật lên Cấp 30: có hiệu lực sau lần lưu khay kế tiếp.
    hero.level = 30
    SaveSystem.select_slot(0)
    SaveSystem.save({"stats": hero.to_dict()})
    _expect(is_equal_approx(float(hero.resonance_bonus()["atk_percent"]), 12.0), "chính nhân vật lên Cấp 30 → lưu xong +3%")
    # Lưu khay ghi cấp cao nhất của lớp (không bao giờ giảm).
    SaveSystem.save(_fixture("mage", 12, "Lam"))
    _expect(int(SaveSystem.resonance_levels()["mage"]) == 60, "lưu nhân vật cấp thấp hơn không làm giảm mốc của lớp")
    SaveSystem.enabled = false
    _expect(SaveSystem.resonance_levels().is_empty(), "tắt lưu (test/Phòng Tập) → không có cộng hưởng tài khoản")


# ---------- 5. 7 ngày dùng chung ----------

func _test_shared_daily() -> void:
    print("[7 ngày dùng chung tài khoản]")
    SaveSystem.configure_root(_dir("daily"))
    SaveSystem.enabled = true
    SaveSystem.boot()
    # Save khay cũ có "daily" mà account chưa có → lấy của khay (migrate một lần).
    var old_daily: Dictionary = _today_daily(4, [1, 2, 3], ["inner_art_02"])
    _write(SaveSystem.slot_path(0), JSON.stringify(_fixture("rogue", 5, "Aren", old_daily)))
    var loaded: Dictionary = SaveSystem.daily_for_slot(SaveSystem.load_data().get("daily", {}))
    _expect(_same(loaded.get("seven_day_claimed"), [1, 2, 3]) and int(loaded["login_days_count"]) == 4, "account chưa có daily → dùng daily của khay cũ")
    var d0: RefCounted = DailySystems.new()
    d0.from_dict(loaded)
    var data0: Dictionary = SaveSystem.load_data()
    data0["daily"] = d0.to_dict()
    SaveSystem.save(data0)
    _expect(_same((_account_on_disk().get("daily", {}) as Dictionary).get("seven_day_claimed"), [1, 2, 3]), "lần lưu đầu đẩy daily lên account")
    # Nhân vật mới ở khay 1 dùng chung ngày đăng nhập + quà đã nhận, không thừa hưởng quà riêng.
    SaveSystem.select_slot(1)
    var d1: RefCounted = DailySystems.new()
    d1.from_dict(SaveSystem.daily_for_slot({}))
    _expect(d1.login_days_count == 4 and d1.seven_day_claimed == [1, 2, 3] and d1.gifted_inner_arts.is_empty(), "khay mới: cùng 4 ngày, đã nhận 1–3, không có Ấn Ký tặng riêng")
    _expect(not d1.register_login(), "cùng ngày ở nhân vật khác không tính thêm ngày đăng nhập")
    _expect(not d1.seven_day_claimable(2) and d1.seven_day_claimable(4), "quà đã nhận không nhận lại; Ngày 4 sẵn sàng")
    var knight := CharacterStats.new()
    knight.configure_character("knight")
    var reward: Dictionary = d1.claim_seven_day(4, knight)
    _expect(not reward.is_empty(), "nhân vật khay 1 nhận quà Ngày 4")
    var data1: Dictionary = _fixture("knight", 3, "Bram")
    data1["daily"] = d1.to_dict()
    SaveSystem.save(data1)
    # Về lại khay 0: thấy Ngày 4 đã nhận, vẫn giữ Ấn Ký tặng riêng của mình.
    SaveSystem.select_slot(0)
    var back: Dictionary = SaveSystem.daily_for_slot(SaveSystem.load_data().get("daily", {}))
    _expect(_same(back.get("seven_day_claimed"), [1, 2, 3, 4]), "khay 0 thấy Ngày 4 đã nhận bởi khay 1")
    _expect(_same(back.get("gifted_inner_arts"), ["inner_art_02"]), "khay 0 giữ quà riêng (gifted_inner_arts)")
    _expect(int(back.get("lantern_last_claim_unix", 0)) == int(d1.lantern_last_claim_unix), "Đèn Hải Đăng dùng chung tài khoản")
    SaveSystem.enabled = false


# ---------- 6. Xoá khay ----------

func _test_delete_slot() -> void:
    print("[Xoá khay]")
    SaveSystem.configure_root(_dir("delete"))
    SaveSystem.enabled = true
    SaveSystem.boot()
    for i: int in 3:
        SaveSystem.select_slot(i)
        SaveSystem.save(_fixture(CharacterDB.ORDER[i], 30 + i, "H%d" % i))
    var keep0: String = FileAccess.get_file_as_string(SaveSystem.slot_path(0))
    var keep2: String = FileAccess.get_file_as_string(SaveSystem.slot_path(2))
    var deleted_text: String = FileAccess.get_file_as_string(SaveSystem.slot_path(1))
    _expect(SaveSystem.delete_slot(1), "xoá khay 1")
    _expect(not FileAccess.file_exists(SaveSystem.slot_path(1)), "slot_1.json đã xoá")
    _expect(FileAccess.get_file_as_string(SaveSystem.slot_path(0)) == keep0 and FileAccess.get_file_as_string(SaveSystem.slot_path(2)) == keep2, "khay 0 và 2 nguyên vẹn")
    _expect(FileAccess.get_file_as_string(SaveSystem.deleted_backup_path(1)) == deleted_text, "còn bản cứu slot_1.deleted.bak.json")
    var roster: Dictionary = _account_on_disk().get("roster_summary", {})
    _expect(not roster.has("1") and roster.has("0") and roster.has("2"), "roster bỏ đúng khay 1")
    _expect(int(SaveSystem.resonance_levels().get("knight", 0)) == 31, "Cộng Hưởng đã đạt vẫn giữ sau khi xoá")
    _expect(SaveSystem.first_empty_slot() == 1, "khay 1 trống lại")
    _expect(not SaveSystem.delete_slot(4), "xoá khay trống không làm gì")
    # Đang chơi khay 2 rồi xoá khay 2 → chuyển về khay còn nhân vật.
    SaveSystem.select_slot(2)
    SaveSystem.delete_slot(2)
    _expect(SaveSystem.active_slot == 0 and SaveSystem.path == SaveSystem.slot_path(0), "xoá khay đang chọn → về khay còn nhân vật")
    # wipe() ("Chơi lại từ đầu") xoá khay đang chơi nhưng vẫn ở lại khay đó.
    SaveSystem.wipe()
    _expect(not FileAccess.file_exists(SaveSystem.slot_path(0)) and SaveSystem.path == SaveSystem.slot_path(0), "wipe() chỉ xoá khay đang chơi, vẫn ở khay đó")
    SaveSystem.enabled = false


# ---------- 7. Chế độ đường dẫn tùy chỉnh (test cũ) ----------

func _test_custom_path_mode() -> void:
    print("[đường dẫn tùy chỉnh của test cũ]")
    var dir: String = _dir("custom")
    SaveSystem.configure_root(dir)
    SaveSystem.enabled = false
    SaveSystem.path = dir.path_join("legacy-test.json")
    SaveSystem.enabled = true
    _expect(SaveSystem.custom_path_mode() and SaveSystem.account_file().is_empty() and SaveSystem.slot_capacity() == 1, "path tùy chỉnh → 1 khay, tài khoản chỉ trong bộ nhớ")
    var data: Dictionary = _fixture("rogue", 3, "T", _today_daily(2, [1]))
    SaveSystem.save(data)
    _expect(SaveSystem.load_data().get("stats", {}).get("level") == 3, "save/load như cũ")
    _expect(not FileAccess.file_exists(dir.path_join(SaveSystem.ACCOUNT_FILE)) and not FileAccess.file_exists(SaveSystem.slot_path(0)), "không ghi account/slot nào khác")
    _expect(SaveSystem.daily_for_slot({}).is_empty() and SaveSystem.daily_for_slot(data["daily"]) == data["daily"], "daily đọc từ chính save như Đợt A")
    SaveSystem.wipe()
    _expect(not FileAccess.file_exists(SaveSystem.path), "wipe() xoá file tạm")
    SaveSystem.enabled = false


# ---------- 8. Tích hợp prototype_main + Rương Chung ở làng ----------

func _test_game_integration() -> void:
    print("[prototype_main + Rương Chung ở làng]")
    SaveSystem.configure_root(_dir("game"))
    SaveSystem.enabled = true
    SaveSystem.boot()
    SaveSystem.save(_fixture("mage", 5, "Lam", _today_daily(2, [1])))
    var slot0: String = FileAccess.get_file_as_string(SaveSystem.slot_path(0))
    SaveSystem.select_slot(SaveSystem.first_empty_slot())
    var router: Node = root.get_node_or_null("/root/Router")
    if router != null:
        router.params = {"character_id": "knight", "player_name": "Bram"}
    var game: Node = GameScene.instantiate()
    game.start_fresh = true
    root.add_child(game)
    for i: int in 3:
        await process_frame
    _expect(game.char_stats.character_id == "knight", "khay mới chơi Hiệp Sĩ")
    _expect(game.daily.login_days_count == 2 and game.daily.seven_day_claimed == [1], "nhân vật mới dùng chung 7 ngày của tài khoản")
    game._save_game()
    _expect(FileAccess.file_exists(SaveSystem.slot_path(1)) and FileAccess.get_file_as_string(SaveSystem.slot_path(0)) == slot0, "lưu vào khay 1, khay 0 không đổi")
    var roster: Dictionary = _account_on_disk().get("roster_summary", {})
    _expect(roster.has("0") and roster.has("1") and str(roster["1"].get("class")) == "knight", "roster có cả 2 nhân vật")
    game.char_stats.add_item(ItemDB.get_item("martial_tome_fragment"), 2)
    var chest: Node3D = game.village_root.shared_stash_chest
    var action: Callable = Callable()
    for entry: Dictionary in game.npcs:
        if entry.get("node") == chest:
            action = entry.get("action")
    _expect(chest != null and action.is_valid(), "có Rương Chung ở Làng Lam Vụ")
    if action.is_valid():
        action.call()
        await process_frame
        var popup: Node = game.popup_layer.find_child("SharedStashPopup", true, false)
        _expect(popup != null, "rương mở popup Rương Chung")
        if popup != null:
            var bag: Node = popup.find_child("BagColumn", true, false)
            var first: Button = null
            for b: Node in bag.find_children("*", "Button", true, false):
                if (b as Button).text == "Cất" and not (b as Button).disabled:
                    first = b
                    break
            _expect(first != null, "túi có món gửi được")
            if first != null:
                first.pressed.emit()
                for i: int in 2:
                    await process_frame
                _expect(SharedStash.used_slots() == 1 and _account_on_disk().get("shared_stash", []).size() == 1, "bấm Cất → vào Rương Chung + ghi account")
                var stash_col: Node = popup.find_child("StashColumn", true, false)
                var rows: int = stash_col.find_children("*", "Button", true, false).size()
                _expect(rows == 1, "danh sách rương vẽ lại (1 ô)")
            popup.queue_free()
    if router != null:
        router.params = {}
    game.free()
    await process_frame
    SaveSystem.enabled = false


# ---------- 9. Menu: TIẾP TỤC → 5 Khay → Xoá / Tạo mới / Chơi ----------

func _test_menu_slots_flow() -> void:
    print("[menu → màn 5 Khay Nhân Vật]")
    SaveSystem.configure_root(_dir("menu"))
    SaveSystem.enabled = true
    SaveSystem.boot()
    SaveSystem.save(_fixture("rogue", 3, "Aren"))
    SaveSystem.select_slot(1)
    SaveSystem.save(_fixture("barbarian", 8, "Gorn"))
    SaveSystem.select_slot(2)
    SaveSystem.save(_fixture("ranger", 6, "Sy"))
    var keep0: String = FileAccess.get_file_as_string(SaveSystem.slot_path(0))
    var keep1: String = FileAccess.get_file_as_string(SaveSystem.slot_path(1))
    SaveSystem.configure_root(_dir("menu"))  # như mở lại app
    var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
    root.add_child(entry)
    var touch := InputEventScreenTouch.new()
    touch.pressed = true
    entry.overlay.gui_input.emit(touch)
    var menu := entry.layer.get_child(0) as MainMenu
    _expect(menu != null and not menu.continue_button.disabled and menu.switch_button.visible, "menu có TIẾP TỤC + ĐỔI NHÂN VẬT")
    _expect(SaveSystem.active_slot == 2 and str(menu.save_data["stats"]["player_name"]) == "Sy", "menu xem trước nhân vật chơi gần nhất")
    menu.continue_button.pressed.emit()
    await process_frame
    var screen: Control = entry.layer.get_node_or_null("CharacterSlots")
    _expect(screen != null, "TIẾP TỤC (≥2 nhân vật) mở màn 5 Khay")
    if screen == null:
        entry.queue_free()
        return
    var cards: Node = screen.find_child("SlotCards", true, false)
    _expect(cards.get_child_count() == 5, "5 khay hiển thị")
    _expect(screen.preview != null and screen.preview.visible, "khay đang chọn hiện model 3D")
    # Xoá khay 2 (có xác nhận).
    (cards.get_node("Slot2") as Button).pressed.emit()
    (screen.find_child("DeleteButton", true, false) as Button).pressed.emit()
    var confirm: ModalPopup = screen.find_child("DeleteConfirm", true, false) as ModalPopup
    _expect(confirm != null and FileAccess.file_exists(SaveSystem.slot_path(2)), "Xoá hỏi xác nhận trước, chưa xoá gì")
    if confirm != null:
        (confirm.actions.get_child(0) as Button).pressed.emit()  # Huỷ
        await process_frame
        _expect(FileAccess.file_exists(SaveSystem.slot_path(2)), "Huỷ → khay 2 còn nguyên")
        (screen.find_child("DeleteButton", true, false) as Button).pressed.emit()
        confirm = screen.find_child("DeleteConfirm", true, false) as ModalPopup
        for c: Node in screen.get_children():
            if c is ModalPopup and not c.is_queued_for_deletion():
                confirm = c
        (confirm.actions.get_child(1) as Button).pressed.emit()  # Xoá
        await process_frame
        await process_frame
    _expect(not FileAccess.file_exists(SaveSystem.slot_path(2)) and FileAccess.get_file_as_string(SaveSystem.slot_path(0)) == keep0 and FileAccess.get_file_as_string(SaveSystem.slot_path(1)) == keep1, "xác nhận → chỉ khay 2 bị xoá")
    # Khay trống → Tạo nhân vật mới: vào thẳng màn chọn lớp (đã có nhân vật khác → bỏ phim mở đầu).
    (cards.get_node("Slot2") as Button).pressed.emit()
    var create: Button = screen.find_child("CreateButton", true, false)
    _expect(create.visible and not (screen.find_child("PlayButton", true, false) as Button).visible, "khay trống chỉ có nút Tạo nhân vật mới")
    create.pressed.emit()
    await process_frame
    var select := entry.layer.get_child(0) as CharacterSelect
    _expect(select != null, "tạo mới ở khay trống → màn chọn lớp (không chiếu lại phim mở đầu)")
    _expect(SaveSystem.path == SaveSystem.slot_path(2), "nhân vật mới sẽ lưu vào khay 2")
    if select != null:
        select._select("mage")
        select.confirm_button.pressed.emit()
        var naming := entry.layer.find_child("NameEntry", true, false) as NameEntry
        if naming != null:
            naming._input.text = "Nova"
            naming._submit()
        var game: Node = await _wait_game(entry)
        _expect(game != null and game.char_stats.character_id == "mage" and game.start_fresh, "vào ván mới với Pháp Sư")
        if game != null:
            _expect(game.char_stats.tutorial_stage == 0 and game.quest_manager.get_status("ch0_awakening") == QuestManager.ACTIVE, "ván mới ở khay mới vẫn vào mở đầu ch0, tutorial_stage 0")
            var saved2: Variant = _read_json(SaveSystem.slot_path(2))
            _expect(saved2 is Dictionary and str(saved2["stats"]["character_id"]) == "mage", "khay 2 đã có Pháp Sư")
            _expect(FileAccess.get_file_as_string(SaveSystem.slot_path(0)) == keep0 and FileAccess.get_file_as_string(SaveSystem.slot_path(1)) == keep1, "KHÔNG ghi đè nhân vật cũ khi thử lớp mới")
    entry.queue_free()
    await process_frame
    await process_frame
    # Chơi một khay có sẵn từ màn 5 Khay.
    var router: Node = root.get_node_or_null("/root/Router")
    if router != null:
        router.params = {}
    SaveSystem.configure_root(_dir("menu"))
    entry = load("res://prototype/prototype_entry.tscn").instantiate()
    root.add_child(entry)
    entry.overlay.gui_input.emit(touch)
    menu = entry.layer.get_child(0) as MainMenu
    menu.switch_button.pressed.emit()
    await process_frame
    screen = entry.layer.get_node_or_null("CharacterSlots")
    _expect(screen != null, "ĐỔI NHÂN VẬT mở màn 5 Khay")
    if screen != null:
        (screen.find_child("SlotCards", true, false).get_node("Slot1") as Button).pressed.emit()
        (screen.find_child("PlayButton", true, false) as Button).pressed.emit()
        var game: Node = await _wait_game(entry)
        _expect(game != null and game.char_stats.character_id == "barbarian" and game.char_stats.level == 8 and game.char_stats.player_name == "Gorn", "Chơi khay 1 → vào đúng Cuồng Chiến cấp 8")
        _expect(SaveSystem.active_slot == 1 and int(_account_on_disk().get("active_slot", -1)) == 1, "khay 1 thành khay đang chơi")
    entry.queue_free()
    await process_frame
    if router != null:
        router.params = {}
    SaveSystem.enabled = false


func _wait_game(entry: Node) -> Node:
    for i: int in 900:
        var game: Node = entry.get_node_or_null("PrototypeMain")
        if game != null and game.get("char_stats") != null and bool(game.get("booted")):
            return game
        await process_frame
    return null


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
