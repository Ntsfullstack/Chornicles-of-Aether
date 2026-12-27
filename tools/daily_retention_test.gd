extends SceneTree
## Đợt A4–A6: Hành Trình 7 Ngày, Đèn Hải Đăng tích lũy offline, Ủy Thác Ngày 3/3, Hầm x2 lượt đầu ngày.
## Phần 1 kiểm logic thuần (prototype/rpg/daily_systems.gd) với đồng hồ tiêm; phần 2 dựng prototype_main
## để kiểm HUD, popup, Bảng Ủy Thác, hầm vùng và lưu/tải (save tạm trong OS.get_temp_dir()).
## godot --headless --path . --script res://tools/daily_retention_test.gd

const DailySystems := preload("res://prototype/rpg/daily_systems.gd")
const SevenDayPopup := preload("res://prototype/ui/seven_day_popup.gd")
const GameScene := preload("res://prototype/prototype_main.tscn")
const DAY := 86400
## 2026-01-05 10:00 UTC (giờ địa phương ép về UTC trong phần logic thuần).
const T0 := 1767607200

var _failed: bool = false


func _initialize() -> void:
    _run.call_deferred()


func _run() -> void:
    SaveSystem.enabled = false
    SaveSystem.path = OS.get_temp_dir().path_join("daily-retention-%d.json" % OS.get_process_id())
    _test_login_days()
    _test_seven_day_rewards()
    _test_month_calendar()
    _test_lantern()
    _test_contracts_and_dungeon_logic()
    _test_save_dict()
    await _test_game_integration()
    SaveSystem.wipe()
    SaveSystem.enabled = false
    print("[daily_retention_test] %s" % ("FAIL" if _failed else "PASS"))
    quit(1 if _failed else 0)


func _new_daily() -> RefCounted:
    var d: RefCounted = DailySystems.new()
    d.tz_bias_override = 0
    return d


# ---------- Đếm ngày đăng nhập ----------

func _test_login_days() -> void:
    var d: RefCounted = _new_daily()
    _expect(d.date_of(T0) == "2026-01-05", "date_of gives local YYYY-MM-DD")
    _expect(d.register_login(T0) and d.login_days_count == 1, "first login counts day 1")
    _expect(d.first_play_date == "2026-01-05" and d.last_login_date == "2026-01-05", "first play date recorded")
    _expect(not d.register_login(T0 + 3 * 3600) and d.login_days_count == 1, "same day does not count twice")
    _expect(d.register_login(T0 + DAY) and d.login_days_count == 2, "next day counts day 2")
    _expect(d.register_login(T0 + 4 * DAY) and d.login_days_count == 3, "non-consecutive day still counts")
    _expect(not d.register_login(T0 + 2 * DAY) and d.login_days_count == 3, "clock rolled back to old day does not count")
    _expect(d.last_login_date == "2026-01-09", "rollback keeps latest login date")
    var east: RefCounted = DailySystems.new()
    east.tz_bias_override = 7 * 60
    _expect(east.date_of(T0 + 15 * 3600) == "2026-01-06", "local timezone shifts the day boundary")


# ---------- 7 ngày ----------

## Lịch 30 Ngày: nối sau 7 ngày, mỗi ngày đăng nhập một ô, ô 30 phải chọn món, hết vòng thì lặp lại.
func _test_month_calendar() -> void:
    var stats := CharacterStats.new()
    stats.character_id = "knight"
    var d: RefCounted = DailySystems.new()
    _expect(DailySystems.month_defs().size() == 30, "month_rewards.json has 30 days")
    for day: int in range(1, 31):
        var reward: Dictionary = d.month_reward(day, stats)
        var known: bool = (reward["items"] as Array).all(func(p: Array) -> bool: return ItemDB.get_item(p[0]) != null and int(p[1]) > 0)
        _expect(known and int(DailySystems.month_defs()[day - 1]["day"]) == day and not SevenDayPopup.describe(reward).is_empty(), "month day %d is valid" % day)
    d.login_days_count = 9
    _expect(d.month_pending_count() == 0 and d.claim_month(stats).is_empty(), "calendar closed until all 7 gifts are claimed")
    d.seven_day_claimed.assign([1, 2, 3, 4, 5, 6, 7])
    _expect(d.month_pending_count() == 2 and d.login_gift_pending() == 2, "login days 8 and 9 open two boxes")
    var gold: int = stats.gold
    var first: Dictionary = d.claim_month(stats)
    _expect(int(first.get("gold", 0)) > 0 and stats.gold == gold + int(first["gold"]) and d.month_done() == 1, "day 1 pays gold")
    _expect(not d.claim_month(stats).is_empty() and d.claim_month(stats).is_empty(), "no third box on login day 9")
    d.month_claimed = 29
    d.login_days_count = 7 + 30
    _expect(d.claim_month(stats).is_empty() and d.month_claimed == 29, "day 30 needs a pick")
    _expect(not d.claim_month(stats, ["long_sword_ssr"]).is_empty() and stats.count_of("long_sword_ssr") == 1, "day 30 gives the chosen SSR")
    _expect(d.month_round() == 0 and d.month_done() == 30, "finished round stays on screen that day")
    d.login_days_count += 1
    _expect(d.month_round() == 1 and d.month_done() == 0 and d.month_pending_count() == 1, "next login starts round 2")
    var back: RefCounted = DailySystems.new()
    back.from_dict(d.to_dict())
    _expect(back.month_claimed == 30 and back.month_pending_count() == 1, "calendar progress is saved")


func _test_seven_day_rewards() -> void:
    var defs: Array = DailySystems.reward_defs()
    _expect(defs.size() == 7, "seven_day_rewards.json has 7 milestones")
    var d: RefCounted = _new_daily()
    # Mọi id quà phải có thật, ngày 2 đúng lớp (SR), ngày 7 SSR đúng lớp.
    for class_id: String in CharacterDB.ORDER:
        var probe := CharacterStats.new()
        probe.configure_character(class_id)
        for day: int in range(1, 8):
            var reward: Dictionary = d.seven_day_reward(day, class_id, probe)
            _expect(not reward.is_empty(), "day %d reward for %s" % [day, class_id])
            for pair: Variant in reward["items"]:
                _expect(ItemDB.get_item(str(pair[0])) != null, "day %d item %s exists" % [day, pair[0]])
            for id: Variant in reward["choices"]:
                _expect(ItemDB.get_item(str(id)) != null, "day 7 choice %s exists" % id)
            _expect(not SevenDayPopup.describe(reward).is_empty(), "day %d reward has a description" % day)
        var weapon: ItemData = ItemDB.get_item(str((d.seven_day_reward(2, class_id, probe)["items"] as Array).back()[0]))
        _expect(weapon != null and weapon.slot == "weapon" and weapon.rarity == "SR"
            and weapon.weapon_class in WeaponTypes.allowed(class_id), "day 2 SR weapon fits %s" % class_id)
        var day7: Dictionary = d.seven_day_reward(7, class_id, probe)
        _expect(int(day7["choose"]) == 2 and (day7["choices"] as Array).size() >= 4, "day 7 chest offers choices")
        for id: Variant in day7["choices"]:
            var item: ItemData = ItemDB.get_item(str(id))
            _expect(item != null and item.rarity == "SSR", "day 7 choice %s is SSR" % id)
            if item != null and item.slot == "weapon":
                _expect(item.weapon_class in WeaponTypes.allowed(class_id), "day 7 weapon %s fits %s" % [id, class_id])
        var art: String = str(d.seven_day_reward(5, class_id, probe)["inner_art"])
        _expect(int(InnerArtsDB.get_book(art).get("tier", 0)) == 2, "day 5 unlocks a tier-2 Ấn Ký for %s" % class_id)
    var stats := CharacterStats.new()
    stats.configure_character("knight")
    d.register_login(T0)
    _expect(d.seven_day_pending_count() == 1 and d.seven_day_claimable(1) and not d.seven_day_claimable(2), "only day 1 open on first login")
    var gold: int = stats.gold
    var granted: Dictionary = d.claim_seven_day(1, stats)
    _expect(not granted.is_empty() and stats.gold == gold + 200, "day 1 gives 200 gold")
    _expect(stats.count_of("stone_heal") == 5 and stats.count_of("martial_tome_fragment") == 2, "day 1 gives heal stones + tome pages")
    _expect(d.claim_seven_day(1, stats).is_empty() and stats.gold == gold + 200, "day 1 cannot be claimed twice")
    _expect(d.claim_seven_day(2, stats).is_empty(), "day 2 locked before second login")
    d.register_login(T0 + DAY)
    _expect(not d.claim_seven_day(2, stats).is_empty() and stats.count_of("long_sword_sr") == 1, "day 2 gives the knight SR weapon")
    for i: int in range(2, 7):
        d.register_login(T0 + i * DAY)
    _expect(d.login_days_count == 7 and d.seven_day_pending_count() == 5, "days 3–7 open after 7 logins")
    var stars: int = stats.star_points
    _expect(not d.claim_seven_day(3, stats).is_empty() and stats.star_points == stars + 2 and stats.count_of("grove_armor") == 1, "day 3 armour + 2 star points")
    _expect(not d.claim_seven_day(4, stats).is_empty() and stats.count_of("reforge_stone") == 3, "day 4 reforge stones")
    _expect(not stats.owns_inner_art("inner_art_07"), "knight lv1 does not own the tier-2 Ấn Ký yet")
    _expect(not d.claim_seven_day(5, stats).is_empty() and stats.owns_inner_art("inner_art_07") and stats.can_equip_inner_art("inner_art_07"), "day 5 unlocks the preset Ấn Ký early")
    _expect(not d.claim_seven_day(6, stats).is_empty() and stats.count_of("aether_shard") == 3, "day 6 tome pages + aether shards")
    _expect(d.claim_seven_day(7, stats, []).is_empty(), "day 7 needs picks")
    _expect(d.claim_seven_day(7, stats, ["long_sword_ssr"]).is_empty(), "day 7 needs exactly 2 picks")
    _expect(d.claim_seven_day(7, stats, ["long_sword_ssr", "long_sword_ssr"]).is_empty(), "day 7 picks must differ")
    _expect(d.claim_seven_day(7, stats, ["long_sword_ssr", "dagger_ssr"]).is_empty(), "day 7 rejects off-class picks")
    _expect(not d.claim_seven_day(7, stats, ["long_sword_ssr", "star_armor"]).is_empty()
        and stats.count_of("long_sword_ssr") == 1 and stats.count_of("star_armor") == 1, "day 7 gives the two chosen SSR items")
    _expect(d.seven_day_finished() and d.seven_day_pending_count() == 0, "all 7 days claimed")


# ---------- Đèn Hải Đăng ----------

func _test_lantern() -> void:
    var d: RefCounted = _new_daily()
    d.register_login(T0)
    _expect(d.lantern_last_claim_unix == T0, "lantern starts accumulating at first login")
    _expect(d.lantern_cap_hours() == 12, "base cap is 12 hours")
    var stats := CharacterStats.new()
    stats.configure_character("rogue")
    stats.level = 12
    stats.realm_index = 1
    _expect(not d.lantern_ready(T0 + 20 * 60) and d.claim_lantern(stats, T0 + 20 * 60).is_empty(), "under 30 minutes gives nothing")
    _expect(d.lantern_last_claim_unix == T0, "failed claim keeps the timer")
    _expect(d.lantern_ready(T0 + 30 * 60) and not d.lantern_glowing(T0 + 59 * 60) and d.lantern_glowing(T0 + 3600), "30 min ready, glow from 1 hour")
    var gold: int = stats.gold
    var five: Dictionary = d.claim_lantern(stats, T0 + 5 * 3600)
    _expect(int(five.get("seconds", 0)) == 5 * 3600 and int(five["gold"]) > 0 and stats.gold == gold + int(five["gold"]), "5h claim pays gold")
    _expect(int((five["items"] as Dictionary).get("ore_iron", 0)) >= 2, "5h claim pays ore")
    _expect(d.lantern_last_claim_unix == T0 + 5 * 3600, "claim resets the timer")
    var later: int = T0 + 5 * 3600 + 30 * 3600
    _expect(d.lantern_elapsed(later) == 12 * 3600, "elapsed clamps at 12h")
    var preview: Dictionary = d.lantern_preview(stats.level, stats.realm_index, later)
    var capped: Dictionary = d.claim_lantern(stats, later)
    _expect(int(capped["seconds"]) == 12 * 3600 and capped == preview, "12h claim matches the preview")
    var twelve: Dictionary = d.lantern_yield(12 * 3600, 12, 1)
    var forty: Dictionary = d.lantern_yield(40 * 3600, 12, 1)
    _expect(twelve == forty, "yield never exceeds the cap")
    _expect(int(d.lantern_yield(12 * 3600, 40, 4)["gold"]) > int(twelve["gold"]), "yield grows with level/realm")
    _expect((d.lantern_yield(12 * 3600, 40, 4)["items"] as Dictionary).has("ore_silver"), "higher realm pays higher ore")
    # Tua ngược đồng hồ: đặt last = now, không âm, không thưởng.
    var last: int = d.lantern_last_claim_unix
    _expect(d.lantern_elapsed(last - 7200) == 0, "rolled-back clock never yields negative time")
    _expect(d.claim_lantern(stats, last - 7200).is_empty() and d.lantern_last_claim_unix == last - 7200, "rollback resets last to now without reward")
    _expect(d.lantern_elapsed(last - 7200 + 1800) == 1800, "timer restarts from the rolled-back time")
    d.lantern_cap_bonus_hours = 12
    _expect(d.lantern_cap_hours() == 24 and d.lantern_elapsed(last + 40 * 3600) == 24 * 3600, "cap upgrade (Đợt C) lifts the clamp")


# ---------- Ủy Thác Ngày & Hầm x2 ----------

func _test_contracts_and_dungeon_logic() -> void:
    var d: RefCounted = _new_daily()
    d.register_login(T0)
    _expect(d.register_contract("r1_forest", 25, T0).is_empty(), "contract 1/3 no bonus")
    _expect(d.register_contract("r1_forest", 40, T0 + 60).is_empty() and d.daily_contract_progress(T0 + 60) == 2, "contract 2/3 no bonus")
    var bonus: Dictionary = d.register_contract("r2_coast", 60, T0 + 120)
    _expect(bonus.get("bonus_rep", {}) == {"r1_forest": 65, "r2_coast": 60} and int(bonus.get("stars", 0)) == 1, "3/3 doubles today's reputation + 1 star")
    _expect(d.register_contract("r2_coast", 60, T0 + 180).is_empty(), "bonus only once per day")
    _expect(d.daily_contract_progress(T0 + DAY) == 0, "new day resets contract progress")
    d.register_contract("r1_forest", 25, T0 + DAY)
    d.register_contract("r1_forest", 25, T0 + DAY)
    _expect(not d.register_contract("r1_forest", 25, T0 + DAY).is_empty(), "new day grants the 3/3 bonus again")
    var g: RefCounted = _new_daily()
    g.register_login(T0)
    _expect(g.dungeon_bonus_available(T0) and g.consume_dungeon_bonus(T0), "first dungeon win today gets x2")
    _expect(not g.consume_dungeon_bonus(T0 + 3600) and not g.dungeon_bonus_available(T0 + 3600), "second win same day has no x2")
    _expect(not g.consume_dungeon_bonus(T0 - DAY), "clock rolled back does not reopen x2")
    _expect(g.dungeon_bonus_available(T0 + DAY) and g.consume_dungeon_bonus(T0 + DAY), "next day x2 resets")


# ---------- Lưu / tải (dict) ----------

func _test_save_dict() -> void:
    var d: RefCounted = _new_daily()
    d.register_login(T0)
    d.register_login(T0 + DAY)
    d.seven_day_claimed.append(1)
    d.gifted_inner_arts.append("inner_art_07")
    d.claim_lantern(null, T0 + DAY + 3600)
    d.consume_dungeon_bonus(T0 + DAY)
    d.register_contract("r1_forest", 25, T0 + DAY)
    # Qua JSON như file save thật (số nguyên thành số thực).
    var text: String = JSON.stringify(d.to_dict())
    var restored: RefCounted = _new_daily()
    restored.from_dict(JSON.parse_string(text))
    _expect(restored.to_dict() == d.to_dict(), "daily state survives JSON save/load")
    _expect(restored.lantern_last_claim_unix == T0 + DAY + 3600 and restored.seven_day_claimed == [1], "lantern timer + claims restored")
    var old: RefCounted = _new_daily()
    old.from_dict({})
    _expect(old.login_days_count == 0 and old.seven_day_claimed.is_empty() and old.lantern_last_claim_unix == 0, "missing daily key loads defaults")
    old.from_dict(null)
    _expect(old.register_login(T0) and old.login_days_count == 1 and old.lantern_last_claim_unix == T0, "old save starts the journey on next login")
    var junk: RefCounted = _new_daily()
    junk.from_dict({"seven_day_claimed": [0, 9, 3, 3, "x"], "login_days_count": -4, "gifted_inner_arts": ["nope", 5]})
    _expect(junk.seven_day_claimed == [3] and junk.login_days_count == 0 and junk.gifted_inner_arts.is_empty(), "corrupt values are sanitised")


# ---------- Tích hợp prototype_main ----------

func _test_game_integration() -> void:
    var game: Node = GameScene.instantiate()
    root.add_child(game)
    await process_frame
    var d: RefCounted = game.daily
    _expect(d != null and d.login_days_count == 1, "game registers today's login")
    _expect(is_instance_valid(game.daily_seven_button) and game.daily_seven_button.visible, "7 Ngày HUD button shown")
    _expect(game.daily_seven_button.get_parent().is_in_group("tutorial_hud_2"), "7 Ngày holder is in tutorial_hud_2")
    _expect(game.daily_lantern_button.get_parent().is_in_group("tutorial_hud_2"), "lantern holder is in tutorial_hud_2")
    _expect(game.daily_seven_badge.visible, "red dot while day 1 reward waits")
    var village: Node = game.village_root
    _expect(is_instance_valid(village.lantern_beacon), "village has the Lighthouse Lantern")
    _expect(game.npcs.any(func(n: Dictionary) -> bool: return n.get("prompt", "") == "Đèn Hải Đăng"), "lantern is interactable")
    _expect(not game.daily_lantern_button.visible and not village.lantern_glowing(), "fresh lantern is dark")
    # Đèn: tích 2 giờ → phát sáng + icon HUD; nhận → vàng tăng, tắt sáng.
    d.lantern_last_claim_unix = int(Time.get_unix_time_from_system()) - 2 * 3600
    game._daily_refresh()
    _expect(game.daily_lantern_button.visible and village.lantern_glowing(), "lantern glows after 1h and HUD icon appears")
    game._daily_open_lantern()
    await process_frame
    _expect(game.popup_layer.get_node_or_null("LanternPopup") != null, "lantern popup opens")
    _close_popups(game)
    var gold: int = game.char_stats.gold
    var reward: Dictionary = game._daily_claim_lantern()
    _expect(not reward.is_empty() and game.char_stats.gold == gold + int(reward["gold"]), "claiming the lantern pays out")
    _expect(not game.daily_lantern_button.visible and not village.lantern_glowing(), "lantern dark again after claim")
    # Popup 7 ngày: bấm nhận ngày 1.
    game._daily_open_seven_day()
    await process_frame
    var popup: Node = game.popup_layer.get_node_or_null("SevenDayPopup")
    _expect(popup != null, "7-day popup opens")
    var claim: Button = popup.find_child("Day1", true, false).find_child("Claim", true, false) if popup != null else null
    var locked: Button = popup.find_child("Day2", true, false).find_child("Claim", true, false) if popup != null else null
    _expect(claim != null and not claim.disabled and locked != null and locked.disabled, "day 1 claimable, day 2 locked")
    gold = game.char_stats.gold
    if claim != null:
        claim.pressed.emit()
    await process_frame
    _expect(d.seven_day_claimed == [1] and game.char_stats.gold == gold + 200, "pressing claim grants day 1")
    _expect(not game.daily_seven_badge.visible and game.daily_seven_button.visible, "red dot clears, button stays until all 7")
    _expect(popup.find_child("Day1", true, false).find_child("Claim", true, false).disabled, "popup refreshes in place after claiming")
    _close_popups(game)
    # Đủ 7 ngày → nút đổi thành Lịch 30 Ngày; bấm nhận ô đầu. Trả lại trạng thái cũ cho phần sau.
    d.seven_day_claimed.assign([1, 2, 3, 4, 5, 6, 7])
    d.login_days_count = 8
    game._daily_refresh()
    _expect(game.daily_seven_button.visible and game.daily_seven_badge.visible and (game.daily_seven_button.get_child(1) as Label).text == "30 Ngày", "HUD button becomes the 30-day calendar")
    game._daily_open_seven_day()
    await process_frame
    var month: Node = game.popup_layer.get_node_or_null("SevenDayPopup")
    _expect(month != null and month.find_child("MonthDay30", true, false) != null, "30-day calendar opens")
    (month.find_child("ClaimMonth", true, false) as Button).pressed.emit()
    await process_frame
    _expect(d.month_claimed == 1 and (month.find_child("ClaimMonth", true, false) as Button).disabled, "claiming fills one box, next one waits for tomorrow")
    d.seven_day_claimed.assign([1])
    d.login_days_count = 1
    d.month_claimed = 0
    game._daily_refresh()
    _close_popups(game)
    # Bảng Ủy Thác: 3/3 trong ngày → x2 danh vọng + 1 điểm sao, một lần.
    var boards: Node = game.bounty_boards
    var region: String = boards.defs.keys()[0]
    var stats: CharacterStats = game.char_stats
    var rep_before: int = int(stats.reputation.get(region, 0))
    var stars_before: int = stats.star_points
    var level_before: int = stats.level
    var rep_sum: int = 0
    for i: int in 3:
        var list: Array = boards.ensure_contracts(region)
        var c: Dictionary = list[0]
        c["progress"] = int(c["count"])
        rep_sum += int(c["rep"])
        _expect(boards.turn_in(region, 0), "turn in contract %d" % (i + 1))
    _expect(int(stats.reputation[region]) == rep_before + 2 * rep_sum, "3/3 doubles reputation (%d → %d)" % [rep_before, int(stats.reputation[region])])
    var tier_stars: int = 0
    for tier: int in range(BountyBoards.tier_of(rep_before) + 1, BountyBoards.tier_of(int(stats.reputation[region])) + 1):
        tier_stars += int(BountyBoards.TIER_REWARDS[tier - 1]["stars"])
    # Mỗi cấp lên từ EXP ủy thác cũng cho 1 điểm sao.
    var level_stars: int = stats.level - level_before
    _expect(stats.star_points == stars_before + 1 + tier_stars + level_stars,
        "3/3 grants +1 star point (%d → %d, tiers %d, levels %d)" % [stars_before, stats.star_points, tier_stars, level_stars])
    var list4: Array = boards.ensure_contracts(region)
    (list4[0] as Dictionary)["progress"] = int((list4[0] as Dictionary)["count"])
    var rep4: int = int((list4[0] as Dictionary)["rep"])
    var rep_mid: int = int(stats.reputation[region])
    var stars_mid: int = stats.star_points
    boards.turn_in(region, 0)
    _expect(int(stats.reputation[region]) == rep_mid + rep4, "4th contract has no daily bonus")
    boards.open(region)
    await process_frame
    _expect(game.popup_layer.find_child("DailyContracts", true, false) != null, "bounty board shows daily progress")
    _close_popups(game)
    # Hầm vùng: lượt thắng đầu ngày x2 (thêm 1 Trang Sách Cổ), lượt 2 không, ngày mới lại có.
    var dungeon: InstanceDungeon = game.instance_dungeon
    var key: String = dungeon.defs.keys()[0]
    stats.level = int(dungeon.defs[key]["level"])
    stats.invalidate_derived()
    dungeon.confirm(key)
    await process_frame
    _expect(_popup_has_text(game, InstanceDungeon.DAILY_BONUS_TEXT), "dungeon entry popup shows x2 Hôm nay")
    _close_popups(game)
    var first: int = await _boss_tomes(game, dungeon, key)
    _expect(first == 3 + 1, "first clear today: 3 first-clear pages + 1 daily page (got %d)" % first)
    _expect(d.daily_dungeon_bonus_used, "daily dungeon bonus used")
    var second: int = await _boss_tomes(game, dungeon, key)
    _expect(second == 1, "second clear same day: no bonus (got %d)" % second)
    dungeon.confirm(key)
    await process_frame
    _expect(not _popup_has_text(game, InstanceDungeon.DAILY_BONUS_TEXT), "x2 label gone after use")
    _close_popups(game)
    d.last_daily_reset_date = "2000-01-01"
    var third: int = await _boss_tomes(game, dungeon, key)
    _expect(third == 2, "new day: x2 bonus again (got %d)" % third)
    # Lưu/tải thật qua prototype_main.
    stats.player_name = "Daily"
    SaveSystem.enabled = true
    game._save_game()
    var saved: Dictionary = SaveSystem.load_data()
    _expect(saved.get("daily", {}) is Dictionary and (saved["daily"] as Dictionary).has("lantern_last_claim_unix"), "save has daily block")
    var expected: Dictionary = d.to_dict()
    game.free()
    var restored: Node = GameScene.instantiate()
    root.add_child(restored)
    await process_frame
    var rd: RefCounted = restored.daily
    _expect(rd.seven_day_claimed == [1] and rd.login_days_count == 1, "reload keeps claims, same day not double counted")
    _expect(rd.to_dict() == expected and rd.daily_dungeon_bonus_used, "reload keeps lantern timer + daily flags")
    _expect(not restored.daily_seven_badge.visible, "reload: no red dot after day 1 claimed")
    restored.free()
    # Save cũ không có khóa "daily".
    saved.erase("daily")
    SaveSystem.save(saved)
    var legacy: Node = GameScene.instantiate()
    root.add_child(legacy)
    await process_frame
    var ld: RefCounted = legacy.daily
    _expect(ld != null and ld.login_days_count == 1 and ld.seven_day_claimed.is_empty() and ld.lantern_last_claim_unix > 0, "old save without daily loads cleanly")
    _expect(legacy.daily_seven_badge.visible, "old save: day 1 gift waiting")
    legacy.free()


## Vào hầm, gọi boss, hạ ngay; trả về số Trang Sách Cổ boss rơi ra.
func _boss_tomes(game: Node, dungeon: InstanceDungeon, key: String) -> int:
    for drop: Node3D in game.loot_nodes.duplicate():
        game._discard_drop(drop)
    dungeon.enter(key)
    await physics_frame
    _expect(dungeon.active(), "%s entered" % key)
    var before: Array = game.loot_nodes.duplicate()
    dungeon._spawn_boss()
    var boss: PrototypeEnemy = dungeon.boss
    boss.take_damage(boss.maximum_health * 10.0, game.player.global_position)
    for frame: int in 3:
        await physics_frame
    var pages: int = 0
    for drop: Node3D in game.loot_nodes:
        if drop not in before and is_instance_valid(drop) and str(drop.get_meta("item_id", "")) == "martial_tome_fragment":
            pages += int(drop.get_meta("item_count", 1))
    _close_popups(game)
    dungeon.leave()
    await physics_frame
    return pages


func _popup_has_text(game: Node, text: String) -> bool:
    for label: Node in game.popup_layer.find_children("*", "Label", true, false):
        if str((label as Label).text).contains(text):
            return true
    return false


func _close_popups(game: Node) -> void:
    for child: Node in game.popup_layer.get_children():
        game.popup_layer.remove_child(child)
        child.free()


func _expect(ok: bool, message: String) -> void:
    if not ok:
        _failed = true
        push_error("[daily_retention_test] " + message)
