extends SceneTree
## Đợt C2 — Hành Trình Mùa (Season Pass 30 ngày, 50 cấp).
## Phần 1: logic thuần prototype/net/season_pass.gd với đồng hồ tiêm (mã mùa, qua mùa, tuần ISO, chọn nhiệm vụ
## tất định, XP/cấp, nhận thưởng free/premium, stub mua, chống tua đồng hồ, lưu/tải, save cũ).
## Phần 2: dựng prototype_main, gọi các hàm hoạt động thật (câu cá, Rạn Nứt, Tháp, Ủy Thác, hầm/boss, lò rèn)
## và kiểm nhiệm vụ mùa tăng đúng; HUD + chấm đỏ; popup; lưu/tải qua _save_game (save tạm, không mạng).
## godot --headless --path . --script res://tools/season_pass_test.gd

const SeasonPass := preload("res://prototype/net/season_pass.gd")
const SeasonPassPopup := preload("res://prototype/ui/season_pass_popup.gd")
const GameScene := preload("res://prototype/prototype_main.tscn")
const DAY := 86400
const EPOCH := 1767225600
## 2026-01-05 10:00 UTC (thứ Hai).
const T0 := 1767607200

var _failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("season-pass-test-%d.json" % OS.get_process_id())
    SeasonPass.debug_allow_premium = false
    _test_data()
    _test_season_math()
    _test_iso_week()
    _test_picks()
    _test_sync_and_missions()
    _test_xp_levels()
    _test_claims_and_premium()
    _test_clock_guard()
    _test_rollover()
    _test_save()
    _test_account_premium()
    await _test_game_integration()
    SaveSystem.wipe()
    SaveSystem.enabled = false
    SeasonPass.debug_allow_premium = false
    print("[season_pass_test] %s" % ("FAIL" if _failed else "PASS"))
    quit(1 if _failed else 0)


func _new_pass() -> RefCounted:
    var s: RefCounted = SeasonPass.new()
    s.tz_bias_override = 0
    return s


func _test_data() -> void:
    var data: Dictionary = SeasonPass.data()
    var levels: Array = data.get("levels", [])
    _expect(levels.size() == 50 and SeasonPass.max_level() == 50, "50 levels")
    var prev: int = 0
    var rising: bool = true
    var ids_ok: bool = true
    var premium_power: bool = false
    for i: int in levels.size():
        var def: Dictionary = levels[i]
        var xp: int = int(def["xp"])
        if i >= 2 and xp < prev:
            rising = false
        prev = xp
        for track: String in ["free", "premium"]:
            for pair: Variant in (def[track] as Dictionary).get("items", []):
                if ItemDB.get_item(str(pair[0])) == null:
                    ids_ok = false
                    print("  missing item ", pair)
        var prem: Dictionary = def["premium"]
        if int(prem.get("gold", 0)) > 0:
            premium_power = true
        for pair: Variant in prem.get("items", []):
            if str(pair[0]) not in ["appraisal_scroll", "reforge_stone"]:
                premium_power = true
        if (def["free"] as Dictionary).is_empty():
            _expect(false, "level %d has a free reward" % (i + 1))
    _expect(int((levels[0] as Dictionary)["xp"]) == 0 and rising, "XP per level rises gently")
    _expect(ids_ok, "every reward item exists in ItemDB")
    _expect(not premium_power, "premium track = cosmetics + small convenience only (no gold/gear)")
    var free_ids: Dictionary = {}
    for def: Dictionary in levels:
        for pair: Variant in (def["free"] as Dictionary).get("items", []):
            free_ids[str(pair[0])] = true
    _expect(free_ids.has("reforge_stone") and free_ids.has("martial_tome_fragment") and free_ids.has("stone_affix_lock"),
        "free track has Đá Tái Rèn, Trang Sách Cổ and Đá Khóa Dòng")
    var cos: int = 0
    for def: Dictionary in levels:
        for c: Variant in (def["premium"] as Dictionary).get("cosmetics", []):
            cos += 1
            _expect(str(c).begins_with("avatar_frame_") or str(c).begins_with("aura_") or str(c).begins_with("title_"), "cosmetic id %s" % c)
    _expect(cos >= 6, "premium has cosmetics (%d)" % cos)
    var events: Dictionary = {}
    for pool: String in ["daily_pool", "weekly_pool"]:
        for m: Dictionary in data[pool]:
            events[str(m["event"])] = true
            _expect(int(m["target"]) > 0 and int(m["xp"]) > 0, "mission %s has target + xp" % m["id"])
    for e: String in ["rift_run", "boss_kill", "forge", "fish", "bounty", "dungeon_clear", "spire_floor", "login"]:
        _expect(events.has(e), "missions cover event %s" % e)


func _test_season_math() -> void:
    var a: Dictionary = SeasonPass.computed_season(EPOCH)
    _expect(a["season_id"] == "S0" and int(a["starts_at"]) == EPOCH and int(a["ends_at"]) == EPOCH + 30 * DAY, "epoch = S0")
    _expect(SeasonPass.computed_season(EPOCH + 30 * DAY - 1)["season_id"] == "S0", "last second of S0")
    _expect(SeasonPass.computed_season(EPOCH + 30 * DAY)["season_id"] == "S1", "S1 starts after 30 days")
    _expect(SeasonPass.computed_season(EPOCH + 365 * DAY)["season_id"] == "S12", "a year later = S12")
    _expect(SeasonPass.computed_season(EPOCH - 1)["season_id"] == "S-1", "before epoch floors to S-1")
    var s: RefCounted = _new_pass()
    s.sync(1, T0)
    _expect(s.season_id == "S0" and s.seconds_left(T0) == EPOCH + 30 * DAY - T0, "time left in season")
    # Mùa từ máy chủ ghi đè khi hợp lệ, bị bỏ qua khi hỏng.
    _expect(not s.apply_server_season({"ok": false}), "server error ignored")
    _expect(s.apply_server_season({"ok": true, "season_id": "S_event", "starts_at": T0 - DAY, "ends_at": T0 + 10 * DAY}), "server season accepted")
    _expect(s.season_at(T0)["season_id"] == "S_event" and s.season_at(T0 + 11 * DAY)["season_id"] == "S0", "server season only within its window")


func _test_iso_week() -> void:
    _expect(SeasonPass.iso_week_id(1797984000) == "2026-W52", "2026-12-23 → 2026-W52")  # 2026-12-23 00:00 UTC
    _expect(SeasonPass.iso_week_id(T0) == "2026-W02", "2026-01-05 → 2026-W02")
    _expect(SeasonPass.iso_week_id(EPOCH) == "2026-W01", "2026-01-01 (Thu) → 2026-W01")
    _expect(SeasonPass.iso_week_id(1798761600) == "2026-W53", "2027-01-01 (Fri) → 2026-W53")
    _expect(SeasonPass.iso_week_id(1735516800) == "2025-W01", "2024-12-30 (Mon) → 2025-W01")
    # Thứ Hai 00:00 UTC mở tuần mới.
    _expect(SeasonPass.iso_week_id(T0 - 10 * 3600 - 1) == "2026-W01" and SeasonPass.iso_week_id(T0 - 10 * 3600) == "2026-W02", "week flips Monday 00:00 UTC")


func _test_picks() -> void:
    var a: Array[String] = SeasonPass.pick_missions("daily_pool", 3, "daily:2026-01-05", 99)
    var b: Array[String] = SeasonPass.pick_missions("daily_pool", 3, "daily:2026-01-05", 99)
    _expect(a.size() == 3 and a == b, "daily picks deterministic for a day key %s" % [a])
    var unique: Dictionary = {}
    for id: String in a:
        unique[id] = true
    _expect(unique.size() == 3, "no duplicate daily picks")
    var differ: bool = false
    for d: int in range(6, 13):
        if SeasonPass.pick_missions("daily_pool", 3, "daily:2026-01-%02d" % d, 99) != a:
            differ = true
    _expect(differ, "different days give different picks")
    var w1: Array[String] = SeasonPass.pick_missions("weekly_pool", 5, "weekly:2026-W02", 99)
    _expect(w1.size() == 5 and w1 == SeasonPass.pick_missions("weekly_pool", 5, "weekly:2026-W02", 99), "weekly picks deterministic %s" % [w1])
    _expect(w1 != SeasonPass.pick_missions("weekly_pool", 5, "weekly:2026-W03", 99), "next week differs")
    var low: Array[String] = SeasonPass.pick_missions("daily_pool", 3, "daily:2026-01-05", 1)
    _expect(low.all(func(id: String) -> bool: return int(SeasonPass.mission_def(id).get("min_level", 1)) <= 1), "level-1 picks avoid locked activities %s" % [low])
    _expect(SeasonPass.seed_of("abc") == 440920331, "FNV-1a seed stable")


func _test_sync_and_missions() -> void:
    var s: RefCounted = _new_pass()
    var r: Dictionary = s.sync(99, T0)
    _expect(r["new_day"] and r["new_week"] and s.daily_ids.size() == 3 and s.weekly_ids.size() == 5, "first sync picks 3 daily + 5 weekly")
    _expect(s.daily_key == "2026-01-05" and s.week_id == "2026-W02", "keys set")
    var picks: Array[String] = s.daily_ids.duplicate()
    _expect(not s.sync(99, T0 + 3600)["new_day"] and s.daily_ids == picks, "same day keeps picks")
    s.daily_ids.assign(["d_fish_3", "d_kill_20", "d_rift_1"])
    s.weekly_ids.assign(["w_fish_15", "w_daily_12", "w_rift_4", "w_boss_6", "w_spire_10"])
    s.record("fish")
    s.record("fish")
    _expect(s.mission_progress("d_fish_3") == 2 and s.mission_progress("w_fish_15") == 2 and s.xp == 0, "fish counts daily + weekly")
    var done: Array = s.record("fish")
    _expect(done.size() == 1 and s.mission_done("d_fish_3") and s.xp == 60, "daily fish mission done → +60 XP (%d)" % s.xp)
    _expect(s.mission_progress("w_daily_12") == 1, "completing a daily counts toward weekly 'daily missions'")
    s.record("fish", 5)
    _expect(s.mission_progress("d_fish_3") == 3 and s.xp == 60, "finished mission does not pay again")
    s.record("rift_run")
    _expect(s.mission_done("d_rift_1") and s.mission_progress("w_rift_4") == 1, "rift run mission")
    s.record("unknown_event")
    s.record("kill", 0)
    _expect(s.mission_progress("d_kill_20") == 0, "unrelated / zero events ignored")
    var r2: Dictionary = s.sync(99, T0 + DAY)
    _expect(r2["new_day"] and not r2["new_week"] and s.daily_progress.is_empty() and s.mission_progress("w_fish_15") == 8, "new day resets daily only")
    var r3: Dictionary = s.sync(99, T0 + 7 * DAY)
    _expect(r3["new_week"] and s.week_id == "2026-W03" and s.weekly_progress.is_empty(), "new ISO week resets weekly")


func _test_xp_levels() -> void:
    var s: RefCounted = _new_pass()
    _expect(s.level() == 1, "starts at level 1")
    _expect(s.add_xp(SeasonPass.xp_for_level(2) - 1) == 0 and s.level() == 1, "1 XP short of level 2")
    _expect(s.add_xp(1) == 1 and s.level() == 2, "level 2")
    var gained: int = s.add_xp(SeasonPass.total_xp_for(10) - s.xp)
    _expect(gained == 8 and s.level() == 10, "multi-level jump to 10")
    var p: Dictionary = s.level_progress()
    _expect(p["level"] == 10 and p["into"] == 0 and p["need"] == SeasonPass.xp_for_level(11), "level progress bar")
    s.add_xp(999999)
    _expect(s.level() == 50 and s.xp == SeasonPass.total_xp_for(50) and s.level_progress()["need"] == 0, "caps at level 50")
    var total: int = SeasonPass.total_xp_for(50)
    _expect(total > 9000 and total < 13000, "full pass ≈ 30 days of missions (%d XP)" % total)


func _test_claims_and_premium() -> void:
    var stats := CharacterStats.new()
    var s: RefCounted = _new_pass()
    s.sync(1, T0)
    _expect(s.claimable_count() == 1 and s.can_claim(1, "free") and not s.can_claim(1, "premium"), "level 1 free ready, premium locked")
    var gold: int = stats.gold
    var got: Dictionary = s.claim(1, "free", stats)
    _expect(not got.is_empty() and stats.gold == gold + int(got["gold"]) and 1 in s.claimed_free, "claim free level 1")
    _expect(s.claim(1, "free", stats).is_empty(), "cannot claim twice")
    _expect(s.claim(2, "free", stats).is_empty(), "cannot claim unreached level")
    _expect(s.claim(1, "premium", stats).is_empty() and s.last_message == "Cần mở khóa Hành Trình Cao Cấp", "premium blocked when not owned")
    _expect(not s.purchase_premium() and s.last_message == SeasonPass.PURCHASE_UNSUPPORTED and not s.premium_owned, "purchase stub returns false: Chưa hỗ trợ trên bản này")
    s.add_xp(SeasonPass.total_xp_for(10))
    var locks: int = stats.count_of("stone_affix_lock")
    var n: int = s.claim_all(stats)
    _expect(n == 9 and s.claimed_free.size() == 10 and s.claimed_premium.is_empty(), "claim all = free only without premium (%d)" % n)
    _expect(stats.count_of("stone_affix_lock") == locks + 1, "level 10 free gives Đá Khóa Dòng")
    SeasonPass.debug_allow_premium = true
    _expect(s.purchase_premium() and s.premium_owned, "debug flag enables premium")
    SeasonPass.debug_allow_premium = false
    _expect(s.claimable_count() == 10, "10 premium rewards now claimable")
    var prem: Dictionary = s.claim(1, "premium", stats)
    _expect(not prem.is_empty() and "avatar_frame_season_bronze" in s.cosmetics, "premium cosmetic stored in season cosmetics")
    _expect(s.claim_all(stats) == 9 and s.claimable_count() == 0 and not s.has_claimable(), "claim all premium")
    _expect(SeasonPass.describe(SeasonPass.reward_for(10, "free")).size() >= 2, "reward description lines")


func _test_clock_guard() -> void:
    var s: RefCounted = _new_pass()
    s.sync(99, T0 + 2 * DAY)
    var key: String = s.daily_key
    var ids: Array[String] = s.daily_ids.duplicate()
    s.record("login")
    var progress: Dictionary = s.daily_progress.duplicate()
    var r: Dictionary = s.sync(99, T0)  # đồng hồ tua ngược 2 ngày
    _expect(not r["new_day"] and s.daily_key == key and s.daily_ids == ids and s.daily_progress == progress, "rollback keeps today's missions + progress")
    _expect(s.effective_now(T0) == T0 + 2 * DAY and s.last_seen_unix == T0 + 2 * DAY, "effective time never goes backwards")
    # Tua ngược qua ranh mùa không mở lại mùa cũ.
    var t: RefCounted = _new_pass()
    t.sync(1, EPOCH + 30 * DAY + 10)
    t.sync(1, EPOCH + 5 * DAY)
    _expect(t.season_id == "S1", "rollback cannot return to previous season")
    _expect(t.seconds_left(EPOCH) == 30 * DAY - 10, "time left uses guarded clock")


func _test_rollover() -> void:
    SaveSystem.account_set(SeasonPass.ACCOUNT_PREMIUM_KEY, {})  # Đợt D: Cao Cấp ở tài khoản — bỏ cờ S0 của test trước
    var stats := CharacterStats.new()
    var s: RefCounted = _new_pass()
    s.sync(1, EPOCH + 29 * DAY)
    s.add_xp(SeasonPass.total_xp_for(3))
    s.claim(1, "free", stats)
    s.cosmetics.append("aura_season_mist")
    var r: Dictionary = s.sync(1, EPOCH + 30 * DAY + 60)
    _expect(r["rolled"] and s.season_id == "S1", "rollover to S1")
    _expect(s.xp == 0 and s.level() == 1 and s.claimed_free.is_empty() and not s.premium_owned, "new season resets xp/claims/premium")
    _expect(s.pending_grants.size() == 2 and s.history.get("S0", 0) == 3, "unclaimed free levels 2-3 auto-claimed (%d)" % s.pending_grants.size())
    _expect("aura_season_mist" in s.cosmetics, "cosmetics persist across seasons")
    var gold: int = stats.gold
    var expected: int = int(SeasonPass.reward_for(2, "free")["gold"]) + int(SeasonPass.reward_for(3, "free")["gold"])
    _expect(s.apply_pending(stats) == 2 and stats.gold == gold + expected and s.pending_grants.is_empty(), "pending grants paid once")
    _expect(s.apply_pending(stats) == 0, "pending not paid twice")
    # Premium sở hữu → nhánh cao cấp cũng tự nhận khi qua mùa.
    var p: RefCounted = _new_pass()
    p.sync(1, EPOCH + 29 * DAY)
    p.premium_owned = true
    p.add_xp(SeasonPass.total_xp_for(2))
    p.sync(1, EPOCH + 31 * DAY)
    _expect(p.pending_grants.size() == 4 and "avatar_frame_season_bronze" in p.cosmetics, "premium owners also get unclaimed premium rewards")


func _test_save() -> void:
    var stats := CharacterStats.new()
    var s: RefCounted = _new_pass()
    s.sync(99, T0)
    s.add_xp(SeasonPass.total_xp_for(4) + 7)
    s.claim(2, "free", stats)
    s.record("login")
    s.cosmetics.append("title_season_wanderer")
    var saved: Dictionary = s.to_save()
    var json_round: Variant = JSON.parse_string(JSON.stringify(saved))
    var r: RefCounted = _new_pass()
    r.restore(json_round)
    _expect(r.to_save() == saved, "save round-trip through JSON")
    _expect(r.level() == 4 and r.daily_ids == s.daily_ids and 2 in r.claimed_free, "restored level/missions/claims")
    var old: RefCounted = _new_pass()
    old.restore({})
    _expect(old.season_id == "" and old.xp == 0 and old.claimed_free.is_empty() and not old.premium_owned and old.cosmetics.is_empty(), "missing season key → defaults")
    old.restore(null)
    _expect(old.sync(1, T0)["new_day"] and old.season_id == "S0", "old save starts the season on next sync")
    var junk: RefCounted = _new_pass()
    junk.restore({"xp": -50, "claimed_free": [3, 3, "2"], "daily_progress": {"d_login": "4"}, "pending_grants": "x"})
    _expect(junk.xp == 0 and junk.claimed_free == [2, 3] and junk.daily_progress["d_login"] == 4 and junk.pending_grants.is_empty(), "corrupt values sanitised")


## Đợt D: Cao Cấp ở cấp tài khoản — một lần mua cho mọi khay của mùa đó; mùa mới tự reset; migrate cờ khay cũ.
func _test_account_premium() -> void:
    SaveSystem.account_set(SeasonPass.ACCOUNT_PREMIUM_KEY, {})
    var a: RefCounted = _new_pass()
    var b: RefCounted = _new_pass()
    a.sync(1, T0)
    b.sync(1, T0)
    _expect(not a.premium_owned and not b.premium_owned, "account premium starts empty")
    SeasonPass.debug_allow_premium = true
    _expect(a.purchase_premium(), "slot A buys premium (debug)")
    SeasonPass.debug_allow_premium = false
    _expect(b.premium_owned, "slot B sees premium bought by slot A (account level)")
    _expect((SaveSystem.account_get(SeasonPass.ACCOUNT_PREMIUM_KEY, {}) as Dictionary).get("S0", false) == true, "stored as season_premium {S0: true}")
    _expect(not b.purchase_premium() or b.last_message == "Đã sở hữu Hành Trình Cao Cấp", "second slot does not buy again")
    b.sync(1, EPOCH + 31 * DAY)
    _expect(b.season_id == "S1" and not b.premium_owned, "next season resets premium for the slot that rolled over")
    _expect(a.premium_owned, "slot still in S0 keeps S0 premium")
    _expect("premium_owned" in b.to_save(), "old premium_owned key still written")
    # Migrate cờ theo khay của save cũ.
    SaveSystem.account_set(SeasonPass.ACCOUNT_PREMIUM_KEY, {})
    var legacy: RefCounted = _new_pass()
    legacy.restore({"season_id": "S0", "xp": 10, "premium_owned": true})
    _expect(legacy.premium_owned and (SaveSystem.account_get(SeasonPass.ACCOUNT_PREMIUM_KEY, {}) as Dictionary).get("S0", false) == true, "legacy per-slot premium migrated to account")
    var other: RefCounted = _new_pass()
    other.restore({"season_id": "S0", "premium_owned": false})
    _expect(other.premium_owned, "a slot without the flag does not lower the account flag")
    var fresh: RefCounted = _new_pass()
    fresh.restore({"premium_owned": true})
    fresh.sync(1, EPOCH + 31 * DAY)
    _expect(fresh.season_id == "S1" and fresh.premium_owned, "flag set before season known is written on first sync")
    SaveSystem.account_set(SeasonPass.ACCOUNT_PREMIUM_KEY, {})


# ---------- Tích hợp prototype_main ----------

func _test_game_integration() -> void:
    var game: Node = GameScene.instantiate()
    root.add_child(game)
    await process_frame
    await process_frame
    var s: RefCounted = game.season_pass
    var stats: CharacterStats = game.char_stats
    _expect(s != null and not s.season_id.is_empty() and s.daily_ids.size() > 0, "season pass booted with missions")
    _expect(is_instance_valid(game.season_button) and game.season_button.get_parent().is_in_group("tutorial_hud_2"), "HUD button in tutorial_hud_2")
    _expect(game.season_button.get_parent().name == "SeasonPass", "HUD holder named SeasonPass")
    var seven_holder: Control = game.daily_seven_button.get_parent()
    var season_holder: Control = game.season_button.get_parent()
    _expect(absf(season_holder.offset_right - (seven_holder.offset_left - 8.0)) < 0.5, "season button sits next to 7 Ngày")
    _expect(game.season_badge.visible, "red dot: level 1 reward waiting")
    # Bậc hướng dẫn < 2 → ẩn (Progressive HUD).
    if game.ftue != null:
        var stage: int = stats.tutorial_stage
        stats.tutorial_stage = 1
        game._apply_tutorial_hud()
        _expect(not season_holder.visible, "hidden before tutorial stage 2")
        stats.tutorial_stage = stage
        game._apply_tutorial_hud()
        _expect(season_holder.visible, "visible from tutorial stage 2")
    # Ép đủ nhiệm vụ để kiểm mọi móc.
    s.daily_ids.assign(["d_fish_3", "d_rift_1", "d_forge_1", "d_bounty_2", "d_dungeon_1", "d_boss_1", "d_spire_2", "d_kill_20"])
    s.daily_progress = {}
    # --- Câu cá: _start_fishing thật + minigame thành công ---
    stats.add_item(ItemDB.get_item("tool_fishing_rod"))
    game._start_fishing("r1_forest")
    var mini: Node = null
    for child: Node in game.popup_layer.get_children():
        if child is FishingMinigame:
            mini = child
    _expect(mini != null, "fishing minigame opened")
    if mini != null:
        mini.finished.emit(true)
        mini.queue_free()
        await process_frame
    paused = false
    _expect(s.mission_progress("d_fish_3") == 1, "fishing hook → fish mission (%d)" % s.mission_progress("d_fish_3"))
    # --- Rạn Nứt: _complete_run thật ---
    stats.level = 30
    stats.invalidate_derived()
    var rift: Node = game.aether_rift
    _expect(rift.start_run(7), "rift run starts")
    rift._complete_run("r1_forest")
    _clear_popups(game)
    _expect(s.mission_done("d_rift_1"), "rift completion hook → rift mission")
    # --- Tháp Aether: _on_floor_cleared thật ---
    var spire: Node = game.aether_spire
    if spire.start(1):
        spire._on_floor_cleared()
        spire.leave()
    _clear_popups(game)
    _expect(s.mission_progress("d_spire_2") == 1, "spire floor hook → spire mission")
    # --- Ủy Thác: turn_in thật ---
    var boards: Node = game.bounty_boards
    var region: String = boards.defs.keys()[0]
    var list: Array = boards.ensure_contracts(region)
    (list[0] as Dictionary)["progress"] = int((list[0] as Dictionary)["count"])
    _expect(boards.turn_in(region, 0), "contract turned in")
    _expect(s.mission_progress("d_bounty_2") == 1, "bounty hook → bounty mission")
    # --- Lò rèn: tín hiệu ShopMenu.forged nối vào game ---
    game._open_shop("forge")
    _expect(game.shop_menu != null and game.shop_menu.forged.is_connected(game._season_on_shop_forged), "forge signal connected")
    if game.shop_menu != null:
        game.shop_menu.forged.emit(true, true)
        game.shop_menu.queue_free()
        await process_frame
    paused = false
    _expect(s.mission_done("d_forge_1"), "forge hook → forge mission")
    # --- Hầm vùng: hạ boss thật → boss_kill + kill + dungeon_clear ---
    var dungeon: InstanceDungeon = game.instance_dungeon
    var key: String = dungeon.defs.keys()[0]
    dungeon.enter(key)
    await physics_frame
    dungeon._spawn_boss()
    var boss: PrototypeEnemy = dungeon.boss
    if boss != null:
        boss.take_damage(boss.maximum_health * 10.0, game.player.global_position)
    for frame: int in 4:
        await physics_frame
    _clear_popups(game)
    _expect(s.mission_done("d_dungeon_1"), "dungeon clear hook → dungeon mission")
    _expect(s.mission_done("d_boss_1"), "boss kill hook → boss mission")
    _expect(s.mission_progress("d_kill_20") >= 1, "enemy kill hook → kill mission")
    # --- Popup ---
    game._season_open()
    await process_frame
    var popup: Node = game.popup_layer.get_node_or_null("SeasonPassPopup")
    _expect(popup != null and popup.find_child("Level50", true, false) != null, "popup shows 50 levels")
    _expect(popup != null and popup.find_child("Free1", true, false).find_child("Claim", true, false).text == "Nhận", "level 1 free claimable in popup")
    var premium_btn: Button = popup.find_child("UnlockPremium", true, false) if popup != null else null
    if premium_btn != null:
        premium_btn.pressed.emit()
        await process_frame
    var dialog: Node = game.popup_layer.get_node_or_null("SeasonPremiumDialog")
    _expect(dialog != null and (dialog.find_child("Message", true, false) as Label).text == SeasonPass.PURCHASE_UNSUPPORTED and not s.premium_owned, "premium button shows stub message")
    var claim_all: Button = popup.find_child("ClaimAll", true, false) if popup != null else null
    var before_claimed: int = s.claimed_free.size()
    if claim_all != null:
        claim_all.pressed.emit()
        await process_frame
    _expect(s.claimed_free.size() > before_claimed and s.claimable_count() == 0 and not game.season_badge.visible, "Nhận tất cả claims and clears the red dot")
    _clear_popups(game)
    var missions_popup: ModalPopup = SeasonPassPopup.open(game, s, Callable(), SeasonPassPopup.TAB_MISSIONS)
    await process_frame
    _expect(missions_popup.find_child("DailyMissions", true, false) != null and missions_popup.find_child("WeeklyMissions", true, false) != null, "missions tab shows daily + weekly")
    _clear_popups(game)
    # --- Lưu/tải thật ---
    stats.player_name = "Season"
    var expected: Dictionary = s.to_save()
    SaveSystem.enabled = true
    game._save_game()
    var saved: Dictionary = SaveSystem.load_data()
    _expect(saved.get("season", {}) is Dictionary and (saved["season"] as Dictionary).get("xp", -1) == expected["xp"], "save has season block")
    game.free()
    var restored: Node = GameScene.instantiate()
    root.add_child(restored)
    await process_frame
    var rs: RefCounted = restored.season_pass
    _expect(rs.xp == int(expected["xp"]) and rs.claimed_free == expected["claimed_free"] and rs.daily_ids == expected["daily_ids"], "reload keeps season progress")
    restored.free()
    saved.erase("season")
    SaveSystem.save(saved)
    var legacy: Node = GameScene.instantiate()
    root.add_child(legacy)
    await process_frame
    var ls: RefCounted = legacy.season_pass
    # Lúc load game ghi một lần "login" (ngày mới) → XP mùa = XP các nhiệm vụ login đã có trong lượt chọn hôm nay
    # mà một lần đăng nhập hoàn thành (+ nhiệm vụ tuần "daily_mission" nếu số nhiệm vụ ngày vừa xong đủ mục tiêu).
    var login_xp: int = _expected_login_xp(ls) if ls != null else 0
    _expect(ls != null and ls.xp == login_xp and ls.claimed_free.is_empty() and ls.daily_ids.size() > 0, "old save without season loads cleanly (xp %d, expected %d)" % [ls.xp if ls != null else -1, login_xp])
    _expect(legacy.season_badge.visible, "old save: level 1 reward waiting")
    legacy.free()
    SaveSystem.enabled = false


## XP mà đúng một sự kiện "login" mang lại cho lượt nhiệm vụ của `pass` (tính từ định nghĩa, không chạy record()).
func _expected_login_xp(pass_obj: RefCounted) -> int:
    var xp: int = 0
    var daily_done: int = 0
    for id: String in pass_obj.daily_ids:
        var def: Dictionary = SeasonPass.mission_def(id)
        if str(def.get("event", "")) == "login" and int(def.get("target", 1)) <= 1:
            xp += int(def.get("xp", 0))
            daily_done += 1
    for id: String in pass_obj.weekly_ids:
        var def: Dictionary = SeasonPass.mission_def(id)
        var target: int = int(def.get("target", 1))
        if str(def.get("event", "")) == "login" and target <= 1:
            xp += int(def.get("xp", 0))
        elif str(def.get("event", "")) == "daily_mission" and daily_done > 0 and target <= daily_done:
            xp += int(def.get("xp", 0))
    return xp


func _clear_popups(game: Node) -> void:
    for child: Node in game.popup_layer.get_children():
        game.popup_layer.remove_child(child)
        child.queue_free()
    paused = false


func _expect(ok: bool, label: String) -> void:
    if ok:
        print("  ok   ", label)
    else:
        _failed = true
        print("  FAIL ", label)
